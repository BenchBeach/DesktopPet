import Carbon
import CoreGraphics

enum ActivityPulse: Equatable {
    case typing, pointer, click
}

struct DesktopActivity: Equatable {
    let pulse: ActivityPulse?
    let idle: Bool
    let protected: Bool
}

struct ActivityCounters: Equatable {
    let keys: UInt32
    let movement: UInt64
    let clicks: UInt64

    static func reading() -> ActivityCounters? {
        guard !IsSecureEventInputEnabled() else { return nil }
        func count(_ type: CGEventType) -> UInt32 {
            CGEventSource.counterForEventType(.combinedSessionState, eventType: type)
        }
        return ActivityCounters(
            keys: count(.keyDown),
            movement: UInt64(count(.mouseMoved)) + UInt64(count(.scrollWheel)) + UInt64(count(.leftMouseDragged)),
            clicks: UInt64(count(.leftMouseDown)) + UInt64(count(.rightMouseDown)) + UInt64(count(.otherMouseDown))
        )
    }
}

struct ActivitySampler {
    private var lastCounters: ActivityCounters?
    private var lastActiveAt: Milliseconds = 0
    private(set) var deadline: Milliseconds?

    mutating func poll(
        at now: Milliseconds, enabled: Bool, read: () -> ActivityCounters? = ActivityCounters.reading
    ) -> DesktopActivity? {
        if !enabled {
            lastCounters = nil
            deadline = nil
            return nil
        }
        if let deadline, now < deadline { return nil }
        guard let counts = read() else {
            lastCounters = nil
            deadline = now + 1_000
            return DesktopActivity(pulse: nil, idle: true, protected: true)
        }

        defer { lastCounters = counts }
        guard let previous = lastCounters else {
            lastActiveAt = now
            deadline = now + 220
            return DesktopActivity(pulse: nil, idle: false, protected: false)
        }

        let pulse: ActivityPulse?
        if counts.keys > previous.keys { pulse = .typing }
        else if counts.clicks > previous.clicks { pulse = .click }
        else if counts.movement > previous.movement { pulse = .pointer }
        else { pulse = nil }

        if pulse != nil { lastActiveAt = now }
        let idleFor = now - lastActiveAt
        deadline = now + (idleFor >= 12_000 ? 420 : 220)
        return DesktopActivity(pulse: pulse, idle: idleFor >= 12_000, protected: false)
    }
}
