import SwiftUI

@main
struct ProxyApp: App {
    @StateObject private var model = AppModel()
    var body: some Scene {
        WindowGroup {
            DiagGate(model: model).preferredColorScheme(.light)
        }
    }
}

/// 启动门：v1.5 逐页诊断。每个按钮单独渲染一页，用来定位到底哪一页崩。
struct DiagGate: View {
    @ObservedObject var model: AppModel
    @State private var page = -1

    var body: some View {
        Group {
            switch page {
            case 0: ConnectView().environmentObject(model)
            case 1: NodesView().environmentObject(model)
            case 2: RulesView().environmentObject(model)
            case 3: SettingsView().environmentObject(model)
            case 4: RootView().environmentObject(model)
            default: menu
            }
        }
    }

    private var menu: some View {
        VStack(spacing: 12) {
            Text("逐页诊断 · v1.5").font(.system(size: 22, weight: .bold))
            Text("点哪一页、哪一页就秒退，就说明问题在那页").font(.footnote).foregroundStyle(.secondary)
            ForEach(0..<5, id: \.self) { i in
                Button(title(i)) { page = i }
                    .padding(.horizontal, 20).padding(.vertical, 9)
                    .background(Color.blue.opacity(0.12), in: Capsule())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.98, green: 0.98, blue: 1.0))
    }

    private func title(_ i: Int) -> String {
        switch i {
        case 0: return "只画 连接页"
        case 1: return "只画 节点页"
        case 2: return "只画 分流页"
        case 3: return "只画 接口页"
        default: return "完整外壳（含底部标签栏）"
        }
    }
}

// MARK: - 外壳（自绘标题 + 底部标签栏，不使用 TabView / NavigationView）

private let bgColor = Color(red: 0.95, green: 0.95, blue: 0.97)
private let green = Color(red: 0.13, green: 0.62, blue: 0.29)
private let blue = Color(red: 0.04, green: 0.52, blue: 1)

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @State private var tab = 0

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                switch tab {
                case 0: ConnectView()
                case 1: NodesView()
                case 2: RulesView()
                default: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            HStack(spacing: 0) {
                tabItem(0, "连接", "bolt.horizontal.circle")
                tabItem(1, "节点", "list.bullet.circle")
                tabItem(2, "分流", "arrow.triangle.branch")
                tabItem(3, "接口", "square.and.arrow.down")
            }
            .padding(.top, 8)
            .padding(.bottom, 4)
            .background(Color.white)
        }
        .background(bgColor)
    }

    private func tabItem(_ index: Int, _ title: String, _ icon: String) -> some View {
        Button {
            tab = index
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 19))
                Text(title).font(.system(size: 10))
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(tab == index ? green : Color(white: 0.55))
        }
        .buttonStyle(.plain)
    }
}

private struct PageHeader: View {
    let title: String
    var trailing: String? = nil
    var body: some View {
        HStack {
            Text(title).font(.system(size: 22, weight: .bold))
            Spacer()
            if let trailing {
                Text(trailing).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 4)
    }
}

// MARK: - 连接

struct ConnectView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(title: "连接")
            ScrollView {
                VStack(spacing: 14) {
                    statusCard
                    Text(model.banner).font(.caption).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    sectionTitle("连接设置")
                    VStack(spacing: 0) {
                        ToggleRow(icon: "headphones", title: "自动切换出口",
                                  subtitle: "延迟超 800 ms 时换一条",
                                  isOn: $model.settings.rules.autoReconnect)
                        Divider().padding(.leading, 52)
                        ToggleRow(icon: "wifi", title: "仅 Wi-Fi 下自动连接",
                                  subtitle: "蜂窝数据下保持断开",
                                  isOn: $model.settings.rules.wifiOnly)
                        Divider().padding(.leading, 52)
                        HStack {
                            Label("接口数据源", systemImage: "list.bullet")
                                .font(.subheadline)
                            Spacer()
                            Text(model.lastSync.map { "\(model.nodes.count) 条 · \($0.formatted(date: .omitted, time: .shortened))" } ?? "未同步")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(14)
                    }
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))

                    sectionTitle("出口检测 · " + model.settings.api.detector)
                    exitCard
                }
                .padding(16)
            }
            .background(bgColor)
            .task { model.loadTunnelManagerIfNeeded() }
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(statusText).font(.subheadline.weight(.medium)).foregroundStyle(color)
                Spacer()
                Text(model.check?.location.isEmpty == false ? (model.check?.location ?? "") : "出口未知")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Text("当前出口 IP").font(.caption).foregroundStyle(.secondary)
            Text(model.check?.ip.isEmpty == false ? (model.check?.ip ?? "") : (model.selected?.host ?? "—"))
                .font(.system(size: 34, weight: .semibold, design: .rounded))

            HStack(spacing: 6) {
                tag(model.selected?.region ?? "未选择")
                tag(model.selected.map { $0.latency > 0 ? "\($0.latency) ms" : "延迟 —" } ?? "延迟 —")
                tag(model.selected?.ipType ?? "—")
            }

            HStack(spacing: 10) {
                if model.state == .connected {
                    Button("断开") { model.disconnect() }
                        .buttonStyle(SecondaryButton())
                        .frame(width: 96)
                }
                Button(model.state == .connected ? "切换出口 IP" : "连接") {
                    if let node = model.selected {
                        if model.state == .connected { model.disconnect() }
                        Task { await model.connect(node) }
                    }
                }
                .buttonStyle(PrimaryButton())
            }
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
    }

    private var exitCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(model.check.map { $0.risk >= 0 ? $0.riskLabel : "已连通" } ?? "待检测")
                    .font(.headline)
                Spacer()
                Text(model.check.map { $0.risk >= 0 ? "风险 \($0.risk)" : "无风险值" } ?? "—")
                    .font(.caption).foregroundStyle(.secondary)
            }
            // 不用 GeometryReader：整条底槽 + 按比例缩放的彩色条
            Capsule()
                .fill(Color(white: 0.94))
                .frame(height: 7)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(color)
                        .scaleEffect(x: riskRatio, y: 1, anchor: .leading)
                        .frame(height: 7)
                }
                .clipShape(Capsule())

            HStack(spacing: 18) {
                metric("IP 类型", model.check?.ipType ?? "—")
                metric("原生", model.check.map { $0.isNative ? "是" : "否" } ?? "—")
                metric("ASN", model.check?.asn.isEmpty == false ? (model.check?.asn ?? "") : "—")
                metric("延迟", model.selected.map { $0.latency > 0 ? "\($0.latency) ms" : "—" } ?? "—")
            }
            Button("重新检测") { Task { await model.detectExit(for: model.selected) } }
                .font(.footnote).foregroundStyle(blue)
        }
        .padding(14)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
    }

    private var riskRatio: CGFloat {
        let risk = model.check?.risk ?? 0
        guard risk > 0 else { return 0.02 }
        return CGFloat(min(1, max(0.02, Double(risk) / 100)))
    }

    private var color: Color {
        guard model.state == .connected else { return Color(white: 0.55) }
        switch model.check?.risk ?? -1 {
        case -1...15: return green
        case ...40: return Color(red: 0.85, green: 0.6, blue: 0.1)
        default: return Color(red: 0.85, green: 0.2, blue: 0.2)
        }
    }

    private var statusText: String {
        switch model.state {
        case .connected: return "已连接"
        case .connecting: return "连接中…"
        case .disconnecting: return "断开中…"
        default: return "未连接"
        }
    }
}

// MARK: - 节点

struct NodesView: View {
    @EnvironmentObject var model: AppModel
    @State private var query = ""
    @State private var filter = "全部"
    @State private var detail: ProxyNode?

    private var filtered: [ProxyNode] {
        model.nodes.filter { n in
            let match = query.isEmpty || n.host.contains(query)
                || n.region.localizedCaseInsensitiveContains(query)
            switch filter {
            case "低延迟": return match && n.latency > 0 && n.latency < 100
            case "纯净": return match && n.risk >= 0 && n.risk <= 25
            case "原生": return match && n.isNative
            default: return match
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(title: "节点", trailing: "\(model.nodes.count) 条")
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("搜索 IP、地区或 ASN", text: $query).font(.subheadline)
                }
                .padding(.horizontal, 10).padding(.vertical, 9)
                .background(Color(white: 0.93), in: RoundedRectangle(cornerRadius: 10))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(["全部", "低延迟", "纯净", "原生"], id: \.self) { item in
                            Button(item) { filter = item }
                                .font(.caption).padding(.horizontal, 11).padding(.vertical, 6)
                                .background(filter == item ? blue.opacity(0.12) : .white,
                                            in: RoundedRectangle(cornerRadius: 9))
                                .foregroundStyle(filter == item ? blue : .primary)
                                .buttonStyle(.plain)
                        }
                    }
                }
                .frame(height: 32)

                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { index, node in
                            Button { detail = node } label: { row(node) }
                                .buttonStyle(.plain)
                            if index < filtered.count - 1 { Divider().padding(.leading, 14) }
                        }
                        if filtered.isEmpty {
                            Text(model.loading ? "拉取中…" : "暂无节点，去接口页拉取")
                                .font(.footnote).foregroundStyle(.secondary).padding(28)
                        }
                    }
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                }

                HStack {
                    Button("重新拉取") { Task { await model.refresh() } }
                        .buttonStyle(SecondaryButton())
                    Button("全部测速") { Task { await model.measureAll() } }
                        .buttonStyle(PrimaryButton())
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(bgColor)
        .sheet(item: $detail) { NodeDetailView(node: $0) }
    }

    private func row(_ node: ProxyNode) -> some View {
        HStack(spacing: 10) {
            Text(node.region.isEmpty ? "US" : String(node.region.prefix(2)))
                .font(.caption2.weight(.semibold))
                .frame(width: 26, height: 26)
                .background(blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 7))
            VStack(alignment: .leading, spacing: 3) {
                Text(node.host).font(.system(.subheadline, design: .monospaced))
                Text("\(node.region.isEmpty ? "未知" : node.region) · \(node.ipType) · 风险 \(node.risk >= 0 ? "\(node.risk)" : "—")")
                    .font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
            Text(node.latency > 0 ? "\(node.latency) ms" : "—")
                .font(.system(.caption, design: .monospaced))
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(latencyColor(node).opacity(0.14), in: RoundedRectangle(cornerRadius: 6))
            if model.selected?.id == node.id {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(green)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .contentShape(Rectangle())
    }

    private func latencyColor(_ node: ProxyNode) -> Color {
        guard node.latency > 0 else { return .gray }
        if node.latency < 80 { return green }
        if node.latency < 150 { return .orange }
        return .red
    }
}

struct NodeDetailView: View {
    @EnvironmentObject var model: AppModel
    let node: ProxyNode
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("节点详情").font(.system(size: 17, weight: .semibold))
                Spacer()
                Button("关闭") { dismiss() }.font(.subheadline)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(node.host).font(.system(size: 22, design: .monospaced))
                            Text("\(node.region) · \(node.ipType)").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(node.risk >= 0 ? "\(node.risk)" : "—").font(.title3.weight(.semibold))
                            Text(node.risk >= 0 ? node.riskLabel : "未检测").font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    HStack(spacing: 8) {
                        info("端口", "\(node.port)")
                        info("认证", node.username.isEmpty ? "无需" : "有")
                        info("原生 IP", node.isNative ? "是" : "否")
                        info("延迟", node.latency > 0 ? "\(node.latency) ms" : "—")
                    }
                    HStack {
                        Button("使用此节点") {
                            Task { await model.connect(node); dismiss() }
                        }
                        .buttonStyle(PrimaryButton())
                        Button("重新检测") {
                            Task {
                                await model.measure(node)
                                await model.detectExit(for: node)
                            }
                        }
                        .buttonStyle(SecondaryButton())
                    }
                    Text("数据来源 \(model.settings.api.detector)（免费额度有限，风险值字段以接口实际返回为准）")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                .padding(16)
            }
        }
        .background(bgColor)
    }

    private func info(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(Color(white: 0.96), in: RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: - 分流

struct RulesView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(title: "分流")
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(spacing: 0) {
                        ToggleRow(icon: "wifi", title: "仅 Wi-Fi 下自动连接", subtitle: "蜂窝数据下保持断开", isOn: $model.settings.rules.wifiOnly)
                        Divider().padding(.leading, 52)
                        ToggleRow(icon: "arrow.triangle.2.circlepath", title: "出口失败自动切换", subtitle: "连续失败 2 次换一条节点", isOn: $model.settings.rules.autoReconnect)
                    }
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))

                    sectionTitle("分流方式")
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            modeChip("全局代理", active: true)
                            modeChip("按 App 分流", active: false)
                        }
                        Text("iOS 不允许第三方 App 指定哪些 App 走代理，NEProxySettings 只能做全局。按 App 分流需要 MDM 下发的 Per-App VPN 配置。")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                }
                .padding(16)
            }
        }
        .background(bgColor)
    }

    private func modeChip(_ title: String, active: Bool) -> some View {
        Text(title)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(active ? green.opacity(0.14) : Color(white: 0.94),
                        in: RoundedRectangle(cornerRadius: 9))
            .foregroundStyle(active ? green : .secondary)
    }
}

// MARK: - 接口

struct SettingsView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(title: "接口")
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    sectionTitle("数据源")
                    VStack(alignment: .leading, spacing: 10) {
                        TextField("https://api.yoursite.com/v1/proxies", text: $model.settings.api.url)
                            .keyboardType(.URL).autocapitalization(.none)
                            .font(.system(.footnote, design: .monospaced))
                            .padding(10)
                            .background(Color(white: 0.96), in: RoundedRectangle(cornerRadius: 10))

                        Picker("请求方式", selection: $model.settings.api.method) {
                            Text("GET").tag("GET"); Text("POST").tag("POST")
                        }.pickerStyle(.segmented)

                        Picker("返回格式", selection: $model.settings.api.format) {
                            Text("文本行").tag("text"); Text("JSON").tag("json")
                        }.pickerStyle(.segmented)

                        TextField("Token（可选，Bearer）", text: $model.settings.api.token)
                            .autocapitalization(.none).font(.system(.footnote, design: .monospaced))
                            .padding(10)
                            .background(Color(white: 0.96), in: RoundedRectangle(cornerRadius: 10))

                        if model.settings.api.format == "json" {
                            Text("字段映射").font(.caption).foregroundStyle(.secondary)
                            TextField("host 字段名", text: $model.settings.api.fieldHost)
                                .textFieldStyle(.roundedBorder).font(.footnote)
                            TextField("port 字段名", text: $model.settings.api.fieldPort)
                                .textFieldStyle(.roundedBorder).font(.footnote)
                            TextField("user 字段名", text: $model.settings.api.fieldUser)
                                .textFieldStyle(.roundedBorder).font(.footnote)
                            TextField("pass 字段名", text: $model.settings.api.fieldPass)
                                .textFieldStyle(.roundedBorder).font(.footnote)
                        }

                        Button {
                            Task { await model.refresh() }
                        } label: {
                            Text(model.loading ? "拉取中…" : "测试连接并导入一次")
                        }
                        .buttonStyle(PrimaryButton())
                        .disabled(model.settings.api.url.isEmpty || model.loading)
                    }
                    .padding(14)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))

                    sectionTitle("出口检测")
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("检测源", selection: $model.settings.api.detector) {
                            Text("ping0.cc 免费").tag("ping0")
                            Text("ipapi.is").tag("ipapi.is")
                            Text("AbuseIPDB").tag("abuseipdb")
                        }.pickerStyle(.segmented)

                        if model.settings.api.detector == "ping0" {
                            TextField("ping0 apikey（付费才有风险值）", text: $model.settings.api.ping0Key)
                                .textFieldStyle(.roundedBorder).font(.footnote)
                        }
                        if model.settings.api.detector == "ipapi.is" {
                            TextField("ipapi.is key（免费 1000 次/天）", text: $model.settings.api.ipapiIsKey)
                                .textFieldStyle(.roundedBorder).font(.footnote)
                        }
                        if model.settings.api.detector == "abuseipdb" {
                            TextField("AbuseIPDB key（免费 1000 次/天）", text: $model.settings.api.abuseKey)
                                .textFieldStyle(.roundedBorder).font(.footnote)
                        }

                        Text("免费方案：ipapi.is 与 AbuseIPDB 均有每日 1000 次额度，能看到机房/代理/VPN 标记与风险值；未填 Key 自动回退 ip-api（免注册，仅 http）。ping0.cc 免费接口只返回位置与 ASN。")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                }
                .padding(16)
            }
        }
        .background(bgColor)
    }
}

// MARK: - 通用组件

private struct ToggleRow: View {
    let icon: String
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.footnote)
                .frame(width: 26, height: 26)
                .background(green.opacity(0.12), in: RoundedRectangle(cornerRadius: 7))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline)
                Text(subtitle).font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
            Toggle("", isOn: $isOn).labelsHidden()
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
    }
}

private struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(green, in: RoundedRectangle(cornerRadius: 11))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

private struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline)
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(Color(white: 0.93), in: RoundedRectangle(cornerRadius: 11))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

private func sectionTitle(_ text: String) -> some View {
    Text(text).font(.caption).foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
}

private func tag(_ text: String) -> some View {
    Text(text).font(.caption2)
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Color(white: 0.94), in: RoundedRectangle(cornerRadius: 7))
}

private func metric(_ title: String, _ value: String) -> some View {
    VStack(alignment: .leading, spacing: 3) {
        Text(title).font(.caption2).foregroundStyle(.secondary)
        Text(value).font(.caption)
    }
}
