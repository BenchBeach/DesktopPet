import CoreGraphics

struct CatPlacement: Equatable {
    let paws: CGPoint
    var scale: CGFloat = 1
    var facingLeft = false
    var stretch = CGSize(width: 1, height: 1)
    var tilt: CGFloat = 0

    static let cushion = CatPlacement(paws: CGPoint(x: 51, y: 91.5))

    var frame: CGRect {
        CGRect(x: paws.x - 24 * scale * stretch.width, y: paws.y - 43 * scale * stretch.height,
               width: 48 * scale * stretch.width, height: 48 * scale * stretch.height)
    }

    var hitBox: CGRect { frame.insetBy(dx: 5 * scale, dy: 6 * scale) }

    /// Convert a point in a right-facing 96 px tile to the scene's top-down coordinates.
    func scenePoint(for pixel: CGPoint) -> CGPoint {
        let local = CGPoint(x: (pixel.x - 48) * scale * stretch.width / 2,
                            y: (86 - pixel.y) * scale * stretch.height / 2)
        let offset = local.applying(CGAffineTransform(scaleX: facingLeft ? -1 : 1, y: 1).rotated(by: tilt))
        return CGPoint(x: paws.x + offset.x, y: paws.y - offset.y)
    }
}

struct YarnBall: Equatable {
    static let restingX: CGFloat = 170.5
    var x: CGFloat = YarnBall.restingX
    var turn = 0
}

struct CatRoutineFrame {
    let pose: CatPose
    var placement: CatPlacement = .cushion
    var ball = YarnBall()
    var inAir = false
    var sleepEffect: SleepEffect?
    var keyboardPass: CatKeyboardPass?
    var plush: PlushToy?

    var canInterrupt: Bool { !inAir && plush?.held != true }
}

struct CatKeyboardPass {
    let keyLight: Int
    let pawDown: Bool
}

struct CatRoutine {
    private enum Spot: Equatable {
        case cushion, leftPillow, windowCorner, deskEdge, deskFar
        case floor(CGFloat), compact(CGFloat)

        static let floorEntry = Spot.floor(58)
        static let byShoes = Spot.floor(110)

        var paws: CGPoint {
            switch self {
            case .cushion: CatPlacement.cushion.paws
            case .leftPillow: CGPoint(x: 38, y: CatPlacement.cushion.paws.y)
            case .windowCorner: CGPoint(x: 67, y: 91.5)
            case .deskEdge: CGPoint(x: 125, y: 77)
            case .deskFar: CGPoint(x: 155.5, y: 77)
            case .floor(let x): CGPoint(x: x, y: PlushToy.floorY)
            case .compact(let x): CGPoint(x: x, y: CompactLayout.floorY)
            }
        }

        var atDesk: Bool { self == .deskEdge || self == .deskFar }
        var onFloor: Bool {
            switch self {
            case .floor, .compact: true
            default: false
            }
        }
        var scale: CGFloat {
            if case .compact = self { return CompactLayout.catScale }
            return onFloor ? PlushChase.scale : (atDesk ? 0.84 : 1)
        }
    }

    private enum Habit {
        case nap, stretch, wash, scratch, knead, look, explore, play, returnToCushion, visitKeyboard
        case rubLeg, playPlush, stroll
    }

    private enum Motion {
        case nap(Milliseconds, bubble: Bool), watchPlush(Milliseconds, facingLeft: Bool)
        case rouse, stretch, wash, scratch, knead, look, walk, stroll, jump, play, crossKeyboard
        case rub, pursue(PlushChase)
    }

    private enum Invitation: Equatable {
        case wash, yarn, plush, replayPlush, droppedPlush(PlushChase.Play), pillow(PillowSide)
    }

    private struct Beat {
        let motion: Motion
        let from: Spot
        let to: Spot
        let facingLeft: Bool

        var duration: Milliseconds {
            switch motion {
            case .nap(let duration, _): duration
            case .watchPlush(let duration, _): duration
            case .rouse: 470
            case .stretch: 1_600
            case .wash: Milliseconds(CatRoutine.washFrames.count) * CatRoutine.washFrameDuration
            case .scratch: Milliseconds(CatRoutine.scratchFrames.count) * CatRoutine.scratchFrameDuration
            case .knead: 3_520
            case .look: 3_900
            case .walk:
                from.onFloor ? max(430, Milliseconds(abs(from.paws.x - to.paws.x) * 22)) : (from.atDesk ? 1_150 : 860)
            case .stroll: CatRoutine.strollDuration
            case .jump: 1_020
            case .play: 4_200
            case .crossKeyboard: 1_550
            case .rub: 2_220
            case .pursue(let chase): chase.duration
            }
        }

        var moving: Bool {
            switch motion {
            case .walk, .stroll, .jump, .crossKeyboard, .rub, .pursue: true
            default: false
            }
        }

        var placement: CatPlacement {
            let left: Bool
            switch motion {
            case .walk, .stroll, .crossKeyboard: left = to.paws.x < from.paws.x
            case .jump: left = to.onFloor && to.paws.x < from.paws.x
            case .play, .rub: left = false
            case .watchPlush(_, let target): left = target
            case .pursue(let chase): left = chase.facingLeft
            default: left = facingLeft
            }
            return CatPlacement(paws: to.paws, scale: to.scale, facingLeft: left)
        }
    }

    private let firstContact: Milliseconds = 640
    private let secondContact: Milliseconds = 2_420
    private let rollDuration: Milliseconds = 760
    // Lower the paw, lick, lift and brush the cheek twice, then settle.
    private static let washFrames = [3, 0, 0, 1, 2, 2, 1, 0, 0, 1, 2, 2, 1, 3, 3]
    private static let washFrameDuration: Milliseconds = 210
    private static let scratchFrames = [0, 0, 2, 1, 2, 1, 2, 1, 2, 0, 1, 2, 1, 2, 1, 0, 3, 3]
    private static let scratchFrameDuration: Milliseconds = 115
    private static let kneadFrames = [1, 0, 0, 1, 2, 2, 1, 0, 1, 2, 2, 1, 0, 1, 2, 1]
    private static let strollDuration: Milliseconds = 1_080
    private static let firstStrollDelay: Milliseconds = 2_300
    private static let repeatStrollDelay: Milliseconds = 3_700

    private let chooseIndex: (Int) -> Int
    var coat: CatCoat = .orange
    private var mode = SceneMode.room
    private var spot = Spot.cushion
    private var facingLeft = false
    private var beats: [Beat] = []
    private var currentHabit: Habit?
    private var startedAt: Milliseconds = 0
    private var recent: [Habit] = []
    private var lastNapSpot: Spot?

    private var restUntil: Milliseconds = 0
    private var strollAt: Milliseconds?
    private var pausedAt: Milliseconds?
    private var invitation: Invitation?
    private var manualPlay = false
    private var toyX = PlushToy.homeX
    private var toss: PlushToss?
    private(set) var plushInHand: PlushToy?
    private var rubbedLeg = false
    private var playedWithPlush = false
    private var nextPlushPlay = PlushChase.Play.carry
    var invitedToPlay: Bool { invitation != nil || manualPlay || plushInHand != nil }
    private var floorY: CGFloat { mode == .cat ? CompactLayout.floorY : PlushToy.floorY }
    var restingPlush: PlushToy {
        .resting(at: toyX, floorY: floorY, facingLeft: mode == .cat ? toyX >= CompactLayout.size.width / 2 : nil)
    }

    init(chooseIndex: @escaping (Int) -> Int = { Int.random(in: 0..<$0) }) {
        self.chooseIndex = chooseIndex
    }

    mutating func reset(at now: Milliseconds, mode: SceneMode = .room) {
        self.mode = mode
        spot = mode == .cat ? .compact(CompactLayout.leftCatX) : .cushion
        facingLeft = false
        beats = []
        currentHabit = nil
        recent = []
        lastNapSpot = nil
        pausedAt = nil
        restUntil = now + (mode == .cat ? 1_800 : 4_300)
        scheduleStroll(at: now + Self.firstStrollDelay)
        invitation = nil
        manualPlay = false
        toyX = mode == .cat ? CompactLayout.rightToyX : PlushToy.homeX
        toss = nil
        plushInHand = nil
        rubbedLeg = false
        playedWithPlush = false
    }

    mutating func inviteToPlay() {
        if currentHabit == .play {
            manualPlay = true
        } else {
            invitation = .yarn
        }
    }

    mutating func inviteToWash() {
        if currentHabit == .wash {
            manualPlay = true
        } else {
            invitation = .wash
        }
    }

    mutating func inviteToPlush(at now: Milliseconds) {
        guard plushInHand == nil else { return }
        if currentHabit == .playPlush {
            if isReleasingPlush(at: now) { invitation = .replayPlush }
            manualPlay = true
            return
        }
        guard invitation != .plush else { return }
        tossPlush(at: now)
        invitation = .plush
    }

    private mutating func finishChase(_ chase: PlushChase, toyAt x: CGFloat) {
        toyX = x
        playedWithPlush = true
        nextPlushPlay = chase.play == .carry ? .wrestle : .carry
    }

    private func isReleasingPlush(at now: Milliseconds) -> Bool {
        guard case .pursue(let chase) = beats.first?.motion else { return false }
        return (pausedAt ?? now) - startedAt >= chase.dropsToyAt
    }

    private mutating func tossPlush(at now: Milliseconds) {
        let start = pausedAt ?? now
        let visibleX = toss?.frame(at: start).center.x ?? toyX
        let target = mode == .cat ? CompactLayout.otherToyPosition(from: visibleX) : (visibleX > 118 ? 88 : PlushToy.homeX)
        toss = PlushToss(origin: visibleX, destination: target, start: start, floorY: floorY)
        toyX = target
    }

    mutating func pickUpPlush(at now: Milliseconds) -> Bool {
        guard plushInHand == nil else { return false }
        let current = frame(at: now)
        guard let toy = current.plush, !toy.held else { return false }
        if currentHabit == .playPlush {
            guard isReleasingPlush(at: now), case .pursue(let chase) = beats.first?.motion else { return false }
            spot = mode == .cat ? .compact(chase.finalPaws) : .floor(chase.finalPaws)
            facingLeft = chase.facingLeft
            finishChase(chase, toyAt: toy.center.x)
            beats.removeAll()
            currentHabit = nil
        }
        toss = nil
        invitation = nil
        manualPlay = false
        plushInHand = toy
        return true
    }

    mutating func movePlush(to point: CGPoint) {
        guard let toy = plushInHand else { return }
        let x = min(mode.canvas.width - 8, max(8, point.x))
        let y = min(floorY - 3, max(5, point.y))
        let left = abs(x - toy.center.x) < 0.5 ? toy.facingLeft : x < toy.center.x
        plushInHand = PlushToy(center: CGPoint(x: x, y: y), angle: left ? 0.14 : -0.14, facingLeft: left)
    }

    mutating func dropPlush(at now: Milliseconds) {
        guard let toy = plushInHand else { return }
        let paws = frame(at: now).placement.paws
        let near = hypot(toy.center.x - paws.x, toy.center.y - paws.y) < 22
        plushInHand = nil
        toyX = toy.center.x
        toss = PlushToss(origin: toyX, destination: toyX, start: pausedAt ?? now, floorY: floorY, droppedToy: toy)
        invitation = .droppedPlush(near ? .wrestle : .carry)
    }

    mutating func cancelPlushDrag() { plushInHand = nil }

    mutating func inviteToPillow(_ side: PillowSide) {
        invitation = .pillow(side)
    }

    mutating func visitKeyboard(at now: Milliseconds, daylight: WindowPhase) -> Bool {
        guard beats.isEmpty, invitation == nil, plushInHand == nil else { return false }
        start(.visitKeyboard, at: now, daylight: daylight)
        return true
    }

    func frame(at now: Milliseconds) -> CatRoutineFrame {
        let time = pausedAt ?? now
        var elapsed = max(0, time - startedAt)
        for beat in beats {
            if elapsed < beat.duration { return placingPlush(in: sample(beat, at: elapsed), at: time) }
            elapsed -= beat.duration
        }
        let placement = beats.last?.placement ?? CatPlacement(paws: spot.paws, scale: spot.scale, facingLeft: facingLeft)
        return placingPlush(in: CatRoutineFrame(pose: .sit, placement: placement), at: time)
    }

    mutating func advance(at now: Milliseconds, paused: Bool, daylight: WindowPhase = .dusk)
    -> (frame: CatRoutineFrame, deadline: Milliseconds?) {
        if paused {
            if pausedAt == nil { pausedAt = now }
            return (frame(at: now), nil)
        }
        if let pausedAt {
            let pauseDuration = max(0, now - pausedAt)
            startedAt += pauseDuration
            restUntil += pauseDuration
            strollAt? += pauseDuration
            toss?.start += pauseDuration
            self.pausedAt = nil
        }
        if let toss, now >= toss.end { self.toss = nil }

        while let beat = beats.first, now >= startedAt + beat.duration {
            if case .pursue(let chase) = beat.motion {
                finishChase(chase, toyAt: chase.finalToy)
            }
            startedAt += beat.duration
            spot = beat.to
            facingLeft = beat.placement.facingLeft
            beats.removeFirst()
            if plushInHand != nil { beats.removeAll() }
            if beats.isEmpty {
                let finishedStroll = currentHabit == .stroll
                currentHabit = nil
                manualPlay = false
                if !finishedStroll {
                    let rest: [Milliseconds] = daylight == .night ? [8_000, 12_000, 15_000] : [5_600, 8_000, 11_000]
                    restUntil = now + rest[chooseIndex(rest.count)]
                }
                scheduleStroll(at: now + (finishedStroll ? Self.repeatStrollDelay : Self.firstStrollDelay))
            }
        }

        if let toy = plushInHand, beats.first?.moving != true {
            beats.removeAll()
            currentHabit = nil
            if abs(toy.center.x - spot.paws.x) > 2 { facingLeft = toy.center.x < spot.paws.x }
            let pose: CatPose = toy.center.y < spot.paws.y - 14 ? .gaze(1) : .hunt(0)
            let placement = CatPlacement(paws: spot.paws, scale: spot.scale, facingLeft: facingLeft)
            return (CatRoutineFrame(pose: pose, placement: placement, plush: toy), nil)
        }
        if let invitation, beats.first?.moving != true {
            let waking: Bool
            if case .nap = beats.first?.motion { waking = true } else { waking = false }
            switch invitation {
            case .wash:
                start(.wash, at: now, daylight: daylight, onRequest: true, waking: waking)
            case .yarn:
                start(.play, at: now, daylight: daylight, onRequest: true, waking: waking)
            case .droppedPlush(let play):
                start(.playPlush, at: now, daylight: daylight, onRequest: true, placedToyPlay: play)
            case .plush, .replayPlush:
                if invitation == .replayPlush { tossPlush(at: now) }
                start(.playPlush, at: now, daylight: daylight, onRequest: true, waking: waking)
            case .pillow(let side):
                start(.knead, at: now, daylight: daylight, onRequest: true, waking: waking, pillow: side)
            }
        } else if beats.isEmpty && now >= restUntil {
            start(chooseHabit(daylight: daylight), at: now, daylight: daylight)
        } else if beats.isEmpty, let strollAt, now >= strollAt {
            self.strollAt = nil
            if now + Self.strollDuration <= restUntil { start(.stroll, at: now, daylight: daylight) }
        }

        let tossDeadline = toss.map { min($0.end, now + 35) } ?? .max
        guard let beat = beats.first else { return (frame(at: now), min(restUntil, strollAt ?? .max, tossDeadline)) }
        let elapsed = now - startedAt
        let next = startedAt + nextSample(for: beat, after: elapsed)
        return (placingPlush(in: sample(beat, at: elapsed), at: now), min(next, tossDeadline))
    }

    private func placingPlush(in frame: CatRoutineFrame, at now: Milliseconds) -> CatRoutineFrame {
        var frame = frame
        if let plushInHand { frame.plush = plushInHand }
        else if frame.plush == nil { frame.plush = toss?.frame(at: now) ?? restingPlush }
        return frame
    }

    private mutating func scheduleStroll(at start: Milliseconds) {
        strollAt = start + Self.strollDuration <= restUntil ? start : nil
    }

    private func strollDestination() -> Spot {
        switch spot {
        case .cushion: return facingLeft ? .leftPillow : .windowCorner
        case .leftPillow, .windowCorner: return .cushion
        case .deskEdge: return .deskFar
        case .deskFar: return .deskEdge
        case .floor(let x), .compact(let x):
            let compact = mode == .cat
            let limits: ClosedRange<CGFloat> = compact ? 27...69 : 38...167
            let stride: CGFloat = compact ? 15 : 20
            let step = facingLeft ? -stride : stride
            let target = limits.contains(x + step) ? x + step : x - step
            return compact ? .compact(target) : .floor(target)
        }
    }

    private func chooseHabit(daylight: WindowPhase) -> Habit {
        let weights: [(Habit, Int)]
        if mode == .cat {
            if recent.isEmpty { return .stretch }
            if lastNapSpot == nil { return .nap }
            if !playedWithPlush { return .playPlush }
            weights = [(.nap, 4), (.wash, 5), (.scratch, 4), (.stretch, 3), (.explore, 5), (.playPlush, 5)]
        } else {
            if !spot.atDesk && !spot.onFloor && lastNapSpot == nil { return .nap }
            if !rubbedLeg { return .rubLeg }
            if spot.onFloor && !playedWithPlush { return .playPlush }
            if spot.onFloor {
                weights = [(.returnToCushion, 7), (.playPlush, 5), (.explore, 4), (.rubLeg, 3), (.wash, 2), (.scratch, 3)]
            } else if spot.atDesk {
                weights = [(.returnToCushion, 6), (.explore, 3), (.play, 4), (.wash, 3), (.stretch, 2), (.rubLeg, 2)]
            } else {
                weights = [(.nap, daylight == .night ? 7 : 3), (.knead, 4), (.wash, 4),
                           (.look, daylight == .dusk ? 6 : 4), (.stretch, 4), (.explore, daylight == .night ? 3 : 6),
                           (.rubLeg, 3), (.scratch, 4)]
            }
        }
        let eligible = weights.filter { !recent.contains($0.0) }
        var ticket = chooseIndex(eligible.reduce(0) { $0 + $1.1 })
        for (habit, weight) in eligible {
            if ticket < weight { return habit }
            ticket -= weight
        }
        return eligible[0].0
    }

    private mutating func start(
        _ habit: Habit, at now: Milliseconds, daylight: WindowPhase, onRequest: Bool = false,
        waking: Bool = false, pillow: PillowSide? = nil, placedToyPlay: PlushChase.Play? = nil
    ) {
        var plan: [Beat] = []
        func append(_ motion: Motion, to destination: Spot? = nil) {
            let from = plan.last?.to ?? spot
            let left = plan.last?.placement.facingLeft ?? facingLeft
            plan.append(Beat(motion: motion, from: from, to: destination ?? from, facingLeft: left))
        }
        func returnToCushion() {
            let position = plan.last?.to ?? spot
            if position == .deskFar { append(.walk, to: .deskEdge) }
            if position.onFloor && position != .floorEntry { append(.walk, to: .floorEntry) }
            if position.atDesk || position.onFloor { append(.jump, to: .cushion) }
        }
        func reachFloor() {
            if (plan.last?.to ?? spot).atDesk { returnToCushion() }
            if !(plan.last?.to ?? spot).onFloor { append(.jump, to: .floorEntry) }
        }

        switch habit {
        case .nap:
            let target: Spot
            if mode == .cat {
                target = .compact(restingPlush.facingLeft ? CompactLayout.leftCatX : CompactLayout.rightCatX)
            } else {
                target = lastNapSpot.map { $0 == .cushion ? Spot.windowCorner : .cushion } ?? spot
            }
            if spot != target { append(.walk, to: target) }
            let firstNap = lastNapSpot == nil
            let bubble = firstNap || chooseIndex(2) == 0
            let duration: Milliseconds = firstNap ? 10_400 : (daylight == .night ? 13_000 : 10_400)
            append(.nap(duration, bubble: bubble))
            append(.rouse)
            if mode == .cat { append(.stretch) }
            if firstNap { append(.scratch) }
            lastNapSpot = target
        case .stretch: append(.stretch)
        case .wash:
            if waking { append(.rouse) }
            append(.wash)
        case .scratch: append(.scratch)
        case .stroll: append(.stroll, to: strollDestination())
        case .knead:
            if let pillow {
                if waking { append(.rouse) }
                returnToCushion()
                let destination: Spot = pillow == .left ? .leftPillow : .windowCorner
                if (plan.last?.to ?? spot) != destination { append(.walk, to: destination) }
            }
            append(.knead)
        case .look:
            if spot == .cushion { append(.walk, to: .windowCorner) }
            append(.look)
        case .explore:
            if mode == .cat {
                let target = spot.paws.x < CompactLayout.size.width / 2 ? CompactLayout.rightCatX : CompactLayout.leftCatX
                append(.walk, to: .compact(target))
            } else if spot.onFloor { append(.walk, to: .floor(spot.paws.x < 105 ? 135 : 73)) }
            else if spot.atDesk { append(.walk, to: spot == .deskEdge ? .deskFar : .deskEdge) }
            else { append(.jump, to: .deskEdge) }
        case .play:
            if waking { append(.rouse) }
            if spot.onFloor { returnToCushion() }
            if !spot.atDesk { append(.jump, to: .deskEdge) }
            if spot != .deskFar { append(.walk, to: .deskFar) }
            append(.play)
        case .returnToCushion:
            returnToCushion()
        case .visitKeyboard:
            if spot.onFloor { returnToCushion() }
            if !spot.atDesk { append(.jump, to: .deskEdge) }
            append(.crossKeyboard, to: spot == .deskFar ? .deskEdge : .deskFar)
        case .rubLeg:
            reachFloor()
            if (plan.last?.to ?? spot) != .byShoes { append(.walk, to: .byShoes) }
            append(.rub)
            rubbedLeg = true
        case .playPlush:
            if waking { append(.rouse) }
            if mode == .room { reachFloor() }
            let compact = mode == .cat
            let chase: PlushChase
            // A manually placed mouse can rest too close to the border to circle behind it.
            let scale = compact ? CompactLayout.catScale : PlushChase.scale
            let margin = 24 * scale + PlushChase.catchReach(coat: coat, scale: scale)
            if placedToyPlay != nil || toyX < margin || toyX > mode.canvas.width - margin {
                let approachX = (plan.last?.to ?? spot).paws.x
                chase = PlushChase(droppedAt: toyX, from: approachX, mode: mode, play: placedToyPlay ?? nextPlushPlay, coat: coat)
            } else {
                chase = PlushChase(origin: toyX, destination: compact ? CompactLayout.otherToyPosition(from: toyX) : nil,
                                   floorY: floorY, catScale: scale, play: nextPlushPlay, coat: coat)
            }
            let approach = compact ? Spot.compact(chase.startPaws) : Spot.floor(chase.startPaws)
            if (plan.last?.to ?? spot) != approach { append(.walk, to: approach) }
            if compact || placedToyPlay != nil {
                let turns = (plan.last?.placement.facingLeft ?? facingLeft) != chase.facingLeft
                let tossRemaining = (toss?.end ?? now) - now - plan.reduce(0) { $0 + $1.duration }
                let wait = max(turns ? 180 : 0, tossRemaining)
                if wait > 0 { append(.watchPlush(wait, facingLeft: chase.facingLeft)) }
            }
            let finish = compact ? Spot.compact(chase.finalPaws) : Spot.floor(chase.finalPaws)
            append(.pursue(chase), to: finish)
        }

        beats = plan
        currentHabit = habit
        if habit != .stroll { recent = Array((recent + [habit]).suffix(2)) }
        startedAt = now
        strollAt = nil
        invitation = nil
        manualPlay = onRequest
    }

    private func sample(_ beat: Beat, at elapsed: Milliseconds) -> CatRoutineFrame {
        switch beat.motion {
        case .nap(_, let bubble):
            return CatSleep.frame(at: elapsed, placement: beat.placement, showsBubble: bubble)
        case .watchPlush(_, let facingLeft):
            var placement = beat.placement
            if facingLeft != beat.facingLeft {
                let turn = unit(elapsed, length: 180)
                placement.facingLeft = turn < 0.5 ? beat.facingLeft : facingLeft
                placement.stretch.width = 1 - 0.16 * sin(.pi * turn)
            }
            return CatRoutineFrame(pose: .gaze(0), placement: placement)
        case .rouse:
            return CatRoutineFrame(pose: elapsed < 160 ? .between(.stir) : .wake, placement: beat.placement)
        case .stretch:
            let pose: CatPose
            switch elapsed {
            case ..<170: pose = .between(.release)
            case ..<960: pose = .stretch
            case ..<1_160: pose = .between(.release)
            default: pose = .rise
            }
            var placement = beat.placement
            let reach = smooth(unit(elapsed, length: 240)) * (1 - smooth(unit(elapsed - 900, length: 350)))
            placement.stretch = CGSize(width: 1 + 0.047 * reach, height: 1 - 0.025 * reach)
            return CatRoutineFrame(pose: pose, placement: placement)
        case .wash:
            let tile = Self.washFrames[Int(elapsed / Self.washFrameDuration)]
            return CatRoutineFrame(pose: .wash(tile), placement: beat.placement)
        case .scratch:
            let tile = Self.scratchFrames[Int(elapsed / Self.scratchFrameDuration)]
            var placement = beat.placement
            placement.tilt = tile == 1 ? -0.025 : 0
            placement.stretch.height = tile == 1 ? 0.984 : 1
            return CatRoutineFrame(pose: .scratch(tile), placement: placement)
        case .knead:
            return CatRoutineFrame(pose: .knead(Self.kneadFrames[Int(elapsed / 220)]), placement: beat.placement)
        case .look:
            let pose = elapsed < 380 || elapsed >= 3_620 ? 0 : (elapsed < 960 || elapsed >= 3_140 ? 1 : 2)
            return CatRoutineFrame(pose: .gaze(pose), placement: beat.placement)
        case .jump:
            return jump(beat, elapsed: elapsed)
        case .walk, .stroll:
            return walk(beat, elapsed: elapsed)
        case .play:
            return play(elapsed: elapsed)
        case .crossKeyboard:
            var frame = walk(beat, elapsed: elapsed)
            let leftward = beat.from == .deskFar
            let contact = elapsed - (leftward ? 650 : 200)
            let stepping = (0..<620).contains(contact) && contact % 170 < 115
            let step = stepping ? Int(contact / 170) % 3 : 0
            let light = stepping ? (leftward ? 3 - step : 1 + step) : 0
            frame.keyboardPass = CatKeyboardPass(keyLight: light, pawDown: contact >= 0)
            return frame
        case .rub:
            let phase = unit(elapsed, length: beat.duration)
            let lean = smooth(unit(elapsed - 200, length: 440)) * (1 - smooth(unit(elapsed - 1_440, length: 730)))
            let cheek = sin(phase * .pi) * 0.035
            let tile = elapsed < 410 ? 0 : (elapsed < 1_450 ? 1 : (elapsed < 2_020 ? 2 : 0))
            let turn = smooth(unit(elapsed, length: 230))
            let width = beat.facingLeft ? 1 - 0.20 * sin(.pi * turn) : 1
            let placement = CatPlacement(paws: CGPoint(x: beat.to.paws.x + 4.5 * lean, y: PlushToy.floorY),
                                         scale: beat.to.scale, facingLeft: beat.facingLeft && turn < 0.5,
                                         stretch: CGSize(width: width, height: 1 + cheek), tilt: 0.035 * lean)
            return CatRoutineFrame(pose: .rub(tile), placement: placement)
        case .pursue(let chase):
            return chase.frame(at: elapsed, contacts: coat.plushContacts)
        }
    }

    private func jump(_ beat: Beat, elapsed: Milliseconds) -> CatRoutineFrame {
        let origin = beat.from.paws
        let destination = beat.to.paws
        let reverse = destination.x < origin.x
        let toOrFromFloor = beat.from.onFloor || beat.to.onFloor
        let launch: Milliseconds = 220
        let landing: Milliseconds = 755
        let progress = unit(elapsed - launch, length: landing - launch)
        let skid = unit(elapsed - landing, length: 170)
        let flying = elapsed >= launch && elapsed < landing
        let pose: CatPose
        switch elapsed {
        case ..<100: pose = .between(.gather)
        case ..<launch: pose = .crouch
        case ..<(launch + 100): pose = .between(.takeOff)
        case ..<(landing - 115): pose = .leap
        case ..<landing: pose = .between(.prepareLanding)
        case ..<(landing + 120): pose = .land
        default: pose = .between(.settle)
        }
        let direction: CGFloat = reverse ? -1 : 1
        let skidDistance = min(1.8, abs(destination.x - origin.x) / 3)
        let travel = lerp(origin.x, destination.x - direction * skidDistance, progress)
            + direction * skidDistance * (1 - pow(1 - skid, 2))
        let y = lerp(origin.y, destination.y, progress) - (toOrFromFloor ? 36 : 99) * progress * (1 - progress)
        let coil = elapsed < launch ? smooth(unit(elapsed, length: 165)) : 0
        let recoil = elapsed >= landing ? sin(.pi * unit(elapsed - landing, length: 205)) : 0
        let speed = flying ? sin(.pi * progress) : 0
        let tilt = flying ? 0.19 * sin(2 * .pi * (0.68 * progress + 0.04)) * sin(.pi * progress) : 0
        let turn = reverse && !beat.placement.facingLeft ? smooth(unit(elapsed - 888, length: 132)) : 0
        let preparationTurn = beat.facingLeft != reverse ? unit(elapsed, length: 190) : 1
        let left = preparationTurn < 0.5 ? beat.facingLeft : (reverse && turn < 0.5)
        return CatRoutineFrame(
            pose: pose,
            placement: CatPlacement(
                paws: CGPoint(x: travel, y: y),
                scale: lerp(beat.from.scale, beat.to.scale, progress),
                facingLeft: left,
                stretch: CGSize(width: 1 + 0.04 * coil + 0.075 * speed + 0.075 * recoil
                                - 0.2 * sin(.pi * turn) - 0.12 * sin(.pi * preparationTurn),
                                height: 1 - 0.09 * coil + 0.035 * speed - 0.09 * recoil),
                tilt: tilt
            ),
            inAir: flying
        )
    }

    private func walk(_ beat: Beat, elapsed: Milliseconds) -> CatRoutineFrame {
        let origin = beat.from.paws
        let destination = beat.to.paws
        let reverse = destination.x < origin.x
        let turns = reverse != beat.facingLeft
        let turnTime: Milliseconds = turns ? 180 : 0
        let time = max(0, elapsed - turnTime)
        let progress = unit(time, length: beat.duration - turnTime)
        let travel = 0.62 * progress + 0.38 * smooth(progress)
        let stepDuration: Milliseconds = if case .stroll = beat.motion { 155 } else { 117 }
        let gait = Int(time / stepDuration) % 4
        let strideDuration = stepDuration * 4
        let turn = unit(elapsed, length: max(1, turnTime))
        let pose: CatPose = elapsed < turnTime ? .step(1) : .step(gait)
        return CatRoutineFrame(
            pose: pose,
            placement: CatPlacement(
                paws: CGPoint(x: lerp(origin.x, destination.x, travel), y: origin.y),
                scale: beat.to.scale,
                facingLeft: turn >= 0.5 ? reverse : beat.facingLeft,
                stretch: CGSize(width: turns ? 1 - 0.16 * sin(.pi * turn) : 1,
                                height: 1 + 0.021 * sin(4 * .pi * CGFloat(time % strideDuration) / CGFloat(strideDuration)))
            )
        )
    }

    private func play(elapsed: Milliseconds) -> CatRoutineFrame {
        let rightDesk = Spot.deskFar.paws
        let push = 1 - pow(1 - unit(elapsed - firstContact, length: rollDuration), 3)
        let pull = 1 - pow(1 - unit(elapsed - secondContact, length: rollDuration), 3)
        let offset = (push - pull) * 4.5
        let forward = smooth(unit(elapsed - 1_080, length: 430))
        let back = smooth(unit(elapsed - 2_900, length: 590))
        let contact = elapsed < 1_550 ? firstContact : secondContact
        let age = elapsed - contact
        let pose: CatPose
        switch age {
        case -65..<130: pose = .bat
        case -250..<(-65), 130..<310: pose = .between(.reach)
        default: pose = .step(1)
        }
        let paw = smooth(unit(age + 220, length: 230)) * (1 - smooth(unit(age - 60, length: 250)))
        return CatRoutineFrame(
            pose: pose,
            placement: CatPlacement(paws: CGPoint(x: rightDesk.x + 3.1 * (forward - back) + 0.8 * paw, y: rightDesk.y),
                                    scale: 0.84, stretch: CGSize(width: 1 + 0.025 * paw, height: 1 - 0.015 * paw)),
            ball: YarnBall(x: YarnBall.restingX + offset, turn: Int((offset * 1.65).rounded()) % 4)
        )
    }

    private func nextSample(for beat: Beat, after elapsed: Milliseconds) -> Milliseconds {
        switch beat.motion {
        case .nap(_, let bubble):
            return CatSleep.nextSample(after: elapsed, before: beat.duration, showsBubble: bubble)
        case .watchPlush(_, let facingLeft):
            return facingLeft != beat.facingLeft && elapsed < 180 ? min(beat.duration, elapsed + 35) : beat.duration
        case .rouse:
            return elapsed < 160 ? 160 : beat.duration
        case .stretch:
            if (280..<900).contains(elapsed) { return 900 }
            return min(beat.duration, elapsed + 40)
        case .wash:
            let step = Self.washFrameDuration
            return min(beat.duration, (elapsed / step + 1) * step)
        case .knead:
            return min(beat.duration, (elapsed / 220 + 1) * 220)
        case .scratch:
            let step = Self.scratchFrameDuration
            return min(beat.duration, (elapsed / step + 1) * step)
        case .look:
            return ([380, 960, 3_140, 3_620] as [Milliseconds]).first { $0 > elapsed } ?? beat.duration
        case .walk, .stroll, .crossKeyboard: return min(beat.duration, elapsed + 35)
        case .rub, .pursue: return min(beat.duration, elapsed + 34)
        case .jump:
            let beats: [Milliseconds] = [100, 220, 320, 640, 755, 875]
            return min(beats.first { $0 > elapsed } ?? beat.duration, elapsed + 30)
        case .play: return nextPlaySample(elapsed, until: beat.duration)
        }
    }

    private func nextPlaySample(_ elapsed: Milliseconds, until end: Milliseconds) -> Milliseconds {
        var next = end
        let changes: [Milliseconds] = [firstContact, secondContact].flatMap { contact -> [Milliseconds] in
            [contact - 250, contact - 65, contact, contact + 130, contact + 310, contact + rollDuration]
        } + [1_080, 1_510, 2_900, 3_490]
        for change in changes where change > elapsed { next = min(next, change) }
        if (firstContact - 250..<1_510).contains(elapsed) || (secondContact - 250..<3_490).contains(elapsed) {
            next = min(next, elapsed + 36)
        }
        return next
    }

    private func lerp(_ a: CGFloat, _ b: CGFloat, _ progress: CGFloat) -> CGFloat {
        a + (b - a) * progress
    }

    private func unit(_ elapsed: Milliseconds, length: Milliseconds) -> CGFloat {
        min(1, max(0, CGFloat(elapsed) / CGFloat(length)))
    }

    private func smooth(_ progress: CGFloat) -> CGFloat {
        progress * progress * (3 - 2 * progress)
    }
}
