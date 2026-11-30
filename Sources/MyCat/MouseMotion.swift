import CoreGraphics

enum MouseGrip: Hashable {
    case resting, forward, back, click
}

struct MiniPointer: Equatable {
    let point: CGPoint
    let opacity: Float
}

struct MouseMotionFrame {
    let pose: PersonPose
    let pointer: MiniPointer?
    let pressed: Bool
    let deadline: Milliseconds
}

struct MouseMotion {
    private struct Travel {
        let from: CGPoint
        let to: CGPoint
        let start: Milliseconds
        let end: Milliseconds

        func sample(at now: Milliseconds) -> CGPoint {
            let t = MouseMotion.ease(Double(now - start) / Double(end - start))
            return CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t)
        }
    }

    private static let waypoints = [CGPoint(x: 0.58, y: 0.46), CGPoint(x: 0.71, y: 0.65),
                                    CGPoint(x: 0.32, y: 0.56), CGPoint(x: 0.43, y: 0.34),
                                    CGPoint(x: 0.2, y: 0.53)]

    private var reachStart: Milliseconds?
    private var entry = 0.0
    private var holdUntil: Milliseconds = 0
    private var retractFor: Milliseconds = 320
    private var clickAt: Milliseconds?
    private var parked = CGPoint(x: 0.25, y: 0.58)
    private var travel: Travel?
    private var nextWaypoint = 0
    private(set) var manual = false

    private var timeToReach: Milliseconds { max(60, Milliseconds(245 * (1 - entry))) }
    private var end: Milliseconds { holdUntil + retractFor }

    mutating func engage(at now: Milliseconds, click: Bool, manual: Bool = false) {
        let alreadyActive = reachStart != nil && now < end
        if !alreadyActive || now >= holdUntil {
            entry = amount(at: now)
            reachStart = now
        }
        self.manual = manual || (alreadyActive && self.manual)
        holdUntil = now + (manual ? 690 : 610)
        retractFor = 320
        let ready = (reachStart ?? now) + timeToReach

        if click {
            clickAt = max(now, ready) + 35
        } else {
            let from = travel?.sample(at: now) ?? parked
            let to = Self.waypoints[nextWaypoint]
            nextWaypoint = (nextWaypoint + 1) % Self.waypoints.count
            let start = max(now, ready - 50)
            travel = Travel(from: from, to: to, start: start, end: start + 185)
        }
    }

    /// A typing pulse can take over once the wrist has returned to the resting pose.
    mutating func giveWayToTyping(at now: Milliseconds) -> Milliseconds {
        guard reachStart != nil, now < end else { return now }
        guard amount(at: now) >= 0.14 else {
            reset()
            return now
        }
        if now < holdUntil {
            holdUntil = now
            retractFor = 175
            clickAt = nil
        }
        return end
    }

    mutating func reset() {
        if let travel { parked = travel.to }
        travel = nil
        reachStart = nil
        clickAt = nil
        manual = false
    }

    func upcomingStart(after now: Milliseconds) -> Milliseconds? {
        guard let reachStart, now < reachStart else { return nil }
        return reachStart
    }

    func frame(at now: Milliseconds) -> MouseMotionFrame? {
        guard let reachStart, now >= reachStart, now < end else { return nil }
        let ready = reachStart + timeToReach
        let click = clickAt.map { ($0..<($0 + 125)).contains(now) } ?? false
        let level = amount(at: now)
        let position = Int((level * 7).rounded())
        let glide = travel.map { ($0.start..<$0.end).contains(now) } ?? false
        let pose: PersonPose
        switch position {
        case 0: pose = .sit
        case 7:
            if click { pose = .holdingMouse(.click) }
            else if glide, let travel {
                pose = .holdingMouse(travel.to.x > travel.from.x ? .forward : .back)
            } else { pose = .holdingMouse(.resting) }
        default: pose = .reachingMouse(position)
        }

        var next = now >= holdUntil ? min(end, now + 31) : holdUntil
        if now < ready { next = min(next, ready, now + 31) }
        if let travel, now < travel.end {
            next = min(next, now < travel.start ? travel.start : min(travel.end, now + 30))
        }
        if let clickAt, now < clickAt + 125 {
            next = min(next, now < clickAt ? clickAt : clickAt + 125)
        }
        let opacity = min(1, max(0, (level - 0.47) / 0.35))
        let arrow = opacity > 0 ? MiniPointer(point: travel?.sample(at: now) ?? parked, opacity: Float(opacity)) : nil
        return MouseMotionFrame(pose: pose, pointer: arrow, pressed: click, deadline: next)
    }

    private func amount(at now: Milliseconds) -> Double {
        guard let reachStart, now < end else { return 0 }
        let entered = Self.ease(Double(min(now, holdUntil) - reachStart) / Double(timeToReach))
        let released = Self.ease(Double(now - holdUntil) / Double(retractFor))
        return (entry + (1 - entry) * entered) * (1 - released)
    }

    private static func ease(_ progress: Double) -> Double {
        let t = min(1, max(0, progress))
        return t * t * (3 - 2 * t)
    }
}
