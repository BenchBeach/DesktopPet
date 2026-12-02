import AppKit
import ColorSync
import Sparkle

@MainActor
private final class PetPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class AppController: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private struct Placement {
        let display: String?
        let right: Double
        let bottom: Double

        init?(saved: [String: Any]?) {
            guard let saved, let right = saved["right"] as? Double, let bottom = saved["bottom"] as? Double,
                  (0...1).contains(right), (0...1).contains(bottom) else { return nil }
            self.init(display: saved["display"] as? String, right: right, bottom: bottom)
        }

        init(display: String?, right: Double, bottom: Double) {
            self.display = display
            self.right = right
            self.bottom = bottom
        }

        var saved: [String: Any] {
            var value: [String: Any] = ["right": right, "bottom": bottom]
            if let display { value["display"] = display }
            return value
        }
    }

    private let panel: PetPanel
    private let scene: SceneView
    private let scheduler = FrameScheduler()
    private let defaults = UserDefaults.standard
    private var state: SceneState
    private var savedMementos: CatMementos
    private var savedScreenKeepsakes: ScreenKeepsakes
    private var activitySampler = ActivitySampler()
    private var followsInput: Bool
    private var roomScale: RoomScale
    private var appearance: RoomAppearance
    private var handoff: CatHandoffWindow?
    private var pendingCoat: CatCoat?
    private var preferences: PreferencesController?
    private var updates: SPUStandardUpdaterController?
    private let checkForUpdatesItem = NSMenuItem()
    private var placement: Placement?
    private var requestedVisible = true
    private var screensAwake = true
    private var sessionActive = true
    private var statusItem: NSStatusItem?
    private let modeItem = NSMenuItem()
    private let feedItem = NSMenuItem()
    private let washItem = NSMenuItem()
    private var pendingMenuAction: SceneAction?
    private let workdayItem = NSMenuItem()
    private let giftItem = NSMenuItem()
    private let neighborItem = NSMenuItem()
    private let quietItem = NSMenuItem()
    private let inputItem = NSMenuItem()
    private let passItem = NSMenuItem()
    private let visibilityItem = NSMenuItem()
    private var workspaceObservers: [NSObjectProtocol] = []
    private var clockObservers: [NSObjectProtocol] = []
    private var powerObserver: NSObjectProtocol?
    private var nextWindowLight: Milliseconds?

    init(startInRoom: Bool? = nil, followInputOnLaunch: Bool = false) {
        let room = startInRoom ?? !UserDefaults.standard.bool(forKey: "compactMode")
        let mode: SceneMode = room ? .room : .cat
        let drawing = (UserDefaults.standard.object(forKey: "screenDrawing") as? Int).flatMap(ScreenStamp.init(rawValue:))
        let keepsakes = ScreenKeepsakes(drawing: drawing, paw: UserDefaults.standard.bool(forKey: "screenPaw"))
        savedScreenKeepsakes = keepsakes
        let mementos = UserDefaults.standard.data(forKey: "catMementos").flatMap {
            try? JSONDecoder().decode(CatMementos.self, from: $0)
        } ?? CatMementos()
        savedMementos = mementos
        state = SceneState(mode: mode, quiet: UserDefaults.standard.bool(forKey: "quiet"), screenKeepsakes: keepsakes, mementos: mementos)
        followsInput = followInputOnLaunch || UserDefaults.standard.bool(forKey: "followInput")
        roomScale = RoomScale(rawValue: UserDefaults.standard.integer(forKey: "roomScale")) ?? .standard
        let appearance = RoomAppearance(
            window: UserDefaults.standard.string(forKey: "windowScene").flatMap(WindowScene.init(rawValue:)) ?? .neighborhood,
            coat: CatCoat(savedValue: UserDefaults.standard.string(forKey: "catCoat"))
        )
        self.appearance = appearance
        state.setCatCoat(appearance.coat)
        let rect = CGRect(origin: .zero, size: mode.canvas)
        panel = PetPanel(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        scene = SceneView(frame: rect, appearance: appearance)
        placement = Placement(saved: UserDefaults.standard.dictionary(forKey: "placement"))
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        panel.title = "MyCat"
        panel.level = .floating
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .none
        panel.isMovableByWindowBackground = false
        panel.isRestorable = false
        panel.contentView = scene
        panel.delegate = self
        panel.acceptsMouseMovedEvents = true
        state.setWindowContext(appearance.window, day: localDay(Date()))
        scene.onPointer = { [weak self] point in
            guard let self, self.isPlayable, !self.panel.ignoresMouseEvents else { return }
            let now = FrameScheduler.now
            if self.state.pointer(point, at: now) { self.refresh(at: now) }
        }

        scene.onAction = { [weak self] action in self?.perform(action) }
        scene.onPickUpPlush = { [weak self] in
            guard let self, self.isPlayable else { return false }
            return self.state.pickUpPlush(at: FrameScheduler.now)
        }
        scene.onDrag = { [weak self] dragging in self?.dragChanged(dragging) }
        scene.onContextMenu = { [weak self] event in
            guard let self, let menu = self.statusItem?.menu else { return }
            self.updateMenu()
            NSMenu.popUpContextMenu(menu, with: event, for: self.scene)
        }
        scheduler.onFire = { [weak self] in self?.refresh() }

        if Bundle.main.bundleURL.pathExtension == "app" {
            updates = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        }
        buildMenu()
        observeWorkspace()
        observePower()
        observeClock()
        placeWindow()
        refresh()
        panel.orderFrontRegardless()
        refresh()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        requestedVisible = true
        panel.ignoresMouseEvents = false
        panel.orderFrontRegardless()
        refresh()
        return false
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        finishCatHandoff(at: FrameScheduler.now, applyPending: true)
        scene.cancelPress()
        state.setDragging(false, at: FrameScheduler.now)
        placeWindow()
        refresh()
    }

    func windowDidChangeOcclusionState(_ notification: Notification) {
        refresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
        scheduler.cancel()
        handoff?.orderOut(nil)
        for token in workspaceObservers { NSWorkspace.shared.notificationCenter.removeObserver(token) }
        for token in clockObservers { NotificationCenter.default.removeObserver(token) }
        if let powerObserver { NotificationCenter.default.removeObserver(powerObserver) }
        if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
    }

    private func observeWorkspace() {
        let center = NSWorkspace.shared.notificationCenter
        let notifications: [NSNotification.Name] = [
            NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification,
            NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.sessionDidBecomeActiveNotification,
        ]
        for name in notifications {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.workspaceChanged(name) }
            }
            workspaceObservers.append(token)
        }
    }

    private func workspaceChanged(_ name: NSNotification.Name) {
        switch name {
        case NSWorkspace.screensDidSleepNotification: screensAwake = false
        case NSWorkspace.screensDidWakeNotification:
            screensAwake = true
            nextWindowLight = nil
            placeWindow()
        case NSWorkspace.sessionDidResignActiveNotification: sessionActive = false
        case NSWorkspace.sessionDidBecomeActiveNotification: sessionActive = true
        default: break
        }
        if !screensAwake || !sessionActive { scene.cancelPress() }
        refresh()
    }

    private func observePower() {
        state.setLowPower(ProcessInfo.processInfo.isLowPowerModeEnabled)
        powerObserver = NotificationCenter.default.addObserver(
            forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.state.setLowPower(ProcessInfo.processInfo.isLowPowerModeEnabled)
                self.refresh()
            }
        }
    }

    private func observeClock() {
        for name in [Notification.Name.NSSystemClockDidChange, .NSSystemTimeZoneDidChange] {
            let token = NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.nextWindowLight = nil
                    self.refresh()
                }
            }
            clockObservers.append(token)
        }
    }

    private var isPlayable: Bool {
        requestedVisible && screensAwake && sessionActive && panel.isVisible
            && (handoff != nil || panel.occlusionState.contains(.visible))
    }

    private var selectedCoat: CatCoat { pendingCoat ?? handoff?.coat ?? appearance.coat }

    private func localDay(_ date: Date) -> Int {
        Calendar.autoupdatingCurrent.ordinality(of: .day, in: .era, for: date) ?? 0
    }

    private func refresh(at now: Milliseconds = FrameScheduler.now) {
        let visible = isPlayable
        if !visible {
            finishCatHandoff(at: now, applyPending: true)
        } else if let handoff, now >= handoff.timeline.end {
            finishCatHandoff(at: now)
        }
        state.setVisible(visible, at: now)
        if visible && state.mode == .room {
            if now >= (nextWindowLight ?? 0) {
                let date = Date()
                state.setWindowContext(appearance.window, day: localDay(date))
                let sample = WindowLight.reading(date)
                state.setWindowLight(sample.light)
                nextWindowLight = now + sample.next
            }
        } else {
            nextWindowLight = nil
        }
        let trackInput = visible && state.mode == .room && followsInput && !state.quiet && !state.visits.finishing
        if let activity = activitySampler.poll(at: now, enabled: trackInput) {
            state.reflect(activity, at: now)
        } else if !trackInput {
            state.clearDesktopActivity()
        }
        if visible { state.accountForLateDraw(at: now) }
        if visible, let pendingMenuAction {
            self.pendingMenuAction = nil
            state.perform(pendingMenuAction, at: now)
        }
        let update = state.update(at: now)
        scene.render(update.frame)
        var handoffDeadline = handoff?.draw(at: now)
        if visible, handoff == nil, let coat = pendingCoat {
            if state.canHandOffCat(at: now) {
                handoffDeadline = startCatHandoff(to: coat, at: now)
            } else if update.deadline == nil {
                finishCatHandoff(at: now, applyPending: true)
            }
        }
        if state.visits.mementos != savedMementos, let data = try? JSONEncoder().encode(state.visits.mementos) {
            defaults.set(data, forKey: "catMementos")
            savedMementos = state.visits.mementos
        }
        let keepsakes = state.screenKeepsakes
        if savedScreenKeepsakes != keepsakes {
            defaults.set(keepsakes.drawing?.rawValue, forKey: "screenDrawing")
            defaults.set(keepsakes.paw, forKey: "screenPaw")
            savedScreenKeepsakes = keepsakes
        }
        let next = min(update.deadline ?? .max, activitySampler.deadline ?? .max, nextWindowLight ?? .max, handoffDeadline ?? .max)
        let leeway: Milliseconds
        if handoffDeadline == next { leeway = 3 }
        else if update.deadline == next { leeway = update.leeway }
        else if activitySampler.deadline == next { leeway = 30 }
        else { leeway = 120 }
        scheduler.arm(next == .max ? nil : next, leeway: leeway)
    }

    private func startCatHandoff(to coat: CatCoat, at now: Milliseconds) -> Milliseconds? {
        guard let animation = CatHandoffWindow(over: panel, scene: scene, mode: state.mode, coat: coat) else {
            finishCatHandoff(at: now, applyPending: true)
            return nil
        }
        pendingCoat = nil
        handoff = animation
        state.setCatHandoff(true, at: now)
        let deadline = animation.draw(at: now)
        scene.hideResident(true)
        animation.order(.above, relativeTo: panel.windowNumber)
        return deadline
    }

    private func finishCatHandoff(at now: Milliseconds, applyPending: Bool = false) {
        let animation = handoff
        let coat = (applyPending ? pendingCoat : nil) ?? animation?.coat
        if applyPending { pendingCoat = nil }
        guard let coat else { return }
        handoff = nil
        state.setCatHandoff(false, at: now)
        appearance.coat = coat
        state.setCatCoat(coat)
        scene.applyAppearance(appearance, artwork: animation?.coat == coat ? animation?.artwork : nil)
        scene.hideResident(false)
        animation?.orderOut(nil)
    }

    private func perform(_ action: SceneAction) {
        let now = FrameScheduler.now
        state.setVisible(isPlayable, at: now)
        state.perform(action, at: now)
        refresh(at: now)
    }

    private func dragChanged(_ dragging: Bool) {
        let now = FrameScheduler.now
        if dragging {
            finishCatHandoff(at: now, applyPending: true)
        } else {
            savePlacement()
            placeWindow()
        }
        state.setDragging(dragging, at: now)
        refresh(at: now)
    }

    private func buildMenu() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let icon = NSImage(cgImage: Artwork.icon(), size: NSSize(width: 16, height: 16))
        icon.isTemplate = true
        item.button?.image = icon
        item.button?.toolTip = "MyCat · 小屋设置与互动"
        item.button?.setAccessibilityLabel("MyCat")
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        let settings = NSMenuItem()
        add(settings, "小屋设置…", action: #selector(showPreferences), to: menu)
        settings.keyEquivalent = ","
        menu.addItem(.separator())
        add(modeItem, "展开小房间", action: #selector(toggleMode), to: menu)
        add(feedItem, "喂小鱼", action: #selector(feed), to: menu)
        add(washItem, "看小猫洗脸", action: #selector(wash), to: menu)
        add(giftItem, "陪猫看小鸟", action: #selector(findGift), to: menu)
        add(neighborItem, "看看窗外的邻居", action: #selector(visitNeighbor), to: menu)
        add(workdayItem, "今天收工", action: #selector(workday), to: menu)
        menu.addItem(.separator())
        add(quietItem, "安静模式", action: #selector(toggleQuiet), to: menu)
        add(inputItem, "跟随电脑键鼠", action: #selector(toggleInput), to: menu)
        add(passItem, "鼠标穿透", action: #selector(togglePassThrough), to: menu)
        add(visibilityItem, "隐藏", action: #selector(toggleVisibility), to: menu)
        add(NSMenuItem(), "重置位置", action: #selector(resetPosition), to: menu)
        menu.addItem(.separator())
        if let updates {
            checkForUpdatesItem.title = "检查更新…"
            checkForUpdatesItem.target = updates
            checkForUpdatesItem.action = #selector(SPUStandardUpdaterController.checkForUpdates(_:))
            menu.addItem(checkForUpdatesItem)
        }
        let quit = NSMenuItem()
        add(quit, "退出 MyCat", action: #selector(quitApp), to: menu)
        quit.keyEquivalent = "q"
        item.menu = menu
        statusItem = item
        updateMenu()
    }

    private func add(_ item: NSMenuItem, _ title: String, action: Selector, to menu: NSMenu) {
        item.title = title
        item.target = self
        item.action = action
        menu.addItem(item)
    }

    private func updateMenu() {
        modeItem.title = state.mode == .cat ? "展开小房间" : "折叠为猫咪"
        quietItem.state = state.quiet ? .on : .off
        inputItem.state = followsInput ? .on : .off
        passItem.state = panel.ignoresMouseEvents ? .on : .off
        visibilityItem.title = requestedVisible ? "隐藏" : "显示"
        let interactive = isPlayable && handoff == nil
        feedItem.isEnabled = interactive && !state.visits.finishing
        giftItem.title = state.visits.giftMenuTitle
        giftItem.isHidden = state.mode != .cat && !state.visits.hasFeather
        let canVisit = requestedVisible && screensAwake && sessionActive && handoff == nil
        washItem.isEnabled = canVisit && state.canRequestWash
        giftItem.isEnabled = canVisit && state.visits.giftMenuEnabled
        neighborItem.isHidden = state.mode != .room
        neighborItem.isEnabled = canVisit && !state.visits.finishing
        workdayItem.title = state.visits.finishing ? "回到书桌" : "今天收工"
        if state.visits.returningToDesk { workdayItem.title = "正在回到书桌…" }
        workdayItem.isEnabled = canVisit && !state.visits.returningToDesk
        checkForUpdatesItem.isEnabled = updates?.updater.canCheckForUpdates == true
        preferences?.sync(automaticUpdates: updates.map { $0.updater.automaticallyChecksForUpdates && $0.updater.automaticallyDownloadsUpdates },
                          quiet: state.quiet, followsInput: followsInput, passesMouse: panel.ignoresMouseEvents,
                          size: roomScale, appearance: RoomAppearance(window: appearance.window, coat: selectedCoat))
    }

    @objc private func showPreferences() {
        if preferences == nil {
            let controller = PreferencesController()
            controller.onChange = { [weak self] change in self?.apply(change) }
            preferences = controller
        }
        updateMenu()
        NSApplication.shared.activate()
        preferences?.showWindow(nil)
        preferences?.window?.makeKeyAndOrderFront(nil)
    }

    private func apply(_ change: PreferencesController.Change) {
        switch change {
        case .scale(let value):
            roomScale = value
            defaults.set(roomScale.rawValue, forKey: "roomScale")
            scene.cancelPress()
            state.setDragging(false, at: FrameScheduler.now)
            placeWindow()
            refresh()
            updateMenu()
        case .windowScene(let value):
            appearance.window = value
            defaults.set(value.rawValue, forKey: "windowScene")
            scene.applyAppearance(appearance)
            state.setWindowContext(value, day: localDay(Date()))
            refresh()
        case .coat(let value):
            guard value != selectedCoat else { return }
            pendingCoat = value == (handoff?.coat ?? appearance.coat) ? nil : value
            defaults.set(value.rawValue, forKey: "catCoat")
            refresh()
            updateMenu()
        case .automaticUpdates(let enabled):
            guard let updater = updates?.updater else { return }
            updater.automaticallyChecksForUpdates = enabled
            updater.automaticallyDownloadsUpdates = enabled
            updateMenu()
        case .quiet(let value): setQuiet(value)
        case .follow(let value): setInput(value)
        case .passThrough(let value): setPassThrough(value)
        }
    }

    @objc private func toggleMode() {
        scene.cancelPress()
        let now = FrameScheduler.now
        finishCatHandoff(at: now, applyPending: true)
        state.setMode(state.mode == .cat ? .room : .cat, at: now)
        defaults.set(state.mode == .cat, forKey: "compactMode")
        placeWindow()
        requestedVisible = true
        panel.orderFrontRegardless()
        refresh(at: now)
        updateMenu()
    }

    @objc private func toggleQuiet() {
        setQuiet(!state.quiet)
    }

    private func setQuiet(_ quiet: Bool) {
        let now = FrameScheduler.now
        state.setQuiet(quiet, at: now)
        defaults.set(state.quiet, forKey: "quiet")
        refresh(at: now)
        updateMenu()
    }

    @objc private func toggleInput() {
        setInput(!followsInput)
    }

    private func setInput(_ enabled: Bool) {
        followsInput = enabled
        defaults.set(followsInput, forKey: "followInput")
        refresh()
        updateMenu()
    }

    @objc private func togglePassThrough() {
        setPassThrough(!panel.ignoresMouseEvents)
    }

    private func setPassThrough(_ enabled: Bool) {
        scene.cancelPress()
        panel.ignoresMouseEvents = enabled
        state.setDragging(false, at: FrameScheduler.now)
        refresh()
        updateMenu()
    }

    @objc private func toggleVisibility() {
        requestedVisible.toggle()
        if requestedVisible {
            panel.orderFrontRegardless()
        } else {
            scene.cancelPress()
            panel.orderOut(nil)
        }
        refresh()
        updateMenu()
    }

    @objc private func resetPosition() {
        placement = nil
        defaults.removeObject(forKey: "placement")
        placeWindow()
    }

    private func playMenuAction(_ action: SceneAction) {
        pendingMenuAction = action
        panel.orderFrontRegardless()
        refresh()
    }

    @objc private func findGift() { playMenuAction(.gift) }
    @objc private func visitNeighbor() { playMenuAction(.neighbor) }
    @objc private func workday() {
        if state.mode == .cat { toggleMode() }
        playMenuAction(.workday)
        updateMenu()
    }

    @objc private func feed() { perform(.feed) }
    @objc private func wash() { playMenuAction(.wash) }
    @objc private func quitApp() { NSApplication.shared.terminate(nil) }

    private func placeWindow() {
        guard let primary = NSScreen.screens.first else { return }
        let restoredScreen = placement.flatMap { position in
            NSScreen.screens.first(where: { position.display != nil && displayID(of: $0) == position.display })
        }
        let screen = restoredScreen ?? primary
        let visible = screen.visibleFrame
        let size = roomScale.fit(canvas: state.mode.canvas, in: visible.size)
        let desired: CGPoint
        if restoredScreen != nil, let placement {
            desired = CGPoint(
                x: visible.minX + visible.width * placement.right - size.width,
                y: visible.minY + visible.height * placement.bottom
            )
        } else {
            desired = CGPoint(x: visible.maxX - size.width - 16, y: visible.minY + 16)
        }
        let origin = clamped(desired, size: size, to: screen)
        let rect = CGRect(origin: origin, size: size)
        if panel.frame != rect {
            finishCatHandoff(at: FrameScheduler.now, applyPending: true)
            panel.setFrame(rect, display: true)
        }
    }

    private func savePlacement() {
        let frame = panel.frame
        let screen = NSScreen.screens.max {
            intersectionArea(frame, $0.frame) < intersectionArea(frame, $1.frame)
        }
        guard let screen else { return }
        let visible = screen.visibleFrame
        let origin = clamped(frame.origin, size: frame.size, to: screen)
        let value = Placement(
            display: displayID(of: screen),
            right: min(1, max(0, (origin.x + frame.width - visible.minX) / visible.width)),
            bottom: min(1, max(0, (origin.y - visible.minY) / visible.height))
        )
        placement = value
        defaults.set(value.saved, forKey: "placement")
    }

    private func intersectionArea(_ a: CGRect, _ b: CGRect) -> CGFloat {
        let intersection = a.intersection(b)
        return intersection.isNull ? 0 : intersection.width * intersection.height
    }

    private func clamped(_ origin: CGPoint, size: CGSize, to screen: NSScreen) -> CGPoint {
        let visible = screen.visibleFrame
        let x = max(visible.minX, min(origin.x, visible.maxX - size.width))
        let y = max(visible.minY, min(origin.y, visible.maxY - size.height))
        let scale = screen.backingScaleFactor
        return CGPoint(x: (x * scale).rounded() / scale, y: (y * scale).rounded() / scale)
    }

    private func displayID(of screen: NSScreen) -> String? {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        guard let number = screen.deviceDescription[key] as? NSNumber,
              let uuid = CGDisplayCreateUUIDFromDisplayID(number.uint32Value)?.takeRetainedValue() else {
            return nil
        }
        return CFUUIDCreateString(nil, uuid) as String
    }
}

extension AppController: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) { updateMenu() }
}

@main
struct MyCatApp {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let args = CommandLine.arguments
        let mode: Bool? = args.contains("--room") ? true : (args.contains("--cat") ? false : nil)
        let controller = AppController(startInRoom: mode, followInputOnLaunch: args.contains("--follow-input"))
        app.delegate = controller
        withExtendedLifetime(controller) { app.run() }
    }
}
