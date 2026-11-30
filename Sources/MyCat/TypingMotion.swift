struct TypingFrame {
    let pose: PersonPose
    let keyLight: Int
    let deadline: Milliseconds
    var strokeAt: Milliseconds?
}

struct TypingMotion {
    private let leanTime: Milliseconds = 270
    private var settleTime: Milliseconds = 330
    private let cadence: [Milliseconds] = [0, 70, 135, 220, 292, 355, 435]
    private let strokes: [Int] = [1, 0, 2, 0, 1, 0]
    private var startedAt: Milliseconds?
    private var initialLean = 0.0
    private var strikesUntil: Milliseconds = 0
    private var settleAt: Milliseconds = 0

    private var leadIn: Milliseconds { max(70, Milliseconds(Double(leanTime) * (1 - initialLean))) }

    mutating func press(at now: Milliseconds, manual: Bool = false) {
        if startedAt == nil || now >= settleAt {
            initialLean = lean(at: now)
            startedAt = now
            settleTime = 330
        }
        strikesUntil = now + (manual ? 650 : 360)
        settleAt = now + (manual ? 750 : 520)
    }

    mutating func giveWayToMouse(at now: Milliseconds) -> Milliseconds {
        if lean(at: now) < 0.14 {
            self = TypingMotion()
            return now
        }
        if now < settleAt {
            strikesUntil = now
            settleAt = now
            settleTime = 175
        }
        return settleAt + settleTime
    }

    func frame(at now: Milliseconds) -> TypingFrame? {
        guard let startedAt, now < settleAt + settleTime else { return nil }
        let ready = startedAt + leadIn
        if now >= ready && now < strikesUntil {
            let length = cadence[cadence.count - 1]
            let elapsed = (now - ready) % length
            let end = cadence.firstIndex { $0 > elapsed }!
            let stroke = strokes[end - 1]
            return TypingFrame(pose: .type(stroke), keyLight: stroke == 0 ? 0 : stroke + 1,
                               deadline: min(strikesUntil, now + cadence[end] - elapsed),
                               strokeAt: stroke == 0 ? nil : now - elapsed + cadence[end - 1])
        }

        let pose = Int((lean(at: now) * 5).rounded())
        let deadline: Milliseconds
        if now >= settleAt {
            deadline = min(settleAt + settleTime, now + 45)
        } else if now < ready {
            deadline = min(ready, now + 45)
        } else {
            deadline = settleAt
        }
        return TypingFrame(
            pose: pose == 0 ? .sit : (pose == 5 ? .type(0) : .lean(pose)),
            keyLight: 0, deadline: deadline
        )
    }

    private func lean(at now: Milliseconds) -> Double {
        guard let startedAt, now < settleAt + settleTime else { return 0 }
        let rise = ease(Double(min(now, settleAt) - startedAt) / Double(leadIn))
        let fall = ease(Double(now - settleAt) / Double(settleTime))
        return (initialLean + (1 - initialLean) * rise) * (1 - fall)
    }

    private func ease(_ progress: Double) -> Double {
        let t = min(1, max(0, progress))
        return t * t * (3 - 2 * t)
    }
}
