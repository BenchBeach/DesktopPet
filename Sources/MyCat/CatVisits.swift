import Foundation

enum CatGift: String, Codable {
    // The first two values also decode keepsakes saved by earlier releases.
    case leaf, receipt, feather, featherToy
}

/// A box can sit on either the cushion or the floor. Its coordinates are in scene units.
struct CatBox: Equatable, Codable {
    var x: CGFloat = 34
    var onCushion = false
    var inverted = false

    var feet: CGPoint { CGPoint(x: x, y: onCushion ? 91 : 114) }
    var rect: CGRect { CGRect(x: feet.x - 10, y: feet.y - 10, width: 20, height: 10) }

    mutating func move(to point: CGPoint) {
        onCushion = point.y < 96 && (18...84).contains(point.x)
        x = min(onCushion ? 70 : 170, max(onCushion ? 32 : 23, point.x.rounded()))
    }
}

extension WindowScene {
    func neighborRect(step: Int) -> CGRect {
        switch self {
        case .metropolis: CGRect(x: 5, y: 23.5, width: 22, height: 21.5)
        case .neighborhood: CGRect(x: 5, y: 26, width: 22, height: 21.5)
        case .countryside: CGRect(x: 14 + CGFloat(step) * 1.55, y: 47, width: 11, height: 5)
        }
    }
}

struct CatMementos: Equatable, Codable {
    var gift: CatGift?
    var compactGiftX: CGFloat?
    var box = CatBox()
    var firstVisit: [String: Int] = [:]
    var lastVisit: [String: Int] = [:]
}

enum CatVisit: Equatable {
    case gift, receiveFeather(CGPoint), featherPlay, finishWork, box, nuzzle(CGPoint), neighbor
}

struct VisitFrame: Equatable {
    var cat: CatSpriteFrame?
    var box: CatBox?
    var concealment: CGFloat = 0
    var boxTilt: CGFloat = 0
    var underBox: Bool { concealment > 0.5 }
    var gift: CatGift?
    var giftCenter: CGPoint?
    var featherAction: SceneAction?
    var birdCenter: CGPoint?
    var birdLeft = false
    var wingUp = false
    var wandVisible = false
    var giftAngle: CGFloat = 0
    var giftOpacity: CGFloat = 1
    var neighborStep: Int?
    var neighborOffset: CGFloat = 0
    var neighborLeft = false
    var headphoneTravel: CGFloat?
    var screenFade: CGFloat = 0
    var darkScreen: Bool { screenFade >= 0.98 }
    var walkingPerson: Int?
    var walkingX: CGFloat = 0
    var walkingLift: CGFloat = 0
    var walkingOpacity: CGFloat = 0
    var returning = false
    var personLeaving: CGFloat = 0
    var nightShade: CGFloat = 0
}

struct CatVisits {
    private struct Encounter {
        let kind: CatVisit
        var start: Milliseconds
        let origin: CatPlacement
        var follow: CGFloat = 0
        var followFrom: CGFloat = 0
        var followAt: Milliseconds = 0
        var reversedAt: Milliseconds?
        var priorPose: CatPose = .sit
        var resume: CatSpriteFrame?
        var departure: (age: Milliseconds, offset: CGFloat)?

        func following(at time: Milliseconds) -> CGFloat {
            let t = min(1, max(0, CGFloat(time - followAt) / 360))
            return followFrom + (follow - followFrom) * t * t * (3 - 2 * t)
        }
    }

    var mementos: CatMementos
    private(set) var scenery = WindowScene.neighborhood
    var day = 0
    private var encounter: Encounter?
    private var requested: CatVisit?
    private var suspendedAt: Milliseconds?
    private var bedside: Encounter?
    private static let cushionEdge = CGPoint(x: 77, y: 90)
    private static let hangingFeather = CGPoint(x: 85, y: 86)
    private static let giftMouthOffset = CGPoint(x: 15.5, y: -12)
    private static let bedtime: Milliseconds = 12_000
    private var hover: (point: CGPoint, due: Milliseconds)?
    private var nextGift: Milliseconds = 0
    private var neighborDue: Milliseconds = 0
    private(set) var finishing = false
    var returningToDesk: Bool { encounter?.reversedAt != nil }
    var hasInvitation: Bool { requested != nil }
    var watchingNeighbor: Bool { encounter?.kind == .neighbor }
    var busy: Bool { encounter != nil || requested != nil }
    private(set) var deadline: Milliseconds?

    init(mementos: CatMementos = CatMementos()) { self.mementos = mementos }

    mutating func reset(at now: Milliseconds, keepRest: Bool = false) {
        encounter = nil
        requested = nil
        suspendedAt = nil
        if !keepRest { bedside = nil }
        hover = nil
        finishing = keepRest && finishing
        nextGift = now + 65_000
        neighborDue = now + 60_000
        deadline = nil
    }

    mutating func visibility(_ visible: Bool, at now: Milliseconds) {
        hover = nil
        if !visible { suspendedAt = now; return }
        if let paused = suspendedAt {
            let delay = now - paused
            encounter?.start += delay
            encounter?.followAt += delay
            deadline = deadline.map { $0 + delay }
            nextGift += delay
            neighborDue += delay
        }
        suspendedAt = nil
    }

    /// Menu tracking or a long main-thread stall may consume an entire visit between draws.
    /// Keep natural elapsed time for minor jitter, and show the missed action when drawing resumes.
    mutating func accountForLateDraw(at now: Milliseconds) {
        guard suspendedAt == nil, encounter != nil, let due = deadline, now > due + 300 else { return }
        let delay = now - due
        encounter?.start += delay
        encounter?.followAt += delay
        deadline = now
    }

    mutating func bringGiftInside(at now: Milliseconds) {
        guard let active = encounter, active.kind == .gift,
              (suspendedAt ?? now) - active.start >= 4_420 else { return }
        mementos.gift = .feather
        let sign: CGFloat = active.origin.paws.x < 48 ? 1 : -1
        mementos.compactGiftX = active.origin.paws.x - sign * Self.giftMouthOffset.x * active.origin.scale
    }

    var hasFeather: Bool { mementos.gift == .feather || mementos.gift == .featherToy }

    var giftMenuEnabled: Bool {
        if encounter?.kind == .gift { return mementos.gift == .feather }
        return !busy && !finishing
    }

    var giftMenuTitle: String {
        if encounter?.kind == .gift && !hasFeather { return "猫正在追羽毛…" }
        return switch mementos.gift {
        case .feather: "收下猫送的羽毛"
        case .featherToy: "和猫玩羽毛"
        default: "陪猫看小鸟"
        }
    }

    mutating func useFeather(mode: SceneMode, current: VisitFrame) {
        switch mementos.gift {
        case .feather:
            guard let center = current.giftCenter, current.featherAction == .useFeather else { return }
            if encounter?.kind == .gift { encounter = nil }
            mementos.gift = .featherToy
            mementos.compactGiftX = nil
            request(.receiveFeather(center))
        case .featherToy:
            if !busy { request(.featherPlay) }
        default:
            if mode == .cat { request(.gift) }
        }
    }

    mutating func returnToDesk(at now: Milliseconds) {
        guard var active = encounter ?? bedside, active.reversedAt == nil else { return }
        active.reversedAt = encounter == nil ? Self.bedtime : min(Self.bedtime, now - active.start)
        active.start = now
        deadline = now
        encounter = active
    }

    mutating func setScenery(_ scene: WindowScene) {
        guard scene != scenery else { return }
        scenery = scene
        if encounter?.kind == .neighbor { encounter = nil }
        if requested == .neighbor { requested = nil }
    }

    mutating func request(_ kind: CatVisit) {
        guard !finishing, encounter?.kind != kind else { return }
        requested = kind
        hover = nil
    }

    mutating func placeBox(_ point: CGPoint?, from current: VisitFrame, at now: Milliseconds) {
        if let point { mementos.box.move(to: point) } else { mementos.box.inverted.toggle() }
        if let active = encounter, active.kind == .box, let cat = current.cat {
            let resume = active.resume ?? CatSpriteFrame(pose: active.priorPose, placement: active.origin)
            encounter = Encounter(kind: .box, start: now, origin: cat.placement, priorPose: cat.pose, resume: resume)
        } else { request(.box) }
    }

    private func nearHead(_ point: CGPoint, of cat: CatPlacement) -> Bool {
        let head = CGPoint(x: cat.paws.x + (cat.facingLeft ? -9 : 9) * cat.scale,
                           y: cat.paws.y - 21 * cat.scale)
        return abs(point.x - head.x) <= 13 * cat.scale && abs(point.y - head.y) <= 11 * cat.scale
    }

    mutating func pointer(_ point: CGPoint?, near cat: CatPlacement, at now: Milliseconds) -> Bool {
        guard let point, !finishing else {
            let armed = hover != nil
            hover = nil
            return armed
        }
        if let active = encounter, case .nuzzle(let target) = active.kind {
            let delta = point.x - target.x
            if (3...15).contains(abs(delta)), abs(point.y - target.y) < 8 {
                let target = min(5, max(-5, delta))
                if target != active.follow {
                    encounter?.followFrom = active.following(at: now)
                    encounter?.followAt = now
                    encounter?.follow = target
                }
            }
            return false
        }
        guard !busy, nearHead(point, of: cat) else {
            let armed = hover != nil
            hover = nil
            return armed
        }
        if let hover, hypot(point.x - hover.point.x, point.y - hover.point.y) < 2 { return false }
        hover = (point, now + 850)
        return true
    }

    mutating func advance(at now: Milliseconds, mode: SceneMode, quiet: Bool, ready: Bool,
                          daylight: WindowPhase, cat: CatPlacement, pose priorPose: CatPose) -> VisitFrame {
        let inRoom = mode == .room
        let compactGift = mementos.compactGiftX.map { CGPoint(x: $0, y: CompactLayout.floorY - 2) }
        var frame = VisitFrame(box: inRoom ? mementos.box : nil)
        switch mementos.gift {
        case .feather:
            frame.gift = .feather
            frame.giftCenter = inRoom ? Self.cushionEdge : compactGift
        case .featherToy where inRoom:
            frame.gift = .featherToy
            frame.giftCenter = Self.hangingFeather
            frame.wandVisible = true
        default: break
        }
        if frame.giftCenter != nil && !busy && !finishing { frame.featherAction = .useFeather }
        deadline = nil
        if encounter == nil, !finishing {
            if let hover, now >= hover.due {
                self.hover = nil
                if ready && nearHead(hover.point, of: cat) { requested = .nuzzle(hover.point) }
            }
            if !quiet, ready, requested == nil {
                if !inRoom && !hasFeather && now >= nextGift { requested = .gift }
                if inRoom, now >= neighborDue, mementos.lastVisit[scenery.rawValue] != day,
                   scenery == .countryside || daylight == .dusk || daylight == .night { requested = .neighbor }
            }
            if ready, let kind = requested {
                encounter = Encounter(kind: kind, start: now, origin: cat, priorPose: priorPose)
                requested = nil
                switch kind {
                case .gift:
                    nextGift = now + 240_000
                case .finishWork: finishing = true
                case .neighbor:
                    if mementos.firstVisit[scenery.rawValue] == nil { mementos.firstVisit[scenery.rawValue] = day }
                    mementos.lastVisit[scenery.rawValue] = day
                default: break
                }
            }
        }
        guard let active = encounter else {
            if finishing { rest(&frame); return frame }
            if let hover { deadline = hover.due > now ? hover.due : nil }
            if !quiet {
                let ambient = inRoom ? neighborDue : nextGift
                if (inRoom || !hasFeather) && ambient > now { deadline = min(deadline ?? .max, ambient) }
            }
            return frame
        }

        let elapsed = max(0, now - active.start)
        frame.featherAction = nil
        let age = active.reversedAt.map { max(0, $0 - elapsed * 2) } ?? elapsed
        var origin = active.origin
        var paws = origin.paws
        var scale = origin.scale
        var left = origin.facingLeft
        var pose = CatPose.sit
        var shape = CGSize(width: 1, height: 1)
        let stride = Int(age / 145 % 4)
        func progress(_ start: Milliseconds, _ length: Milliseconds) -> CGFloat {
            let t = min(1, max(0, CGFloat(age - start) / CGFloat(length)))
            return t * t * (3 - 2 * t)
        }
        func travel(_ target: CGPoint, _ t: CGFloat, arc: CGFloat = 0, targetScale: CGFloat? = nil) {
            paws.x += (target.x - origin.paws.x) * t
            paws.y += (target.y - origin.paws.y) * t - sin(.pi * t) * arc
            scale += ((targetScale ?? scale) - scale) * t
            left = target.x < origin.paws.x
            pose = arc == 0 ? .step(stride) : .leap
        }

        let end: Milliseconds
        switch active.kind {
        case .gift:
            end = 9_600
            let sign: CGFloat = origin.paws.x < 48 ? 1 : -1
            let reach = Self.giftMouthOffset.x * scale
            let found = sign > 0 ? CGFloat(79) : 17
            let pickup = CGPoint(x: found - sign * reach, y: CompactLayout.floorY)
            let outbound = progress(1_650, 1_850)
            let homeward = progress(5_000, 2_250)
            travel(pickup, outbound - homeward)
            left = age < 4_700 ? sign < 0 : sign > 0
            let lowered = progress(7_300, 800)
            let ground = CompactLayout.floorY - 2
            let mouthY = paws.y + Self.giftMouthOffset.y * scale
            let turn = progress(4_420, 550)
            shape.width = 1 - 0.14 * sin(turn * .pi)
            let mouthX = paws.x + sign * reach * (1 - 2 * turn)
            // At release the feather and bird share one point on the flight path.
            let release: Milliseconds = 550
            func flight(_ time: Milliseconds) -> CGPoint {
                let t = min(1, CGFloat(time) / 2_200)
                return CGPoint(x: (sign > 0 ? 107 : -11) - sign * 118 * t,
                               y: 9 + 2 * sin(t * .pi * 2))
            }
            if age < 2_200 {
                frame.birdCenter = flight(age)
                frame.birdLeft = sign > 0
                frame.wingUp = (age / 140).isMultiple(of: 2)
            }
            let fall = progress(release, 1_650)
            let shed = flight(release)
            frame.gift = age >= release ? .feather : nil
            frame.giftAngle = (1 - fall) * sin(fall * .pi * 3) * 0.85
            frame.giftCenter = age < release ? nil : CGPoint(
                x: shed.x + (found - shed.x) * fall + sign * sin(fall * .pi * 3) * (1 - fall) * 9,
                y: shed.y + 2 + (ground - shed.y - 2) * fall
            )
            switch age {
            case ..<1_650: pose = .gaze(fall < 0.5 ? 0 : 1)
            case ..<3_500: pose = .step(stride)
            case ..<4_050: pose = .hunt(2)
            case ..<5_000: pose = .mouth(1)
            case ..<7_250:
                pose = .step(stride)
                paws.y -= abs(sin(homeward * .pi * 7)) * 0.6
            case ..<8_100: pose = .mouth(0)
            case ..<8_800: pose = .gaze(2)
            default: pose = .blink
            }
            if age >= 4_050 {
                let lift = progress(4_050, 370)
                frame.giftCenter = CGPoint(x: mouthX, y: ground + (mouthY - ground) * lift * (1 - lowered))
                if age >= 8_100 {
                    mementos.gift = .feather
                    mementos.compactGiftX = mouthX
                    frame.featherAction = .useFeather
                }
            }
        case .receiveFeather, .featherPlay:
            let offered: CGPoint? = if case .receiveFeather(let point) = active.kind { point } else { nil }
            let greeting: Milliseconds = offered == nil ? 0 : 1_600
            end = greeting + 4_600
            let towards: CGFloat = paws.x < mode.canvas.width / 2 ? 1 : -1
            let nose = CGPoint(x: paws.x + towards * 15 * scale, y: paws.y - 16 * scale)
            let hook = inRoom ? Self.hangingFeather : CGPoint(x: nose.x, y: max(6, nose.y - 14))
            if let offered, age < greeting {
                let t = progress(160, 1_250)
                frame.gift = .feather
                frame.giftCenter = CGPoint(x: offered.x + (hook.x - offered.x) * t,
                                           y: offered.y + (hook.y - offered.y) * t - 4 * sin(.pi * t))
                frame.wandVisible = t == 1
                left = offered.x < paws.x
                pose = age < 580 ? .gaze(2) : .pet(min(3, Int((age - 580) / 300)))
            } else {
                let near = progress(greeting, 950) - progress(greeting + 3_400, 1_200)
                let swat = sin(.pi * progress(greeting + 1_320, 620)) + sin(.pi * progress(greeting + 2_450, 640))
                frame.gift = .featherToy
                frame.wandVisible = true
                let arrival = offered != nil || inRoom ? 1 : progress(0, 350)
                frame.giftOpacity = inRoom ? 1 : arrival - progress(greeting + 4_000, 600)
                frame.giftCenter = CGPoint(x: hook.x + (nose.x - hook.x) * near + towards * swat * 6,
                                           y: hook.y + (nose.y - hook.y) * near - swat * 5)
                frame.giftAngle = towards * swat * 0.75
                left = towards < 0
                pose = swat > 0.12 ? .bat : .gaze(1)
                paws.x += towards * swat * 2 * scale
            }
        case .finishWork:
            end = Self.bedtime
            frame.returning = active.reversedAt != nil
            frame.headphoneTravel = age >= 850 ? progress(850, 1_200) : nil
            frame.screenFade = progress(1_900, 1_500)
            frame.personLeaving = progress(3_350, 240)
            frame.nightShade = progress(4_600, 4_800)
            let walk = progress(4_250, 2_650)
            if (3_350..<6_950).contains(age) {
                let footfall = max(0, age - 4_250)
                frame.walkingPerson = age < 3_680 ? 0 : [1, 2, 1, 3][Int(footfall / 165 % 4)]
                frame.walkingLift = abs(sin(CGFloat(footfall) * .pi / 330)) * 0.8
                frame.walkingOpacity = frame.personLeaving * (1 - progress(6_480, 440))
                frame.walkingX = walk * 85
            }
            travel(Self.chair, progress(6_700, 780), arc: 14, targetScale: 0.77)
            if age < 6_250 { pose = .gaze(age < 2_100 ? 0 : 2) }
            else if age < 6_700 { pose = .between(.gather) }
            else if age < 6_840 { pose = .between(.takeOff) }
            else if age >= 7_400 && age < 7_850 { pose = .land }
            else if age >= 7_850 && age < 10_250 { pose = .knead(Int(age / 300 % 3)) }
            else if age >= 10_250 { pose = age < 10_900 ? .crouch : .nap }
            if frame.returning && (6_250..<7_400).contains(age) { left.toggle() }
        case .box:
            let box = mementos.box
            let home = active.resume?.placement ?? origin
            func crossingTime(_ from: CatPlacement) -> Milliseconds {
                abs(from.paws.x - box.x) > 45 ? 3_000 : 1_250
            }
            let approach = crossingTime(origin)
            let inside = 850 + approach
            let exit = inside + 4_600
            let retreat = crossingTime(home)
            end = exit + retreat + 450
            if age >= exit {
                origin = home
                paws = origin.paws
                scale = origin.scale
            }
            let movement = age < exit ? progress(850, approach) : 1 - progress(exit, retreat)
            if crossingTime(origin) == 3_000 {
                // Descend to the rug, cross it on foot and hop the last few pixels over the rim.
                let side: CGFloat = origin.paws.x < box.x ? -1 : 1
                let nearEdge = box.x + side * 12
                let down = min(1, movement / 0.23)
                let across = min(1, max(0, (movement - 0.23) / 0.54))
                let up = max(0, (movement - 0.77) / 0.23)
                let floor = PlushToy.floorY
                paws.x = origin.paws.x + (nearEdge - origin.paws.x) * across + (box.x - nearEdge) * up
                paws.y = origin.paws.y + (floor - origin.paws.y) * down + (box.feet.y - floor) * up
                paws.y -= sin(.pi * down) * 5 + sin(.pi * up) * 8
                scale += (0.67 - scale) * down
                left = side > 0
                pose = across > 0 && across < 1 ? .step(stride) : .leap
            } else {
                travel(box.feet, movement, arc: 8, targetScale: 0.67)
            }
            if age < 600 { pose = .gaze(1) }
            else if age < 850 { pose = .crouch }
            else if age >= inside && age < exit {
                let tucked = progress(inside + 50, 650) - progress(exit - 800, 700)
                pose = age < inside + 250 ? .land : .crouch
                paws.y += tucked * 3
                frame.concealment = box.inverted ? tucked : 0
                let wiggle = sin(progress(inside + 950, 2_350) * .pi * 2) * 3 * tucked
                if box.inverted {
                    paws.x += wiggle
                    frame.box?.x += wiggle
                }
                frame.boxTilt = sin(progress(inside - 20, 620) * .pi * 2) * 0.055 + wiggle * 0.017
            } else if age >= exit {
                left.toggle()
                if age >= exit + retreat { pose = .land }
            }
        case .nuzzle(let point):
            end = 3_300
            let direction: CGFloat = point.x < paws.x ? -1 : 1
            let headOffset = direction * 9 * scale
            let dx = min(8, max(-8, point.x - headOffset - paws.x))
            let approach = progress(250, 650) - progress(2_450, 750)
            let chase = active.following(at: now) * (progress(650, 320) - progress(2_450, 750))
            let margin = 24 * scale
            paws.x = min(mode.canvas.width - margin, max(margin, paws.x + dx * approach + chase))
            paws.y += min(3, max(-3, point.y - (origin.paws.y - 21 * scale))) * approach
            left = direction < 0
            pose = age < 250 ? .gaze(0) : (age < 900 || age > 2_450 ? .step(stride) : .rub(1))
            let lean = (progress(850, 470) - progress(2_050, 420)) * 0.035
            shape = CGSize(width: 1 + lean, height: 1 - lean)
        case .neighbor:
            let familiar = mementos.firstVisit[scenery.rawValue].map { $0 < day } ?? false
            let entering = progress(400, 2_150)
            let leaving = progress(16_800, 2_600)
            if scenery == .countryside {
                let distance = 88 * (progress(350, 5_000) + progress(15_000, 4_500)) / 2
                frame.neighborOffset = -26 + distance
                frame.neighborStep = (entering < 1 || age < 5_350 || age > 15_000) ? Int(age / 200 % 2) : 0
            } else {
                frame.neighborOffset = -30 * (1 - entering + leaving)
                frame.neighborLeft = age >= 16_800
                if entering < 1 || leaving > 0 { frame.neighborStep = 2 + Int(age / 175 % 4) }
                else if familiar && (7_250..<8_650).contains(age) { frame.neighborStep = 1 }
                else { frame.neighborStep = (7_400..<8_050).contains(age) || (10_500..<10_900).contains(age) ? 6 : 0 }
            }
            pose = familiar && (5_900..<7_000).contains(age) ? .bat : .gaze(Int(age / 1_500 % 3))
            if let departure = active.departure {
                let t = progress(departure.age, 1_300)
                let destination: CGFloat = scenery == .countryside ? 62 : -30
                frame.neighborOffset = departure.offset + (destination - departure.offset) * t
                frame.neighborLeft = scenery != .countryside
                frame.neighborStep = scenery == .countryside ? Int(age / 200 % 2) : 2 + Int(age / 175 % 4)
                end = departure.age + 1_300
            } else {
                if requested != nil { encounter?.departure = (age, frame.neighborOffset) }
                end = 20_000
            }
            if !familiar && (5_900..<6_500).contains(age) { pose = .blink }
            left = paws.x > RoomLayout.glass.minX + scenery.neighborRect(step: 0).midX + frame.neighborOffset
        }

        // Pick up and put down the resident animation at the pose we interrupted.
        let closing = age > end - 350 && active.kind != .finishWork
        if age < 170 || closing {
            left = origin.facingLeft
            pose = closing ? (active.resume?.pose ?? active.priorPose) : active.priorPose
        } else if age < 400 && active.priorPose == .nap { pose = .wake }
        let finished = active.reversedAt == nil ? age >= end : age == 0
        if finished {
            encounter = nil
            if finishing && active.reversedAt == nil {
                bedside = active
                rest(&frame)
            } else {
                if active.reversedAt != nil { finishing = false; bedside = nil }
                frame.neighborStep = nil
                deadline = now + 1
            }
        } else {
            frame.cat = CatSpriteFrame(pose: pose, placement: CatPlacement(paws: paws, scale: scale,
                                                                          facingLeft: left, stretch: shape))
            if active.kind == .neighbor, encounter?.departure == nil, (5_400..<16_700).contains(age), scenery != .countryside || age < 15_000 {
                let nextPose = (age / 1_500 + 1) * 1_500
                let cues: [Milliseconds] = [5_900, 6_500, 7_000, 7_250, 7_400, 8_050, 8_650, 10_500, 10_900, 15_000, 16_700]
                deadline = active.start + min(nextPose, cues.first { $0 > age } ?? nextPose)
            } else { deadline = now + 40 }
        }
        return frame
    }

    private static let chair = CGPoint(x: 110, y: 91)

    private func rest(_ frame: inout VisitFrame) {
        frame.headphoneTravel = 1
        frame.screenFade = 1
        frame.personLeaving = 1
        frame.nightShade = 1
        frame.cat = CatSpriteFrame(pose: .nap, placement: CatPlacement(paws: Self.chair, scale: 0.77,
            facingLeft: (bedside?.origin.paws.x ?? 0) > Self.chair.x))
    }
}
