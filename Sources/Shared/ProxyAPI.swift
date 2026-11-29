import Foundation

enum APIError: LocalizedError {
    case badURL
    case badResponse(Int)
    case empty
    case unparsable(String)
    var errorDescription: String? {
        switch self {
        case .badURL: return "接口地址不正确"
        case .badResponse(let c): return "接口返回 HTTP \(c)"
        case .empty: return "接口没有返回内容"
        case .unparsable(let raw): return "返回内容无法识别：" + raw
        }
    }
}

enum ProxyAPI {
    static func httpCode(_ resp: URLResponse) -> Int {
        (resp as? HTTPURLResponse)?.statusCode ?? -1
    }

    /// 从用户自己的接口拉取节点：文本行 `host:port:user:pass` 或 JSON（按字段映射）
    static func fetchNodes(_ cfg: APIConfig) async throws -> [ProxyNode] {
        guard let url = URL(string: cfg.url), url.scheme == "https" || url.scheme == "http" else {
            throw APIError.badURL
        }
        var req = URLRequest(url: url)
        req.httpMethod = cfg.method
        req.timeoutInterval = 20
        if !cfg.token.isEmpty {
            req.setValue(cfg.token, forHTTPHeaderField: "Authorization")
            req.setValue("Bearer \(cfg.token)", forHTTPHeaderField: "X-Api-Token")
        }
        if cfg.method == "POST" {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = Data("{\"format\":\"\(cfg.format)\"}".utf8)
        }

        let (data, resp) = try await URLSession.shared.data(for: req)
        if let http = resp as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw APIError.badResponse(http.statusCode)
        }
        let rawText = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) ?? ""
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            throw APIError.unparsable("空响应（\(data.count) 字节）")
        }

        let nodes = cfg.format == "json" ? parseJSON(text, cfg) : parseLines(text)
        guard !nodes.isEmpty else {
            let snippet = text.prefix(120).replacingOccurrences(of: "\n", with: " ⏎ ")
            throw APIError.unparsable("HTTP \(httpCode(resp)) · \(data.count) 字节 · \(snippet)")
        }
        return nodes
    }

    /// 文本行解析，兼容这些写法：
    /// host:port / host:port:user:pass
    /// socks5://host:port 、socks5://user:pass@host:port
    /// socks5:host:port:user:pass 、socks:h:p:u:p 、socks5h://h:p:u:p
    static func parseLines(_ text: String) -> [ProxyNode] {
        text.split(whereSeparator: \.isNewline).compactMap { raw -> ProxyNode? in
            var line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty, !line.hasPrefix("#") else { return nil }

            // 去掉协议前缀（含 socks5: 这种冒号形式）
            let prefixes = ["socks5://", "socks5h://", "socks://", "socks5:", "socks5h:", "socks:",
                            "http://", "https://", "http:"]
            let lower = line.lowercased()
            for prefix in prefixes where lower.hasPrefix(prefix) {
                line.removeFirst(prefix.count)
                break
            }

            // user:pass@host:port
            if let at = line.lastIndex(of: "@") {
                let cred = String(line[line.startIndex..<at])
                let rest = String(line[line.index(after: at)...])
                let hostPort = rest.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
                let credParts = cred.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
                guard hostPort.count >= 2, let port = Int(hostPort[1]) else { return nil }
                return ProxyNode(
                    host: hostPort[0],
                    port: port,
                    username: credParts.count > 0 ? credParts[0] : "",
                    password: credParts.count > 1 ? credParts[1] : ""
                )
            }

            let parts = line.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 2, let port = Int(parts[1]) else { return nil }
            return ProxyNode(
                host: parts[0],
                port: port,
                username: parts.count > 2 ? parts[2] : "",
                password: parts.count > 3 ? parts[3] : ""
            )
        }
    }

    /// 宽松解析：账号里带空格、全角冒号、一行多条、整段粘贴都能吃
    /// 典型行：us2.cliproxy.io:3010:by8l1304656-region-US-st-New York-city-Flushing-sid-xxx-t-120:bai3dl5d
    static func parseLoose(_ text: String) -> [ProxyNode] {
        let normalized = text
            .replacingOccurrences(of: "：", with: ":")
            .replacingOccurrences(of: "\u{00A0}", with: " ")
        var out: [ProxyNode] = []
        for rawLine in normalized.split(whereSeparator: \.isNewline) {
            let line = String(rawLine).trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }
            // 一行只有 4 段（host/port/user/pass）时按常规规则走，保留账号里的空格
            let segs = line.split(separator: ":", omittingEmptySubsequences: false)
            if segs.count == 4 || segs.count == 2 {
                if let one = parseLines(line).first { out.append(one) }
                continue
            }
            // 一行多条：用正则逐条捞
            out.append(contentsOf: regexNodes(line))
        }
        return out
    }

    private static func regexNodes(_ text: String) -> [ProxyNode] {
        let pattern = "([A-Za-z0-9][A-Za-z0-9.\\-]{2,}):([0-9]{2,6}):([^:\\r\\n]+?):([A-Za-z0-9._\\-]+)"
        guard let re = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = text as NSString
        var out: [ProxyNode] = []
        for m in re.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            guard m.numberOfRanges == 5 else { continue }
            let host = ns.substring(with: m.range(at: 1))
            let portText = ns.substring(with: m.range(at: 2))
            let user = ns.substring(with: m.range(at: 3))
                .trimmingCharacters(in: .whitespaces)
            let pass = ns.substring(with: m.range(at: 4))
            guard let port = Int(portText), port > 0, !user.isEmpty else { continue }
            out.append(ProxyNode(host: host, port: port, username: user, password: pass))
        }
        return out
    }

    /// JSON：数组或 {data:[...]}，按用户填的字段名取值
    static func parseJSON(_ text: String, _ cfg: APIConfig) -> [ProxyNode] {
        guard let data = text.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) else { return [] }
        var list: [[String: Any]] = []
        if let arr = obj as? [[String: Any]] {
            list = arr
        } else if let dict = obj as? [String: Any] {
            for key in ["data", "list", "items", "proxies", "nodes", "result"] {
                if let arr = dict[key] as? [[String: Any]] { list = arr; break }
            }
        }
        return list.compactMap { item -> ProxyNode? in
            func str(_ key: String) -> String {
                guard !key.isEmpty else { return "" }
                return (item[key] as? String) ?? (item[key].map { "\($0)" } ?? "")
            }
            let host = str(cfg.fieldHost)
            let portStr = str(cfg.fieldPort)
            guard !host.isEmpty, let port = Int(portStr) else { return nil }
            var node = ProxyNode(host: host, port: port)
            node.username = str(cfg.fieldUser)
            node.password = str(cfg.fieldPass)
            node.region = (item["region"] as? String) ?? (item["country"] as? String) ?? ""
            node.ipType = (item["type"] as? String) ?? ""
            return node
        }
    }
}
