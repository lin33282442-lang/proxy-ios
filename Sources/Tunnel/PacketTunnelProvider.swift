import NetworkExtension
import Tun2SocksKit
import os.log

/// SOCKS5 隧道（TUN + hev-socks5-tunnel 内核）。
/// CliProxy 的白名单节点是 SOCKS5，系统级 HTTP 代理对它无效，
/// 所以这里把 utun 的所有流量交给 hev 内核，由内核用 SOCKS5 转发出去。
final class PacketTunnelProvider: NEPacketTunnelProvider {

    private let log = Logger(subsystem: "com.doubao.ProxyApp.tunnel", category: "tunnel")

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        guard let proto = protocolConfiguration as? NETunnelProviderProtocol,
              let conf = proto.providerConfiguration,
              let host = conf["host"] as? String, !host.isEmpty,
              let port = conf["port"] as? Int, port > 0
        else {
            completionHandler(NEVPNError(.configurationInvalid))
            return
        }

        let user = (conf["user"] as? String) ?? ""
        let pass = (conf["pass"] as? String) ?? ""

        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: host)
        settings.mtu = 1400

        let ipv4 = NEIPv4Settings(addresses: ["10.7.0.2"], subnetMasks: ["255.255.255.0"])
        ipv4.includedRoutes = [NEIPv4Route.default()]
        settings.ipv4Settings = ipv4

        let dns = NEDNSSettings(servers: ["1.1.1.1", "8.8.8.8"])
        dns.matchDomains = [""]
        settings.dnsSettings = dns

        log.info("SOCKS5 tunnel -> \(host, privacy: .public):\(port)")

        setTunnelNetworkSettings(settings) { [weak self] error in
            guard let self else { return }
            if let error {
                self.log.error("setTunnelNetworkSettings failed: \(error.localizedDescription, privacy: .public)")
                completionHandler(error)
                return
            }

            var lines: [String] = [
                "tunnel:",
                "  mtu: 1400",
                "socks5:",
                "  port: \(port)",
                "  address: '\(host)'",
                "  udp: 'udp'"
            ]
            if !user.isEmpty {
                lines.append("  username: '\(user)'")
                lines.append("  password: '\(pass)'")
            }
            lines.append(contentsOf: [
                "misc:",
                "  task-stack-size: 24576",
                "  tcp-buffer-size: 4096",
                "  max-session-count: 768",
                "  connect-timeout: 10000",
                "  log-file: stderr",
                "  log-level: warn"
            ])
            let config = lines.joined(separator: "\n")

            completionHandler(nil)

            Socks5Tunnel.run(withConfig: .string(content: config)) { code in
                self.log.error("socks5 tunnel exited with code \(code)")
            }
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        log.info("stop tunnel, reason \(reason.rawValue)")
        Socks5Tunnel.quit()
        completionHandler()
    }

    override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)?) {
        let stats = Socks5Tunnel.stats
        let text = "up:\(stats.up.bytes)/\(stats.up.packets) down:\(stats.down.bytes)/\(stats.down.packets)"
        completionHandler?(Data(text.utf8))
    }
}
