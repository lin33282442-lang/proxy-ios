import Foundation
import NetworkExtension
import Combine

@MainActor
final class AppModel: ObservableObject {
    @Published var settings: AppSettings { didSet { persist() } }
    @Published var nodes: [ProxyNode] = []
    @Published var selected: ProxyNode?
    @Published var check: ExitCheck?
    @Published var state: TunnelState = .disconnected
    @Published var banner: String = ""
    @Published var connectError: String = ""
    @Published var loading = false
    @Published var lastSync: Date?

    private var manager: NETunnelProviderManager?
    private var statusTask: Task<Void, Never>?

    static let defaultsKey = "app.settings.v1"
    static let extensionBundleID = "com.doubao.proxyapp.tunnel"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
           let saved = try? JSONDecoder().decode(AppSettings.self, from: data) {
            settings = saved
        } else {
            settings = AppSettings()
        }
        // 不在这里调用 NetworkExtension：初始化时同步碰 NE 会卡住首帧，表现就是启动白屏。
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }

    // MARK: - 节点
    func refresh() async {
        loading = true
        defer { loading = false }
        do {
            let fetched = try await ProxyAPI.fetchNodes(settings.api)
            nodes = fetched
            lastSync = Date()
            if selected == nil { selected = nodes.first }
            banner = "已拉取 \(nodes.count) 条节点"
            await measureAll()
            await detectNodesQuality()
        } catch {
            banner = "拉取失败：" + error.localizedDescription
        }
    }


    /// 自动质量检测：对每个节点 IP 查 ip-api（免 key，45 次/分钟），
    /// 得出 城市 / ASN 所有者 / 住宅·机房·代理 / 近似风控值，然后按优质度排序。
    func detectNodesQuality() async {
        let snapshot = nodes
        guard !snapshot.isEmpty else { return }
        var results: [(UUID, IPCheck.NodeInfo)] = []
        let batch = 4
        var i = 0
        while i < snapshot.count {
            let slice = Array(snapshot[i..<min(i + batch, snapshot.count)])
            i += batch
            await withTaskGroup(of: (UUID, IPCheck.NodeInfo?).self) { group in
                for node in slice {
                    let ip = node.host
                    group.addTask {
                        let info: IPCheck.NodeInfo? = try? await IPCheck.quick(ip: ip)
                        return (node.id, info)
                    }
                }
                for await pair in group {
                    if let info = pair.1 { results.append((pair.0, info)) }
                }
            }
        }
        for (id, info) in results {
            guard let idx = nodes.firstIndex(where: { $0.id == id }) else { continue }
            nodes[idx].risk = info.risk
            nodes[idx].ipType = info.kind
            nodes[idx].city = info.city
            nodes[idx].asnOrg = info.asnOrg
            if !info.country.isEmpty {
                nodes[idx].region = info.city.isEmpty ? info.country : "\(info.country) · \(info.city)"
            }
        }
        sortNodes()
        if let sel = selected,
           let hit = nodes.first(where: { $0.host == sel.host && $0.port == sel.port }) {
            selected = hit
        }
    }

    /// 优质在前（风控值小），再按延迟
    /// 手动导入一条节点（粘贴 socks5 链接用）
    func importNode(_ node: ProxyNode) {
        if let i = nodes.firstIndex(where: { $0.host == node.host && $0.port == node.port }) {
            selected = nodes[i]
        } else {
            nodes.append(node)
            selected = node
        }
        sortNodes()
    }

    /// 批量导入（粘贴一大段 SK5 链接用）；返回真正新增的条数
    @discardableResult
    func importNodes(_ list: [ProxyNode]) -> Int {
        var added = 0
        for node in list {
            if nodes.contains(where: { $0.host == node.host && $0.port == node.port && $0.username == node.username }) { continue }
            nodes.append(node)
            added += 1
        }
        if selected == nil { selected = nodes.first }
        sortNodes()
        return added
    }

    func sortNodes() {
        nodes.sort { a, b in
            let ra = a.risk < 0 ? 101 : a.risk
            let rb = b.risk < 0 ? 101 : b.risk
            if ra != rb { return ra < rb }
            let la = a.latency <= 0 ? 9_999 : a.latency
            let lb = b.latency <= 0 ? 9_999 : b.latency
            return la < lb
        }
    }

    func measureAll() async {
        for i in nodes.indices {
            let host = nodes[i].host, port = nodes[i].port
            let ms = await Latency.measure(host: host, port: port)
            nodes[i].latency = ms
        }
        if let sel = selected,
           let idx = nodes.firstIndex(where: { $0.host == sel.host && $0.port == sel.port }) {
            selected = nodes[idx]
        }
    }

    func measure(_ node: ProxyNode) async {
        let ms = await Latency.measure(host: node.host, port: node.port)
        if let idx = nodes.firstIndex(where: { $0.id == node.id }) { nodes[idx].latency = ms }
        if selected?.id == node.id { selected?.latency = ms }
    }

    /// 免费接口只能拿到当前位置/ASN/组织；风险值需 ping0.cc apikey（付费接口）
    func detectExit(for node: ProxyNode? = nil) async {
        do {
            let result = try await IPCheck.run(config: settings.api)
            var merged = result
            if let node { merged.latency = node.latency }
            check = merged
            if result.risk >= 0, let node,
               let idx = nodes.firstIndex(where: { $0.id == node.id }) {
                nodes[idx].risk = result.risk
                nodes[idx].ipType = result.isIDC ? "机房" : "住宅"
                nodes[idx].isNative = result.isNative
            }
            banner = result.risk < 0
                ? "当前检测源未返回风险值（填 Key 或换检测源）"
                : "出口检测完成"
        } catch {
            banner = "出口检测失败：" + error.localizedDescription
        }
    }

    // MARK: - 隧道
    private var didLoadManager = false

    /// 由界面在出现后调用（避免启动阶段阻塞主线程）
    func loadTunnelManagerIfNeeded() {
        guard !didLoadManager else { return }
        didLoadManager = true
        DispatchQueue.global(qos: .utility).async {
            NETunnelProviderManager.loadAllFromPreferences { managers, error in
                let m = managers?.first
                Task { @MainActor in
                    self.manager = m
                    self.apply(status: m?.connection.status ?? .invalid)
                    if m?.connection.status == .connected { self.observeStatus() }
                    if let error { self.banner = "VPN 状态读取失败：\(error.localizedDescription)" }
                }
            }
        }
    }

    private func apply(status: NEVPNStatus) {
        switch status {
        case .connected: state = .connected
        case .connecting, .reasserting: state = .connecting
        case .disconnecting: state = .disconnecting
        case .invalid: state = .invalid
        default: state = .disconnected
        }
    }

    func connect(_ node: ProxyNode) async {
        guard !node.host.isEmpty, node.port > 0 else {
            banner = "节点无效"
            return
        }
        state = .connecting
        do {
            let mgr = try await loadOrCreateManager()
            let proto = NETunnelProviderProtocol()
            proto.providerBundleIdentifier = Self.extensionBundleID
            proto.serverAddress = node.host
            proto.providerConfiguration = [
                "host": node.host,
                "port": node.port,
                "user": node.username,
                "pass": node.password
            ]
            if !node.username.isEmpty {
                proto.username = node.username
                proto.passwordReference = node.password.data(using: .utf8)
            }
            mgr.protocolConfiguration = proto
            mgr.localizedDescription = "代理 · " + (node.region.isEmpty ? node.host : node.region)
            mgr.isEnabled = true

            try await save(mgr)
            try await reload(mgr)
            connectError = ""
            try mgr.connection.startVPNTunnel()
            manager = mgr
            selected = node
            state = .connecting
            observeStatus()
            banner = "正在连接 \(node.host)"

            Task {
                try? await Task.sleep(nanoseconds: 2_500_000_000)
                await self.detectExit(for: node)
            }
        } catch {
            state = .disconnected
            let ns = error as NSError
            connectError = "连接失败：\(ns.localizedDescription) [\(ns.domain) \(ns.code)]"
            banner = connectError
        }
    }

    /// 诊断：把 NE 配置、隧道状态、内置扩展、上次错误一次性打出来
    func diagnose() async -> String {
        var lines: [String] = []
        let managers: [NETunnelProviderManager] = (try? await withCheckedThrowingContinuation { (c: CheckedContinuation<[NETunnelProviderManager], Error>) in
            NETunnelProviderManager.loadAllFromPreferences { list, err in
                if let err { c.resume(throwing: err) } else { c.resume(returning: list ?? []) }
            }
        }) ?? []
        lines.append("NE 配置：\(managers.count) 个")
        for m in managers {
            let kind = (m.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier ?? "-"
            lines.append("· 状态 \(m.connection.status.rawValue) · 扩展 \(kind) · 启用 \(m.isEnabled)")
        }
        if let url = Bundle.main.builtInPlugInsURL,
           let list = try? FileManager.default.contentsOfDirectory(atPath: url.path) {
            lines.append("内置扩展：\(list.joined(separator: ","))")
        } else {
            lines.append("内置扩展：缺失")
        }
        if !connectError.isEmpty { lines.append("上次错误：\(connectError)") }
        return lines.joined(separator: "\n")
    }

    func disconnect() {
        manager?.connection.stopVPNTunnel()
        state = .disconnecting
        check = nil
    }

    private func loadOrCreateManager() async throws -> NETunnelProviderManager {
        let managers = try await withCheckedThrowingContinuation { (cont: CheckedContinuation<[NETunnelProviderManager], Error>) in
            NETunnelProviderManager.loadAllFromPreferences { list, error in
                if let error { cont.resume(throwing: error) } else { cont.resume(returning: list ?? []) }
            }
        }
        // 优先复用指向本扩展的配置；旧的无效配置不再复用，直接新建
        if let matched = managers.first(where: {
            ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == Self.extensionBundleID
        }) {
            return matched
        }
        return NETunnelProviderManager()
    }

    private func save(_ mgr: NETunnelProviderManager) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            mgr.saveToPreferences { error in
                if let error { cont.resume(throwing: error) } else { cont.resume() }
            }
        }
    }

    private func reload(_ mgr: NETunnelProviderManager) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            mgr.loadFromPreferences { error in
                if let error { cont.resume(throwing: error) } else { cont.resume() }
            }
        }
    }

    private func observeStatus() {
        statusTask?.cancel()
        statusTask = Task { @MainActor in
            while !Task.isCancelled {
                if let m = manager { apply(status: m.connection.status) }
                try? await Task.sleep(nanoseconds: 1_500_000_000)
            }
        }
    }
}
