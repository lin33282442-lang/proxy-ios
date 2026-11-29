import UIKit
import Combine

// MARK: - 主题与通用组件

let kBg = UIColor(red: 0.95, green: 0.95, blue: 0.97, alpha: 1)
let kGreen = UIColor(red: 0.13, green: 0.62, blue: 0.29, alpha: 1)
let kBlue = UIColor(red: 0.04, green: 0.52, blue: 1, alpha: 1)
let kHair = UIColor(white: 0.90, alpha: 1)

func roundedFont(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
    let base = UIFont.systemFont(ofSize: size, weight: weight)
    if let d = base.fontDescriptor.withDesign(.rounded) {
        return UIFont(descriptor: d, size: size)
    }
    return base
}

func mkLabel(_ text: String? = nil, size: CGFloat = 15,
             weight: UIFont.Weight = .regular, color: UIColor = .label) -> UILabel {
    let l = UILabel()
    l.text = text
    l.font = UIFont.systemFont(ofSize: size, weight: weight)
    l.textColor = color
    l.numberOfLines = 0
    return l
}

func mkMonoLabel(_ text: String? = nil, size: CGFloat = 13, color: UIColor = .label) -> UILabel {
    let l = UILabel()
    l.text = text
    l.font = UIFont.monospacedSystemFont(ofSize: size, weight: .regular)
    l.textColor = color
    l.numberOfLines = 0
    return l
}

func mkCard(_ inner: [UIView], pad: CGFloat = 14, radius: CGFloat = 14) -> UIStackView {
    let s = UIStackView(arrangedSubviews: inner)
    s.axis = .vertical
    s.spacing = 10
    s.isLayoutMarginsRelativeArrangement = true
    s.layoutMargins = UIEdgeInsets(top: pad, left: pad, bottom: pad, right: pad)
    s.backgroundColor = .white
    s.layer.cornerRadius = radius
    s.layer.masksToBounds = true
    return s
}

func mkHairline() -> UIView {
    let v = UIView()
    v.backgroundColor = kHair
    v.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
    return v
}

func mkSectionTitle(_ text: String) -> UILabel {
    mkLabel(text, size: 12, color: .secondaryLabel)
}

func mkPageHeader(_ title: String) -> UIView {
    let l = mkLabel(title, size: 22, weight: .bold)
    let box = UIStackView(arrangedSubviews: [l, UIView()])
    box.axis = .horizontal
    box.isLayoutMarginsRelativeArrangement = true
    box.layoutMargins = UIEdgeInsets(top: 6, left: 0, bottom: 2, right: 0)
    return box
}

func mkButton(_ title: String, primary: Bool, target: Any?, action: Selector) -> UIButton {
    let b = UIButton(type: .system)
    b.setTitle(title, for: .normal)
    b.setTitleColor(primary ? .white : .label, for: .normal)
    b.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: primary ? .semibold : .regular)
    b.backgroundColor = primary ? kGreen : UIColor(white: 0.93, alpha: 1)
    b.layer.cornerRadius = 11
    b.heightAnchor.constraint(equalToConstant: 44).isActive = true
    b.addTarget(target, action: action, for: .touchUpInside)
    return b
}

func mkPaddedRow(_ v: UIView, h: CGFloat = 14, vpad: CGFloat = 12) -> UIStackView {
    let s = UIStackView(arrangedSubviews: [v])
    s.isLayoutMarginsRelativeArrangement = true
    s.layoutMargins = UIEdgeInsets(top: vpad, left: h, bottom: vpad, right: h)
    return s
}

final class Pill: UIView {
    let label = mkLabel(nil, size: 11, color: .label)

    init(_ text: String) {
        super.init(frame: .zero)
        backgroundColor = UIColor(white: 0.94, alpha: 1)
        layer.cornerRadius = 7
        label.text = text
        addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4)
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
}

final class SwitchRow: UIView {
    let toggle = UISwitch()
    private let titleLabel: UILabel
    private let subtitleLabel: UILabel

    init(symbol: String, title: String, subtitle: String) {
        titleLabel = mkLabel(title, size: 15)
        subtitleLabel = mkLabel(subtitle, size: 11, color: .secondaryLabel)
        super.init(frame: .zero)
        let icon = UIImageView(image: UIImage(systemName: symbol))
        icon.tintColor = kGreen
        icon.contentMode = .center
        icon.backgroundColor = kGreen.withAlphaComponent(0.12)
        icon.layer.cornerRadius = 7
        icon.layer.masksToBounds = true
        icon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 26),
            icon.heightAnchor.constraint(equalToConstant: 26)
        ])
        let texts = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        texts.axis = .vertical
        texts.spacing = 2
        let row = UIStackView(arrangedSubviews: [icon, texts, toggle])
        row.axis = .horizontal
        row.spacing = 12
        row.alignment = .center
        addSubview(row)
        row.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor, constant: 11),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -11),
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14)
        ])
    }
    required init?(coder: NSCoder) { fatalError() }
}

final class TabButton: UIControl {
    let iconView = UIImageView()
    let titleLabel = UILabel()

    var isSelectedTab: Bool = false {
        didSet {
            let c = isSelectedTab ? kGreen : UIColor(white: 0.55, alpha: 1)
            iconView.tintColor = c
            titleLabel.textColor = c
        }
    }

    init(title: String, symbol: String) {
        super.init(frame: .zero)
        iconView.image = UIImage(systemName: symbol)
        iconView.contentMode = .scaleAspectFit
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 10)
        titleLabel.textAlignment = .center
        let s = UIStackView(arrangedSubviews: [iconView, titleLabel])
        s.axis = .vertical
        s.alignment = .center
        s.spacing = 3
        s.isUserInteractionEnabled = false
        addSubview(s)
        s.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            s.centerXAnchor.constraint(equalTo: centerXAnchor),
            s.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            s.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            iconView.heightAnchor.constraint(equalToConstant: 20)
        ])
        isSelectedTab = false
    }
    required init?(coder: NSCoder) { fatalError() }
}

// MARK: - 根控制器（自绘底部标签栏）

final class RootViewController: UIViewController {
    private let model: AppModel
    private let containerView = UIView()
    private let barView = UIView()
    private var tabButtons: [TabButton] = []
    private var pages: [UIViewController] = []
    private var current = -1

    init(model: AppModel) {
        self.model = model
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = kBg

        containerView.translatesAutoresizingMaskIntoConstraints = false
        barView.translatesAutoresizingMaskIntoConstraints = false
        barView.backgroundColor = .white
        view.addSubview(containerView)
        view.addSubview(barView)

        NSLayoutConstraint.activate([
            containerView.topAnchor.constraint(equalTo: view.topAnchor),
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            containerView.bottomAnchor.constraint(equalTo: barView.topAnchor),
            barView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            barView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            barView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let hair = mkHairline()
        hair.translatesAutoresizingMaskIntoConstraints = false
        barView.addSubview(hair)
        NSLayoutConstraint.activate([
            hair.topAnchor.constraint(equalTo: barView.topAnchor),
            hair.leadingAnchor.constraint(equalTo: barView.leadingAnchor),
            hair.trailingAnchor.constraint(equalTo: barView.trailingAnchor)
        ])

        let stack = UIStackView()
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false
        barView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: barView.topAnchor, constant: 6),
            stack.leadingAnchor.constraint(equalTo: barView.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: barView.trailingAnchor, constant: -8),
            stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -2)
        ])

        let items = [("连接", "bolt.horizontal.circle"),
                     ("节点", "list.bullet.circle"),
                     ("分流", "arrow.triangle.branch"),
                     ("接口", "square.and.arrow.down")]
        for (i, item) in items.enumerated() {
            let b = TabButton(title: item.0, symbol: item.1)
            b.tag = i
            b.addTarget(self, action: #selector(tapTab(_:)), for: .touchUpInside)
            stack.addArrangedSubview(b)
            tabButtons.append(b)
        }

        pages = [ConnectViewController(model: model),
                 NodesViewController(model: model),
                 RulesViewController(model: model),
                 SettingsViewController(model: model)]
        select(0)
    }

    @objc private func tapTab(_ sender: UIControl) {
        select(sender.tag)
    }

    private func select(_ index: Int) {
        guard index >= 0, index < pages.count, index != current else { return }
        current = index
        for child in pages where child.parent != nil {
            child.willMove(toParent: nil)
            child.view.removeFromSuperview()
            child.removeFromParent()
        }
        let vc = pages[index]
        addChild(vc)
        vc.view.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(vc.view)
        NSLayoutConstraint.activate([
            vc.view.topAnchor.constraint(equalTo: containerView.topAnchor),
            vc.view.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            vc.view.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            vc.view.bottomAnchor.constraint(equalTo: containerView.bottomAnchor)
        ])
        vc.didMove(toParent: self)
        for (i, b) in tabButtons.enumerated() {
            b.isSelectedTab = (i == index)
        }
    }
}

// MARK: - 连接页

final class ConnectViewController: UIViewController {
    private let model: AppModel
    private var bag = Set<AnyCancellable>()

    private let scroll = UIScrollView()
    private let stack = UIStackView()

    private let dot = UIView()
    private let statusLabel = mkLabel(nil, size: 14, weight: .medium)
    private let placeLabel = mkLabel(nil, size: 11, color: .secondaryLabel)
    private let ipLabel = mkLabel(nil, size: 34, weight: .semibold)
    private let pillRegion = Pill("未选择")
    private let pillLatency = Pill("延迟 —")
    private let pillType = Pill("—")
    private let bannerLabel = mkLabel(nil, size: 11, color: .secondaryLabel)
    private let syncValue = mkLabel(nil, size: 11, color: .secondaryLabel)
    private let autoRow = SwitchRow(symbol: "headphones", title: "自动切换出口", subtitle: "延迟超 800 ms 时换一条")
    private let wifiRow = SwitchRow(symbol: "wifi", title: "仅 Wi-Fi 下自动连接", subtitle: "蜂窝数据下保持断开")
    private let exitTitle = mkLabel(nil, size: 15, weight: .semibold)
    private let exitRisk = mkLabel(nil, size: 11, color: .secondaryLabel)
    private let bar = UIProgressView(progressViewStyle: .default)
    private let m1 = mkLabel(nil, size: 12)
    private let m2 = mkLabel(nil, size: 12)
    private let m3 = mkLabel(nil, size: 12)
    private let m4 = mkLabel(nil, size: 12)

    private lazy var connectButton = mkButton("连接", primary: true, target: self, action: #selector(onConnect))
    private lazy var disconnectButton = mkButton("断开", primary: false, target: self, action: #selector(onDisconnect))

    init(model: AppModel) {
        self.model = model
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = kBg
        ipLabel.font = roundedFont(34, .semibold)
        ipLabel.adjustsFontSizeToFitWidth = true
        ipLabel.minimumScaleFactor = 0.6
        dot.layer.cornerRadius = 3.5
        dot.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            dot.widthAnchor.constraint(equalToConstant: 7),
            dot.heightAnchor.constraint(equalToConstant: 7)
        ])

        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.alwaysBounceVertical = true
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 4),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -16),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -32)
        ])

        stack.addArrangedSubview(mkPageHeader("连接"))
        stack.addArrangedSubview(buildStatusCard())
        stack.addArrangedSubview(bannerLabel)
        stack.addArrangedSubview(mkSectionTitle("连接设置"))
        stack.addArrangedSubview(buildSettingsCard())
        stack.addArrangedSubview(mkSectionTitle("出口检测"))
        stack.addArrangedSubview(buildExitCard())

        autoRow.toggle.addTarget(self, action: #selector(autoChanged), for: .valueChanged)
        wifiRow.toggle.addTarget(self, action: #selector(wifiChanged), for: .valueChanged)

        model.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.render() }
            .store(in: &bag)

        render()
        model.loadTunnelManagerIfNeeded()
    }

    private func buildStatusCard() -> UIView {
        let top = UIStackView(arrangedSubviews: [dot, statusLabel, UIView(), placeLabel])
        top.axis = .horizontal
        top.spacing = 6
        top.alignment = .center

        let tags = UIStackView(arrangedSubviews: [pillRegion, pillLatency, pillType, UIView()])
        tags.axis = .horizontal
        tags.spacing = 6

        let buttons = UIStackView(arrangedSubviews: [disconnectButton, connectButton])
        buttons.axis = .horizontal
        buttons.spacing = 10
        disconnectButton.widthAnchor.constraint(equalToConstant: 96).isActive = true

        return mkCard([top, mkLabel("当前出口 IP", size: 11, color: .secondaryLabel), ipLabel, tags, buttons], pad: 16, radius: 16)
    }

    private func buildSettingsCard() -> UIView {
        let icon = UIImageView(image: UIImage(systemName: "list.bullet"))
        icon.tintColor = .secondaryLabel
        let row = UIStackView(arrangedSubviews: [icon, mkLabel("接口数据源", size: 14), UIView(), syncValue])
        row.axis = .horizontal
        row.spacing = 8
        row.alignment = .center

        let content = UIStackView(arrangedSubviews: [autoRow, mkHairline(), wifiRow, mkHairline(), mkPaddedRow(row, h: 14, vpad: 13)])
        content.axis = .vertical
        content.spacing = 0
        return mkCard([content], pad: 0)
    }

    private func buildExitCard() -> UIView {
        bar.trackTintColor = UIColor(white: 0.94, alpha: 1)
        bar.transform = CGAffineTransform(scaleX: 1, y: 2.2)
        bar.setContentHuggingPriority(.defaultLow, for: .vertical)

        let head = UIStackView(arrangedSubviews: [exitTitle, UIView(), exitRisk])
        head.axis = .horizontal
        head.alignment = .center

        func metric(_ t: String, _ v: UILabel) -> UIView {
            let s = UIStackView(arrangedSubviews: [mkLabel(t, size: 11, color: .secondaryLabel), v])
            s.axis = .vertical
            s.spacing = 3
            return s
        }

        let metrics = UIStackView(arrangedSubviews: [metric("IP 类型", m1), metric("原生", m2), metric("ASN", m3), metric("延迟", m4)])
        metrics.axis = .horizontal
        metrics.spacing = 12
        metrics.distribution = .fillEqually

        let recheck = UIButton(type: .system)
        recheck.setTitle("重新检测", for: .normal)
        recheck.setTitleColor(kBlue, for: .normal)
        recheck.titleLabel?.font = UIFont.systemFont(ofSize: 12)
        recheck.contentHorizontalAlignment = .left
        recheck.addTarget(self, action: #selector(onDetect), for: .touchUpInside)

        return mkCard([head, bar, metrics, recheck], pad: 14)
    }

    @objc private func onConnect() {
        guard let node = model.selected else {
            model.banner = "先到节点页选一条节点"
            return
        }
        if model.state == .connected { model.disconnect() }
        Task { await model.connect(node) }
    }

    @objc private func onDisconnect() { model.disconnect() }

    @objc private func onDetect() {
        Task { await model.detectExit(for: model.selected) }
    }

    @objc private func autoChanged() { model.settings.rules.autoReconnect = autoRow.toggle.isOn }
    @objc private func wifiChanged() { model.settings.rules.wifiOnly = wifiRow.toggle.isOn }

    private func tintColorForState() -> UIColor {
        guard model.state == .connected else { return UIColor(white: 0.55, alpha: 1) }
        switch model.check?.risk ?? -1 {
        case -1...15: return kGreen
        case ...40: return UIColor(red: 0.85, green: 0.6, blue: 0.1, alpha: 1)
        default: return UIColor(red: 0.85, green: 0.2, blue: 0.2, alpha: 1)
        }
    }

    private func stateText() -> String {
        switch model.state {
        case .connected: return "已连接"
        case .connecting: return "连接中…"
        case .disconnecting: return "断开中…"
        default: return "未连接"
        }
    }

    private func render() {
        let tint = tintColorForState()
        dot.backgroundColor = tint
        statusLabel.textColor = tint
        statusLabel.text = stateText()
        placeLabel.text = (model.check?.location.isEmpty == false) ? model.check!.location : "出口未知"
        ipLabel.text = (model.check?.ip.isEmpty == false) ? model.check!.ip : (model.selected?.host ?? "—")
        pillRegion.label.text = model.selected?.region.isEmpty == false ? model.selected!.region : "未选择"
        if let n = model.selected {
            pillLatency.label.text = n.latency > 0 ? "\(n.latency) ms" : "延迟 —"
            pillType.label.text = n.ipType
        } else {
            pillLatency.label.text = "延迟 —"
            pillType.label.text = "—"
        }
        disconnectButton.isHidden = (model.state != .connected)
        connectButton.setTitle(model.state == .connected ? "切换出口 IP" : "连接", for: .normal)
        bannerLabel.text = model.banner
        if let sync = model.lastSync {
            let f = DateFormatter()
            f.dateFormat = "HH:mm"
            syncValue.text = "\(model.nodes.count) 条 · \(f.string(from: sync))"
        } else {
            syncValue.text = "未同步"
        }
        autoRow.toggle.isOn = model.settings.rules.autoReconnect
        wifiRow.toggle.isOn = model.settings.rules.wifiOnly
        exitTitle.text = model.check.map { $0.risk >= 0 ? $0.riskLabel : "已连通" } ?? "待检测"
        exitRisk.text = model.check.map { $0.risk >= 0 ? "风险 \($0.risk)" : "无风险值" } ?? "—"
        let risk = model.check?.risk ?? 0
        bar.progress = risk > 0 ? Float(min(1.0, max(0.02, Double(risk) / 100.0))) : 0.02
        bar.progressTintColor = tint
        m1.text = model.check?.ipType ?? "—"
        m2.text = model.check.map { $0.isNative ? "是" : "否" } ?? "—"
        m3.text = (model.check?.asn.isEmpty == false) ? model.check!.asn : "—"
        m4.text = model.selected.map { $0.latency > 0 ? "\($0.latency) ms" : "—" } ?? "—"
    }
}

// MARK: - 节点页

final class NodeCell: UITableViewCell {
    static let reuseID = "NodeCell"
    private let badge = mkLabel(nil, size: 11, weight: .semibold)
    private let host = mkMonoLabel(nil, size: 14)
    private let sub = mkLabel(nil, size: 11, color: .secondaryLabel)
    private let latency = mkMonoLabel(nil, size: 12)
    private let check = UIImageView(image: UIImage(systemName: "checkmark.circle.fill"))

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .white
        badge.textAlignment = .center
        badge.backgroundColor = kBlue.withAlphaComponent(0.1)
        badge.layer.cornerRadius = 7
        badge.layer.masksToBounds = true
        badge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            badge.widthAnchor.constraint(equalToConstant: 26),
            badge.heightAnchor.constraint(equalToConstant: 26)
        ])
        latency.textAlignment = .center
        latency.layer.cornerRadius = 6
        latency.layer.masksToBounds = true
        latency.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            latency.widthAnchor.constraint(equalToConstant: 62),
            latency.heightAnchor.constraint(equalToConstant: 22)
        ])
        check.tintColor = kGreen
        check.isHidden = true
        check.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([check.widthAnchor.constraint(equalToConstant: 18)])

        let texts = UIStackView(arrangedSubviews: [host, sub])
        texts.axis = .vertical
        texts.spacing = 3

        let row = UIStackView(arrangedSubviews: [badge, texts, UIView(), latency, check])
        row.axis = .horizontal
        row.spacing = 10
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12)
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(node: ProxyNode, selected: Bool) {
        badge.text = node.region.isEmpty ? "US" : String(node.region.prefix(2))
        host.text = "\(node.host):\(node.port)"
        sub.text = "\(node.region.isEmpty ? "未知" : node.region) · \(node.ipType) · 风险 \(node.risk >= 0 ? "\(node.risk)" : "—")"
        latency.text = node.latency > 0 ? "\(node.latency) ms" : "—"
        var color = UIColor(white: 0.6, alpha: 1)
        if node.latency > 0 {
            if node.latency < 80 { color = kGreen } else if node.latency < 150 { color = .orange } else { color = .red }
        }
        latency.textColor = color
        latency.backgroundColor = color.withAlphaComponent(0.14)
        check.isHidden = !selected
    }
}

final class NodesViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let model: AppModel
    private var bag = Set<AnyCancellable>()
    private let table = UITableView(frame: .zero, style: .plain)
    private let search = UITextField()
    private let filters = UISegmentedControl(items: ["全部", "低延迟", "纯净", "原生"])
    private let countLabel = mkLabel(nil, size: 11, color: .secondaryLabel)

    init(model: AppModel) {
        self.model = model
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    private var filtered: [ProxyNode] {
        let q = (search.text ?? "").lowercased()
        return model.nodes.filter { n in
            let match = q.isEmpty || n.host.lowercased().contains(q) || n.region.lowercased().contains(q)
            switch filters.selectedSegmentIndex {
            case 1: return match && n.latency > 0 && n.latency < 100
            case 2: return match && n.risk >= 0 && n.risk <= 25
            case 3: return match && n.isNative
            default: return match
            }
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = kBg

        let header = mkPageHeader("节点")
        header.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(header)

        search.placeholder = "搜索 IP 或地区"
        search.font = UIFont.systemFont(ofSize: 14)
        search.backgroundColor = UIColor(white: 0.93, alpha: 1)
        search.borderStyle = .none
        search.layer.cornerRadius = 10
        search.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 1))
        search.leftViewMode = .always
        search.clearButtonMode = .whileEditing
        search.autocorrectionType = .no
        search.autocapitalizationType = .none
        search.translatesAutoresizingMaskIntoConstraints = false
        search.heightAnchor.constraint(equalToConstant: 38).isActive = true
        search.addTarget(self, action: #selector(onSearch), for: .editingChanged)
        view.addSubview(search)

        filters.selectedSegmentIndex = 0
        filters.addTarget(self, action: #selector(onFilter), for: .valueChanged)
        filters.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(filters)

        countLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(countLabel)

        table.dataSource = self
        table.delegate = self
        table.register(NodeCell.self, forCellReuseIdentifier: NodeCell.reuseID)
        table.backgroundColor = .white
        table.layer.cornerRadius = 14
        table.layer.masksToBounds = true
        table.separatorInset = UIEdgeInsets(top: 0, left: 14, bottom: 0, right: 0)
        table.rowHeight = 58
        table.keyboardDismissMode = .onDrag
        table.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(table)

        let reloadButton = mkButton("重新拉取", primary: false, target: self, action: #selector(onReload))
        let speedButton = mkButton("全部测速", primary: true, target: self, action: #selector(onSpeed))
        let buttons = UIStackView(arrangedSubviews: [reloadButton, speedButton])
        buttons.axis = .horizontal
        buttons.spacing = 10
        buttons.distribution = .fillEqually
        buttons.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(buttons)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            header.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            header.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            search.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 6),
            search.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            search.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            filters.topAnchor.constraint(equalTo: search.bottomAnchor, constant: 12),
            filters.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            filters.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            countLabel.topAnchor.constraint(equalTo: filters.bottomAnchor, constant: 8),
            countLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),

            table.topAnchor.constraint(equalTo: countLabel.bottomAnchor, constant: 8),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            table.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            table.bottomAnchor.constraint(equalTo: buttons.topAnchor, constant: -12),

            buttons.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            buttons.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            buttons.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12)
        ])

        model.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refreshTable() }
            .store(in: &bag)
        refreshTable()

        let tap = UITapGestureRecognizer(target: self, action: #selector(endEditingNow))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    @objc private func endEditingNow() { view.endEditing(true) }

    private func refreshTable() {
        countLabel.text = "共 \(model.nodes.count) 条 · 筛选后 \(filtered.count) 条"
        table.reloadData()
    }

    @objc private func onSearch() { refreshTable() }
    @objc private func onFilter() { refreshTable() }
    @objc private func onReload() { Task { await model.refresh() } }
    @objc private func onSpeed() { Task { await model.measureAll() } }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        filtered.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: NodeCell.reuseID, for: indexPath) as! NodeCell
        let node = filtered[indexPath.row]
        cell.configure(node: node, selected: model.selected?.id == node.id)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let node = filtered[indexPath.row]
        model.selected = node
        model.settings.selectedNodeID = node.id
        let detail = NodeDetailViewController(model: model, node: node)
        let nav = UINavigationController(rootViewController: detail)
        nav.modalPresentationStyle = .pageSheet
        present(nav, animated: true)
    }
}

final class NodeDetailViewController: UIViewController {
    private let model: AppModel
    private let node: ProxyNode

    init(model: AppModel, node: ProxyNode) {
        self.model = model
        self.node = node
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "节点详情"
        view.backgroundColor = kBg
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "关闭", style: .plain,
                                                            target: self, action: #selector(close))

        let scroll = UIScrollView()
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        scroll.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -16),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -32)
        ])

        let host = mkMonoLabel("\(node.host):\(node.port)", size: 22)
        let sub = mkLabel("\(node.region.isEmpty ? "未知" : node.region) · \(node.ipType)", size: 12, color: .secondaryLabel)
        let risk = mkLabel(node.risk >= 0 ? "风险 \(node.risk)" : "未检测", size: 13, weight: .semibold, color: kGreen)
        let head = mkCard([host, sub, risk], pad: 16, radius: 16)

        func info(_ t: String, _ v: String) -> UIView {
            let s = UIStackView(arrangedSubviews: [mkLabel(t, size: 11, color: .secondaryLabel), mkLabel(v, size: 13)])
            s.axis = .vertical
            s.spacing = 3
            return s
        }
        let infoStack = UIStackView(arrangedSubviews: [
            info("端口", "\(node.port)"),
            info("认证", node.username.isEmpty ? "无需" : "有"),
            info("原生 IP", node.isNative ? "是" : "否"),
            info("延迟", node.latency > 0 ? "\(node.latency) ms" : "—")
        ])
        infoStack.axis = .horizontal
        infoStack.spacing = 12
        infoStack.distribution = .fillEqually
        let infoCard = mkCard([infoStack], pad: 14)

        let useButton = mkButton("使用此节点", primary: true, target: self, action: #selector(onUse))
        let retestButton = mkButton("重新检测", primary: false, target: self, action: #selector(onRetest))
        let buttons = UIStackView(arrangedSubviews: [useButton, retestButton])
        buttons.axis = .horizontal
        buttons.spacing = 10
        buttons.distribution = .fillEqually

        let note = mkLabel("数据来源 \(model.settings.api.detector)，免费额度有限，风险值以接口实际返回为准。", size: 11, color: .secondaryLabel)

        stack.addArrangedSubview(head)
        stack.addArrangedSubview(infoCard)
        stack.addArrangedSubview(buttons)
        stack.addArrangedSubview(note)
    }

    @objc private func close() { dismiss(animated: true) }

    @objc private func onUse() {
        Task {
            await model.connect(node)
            dismiss(animated: true)
        }
    }

    @objc private func onRetest() {
        Task {
            await model.measure(node)
            await model.detectExit(for: node)
        }
    }
}

// MARK: - 分流页

final class RulesViewController: UIViewController {
    private let model: AppModel
    private var bag = Set<AnyCancellable>()
    private let wifiRow = SwitchRow(symbol: "wifi", title: "仅 Wi-Fi 下自动连接", subtitle: "蜂窝数据下保持断开")
    private let failRow = SwitchRow(symbol: "arrow.triangle.2.circlepath", title: "出口失败自动切换", subtitle: "连续失败 2 次换一条节点")

    init(model: AppModel) {
        self.model = model
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = kBg

        let scroll = UIScrollView()
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        scroll.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 4),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -16),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -32)
        ])

        let rows = UIStackView(arrangedSubviews: [wifiRow, mkHairline(), failRow])
        rows.axis = .vertical
        rows.spacing = 0

        let note = mkLabel("iOS 不允许第三方 App 指定哪些 App 走代理，系统代理只能全局生效。按 App 分流需要 MDM 下发的 Per-App VPN 配置。", size: 11, color: .secondaryLabel)
        let noteCard = mkCard([note], pad: 14)

        stack.addArrangedSubview(mkPageHeader("分流"))
        stack.addArrangedSubview(mkCard([rows], pad: 0))
        stack.addArrangedSubview(mkSectionTitle("分流方式"))
        stack.addArrangedSubview(noteCard)

        wifiRow.toggle.addTarget(self, action: #selector(wifiChanged), for: .valueChanged)
        failRow.toggle.addTarget(self, action: #selector(failChanged), for: .valueChanged)

        model.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.wifiRow.toggle.isOn = self?.model.settings.rules.wifiOnly ?? true
                self?.failRow.toggle.isOn = self?.model.settings.rules.autoReconnect ?? true
            }
            .store(in: &bag)

        wifiRow.toggle.isOn = model.settings.rules.wifiOnly
        failRow.toggle.isOn = model.settings.rules.autoReconnect
    }

    @objc private func wifiChanged() { model.settings.rules.wifiOnly = wifiRow.toggle.isOn }
    @objc private func failChanged() { model.settings.rules.autoReconnect = failRow.toggle.isOn }
}

// MARK: - 接口页

final class SettingsViewController: UIViewController {
    private let model: AppModel

    private let urlField = UITextField()
    private let tokenField = UITextField()
    private let methodControl = UISegmentedControl(items: ["GET", "POST"])
    private let formatControl = UISegmentedControl(items: ["文本行", "JSON"])
    private let fieldHost = UITextField()
    private let fieldPort = UITextField()
    private let fieldUser = UITextField()
    private let fieldPass = UITextField()
    private let mapStack = UIStackView()
    private let detectorControl = UISegmentedControl(items: ["ping0.cc 免费", "ipapi.is", "AbuseIPDB"])
    private let keyField = UITextField()
    private let pullButtonTitle = UILabel()

    init(model: AppModel) {
        self.model = model
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    private func styleField(_ f: UITextField, _ placeholder: String) {
        f.placeholder = placeholder
        f.borderStyle = .none
        f.backgroundColor = UIColor(white: 0.96, alpha: 1)
        f.layer.cornerRadius = 10
        f.font = UIFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        f.autocorrectionType = .no
        f.autocapitalizationType = .none
        f.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 1))
        f.leftViewMode = .always
        f.translatesAutoresizingMaskIntoConstraints = false
        f.heightAnchor.constraint(equalToConstant: 38).isActive = true
        f.addTarget(self, action: #selector(onFieldChanged), for: .editingChanged)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = kBg
        styleField(urlField, "https://api.yoursite.com/v1/proxies")
        styleField(tokenField, "Token（可选，Bearer）")
        styleField(fieldHost, "host 字段名")
        styleField(fieldPort, "port 字段名")
        styleField(fieldUser, "user 字段名")
        styleField(fieldPass, "pass 字段名")
        styleField(keyField, "检测 Key")

        methodControl.selectedSegmentIndex = model.settings.api.method == "POST" ? 1 : 0
        methodControl.addTarget(self, action: #selector(onMethod), for: .valueChanged)
        formatControl.selectedSegmentIndex = model.settings.api.format == "json" ? 1 : 0
        formatControl.addTarget(self, action: #selector(onFormat), for: .valueChanged)

        let detectorIndex: Int
        switch model.settings.api.detector {
        case "ipapi.is": detectorIndex = 1
        case "abuseipdb": detectorIndex = 2
        default: detectorIndex = 0
        }
        detectorControl.selectedSegmentIndex = detectorIndex
        detectorControl.addTarget(self, action: #selector(onDetector), for: .valueChanged)

        mapStack.axis = .vertical
        mapStack.spacing = 8
        mapStack.addArrangedSubview(mkLabel("字段映射", size: 11, color: .secondaryLabel))
        mapStack.addArrangedSubview(fieldHost)
        mapStack.addArrangedSubview(fieldPort)
        mapStack.addArrangedSubview(fieldUser)
        mapStack.addArrangedSubview(fieldPass)

        let pullButton = mkButton("测试连接并导入一次", primary: true, target: self, action: #selector(onPull))

        let sourceCard = mkCard([urlField, methodControl, formatControl, tokenField, mapStack, pullButton], pad: 14)
        let detectCard = mkCard([detectorControl, keyField], pad: 14)
        let note = mkCard([mkLabel("免费方案：ipapi.is 与 AbuseIPDB 每日 1000 次，能看到机房/代理标记与风险值；未填 Key 自动回退 ip-api（免注册，仅 http）。ping0.cc 免费接口只给位置与 ASN。", size: 11, color: .secondaryLabel)], pad: 14)

        let scroll = UIScrollView()
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.keyboardDismissMode = .interactive
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 4),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -16),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -32)
        ])
        stack.addArrangedSubview(mkPageHeader("接口"))
        stack.addArrangedSubview(mkSectionTitle("数据源"))
        stack.addArrangedSubview(sourceCard)
        stack.addArrangedSubview(mkSectionTitle("出口检测"))
        stack.addArrangedSubview(detectCard)
        stack.addArrangedSubview(note)

        urlField.text = model.settings.api.url
        tokenField.text = model.settings.api.token
        fieldHost.text = model.settings.api.fieldHost
        fieldPort.text = model.settings.api.fieldPort
        fieldUser.text = model.settings.api.fieldUser
        fieldPass.text = model.settings.api.fieldPass
        mapStack.isHidden = !(model.settings.api.format == "json")
        applyDetector()

        let tap = UITapGestureRecognizer(target: self, action: #selector(endEditingNow))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    @objc private func endEditingNow() { view.endEditing(true) }

    private func applyDetector() {
        switch model.settings.api.detector {
        case "ipapi.is":
            keyField.placeholder = "ipapi.is key（免费 1000 次/天）"
            keyField.text = model.settings.api.ipapiIsKey
        case "abuseipdb":
            keyField.placeholder = "AbuseIPDB key（免费 1000 次/天）"
            keyField.text = model.settings.api.abuseKey
        default:
            keyField.placeholder = "ping0 apikey（付费才有风险值）"
            keyField.text = model.settings.api.ping0Key
        }
    }

    @objc private func onFieldChanged() {
        model.settings.api.url = urlField.text ?? ""
        model.settings.api.token = tokenField.text ?? ""
        model.settings.api.fieldHost = fieldHost.text ?? ""
        model.settings.api.fieldPort = fieldPort.text ?? ""
        model.settings.api.fieldUser = fieldUser.text ?? ""
        model.settings.api.fieldPass = fieldPass.text ?? ""
        switch model.settings.api.detector {
        case "ipapi.is": model.settings.api.ipapiIsKey = keyField.text ?? ""
        case "abuseipdb": model.settings.api.abuseKey = keyField.text ?? ""
        default: model.settings.api.ping0Key = keyField.text ?? ""
        }
    }

    @objc private func onMethod() {
        model.settings.api.method = methodControl.selectedSegmentIndex == 1 ? "POST" : "GET"
    }

    @objc private func onFormat() {
        model.settings.api.format = formatControl.selectedSegmentIndex == 1 ? "json" : "text"
        mapStack.isHidden = !(model.settings.api.format == "json")
    }

    @objc private func onDetector() {
        switch detectorControl.selectedSegmentIndex {
        case 1: model.settings.api.detector = "ipapi.is"
        case 2: model.settings.api.detector = "abuseipdb"
        default: model.settings.api.detector = "ping0"
        }
        applyDetector()
    }

    @objc private func onPull() {
        model.settings.api.url = urlField.text ?? ""
        Task { await model.refresh() }
    }
}
