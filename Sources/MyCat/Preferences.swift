import AppKit

enum RoomScale: Int, CaseIterable {
    case small = 1
    case standard
    case large

    var title: String {
        switch self {
        case .small: "小"
        case .standard: "标准"
        case .large: "大"
        }
    }

    func fit(canvas: CGSize, in available: CGSize) -> CGSize {
        let multiplier = max(1, min(CGFloat(rawValue), floor(available.width / canvas.width), floor(available.height / canvas.height)))
        return CGSize(width: canvas.width * multiplier, height: canvas.height * multiplier)
    }
}

@MainActor
final class PreferencesController: NSWindowController {
    enum Change {
        case scale(RoomScale)
        case windowScene(WindowScene)
        case coat(CatCoat)
        case quiet(Bool)
        case follow(Bool)
        case passThrough(Bool)
        case automaticUpdates(Bool)
    }

    var onChange: ((Change) -> Void)?
    private let sizeControl = NSSegmentedControl(
        labels: RoomScale.allCases.map(\.title), trackingMode: .selectOne, target: nil, action: nil
    )
    private let windowControl = NSSegmentedControl(
        labels: WindowScene.allCases.map(\.title), trackingMode: .selectOne, target: nil, action: nil
    )
    private let coatControl = NSSegmentedControl(
        labels: CatCoat.allCases.map(\.title), trackingMode: .selectOne, target: nil, action: nil
    )
    private let followControl = NSButton(checkboxWithTitle: "跟随电脑键鼠", target: nil, action: nil)
    private let quietControl = NSButton(checkboxWithTitle: "安静模式", target: nil, action: nil)
    private let passControl = NSButton(checkboxWithTitle: "鼠标穿透", target: nil, action: nil)

    private let updateControl = NSButton(checkboxWithTitle: "自动更新 MyCat", target: nil, action: nil)

    init() {
        let panel = NSPanel(
            contentRect: CGRect(x: 0, y: 0, width: 424, height: 452),
            styleMask: [.titled, .closable], backing: .buffered, defer: false
        )
        panel.title = "MyCat 设置"
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isMovableByWindowBackground = true
        super.init(window: panel)

        for (button, action) in [
            (followControl, #selector(changeFollow)),
            (quietControl, #selector(changeQuiet)),
            (passControl, #selector(changePassThrough)),
            (updateControl, #selector(changeUpdates))
        ] {
            button.target = self
            button.action = action
        }

        let heading = NSTextField(labelWithString: "暮色小屋")
        heading.font = .systemFont(ofSize: 24, weight: .semibold)
        let guide = hint("点屏幕换频道，点键盘推进。抽屉、枕头和花盆连点三下有彩蛋。三秒内点四下窗玻璃，可以看到窗外的小秘密。")

        let stack = NSStackView(views: [
            heading,
            guide,
            option("窗外景色", control: windowControl, action: #selector(changeWindowScene)),
            option("猫咪外观", control: coatControl, action: #selector(changeCoat)),
            option("显示大小", control: sizeControl, action: #selector(changeSize)),
            option(followControl, detail: "人物和屏幕用本机的键鼠活动计数回应你的操作。"),
            option(quietControl, detail: "暂停自发动作和键鼠跟随，保留手动互动。"),
            option(passControl, detail: "让点击落在小屋下方，用菜单栏恢复互动。"),
            option(updateControl, detail: "每天检查 GitHub 正式版，后台下载，退出时安装。")
        ])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 13
        stack.setCustomSpacing(7, after: heading)
        stack.setCustomSpacing(17, after: guide)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let container = NSView()
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 22),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -24),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor, constant: -16)
        ])
        panel.contentView = container
        panel.center()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("PreferencesController is created programmatically")
    }

    func sync(automaticUpdates: Bool?, quiet: Bool, followsInput: Bool, passesMouse: Bool, size: RoomScale, appearance: RoomAppearance) {
        updateControl.isEnabled = automaticUpdates != nil
        updateControl.state = automaticUpdates == true ? .on : .off
        quietControl.state = quiet ? .on : .off
        followControl.state = followsInput ? .on : .off
        passControl.state = passesMouse ? .on : .off
        sizeControl.selectedSegment = size.rawValue - 1
        windowControl.selectedSegment = WindowScene.allCases.firstIndex(of: appearance.window) ?? 0
        coatControl.selectedSegment = CatCoat.allCases.firstIndex(of: appearance.coat) ?? 0
    }

    private func option(_ title: String, control: NSSegmentedControl, action: Selector) -> NSStackView {
        control.target = self
        control.action = action
        control.setAccessibilityLabel(title)
        let row = NSStackView(views: [NSTextField(labelWithString: title), control])
        row.spacing = 16
        row.alignment = .centerY
        return row
    }

    private func option(_ button: NSButton, detail: String) -> NSStackView {
        let stack = NSStackView(views: [button, hint(detail)])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 2
        return stack
    }

    private func hint(_ text: String) -> NSTextField {
        let label = NSTextField(wrappingLabelWithString: text)
        label.font = .systemFont(ofSize: 12)
        label.textColor = .secondaryLabelColor
        label.preferredMaxLayoutWidth = 376
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }

    @objc private func changeSize() {
        if let scale = RoomScale(rawValue: sizeControl.selectedSegment + 1) { onChange?(.scale(scale)) }
    }

    @objc private func changeWindowScene() {
        let index = windowControl.selectedSegment
        guard WindowScene.allCases.indices.contains(index) else { return }
        onChange?(.windowScene(WindowScene.allCases[index]))
    }

    @objc private func changeCoat() {
        let index = coatControl.selectedSegment
        guard CatCoat.allCases.indices.contains(index) else { return }
        onChange?(.coat(CatCoat.allCases[index]))
    }

    @objc private func changeFollow() { onChange?(.follow(followControl.state == .on)) }
    @objc private func changeQuiet() { onChange?(.quiet(quietControl.state == .on)) }
    @objc private func changeUpdates() { onChange?(.automaticUpdates(updateControl.state == .on)) }
    @objc private func changePassThrough() { onChange?(.passThrough(passControl.state == .on)) }
}
