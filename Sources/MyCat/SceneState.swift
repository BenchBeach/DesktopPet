import CoreGraphics

typealias Milliseconds = Int64

enum SceneMode: Equatable {
    case cat
    case room

    var canvas: CGSize {
        switch self {
        case .cat: CGSize(width: 48, height: 48)
        case .room: CGSize(width: 192, height: 120)
        }
    }
}

enum SceneAction: Equatable {
    case pet, feed, glass, person, monitor, keyboard, mouse, yarn, plush, dragArea
    case prop(RoomProp)
}

enum CatPose: Hashable {
    case sit, blink, held, alert
    case pet(Int), eat(Int), defensive(Int)
    case nap, wake, stretch, rise, step(Int), crouch, leap, land, bat
    case wash(Int), knead(Int), gaze(Int), shake(Int)
    case rub(Int), hunt(Int), mouth(Int)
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
    let plush: PlushToy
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
    let catPlacement: CatPlacement?
    let sleepEffect: SleepEffect?
    let room: RoomFrame?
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
    private var screenWork: ScreenWork

    private var lastCatInput: Milliseconds = 0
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

    init(mode: SceneMode, quiet: Bool, screenKeepsakes: ScreenKeepsakes = ScreenKeepsakes()) {
        self.mode = mode
        self.quiet = quiet
        screenWork = ScreenWork(keepsakes: screenKeepsakes)
    }

    mutating func setVisible(_ visible: Bool, at now: Milliseconds) {
        guard self.visible != visible else { return }
        self.visible = visible
        resetTransients(at: now)
    }

    mutating func setMode(_ mode: SceneMode, at now: Milliseconds) {
        guard self.mode != mode else { return }
        self.mode = mode
        resetTransients(at: now)
    }

    mutating func setQuiet(_ quiet: Bool, at now: Milliseconds) {
        guard self.quiet != quiet else { return }
        self.quiet = quiet
        resetAmbient(at: now)
        if quiet {
            clearDesktopActivity()
            keyboardVisitAt = nil
            screenWork.clearEffects()
        }
    }

    mutating func setDragging(_ dragging: Bool, at now: Milliseconds) {
        self.dragging = dragging
        if mode == .cat {
            lastCatInput = now
            nextBlink = now + 16_000
            catMotion = nil
            blink = nil
        }
    }

    mutating func perform(_ action: SceneAction, at now: Milliseconds) {
        guard visible else { return }
        expireClips(at: now)

        switch action {
        case .pet, .feed:
            guard story == nil, !dragging, mode == .cat || routine.frame(at: now).canInterrupt else { return }
            lastCatInput = now
            guard catMotion == nil else { return }
            blink = nil
            catMotion = Clip(action: action, start: now, count: action == .pet ? 8 : 16, step: 100)
        case .glass:
            guard mode == .room, story == nil else { return }
            pressGlass(at: now)
        case .monitor:
            guard mode == .room else { return }
            screenWork.switchChannel()
            lastDeskAction = now
            computerIdle = false
        case .yarn:
            guard mode == .room, story == nil else { return }
            if yarnRoll == nil { yarnRoll = Clip(action: (), start: now, count: 18, step: 36) }
            routine.inviteToPlay()
        case .plush:
            guard mode == .room, story == nil else { return }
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
        case .dragArea:
            break
        }
    }

    mutating func reflect(_ activity: DesktopActivity, at now: Milliseconds) {
        guard visible, mode == .room, !quiet else { return }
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
        let sleepStart = lastCatInput + 120_000
        let sleeping = mode == .cat && !quiet && now >= sleepStart && !dragging
        let sleepyTime = now - sleepStart
        let compactNap = sleeping && visible
            ? CatSleep.frame(at: min(CatSleep.settledAt, sleepyTime), placement: .compact, showsBubble: true)
            : nil
        let daylight = windowLight.blend < 0.5 ? windowLight.earlier : windowLight.later
        let typing = manualTyping.frame(at: now) ?? desktopTyping.frame(at: now)
        let mouse = mouseMotion.frame(at: now)
        let routineUpdate: (frame: CatRoutineFrame, deadline: Milliseconds?)?
        if mode == .room {
            let canInterrupt = routine.frame(at: now).canInterrupt
            let pause = !visible || (quiet && !routine.invitedToPlay) || (canInterrupt && (story != nil || catMotion != nil))
            if !pause, !quiet, story == nil, catMotion == nil, deskMotion == nil, mouse == nil, typing == nil,
               let keyboardVisitAt, now >= keyboardVisitAt, routine.visitKeyboard(at: now, daylight: daylight) {
                self.keyboardVisitAt = nil
                keyboardVisitCooldown = now + 65_000
            }
            routineUpdate = routine.advance(at: now, paused: pause, daylight: daylight)
        } else {
            routineUpdate = nil
        }
        if visible && !quiet && story == nil {
            startAmbientActions(at: now, quietCat: sleeping || (routineUpdate?.frame.pose ?? .sit) != .sit)
        }

        let storyFrame = story?.index(at: now)
        let roomCat = routineUpdate?.frame
        let alarm = roomCat?.canInterrupt == false ? nil : storyFrame
        let currentCat = roomCat ?? compactNap
        let cat = catPose(at: now, routine: currentCat, storyFrame: alarm)
        let crossing = roomCat?.keyboardPass
        if crossing == nil { keyboardPawPrinted = false }
        let catAtKeyboard = visible && !quiet && storyFrame == nil && catMotion == nil ? crossing : nil
        if catAtKeyboard?.pawDown == true && !keyboardPawPrinted {
            screenWork.printPaw(at: now)
            keyboardPawPrinted = true
        }
        let typingOnScreen = visible && mode == .room && storyFrame == nil && deskMotion == nil
            && catAtKeyboard == nil && mouse == nil
        if typingOnScreen, let stroke = typing?.strokeAt { screenWork.handleStroke(stroke, at: now) }
        let monitor = screenWork.update(at: now, typing: typingOnScreen && typing != nil,
                                        night: visible && mode == .room && daylight == .night && storyFrame == nil)
        let props = propActivity.sample(at: now)
        let room = roomCat.map {
            roomFrame(at: now, storyFrame: storyFrame, ball: rollingBall($0.ball, at: now),
                      plush: $0.plush ?? .resting(), props: props.frames, typing: typing, mouse: mouse,
                      monitor: monitor.screen, screenSky: monitor.sky, crossing: catAtKeyboard)
        }
        let placement = currentCat.map { catPlacement($0.placement, alarmFrame: alarm) }
        let sleepEffect = catMotion == nil && alarm == nil && visible && !quiet ? currentCat?.sleepEffect : nil
        let frame = SceneFrame(cat: cat, catPlacement: placement, sleepEffect: sleepEffect, room: room)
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

        schedule(story?.nextFrame(at: now), urgent: true)
        schedule(yarnRoll?.nextFrame(at: now), urgent: true)
        schedule(catMotion?.nextFrame(at: now), urgent: true)
        schedule(deskMotion?.nextFrame(at: now), urgent: true)
        schedule(blink?.nextFrame(at: now), urgent: true)
        schedule(stretch?.nextFrame(at: now), urgent: true)
        schedule(signal == 0 ? nil : signalExpires, urgent: true)
        schedule(signalFlashUntil, urgent: true)
        if !quiet || routine.invitedToPlay {
            schedule(routineUpdate?.deadline, urgent: roomCat?.pose != .sit)
        }
        schedule(airplane?.end)
        schedule(mouse?.deadline, urgent: true)
        schedule(mouseMotion.upcomingStart(after: now), urgent: true)
        schedule(typing?.deadline, urgent: true)
        if mode == .room { schedule(monitor.deadline, urgent: true) }
        schedule(props.next, urgent: true)
        if compactNap != nil && sleepyTime < CatSleep.settledAt {
            let next = CatSleep.nextSample(after: sleepyTime, before: CatSleep.settledAt, showsBubble: true)
            schedule(sleepStart + next, urgent: true)
        }

        if !quiet && story == nil {
            if !sleeping && !dragging && (roomCat?.pose ?? .sit) == .sit {
                schedule(nextBlink)
                if mode == .cat { schedule(lastCatInput + 120_000) }
            }
            if mode == .room {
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
        lastCatInput = now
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
        routine.reset(at: now)
        propActivity = RoomPropActivity()
        clearDesktopActivity()
        resetAmbient(at: now)
    }

    private mutating func resetAmbient(at now: Milliseconds) {
        blink = nil
        stretch = nil
        lastCatInput = now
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

    private func catPose(at now: Milliseconds, routine: CatRoutineFrame?, storyFrame: Int?) -> CatPose {
        if let storyFrame {
            switch storyFrame {
            case 0...2: return routine?.pose == .nap ? .wake : .sit
            case 3...4: return .alert
            case 5...6, 30...32: return .crouch
            case 7...8, 28...29: return .defensive(1)
            case 9...10, 26...27: return .defensive(2)
            case 11...25: return .defensive(3)
            default: return .sit
            }
        }
        if dragging && mode == .cat { return .held }
        if let motion = catMotion {
            let index = motion.index(at: now)
            return motion.action == .feed ? .eat(index / 3) : .pet(index / 2)
        }
        if let routine, routine.pose != .sit { return routine.pose }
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
        at now: Milliseconds, storyFrame: Int?, ball: YarnBall, plush: PlushToy, props: [RoomPropFrame],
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
            movingClouds: visible && !quiet,
            signal: now < signalFlashUntil || storyFrame != nil ? 3 : signal,
            saucer: story.map { SkyFlight(start: $0.start, duration: $0.end - $0.start) },
            airplane: airplane,
            beam: storyFrame.map { (7...25).contains($0) } ?? false,
            ball: ball,
            plush: plush,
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
