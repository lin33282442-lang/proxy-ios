import Foundation

/// 出口 IP 质量检测。三种数据源，界面里可切换：
/// 1. ping0（免费 geo 仅位置/ASN；付费 apikey 才有风险值/原生）
/// 2. ipapi.is（免费注册 key，1000 次/天，含 is_datacenter / is_vpn / is_proxy / is_tor / abuser_score）
/// 3. abuseipdb（免费注册 key，1000 次/天，含 abuseConfidenceScore 0-100 / usageType / 报告数）
/// 4. ip-api（免 key，45 次/分钟，仅 http，含 proxy / hosting 标记）
enum IPCheck {

    static func run(ip: String = "", config: APIConfig) async throws -> ExitCheck {
        switch config.detector {
        case "ipapi.is":
            if !config.ipapiIsKey.isEmpty { return try await ipapiIs(ip: ip, key: config.ipapiIsKey) }
            return try await ipApi(ip: ip)
        case "abuseipdb":
            if !config.abuseKey.isEmpty { return try await abuseIPDB(ip: ip, key: config.abuseKey) }
            return try await ipApi(ip: ip)
        default:
            // 没填 ping0 apikey 时，免费 geo 接口经常返回非 JSON（风控/限流），
            // 直接用免 key 的 ip-api 兜底，保证出口检测一定能出结果。
            if !config.ping0Key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return try await ping0(ip: ip, key: config.ping0Key)
            }
            do {
                return try await ping0(ip: ip, key: "")
            } catch {
                return try await ipApi(ip: ip)
            }
        }
    }

    // MARK: - ping0.cc
    static func ping0(ip: String = "", key: String = "") async throws -> ExitCheck {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        let urlString: String
        if !trimmed.isEmpty {
            urlString = "https://ping0.cc/apiloc/apikey(\(trimmed))" + (ip.isEmpty ? "" : "/ip(\(ip))")
        } else {
            urlString = "https://ping0.cc/geo" + (ip.isEmpty ? "" : "?ip=\(ip)")
        }
        var check = try await fetchJSON(urlString, headers: ["Accept": "application/json"], pick: { dict in
            var c = ExitCheck()
            c.ip = S.str(dict, "ip")
            c.country = S.str(dict, "country")
            c.city = S.str(dict, "city")
            c.location = S.str(dict, "location")
            c.asn = S.str(dict, "asn")
            c.asnName = S.str(dict, "asnname", "org", "isp")
            c.isIDC = S.bool(dict, "isidc")
            c.isNative = dict["isnative"] == nil ? true : S.bool(dict, "isnative")
            if let r = S.int(dict, "iprisk", "risk") { c.risk = r }
            return c
        })
        normalize(&check)
        return check
    }

    // MARK: - ipapi.is（免费 1000 次/天，最接近 ping0 的字段）
    static func ipapiIs(ip: String = "", key: String) async throws -> ExitCheck {
        var url = "https://api.ipapi.is/?key=\(key)"
        if !ip.isEmpty { url += "&q=\(ip)" }
        var check = try await fetchJSON(url, headers: ["Accept": "application/json"], pick: { root in
            var c = ExitCheck()
            let d = (root["data"] as? [String: Any]) ?? root
            c.ip = S.str(d, "ip")
            if let loc = d["location"] as? [String: Any] {
                c.country = S.str(loc, "country")
                c.city = S.str(loc, "city")
                c.location = [c.country, S.str(loc, "state"), c.city].filter { !$0.isEmpty }.joined(separator: " · ")
            }
            if let asn = d["asn"] as? [String: Any] {
                c.asn = S.str(asn, "asn")
                c.asnName = S.str(asn, "org", "name")
            }
            if let sec = d["security"] as? [String: Any] {
                c.isIDC = S.bool(sec, "is_datacenter")
                c.isNative = !S.bool(sec, "is_vpn")
                // abuser_score 形如 "0.1016 (High)" 或数字，按标签映射成 0-100 风险值
                let raw = S.str(sec, "abuser_score")
                c.risk = riskFromAbuserScore(raw)
            }
            return c
        })
        normalize(&check)
        return check
    }

    // MARK: - AbuseIPDB（免费 1000 次/天）
    static func abuseIPDB(ip: String = "", key: String) async throws -> ExitCheck {
        let target = ip.isEmpty ? "" : ip
        guard let url = URL(string: "https://api.abuseipdb.com/api/v2/check?maxAgeInDays=90&ipAddress=\(target)") else {
            throw APIError.badURL
        }
        var req = URLRequest(url: url)
        req.setValue(key, forHTTPHeaderField: "Key")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, _) = try await URLSession.shared.data(for: req)
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw APIError.badResponse(-1) }
        let d = (root["data"] as? [String: Any]) ?? root

        var c = ExitCheck()
        c.ip = S.str(d, "ipAddress")
        c.country = S.str(d, "countryCode")
        c.asnName = S.str(d, "isp", "domain")
        let usage = S.str(d, "usageType")
        c.isIDC = usage.lowercased().contains("data center") || usage.lowercased().contains("hosting")
        c.isNative = !S.bool(d, "isTor")
        if let score = S.int(d, "abuseConfidenceScore") { c.risk = score }
        c.location = c.country
        normalize(&c)
        return c
    }

    // MARK: - 节点批量快速检测（ip-api 免 key，45 次/分钟）
    struct NodeInfo {
        var ip = ""
        var country = ""
        var city = ""
        var isp = ""
        var asnOrg = ""
        var kind = "未知"        // 住宅 / 机房 / 代理 / 移动
        var risk = -1            // 0-100，越小越干净
    }

    static func quick(ip: String) async throws -> NodeInfo {
        guard !ip.isEmpty else { throw APIError.empty }
        let fields = "status,country,regionName,city,isp,org,as,asname,proxy,hosting,mobile,query"
        guard let url = URL(string: "http://ip-api.com/json/\(ip)?fields=\(fields)") else {
            throw APIError.badURL
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 8
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw APIError.badResponse(-1) }
        guard http.statusCode == 200 else { throw APIError.badResponse(http.statusCode) }
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              (root["status"] as? String) == "success" else {
            throw APIError.unparsable(String(data: data, encoding: .utf8) ?? "")
        }

        var info = NodeInfo()
        info.ip = S.str(root, "query")
        info.country = S.str(root, "country")
        info.city = S.str(root, "city")
        info.isp = S.str(root, "isp")
        info.asnOrg = S.str(root, "asname")
        if info.asnOrg.isEmpty { info.asnOrg = S.str(root, "org") }
        if info.city.isEmpty { info.city = S.str(root, "regionName") }

        let hosting = S.bool(root, "hosting")
        let proxy = S.bool(root, "proxy")
        let mobile = S.bool(root, "mobile")

        if hosting {
            info.kind = "机房"
        } else if proxy {
            info.kind = "代理"
        } else if mobile {
            info.kind = "移动"
        } else {
            info.kind = "住宅"
        }

        var risk = 10
        if hosting { risk += 55 }
        if proxy { risk += 35 }
        if mobile { risk += 8 }
        info.risk = min(100, risk)
        return info
    }

    // MARK: - ip-api（免 key，仅 http，最多 45 次/分钟）
    static func ipApi(ip: String = "") async throws -> ExitCheck {
        let target = ip.isEmpty ? "" : ip
        let url = "http://ip-api.com/json/\(target)?fields=status,message,country,city,regionName,as,asname,isp,proxy,hosting,mobile,query"
        var c = try await fetchJSON(url, headers: [:], pick: { d in
            var r = ExitCheck()
            r.ip = S.str(d, "query")
            r.country = S.str(d, "country")
            r.city = S.str(d, "city")
            r.location = [r.country, S.str(d, "regionName"), r.city].filter { !$0.isEmpty }.joined(separator: " · ")
            r.asn = S.str(d, "as")
            r.asnName = S.str(d, "asname", "isp")
            r.isIDC = S.bool(d, "hosting")
            r.isNative = !S.bool(d, "proxy")
            r.risk = S.bool(d, "proxy") ? 60 : (r.isIDC ? 40 : 8)
            return r
        })
        normalize(&c)
        return c
    }

    // MARK: - helpers
    private static func normalize(_ c: inout ExitCheck) {
        if c.location.isEmpty {
            c.location = [c.country, c.city].filter { !$0.isEmpty }.joined(separator: " · ")
        }
        if c.ipType.isEmpty {
            c.ipType = c.isIDC ? "机房 IP" : (c.isNative ? "住宅 · 原生" : "住宅 · 广播")
        }
    }

    private static func riskFromAbuserScore(_ raw: String) -> Int {
        let lower = raw.lowercased()
        if lower.contains("high") || lower.contains("critical") { return 78 }
        if lower.contains("elevated") || lower.contains("medium") { return 55 }
        if lower.contains("low") { return 30 }
        if let value = Double(raw.split(separator: " ").first ?? "") {
            return min(100, Int((value * 1000).rounded()))   // 0–0.1 → 0–100
        }
        return -1
    }

    private static func fetchJSON(_ urlString: String, headers: [String: String],
                                  pick: ([String: Any]) -> ExitCheck) async throws -> ExitCheck {
        guard let url = URL(string: urlString) else { throw APIError.badURL }
        var req = URLRequest(url: url)
        req.timeoutInterval = 15
        headers.forEach { req.setValue($1, forHTTPHeaderField: $0) }
        let (data, resp) = try await URLSession.shared.data(for: req)
        if let http = resp as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw APIError.badResponse(http.statusCode)
        }
        guard var root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw APIError.badResponse(-1)
        }
        if let nested = root["data"] as? [String: Any], nested["ip"] != nil { root = nested }
        if S.str(root, "status") == "fail" { throw APIError.empty }
        return pick(root)
    }
}

/// 宽松取值
enum S {
    static func str(_ dict: [String: Any], _ keys: String...) -> String {
        for k in keys {
            if let v = dict[k] as? String, !v.isEmpty { return v }
            if let v = dict[k] { return "\(v)" }
        }
        return ""
    }
    static func int(_ dict: [String: Any], _ keys: String...) -> Int? {
        for k in keys {
            if let v = dict[k] as? Int { return v }
            if let v = dict[k] as? Double { return Int(v) }
            if let v = dict[k] as? String, let d = Double(v) { return Int(d) }
        }
        return nil
    }
    static func bool(_ dict: [String: Any], _ keys: String...) -> Bool {
        for k in keys {
            if let v = dict[k] as? Bool { return v }
            if let v = dict[k] as? Int { return v != 0 }
            if let v = dict[k] as? String { return ["true", "1", "yes"].contains(v.lowercased()) }
        }
        return false
    }
}
