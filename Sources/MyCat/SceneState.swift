import CoreGraphics

typealias Milliseconds = Int64

enum SceneMode: Equatable {
    case cat
    case room

    var canvas: CGSize {
        switch self {
        case .cat: CompactLayout.size
        case .room: CGSize(width: 192, height: 120)
        }
    }
}

enum SceneAction: Equatable {
    case pet, feed, wash, glass, person, monitor, keyboard, mouse, yarn, plush, dragArea
    case prop(RoomProp)
    case gift, useFeather, workday, box, placeBox(CGPoint), neighbor
    case movePlush(CGPoint), dropPlush(CGPoint), cancelPlushDrag
}

enum CatPose: Hashable {
    case sit, blink, held, alert
    case pet(Int), eat(Int), defensive(Int)
    case nap, wake, stretch, rise, step(Int), crouch, leap, land, bat
    case wash(Int), knead(Int), gaze(Int), shake(Int)
    case rub(Int), hunt(Int), mouth(Int), scratch(Int), wrestle(Int)
    case between(CatTransition)
}

enum CatTransition: CaseIterable {
    case stir, release, gather, takeOff, prepareLanding, settle, reach
}

enum PersonPose: Hashable {
    case sit, look, makeRoom
    case stretch(Int), wave(Int), lean(Int), type(Int)
    case reachingMouse(Int), holdingMouse(MouseGrip)
}

struct SkyFlight: Equatable {
    let start: Milliseconds
    let duration: Milliseconds
    var fromRight = false

    var end: Milliseconds { start + duration }
}

struct RoomFrame: Equatable {
    let light: WindowLight
    let movingClouds: Bool
    let signal: Int
    let saucer: SkyFlight?
    let airplane: SkyFlight?
    let beam: Bool
    let ball: YarnBall
    let props: [RoomPropFrame]
    let person: PersonPose
    let screen: ScreenFrame
    let screenSky: ScreenSkyCue?
    let pointer: MiniPointer?
    let keyLight: Int
    let mousePressed: Bool
    let screenIdle: Bool
    let secureInput: Bool
    let lowPower: Bool
}

struct SceneFrame: Equatable {
    let cat: CatPose
    let catPlacement: CatPlacement
    let plush: PlushToy
    let sleepEffect: SleepEffect?
    let room: RoomFrame?
    var visit = VisitFrame()
}

struct SceneUpdate {
    let frame: SceneFrame
    let deadline: Milliseconds?
    let leeway: Milliseconds
}

private struct Clip<Action> {
    let action: Action
    let start: Milliseconds
    let count: Int
    let step: Milliseconds

    var end: Milliseconds { start + Milliseconds(count) * step }

    func index(at now: Milliseconds) -> Int {
        Int((now - start) / step)
    }

    func nextFrame(at now: Milliseconds) -> Milliseconds {
        start + Milliseconds(index(at: now) + 1) * step
    }
}

struct SceneState {
    private(set) var mode: SceneMode
    private(set) var quiet: Bool
    private var visible = false
    private var dragging = false
    private var handingOffCat = false
    private var screenWork: ScreenWork
    private(set) var visits: CatVisits
    private var lastVisit = VisitFrame()

    private var nextBlink: Milliseconds = 0
    private var nextStretch: Milliseconds = 0
    private var blink: Clip<Void>?
    private var stretch: Clip<Void>?
    private var catMotion: Clip<SceneAction>?
    private var deskMotion: Clip<SceneAction>?
    private var story: Clip<Void>?
    private var yarnRoll: Clip<Void>?
    private var routine = CatRoutine()
    private var propActivity = RoomPropActivity()
    private var airplane: SkyFlight?
    private var nextAirplane: Milliseconds = 0
    private var flightNumber = 0
    private var signal = 0
    private var signalExpires: Milliseconds = 0
    private var signalFlashUntil: Milliseconds = 0
    private var cooldownUntil: Milliseconds = 0
    private var desktopTyping = TypingMotion()
    private var manualTyping = TypingMotion()
    private var keyboardVisitAt: Milliseconds?
    private var keyboardVisitCooldown: Milliseconds = 0
    private var keyboardPawPrinted = false
    private var mouseMotion = MouseMotion()
    private var lastDeskAction: Milliseconds?
    private var computerIdle = false
    private var secureInput = false
    private var windowLight = WindowLight.dusk
    private(set) var lowPower = false

    var screenKeepsakes: ScreenKeepsakes { screenWork.keepsakes }
    mutating func setCatCoat(_ coat: CatCoat) { routine.coat = coat }
    var canRequestWash: Bool { !handingOffCat && !dragging && story == nil && !visits.busy && !visits.finishing }

    init(mode: SceneMode, quiet: Bool, screenKeepsakes: ScreenKeepsakes = ScreenKeepsakes(), mementos: CatMementos = CatMementos()) {
        visits = CatVisits(mementos: mementos)
        self.mode = mode
        self.quiet = quiet
        screenWork = ScreenWork(keepsakes: screenKeepsakes)
        routine.reset(at: 0, mode: mode)
    }

    mutating func setVisible(_ visible: Bool, at now: Milliseconds) {
        guard self.visible != visible else { return }
        self.visible = visible
        if !visible { routine.cancelPlushDrag() }
        if visits.busy || visits.finishing {
            visits.visibility(visible, at: now)
            clearDesktopActivity()
        } else {
            visits.reset(at: now)
            resetTransients(at: now)
        }
    }

    mutating func setMode(_ mode: SceneMode, at now: Milliseconds) {
        guard self.mode != mode else { return }
        if mode == .room { visits.bringGiftInside(at: now) }
        self.mode = mode
        visits.reset(at: now)
        resetTransients(at: now)
    }

    mutating func setQuiet(_ quiet: Bool, at now: Milliseconds) {
        guard self.quiet != quiet else { return }
        self.quiet = quiet
        resetAmbient(at: now)
        if quiet {
            if !visits.busy && !visits.finishing { visits.reset(at: now) }
            clearDesktopActivity()
            keyboardVisitAt = nil
            screenWork.clearEffects()
        }
    }

    mutating func setDragging(_ dragging: Bool, at now: Milliseconds) {
        if dragging {
            routine.cancelPlushDrag()
            visits.reset(at: now, keepRest: true)
        }
        self.dragging = dragging
        if mode == .cat {
            nextBlink = now + 16_000
            catMotion = nil
            blink = nil
        }
    }

    func canHandOffCat(at now: Milliseconds) -> Bool {
        visible && routine.plushInHand == nil && !visits.busy && !dragging && !handingOffCat && story == nil && catMotion == nil && routine.frame(at: now).canInterrupt
    }

    mutating func setCatHandoff(_ active: Bool, at now: Milliseconds) {
        handingOffCat = active
        if active { _ = routine.advance(at: now, paused: true) }
    }

    mutating func accountForLateDraw(at now: Milliseconds) { visits.accountForLateDraw(at: now) }

    mutating func setWindowContext(_ scene: WindowScene, day: Int) {
        visits.setScenery(scene)
        visits.day = day
    }

    mutating func pickUpPlush(at now: Milliseconds) -> Bool {
        guard visible, !dragging, !handingOffCat, !visits.busy, !visits.finishing, story == nil, catMotion == nil else { return false }
        return routine.pickUpPlush(at: now)
    }

    mutating func pointer(_ point: CGPoint?, at now: Milliseconds) -> Bool {
        guard visible, !dragging, !handingOffCat, story == nil else { return false }
        return visits.pointer(point, near: routine.frame(at: now).placement, at: now)
    }

    mutating func perform(_ action: SceneAction, at now: Milliseconds) {
        guard visible else { return }
        expireClips(at: now)

        switch action {
        case .movePlush(let point):
            routine.movePlush(to: point)
            return
        case .dropPlush(let point):
            routine.movePlush(to: point)
            routine.dropPlush(at: now)
            return
        default:
            routine.cancelPlushDrag()
        }

        if action == .workday, mode == .room {
            if visits.finishing {
                visits.returnToDesk(at: now)
            } else {
                visits.request(.finishWork)
            }
            return
        }
        guard !visits.finishing else { return }
        switch action {
        case .gift, .useFeather:
            visits.useFeather(mode: mode, current: lastVisit)
        case .neighbor:
            if mode == .room { visits.request(.neighbor) }
        case .box, .placeBox:
            guard mode == .room else { return }
            if case .placeBox(let point) = action { visits.placeBox(point, from: lastVisit, at: now) }
            else { visits.placeBox(nil, from: lastVisit, at: now) }
        case .workday: break
        case .wash:
            guard canRequestWash else { return }
            routine.inviteToWash()
        case .pet, .feed:
            guard !handingOffCat, story == nil, !dragging, routine.frame(at: now).canInterrupt else { return }
            guard catMotion == nil else { return }
            if visits.busy && !visits.watchingNeighbor { return }
            blink = nil
            catMotion = Clip(action: action, start: now, count: action == .pet ? 8 : 16, step: 100)
        case .glass:
            guard mode == .room, !handingOffCat, story == nil else { return }
            if signal == 3 { visits.reset(at: now) }
            pressGlass(at: now)
        case .monitor:
            guard mode == .room else { return }
            screenWork.switchChannel()
            lastDeskAction = now
            computerIdle = false
        case .yarn:
            guard mode == .room, !handingOffCat, story == nil else { return }
            if yarnRoll == nil { yarnRoll = Clip(action: (), start: now, count: 18, step: 36) }
            routine.inviteToPlay()
        case .plush:
            guard !handingOffCat, story == nil, !dragging else { return }
            routine.inviteToPlush(at: now)
        case .prop(let prop):
            guard mode == .room, story == nil else { return }
            let surprise = propActivity.tap(prop, at: now)
            if surprise, case .pillow(let side) = prop { routine.inviteToPillow(side) }
        case .keyboard:
            guard mode == .room, story == nil else { return }
            deskMotion = nil
            stretch = nil
            lastDeskAction = now
            computerIdle = false
            let ready = mouseMotion.giveWayToTyping(at: now)
            manualTyping.press(at: ready, manual: true)
            inviteKeyboardVisit(after: now)
        case .person:
            guard mode == .room, story == nil, deskMotion == nil else { return }
            stretch = nil
            manualTyping = TypingMotion()
            mouseMotion.reset()
            lastDeskAction = now
            computerIdle = false
            deskMotion = Clip(action: action, start: now, count: 8, step: 100)
        case .mouse:
            guard mode == .room, story == nil else { return }
            deskMotion = nil
            stretch = nil
            lastDeskAction = now
            computerIdle = false
            let ready = max(manualTyping.giveWayToMouse(at: now), desktopTyping.giveWayToMouse(at: now))
            mouseMotion.engage(at: ready, click: true, manual: true)
        case .dragArea, .movePlush, .dropPlush, .cancelPlushDrag:
            break
        }
    }

    mutating func reflect(_ activity: DesktopActivity, at now: Milliseconds) {
        guard visible, mode == .room, !quiet, !visits.finishing else { return }
        computerIdle = activity.idle
        secureInput = activity.protected
        if activity.protected {
            desktopTyping = TypingMotion()
            if !mouseMotion.manual { mouseMotion.reset() }
            return
        }
        guard let pulse = activity.pulse, story == nil else { return }
        switch pulse {
        case .typing:
            stretch = nil
            let ready = mouseMotion.giveWayToTyping(at: now)
            desktopTyping.press(at: ready)
            inviteKeyboardVisit(after: now)
        case .pointer, .click:
            guard desktopTyping.frame(at: now) == nil, manualTyping.frame(at: now) == nil else { return }
            if let lastDeskAction, now - lastDeskAction < 740 { return }
            stretch = nil
            mouseMotion.engage(at: now, click: pulse == .click)
        }
    }

    mutating func clearDesktopActivity() {
        desktopTyping = TypingMotion()
        if !mouseMotion.manual { mouseMotion.reset() }
        computerIdle = false
        secureInput = false
    }

    mutating func setLowPower(_ enabled: Bool) { lowPower = enabled }
    mutating func setWindowLight(_ light: WindowLight) { windowLight = light }

    private mutating func inviteKeyboardVisit(after now: Milliseconds) {
        if !quiet { keyboardVisitAt = max(now + 8_000, keyboardVisitCooldown) }
    }

    mutating func update(at now: Milliseconds) -> SceneUpdate {
        expireClips(at: now)
        let inRoom = mode == .room
        let daylight = inRoom ? (windowLight.blend < 0.5 ? windowLight.earlier : windowLight.later) : .dusk
        let typing = manualTyping.frame(at: now) ?? desktopTyping.frame(at: now)
        let mouse = mouseMotion.frame(at: now)
        let before = routine.frame(at: now)
        let ready = !handingOffCat && !dragging && story == nil && catMotion == nil && before.canInterrupt
            && (!routine.invitedToPlay || visits.hasInvitation)
        let visit = visible ? visits.advance(at: now, mode: mode, quiet: quiet || handingOffCat || dragging, ready: ready,
                                             daylight: daylight, cat: before.placement, pose: before.pose) : (visits.busy || visits.finishing ? lastVisit : VisitFrame())
        lastVisit = visit
        let paused = visit.cat != nil || !visible || handingOffCat || (quiet && !routine.invitedToPlay && !(visits.busy && !before.canInterrupt)) || (!inRoom && dragging)
            || ((story != nil || catMotion != nil) && routine.frame(at: now).canInterrupt)
        if inRoom, !paused, !quiet, story == nil, catMotion == nil, deskMotion == nil, mouse == nil, typing == nil,
           let keyboardVisitAt, now >= keyboardVisitAt, routine.visitKeyboard(at: now, daylight: daylight) {
            self.keyboardVisitAt = nil
            keyboardVisitCooldown = now + 65_000
        }
        let routineUpdate = routine.advance(at: now, paused: paused, daylight: daylight)
        let currentCat = routineUpdate.frame
        if visible && !quiet && story == nil && !visits.finishing {
            startAmbientActions(at: now, quietCat: handingOffCat || currentCat.pose != .sit)
        }

        let storyFrame = story?.index(at: now)
        let alarm = currentCat.canInterrupt ? storyFrame : nil
        let cat = catPose(at: now, routine: currentCat, storyFrame: alarm)
        let crossing = currentCat.keyboardPass
        if crossing == nil { keyboardPawPrinted = false }
        let catAtKeyboard = visit.cat == nil && visible && !quiet && !handingOffCat && storyFrame == nil && catMotion == nil ? crossing : nil
        if catAtKeyboard?.pawDown == true && !keyboardPawPrinted {
            screenWork.printPaw(at: now)
            keyboardPawPrinted = true
        }
        let typingOnScreen = !visits.finishing && visible && inRoom && storyFrame == nil && deskMotion == nil
            && catAtKeyboard == nil && mouse == nil
        if typingOnScreen, let stroke = typing?.strokeAt { screenWork.handleStroke(stroke, at: now) }
        let monitor = screenWork.update(at: now, typing: typingOnScreen && typing != nil,
                                        night: visible && inRoom && daylight == .night && storyFrame == nil)
        let props = propActivity.sample(at: now)
        let room = inRoom ? roomFrame(at: now, storyFrame: storyFrame, ball: rollingBall(currentCat.ball, at: now),
                                      props: props.frames, typing: typing, mouse: mouse,
                                      monitor: monitor.screen, screenSky: monitor.sky, crossing: catAtKeyboard) : nil
        let placement = catPlacement(currentCat.placement, alarmFrame: alarm)
        let sleepEffect = !handingOffCat && catMotion == nil && alarm == nil && visible && !quiet && (inRoom || !dragging)
            ? currentCat.sleepEffect : nil
        let shownPose = visits.watchingNeighbor && catMotion != nil ? cat : visit.cat?.pose ?? cat
        let frame = SceneFrame(cat: shownPose, catPlacement: visit.cat?.placement ?? placement, plush: currentCat.plush ?? routine.restingPlush,
                               sleepEffect: visit.cat == nil ? sleepEffect : nil, room: room, visit: visit)
        guard visible else { return SceneUpdate(frame: frame, deadline: nil, leeway: 0) }

        var deadline: Milliseconds?
        var urgent = false
        func schedule(_ candidate: Milliseconds?, urgent isUrgent: Bool = false) {
            guard let candidate, candidate > now else { return }
            if candidate < (deadline ?? .max) {
                deadline = candidate
                urgent = isUrgent
            } else if candidate == deadline && isUrgent {
                urgent = true
            }
        }

        if visits.finishing { return SceneUpdate(frame: frame, deadline: visits.deadline, leeway: 4) }
        if !handingOffCat && !dragging { schedule(visits.deadline, urgent: true) }
        schedule(story?.nextFrame(at: now), urgent: true)
        schedule(yarnRoll?.nextFrame(at: now), urgent: true)
        schedule(catMotion?.nextFrame(at: now), urgent: true)
        schedule(deskMotion?.nextFrame(at: now), urgent: true)
        schedule(blink?.nextFrame(at: now), urgent: true)
        schedule(stretch?.nextFrame(at: now), urgent: true)
        schedule(signal == 0 ? nil : signalExpires, urgent: true)
        schedule(signalFlashUntil, urgent: true)
        if !quiet || routine.invitedToPlay {
            schedule(routineUpdate.deadline, urgent: currentCat.pose != .sit)
        }
        schedule(airplane?.end)
        schedule(mouse?.deadline, urgent: true)
        schedule(mouseMotion.upcomingStart(after: now), urgent: true)
        schedule(typing?.deadline, urgent: true)
        if inRoom { schedule(monitor.deadline, urgent: true) }
        schedule(props.next, urgent: true)

        if !quiet && story == nil {
            if !dragging && !handingOffCat && currentCat.pose == .sit { schedule(nextBlink) }
            if inRoom {
                schedule(nextStretch)
                schedule(nextAirplane)
                schedule(keyboardVisitAt)
            }
        }
        return SceneUpdate(frame: frame, deadline: deadline, leeway: urgent ? 4 : 120)
    }

    private mutating func pressGlass(at now: Milliseconds) {
        if now < cooldownUntil {
            signalFlashUntil = now + 200
            return
        }
        if signal == 0 { signalExpires = now + 3_000 }
        signal += 1
        guard signal == 4 else { return }

        signal = 0
        story = Clip(action: (), start: now, count: 36, step: 100)
        cooldownUntil = now + 33_600
        catMotion = nil
        deskMotion = nil
        airplane = nil
        mouseMotion.reset()
        desktopTyping = TypingMotion()
        manualTyping = TypingMotion()
        yarnRoll = nil
        screenWork.clearEffects()
        resetAmbient(at: now)
    }

    private mutating func resetTransients(at now: Milliseconds) {
        dragging = false
        handingOffCat = false
        story = nil
        catMotion = nil
        deskMotion = nil
        manualTyping = TypingMotion()
        mouseMotion.reset()
        yarnRoll = nil
        signal = 0
        signalFlashUntil = 0
        lastDeskAction = nil
        keyboardVisitAt = nil
        keyboardPawPrinted = false
        screenWork.clearEffects()
        routine.reset(at: now, mode: mode)
        propActivity = RoomPropActivity()
        clearDesktopActivity()
        resetAmbient(at: now)
    }

    private mutating func resetAmbient(at now: Milliseconds) {
        blink = nil
        stretch = nil
        nextBlink = now + 16_000
        nextStretch = now + 11_000
        airplane = nil
        nextAirplane = now + 24_000
    }

    private mutating func startAmbientActions(at now: Milliseconds, quietCat: Bool) {
        if !quietCat && !dragging && now >= nextBlink {
            nextBlink = now + 19_000
            if catMotion == nil {
                blink = Clip(action: (), start: now, count: 3, step: 100)
            }
        }
        guard mode == .room else { return }

        if now >= nextStretch {
            nextStretch = now + 28_000
            if deskMotion == nil, mouseMotion.frame(at: now) == nil,
               manualTyping.frame(at: now) == nil, desktopTyping.frame(at: now) == nil {
                stretch = Clip(action: (), start: now, count: 6, step: 100)
            }
        }
        if now >= nextAirplane {
            airplane = SkyFlight(start: now, duration: [5_800, 6_700, 5_400][flightNumber % 3], fromRight: !flightNumber.isMultiple(of: 2))
            nextAirplane = now + [47_000, 62_000, 39_000][flightNumber % 3]
            flightNumber += 1
        }
    }

    private mutating func expireClips(at now: Milliseconds) {
        if let story, now >= story.end { self.story = nil }
        if let yarnRoll, now >= yarnRoll.end { self.yarnRoll = nil }
        if let airplane, now >= airplane.end { self.airplane = nil }
        if let catMotion, now >= catMotion.end { self.catMotion = nil }
        if let deskMotion, now >= deskMotion.end { self.deskMotion = nil }
        if let blink, now >= blink.end { self.blink = nil }
        if let stretch, now >= stretch.end { self.stretch = nil }
        if now >= signalExpires { signal = 0 }
    }

    private func rollingBall(_ ball: YarnBall, at now: Milliseconds) -> YarnBall {
        guard let yarnRoll else { return ball }
        let progress = CGFloat(now - yarnRoll.start) / CGFloat(yarnRoll.end - yarnRoll.start)
        let x = 3.4 * pow(sin(.pi * progress), 2)
        return YarnBall(x: min(179, ball.x + x), turn: (ball.turn + Int((x * 1.6).rounded())) % 4)
    }

    private func catPose(at now: Milliseconds, routine: CatRoutineFrame, storyFrame: Int?) -> CatPose {
        if let storyFrame {
            switch storyFrame {
            case 0...2: return routine.pose == .nap ? .wake : .sit
            case 3...4: return .alert
            case 5...6, 30...32: return .crouch
            case 7...8, 28...29: return .defensive(1)
            case 9...10, 26...27: return .defensive(2)
            case 11...25: return .defensive(3)
            default: return .sit
            }
        }
        if dragging && mode == .cat && routine.canInterrupt { return .held }
        if let motion = catMotion {
            let index = motion.index(at: now)
            return motion.action == .feed ? .eat(index / 3) : .pet(index / 2)
        }
        if routine.pose != .sit { return routine.pose }
        if let blink, blink.index(at: now) != 2 { return .blink }
        return .sit
    }

    private func catPlacement(_ placement: CatPlacement, alarmFrame: Int?) -> CatPlacement {
        guard let alarmFrame else { return placement }
        let retreat = CGFloat(max(0, min(4, alarmFrame - 3, 32 - alarmFrame)))
        return CatPlacement(
            paws: CGPoint(x: placement.paws.x + (placement.facingLeft ? retreat : -retreat), y: placement.paws.y),
            scale: placement.scale, facingLeft: placement.facingLeft
        )
    }

    private func roomFrame(
        at now: Milliseconds, storyFrame: Int?, ball: YarnBall, props: [RoomPropFrame],
        typing: TypingFrame?, mouse: MouseMotionFrame?,
        monitor: ScreenFrame, screenSky: ScreenSkyCue?, crossing: CatKeyboardPass?
    ) -> RoomFrame {
        let motionFrame = deskMotion?.index(at: now) ?? 0
        let person: PersonPose
        let mouseVisible = crossing == nil && storyFrame == nil && deskMotion == nil
        var keyLight = 0
        if let storyFrame, storyFrame < 29 {
            person = .look
        } else if let crossing {
            person = .makeRoom
            keyLight = crossing.keyLight
        } else {
            switch deskMotion?.action {
            case .person: person = .wave(motionFrame % 2)
            default:
                if mouseVisible, let mouse { person = mouse.pose }
                else if let typing {
                    person = typing.pose
                    keyLight = typing.keyLight
                }
                else { person = stretch.map { .stretch($0.index(at: now) % 2) } ?? .sit }
            }
        }
        return RoomFrame(
            light: windowLight,
            movingClouds: visible && !quiet && !visits.finishing,
            signal: now < signalFlashUntil || storyFrame != nil ? 3 : signal,
            saucer: story.map { SkyFlight(start: $0.start, duration: $0.end - $0.start) },
            airplane: airplane,
            beam: storyFrame.map { (7...25).contains($0) } ?? false,
            ball: ball,
            props: props,
            person: person,
            screen: monitor,
            screenSky: screenSky,
            pointer: mouseVisible ? mouse?.pointer : nil,
            keyLight: keyLight,
            mousePressed: mouseVisible && mouse?.pressed == true,
            screenIdle: computerIdle && deskMotion == nil && story == nil && typing == nil && mouse == nil &&
                crossing == nil && !monitor.pawPrint && monitor.phase != .waiting,
            secureInput: secureInput,
            lowPower: lowPower
        )
    }
}
