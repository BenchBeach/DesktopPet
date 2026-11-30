import Foundation

enum WindowPhase: CaseIterable {
    case night, morning, day, dusk
}

struct WindowLight: Equatable {
    let earlier: WindowPhase
    let later: WindowPhase
    let blend: Double

    static let dusk = WindowLight(earlier: .dusk, later: .dusk, blend: 0)

    static func reading(_ date: Date, calendar: Calendar = .autoupdatingCurrent) -> (light: WindowLight, next: Milliseconds) {
        let parts = calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
        let minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        let seconds = Double(parts.second ?? 0) + Double(parts.nanosecond ?? 0) / 1_000_000_000
        return (light(at: minute), max(1, Milliseconds(ceil((60 - seconds) * 1_000))))
    }

    private static func light(at minute: Int) -> WindowLight {
        let anchors: [(minute: Int, phase: WindowPhase)] = [
            (0, .night), (4 * 60 + 45, .night), (7 * 60, .morning), (9 * 60, .morning),
            (11 * 60, .day), (15 * 60 + 45, .day), (18 * 60, .dusk), (19 * 60, .dusk),
            (21 * 60, .night), (24 * 60, .night),
        ]
        let index = anchors.lastIndex { $0.minute <= minute }!
        let start = anchors[index]
        let end = anchors[index + 1]
        if start.phase == end.phase || minute == start.minute {
            return WindowLight(earlier: start.phase, later: start.phase, blend: 0)
        }
        let t = Double(minute - start.minute) / Double(end.minute - start.minute)
        return WindowLight(earlier: start.phase, later: end.phase, blend: t * t * (3 - 2 * t))
    }
}
