import Foundation

// 节点（代理 IP）
struct ProxyNode: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var host: String
    var port: Int
    var username: String = ""
    var password: String = ""
    var region: String = ""          // 如 "美国 · 纽约"
    var ipType: String = "住宅"      // 住宅 / 机房
    var isNative: Bool = true
    var risk: Int = -1               // 风控/优质度换算值 0-100（越小越干净），-1 未检测
    var city: String = ""            // 检测到的城市
    var asnOrg: String = ""          // 检测到的 ASN 所有者
    var latency: Int = -1            // 毫秒，-1 未测

    var address: String { "\(host):\(port)" }
    var displayIP: String { host }

    var riskLabel: String {
        switch risk {
        case -1: return "未检测"
        case ...15: return "极度纯净"
        case ...25: return "纯净"
        case ...40: return "中性"
        case ...50: return "轻微风险"
        case ...70: return "风险偏高"
        default: return "极度风险"
        }
    }
}

// ping0.cc 检测结果
struct ExitCheck: Codable {
    var ip: String = ""
    var country: String = ""
    var city: String = ""
    var location: String = ""
    var asn: String = ""
    var asnName: String = ""
    var ipType: String = ""
    var isNative: Bool = true
    var isIDC: Bool = false
    var risk: Int = -1
    var latency: Int = -1
    var checkedAt: Date = Date()

    var summary: String {
        if risk < 0 { return ipType.isEmpty ? "已连通" : ipType }
        return "\(riskLabel) · 风险 \(risk)"
    }
    var riskLabel: String {
        switch risk {
        case ...15: return "极度纯净"
        case ...25: return "纯净"
        case ...40: return "中性"
        case ...50: return "轻微风险"
        case ...70: return "风险偏高"
        default: return "极度风险"
        }
    }
}

// 接口配置
struct APIConfig: Codable {
    var url: String = "https://api.cliproxy.io/white/api?region=US&num=1&time=10&format=rn&type=txt"
    var method: String = "GET"            // GET / POST
    var token: String = ""                // 数据源 token
    var format: String = "text"           // text 文本行 / json
    var bodyFormat: String = "host:port:user:pass"
    var fieldHost: String = "ip"
    var fieldPort: String = "port"
    var fieldUser: String = "username"
    var fieldPass: String = "password"
    var detector: String = "ping0"        // 检测源：ping0 / ipapi.is / abuseipdb（ipapi.is 与 abuseipdb 未填 key 时回退 ip-api）
    var ping0Key: String = ""             // ping0.cc apikey（付费才含风险值）
    var ipapiIsKey: String = ""           // ipapi.is apikey（免费注册，1000 次/天）
    var abuseKey: String = ""             // AbuseIPDB key（免费注册，1000 次/天）
    var autoRefreshMinutes: Int = 10
}

// 分流规则
struct SplitRules: Codable {
    var mode: String = "global"           // global / perApp（iOS 受限，仅保留 UI）
    var wifiOnly: Bool = true
    var autoReconnect: Bool = true
    var failoverThreshold: Int = 2
    var apps: [String: Bool] = ["Vinted": true, "Safari": true, "Instagram": false, "微信": false]
}

struct AppSettings: Codable {
    var api = APIConfig()
    var rules = SplitRules()
    var selectedNodeID: UUID?
}

enum TunnelState: String {
    case disconnected, connecting, connected, disconnecting, invalid
}
