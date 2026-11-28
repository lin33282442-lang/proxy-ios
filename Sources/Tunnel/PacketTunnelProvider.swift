import NetworkExtension
import os.log

/// 系统级代理隧道。
/// 说明：iOS 不允许第三方 App 指定「哪些 App 走代理」，所以这里只做全局代理；
/// 若节点是 HTTP(S) 代理，直接用系统 HTTP/HTTPS 代理通道，稳定且无需额外内核。
final class PacketTunnelProvider: NEPacketTunnelProvider {

    private let log = Logger(subsystem: "com.doubao.ProxyApp.tunnel", category: "tunnel")

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        guard let proto = protocolConfiguration as? NETunnelProviderProtocol,
              let conf = proto.providerConfiguration,
              let host = conf["host"] as? String,
              let port = conf["port"] as? Int, port > 0
        else {
            completionHandler(NEVPNError(.configurationInvalid))
            return
        }

        let user = (conf["user"] as? String) ?? ""
        let pass = (conf["pass"] as? String) ?? ""

        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: host)
        settings.mtu = 1400

        let ipv4 = NEIPv4Settings(addresses: ["10.7.0.2"], subnetMasks: ["255.255.255.255"])
        ipv4.includedRoutes = [NEIPv4Route.default()]
        settings.ipv4Settings = ipv4

        let dns = NEDNSSettings(servers: ["1.1.1.1", "8.8.8.8"])
        dns.matchDomains = [""]
        settings.dnsSettings = dns

        let proxy = NEProxySettings()
        let server = NEProxyServer(address: host, port: port)
        if !user.isEmpty {
            server.authenticationRequired = true
            server.username = user
            server.password = pass
        }
        proxy.httpEnabled = true
        proxy.httpServer = server
        proxy.httpsEnabled = true
        proxy.httpsServer = NEProxyServer(address: host, port: port)
        proxy.httpsServer?.authenticationRequired = server.authenticationRequired
        proxy.httpsServer?.username = user
        proxy.httpsServer?.password = pass
        proxy.matchDomains = [""]
        settings.proxySettings = proxy

        log.info("start tunnel via \(host, privacy: .public):\(port)")

        setTunnelNetworkSettings(settings) { error in
            if let error {
                self.log.error("setTunnelNetworkSettings failed: \(error.localizedDescription, privacy: .public)")
            }
            completionHandler(error)
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        log.info("stop tunnel, reason \(reason.rawValue)")
        completionHandler()
    }

    override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)?) {
        // App 侧查询隧道状态
        completionHandler?(Data("ok".utf8))
    }
}
