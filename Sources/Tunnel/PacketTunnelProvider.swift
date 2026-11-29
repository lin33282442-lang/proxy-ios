import NetworkExtension
import os.log

/// SOCKS5 隧道（TUN + hev-socks5-tunnel 内核）。
/// CliProxy 白名单节点只支持 SOCKS5，系统级 HTTP 代理对它无效，
/// 所以这里把 utun 的所有流量交给 hev 内核，由内核用 SOCKS5 转发出去。
final class PacketTunnelProvider: NEPacketTunnelProvider {

    private let log = Logger(subsystem: "com.doubao.ProxyApp.tunnel", category: "tunnel")
    private var running = false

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

            guard let tunFD = PacketTunnelProvider.tunnelFileDescriptor() else {
                self.log.error("utun fd not found")
                completionHandler(NEVPNError(.configurationInvalid))
                return
            }

            self.running = true
            completionHandler(nil)

            DispatchQueue.global(qos: .userInitiated).async {
                let code: Int32 = config.withCString { cstr in
                    hev_socks5_tunnel_main_from_str(
                        UnsafeRawPointer(cstr).assumingMemoryBound(to: UInt8.self),
                        UInt32(config.utf8.count),
                        tunFD)
                }
                self.running = false
                self.log.error("socks5 tunnel exited with code \(code)")
            }
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        log.info("stop tunnel, reason \(reason.rawValue)")
        hev_socks5_tunnel_quit()
        DispatchQueue.global().asyncAfter(deadline: .now() + 1) {
            completionHandler()
        }
    }

    override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)?) {
        var txPackets = 0, txBytes = 0, rxPackets = 0, rxBytes = 0
        hev_socks5_tunnel_stats(&txPackets, &txBytes, &rxPackets, &rxBytes)
        let text = "up:\(txBytes)/\(txPackets) down:\(rxBytes)/\(rxPackets)"
        completionHandler?(Data(text.utf8))
    }

    /// 系统给扩展的 utun fd（com.apple.net.utun_control）
    private static func tunnelFileDescriptor() -> Int32? {
        var ctlInfo = ctl_info()
        withUnsafeMutablePointer(to: &ctlInfo.ctl_name) {
            $0.withMemoryRebound(to: CChar.self, capacity: MemoryLayout.size(ofValue: $0.pointee)) {
                _ = strcpy($0, "com.apple.net.utun_control")
            }
        }
        for fd: Int32 in 0...1024 {
            var addr = sockaddr_ctl()
            var ret: Int32 = -1
            var len = socklen_t(MemoryLayout.size(ofValue: addr))
            withUnsafeMutablePointer(to: &addr) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    ret = getpeername(fd, $0, &len)
                }
            }
            if ret != 0 || addr.sc_family != AF_SYSTEM { continue }
            if ctlInfo.ctl_id == 0 {
                ret = ioctl(fd, CTLIOCGINFO, &ctlInfo)
                if ret != 0 { continue }
            }
            if addr.sc_id == ctlInfo.ctl_id { return fd }
        }
        return nil
    }
}
