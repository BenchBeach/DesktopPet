import CoreGraphics

enum PillowSide: CaseIterable, Hashable {
    case left, right
}

enum PlantPlace: CaseIterable, Hashable {
    case sill, desk
}

enum DrawerRow: CaseIterable, Hashable {
    case top, middle, bottom
}

enum RoomProp: Hashable {
    case drawer(DrawerRow), pillow(PillowSide), plant(PlantPlace)

    static let all = DrawerRow.allCases.map(RoomProp.drawer)
        + PillowSide.allCases.map(RoomProp.pillow)
        + PlantPlace.allCases.map(RoomProp.plant)

    var area: CGRect {
        switch self {
        case .drawer(.top): CGRect(x: 166, y: 79, width: 16, height: 7.5)
        case .drawer(.middle): CGRect(x: 166, y: 87, width: 16, height: 8)
        case .drawer(.bottom): CGRect(x: 166, y: 95.5, width: 16, height: 9)
        case .pillow(.left): CGRect(x: 23, y: 76.5, width: 19, height: 14)
        case .pillow(.right): CGRect(x: 62, y: 76.5, width: 19, height: 14)
        case .plant(.sill): CGRect(x: 9.5, y: 58.5, width: 19.5, height: 17)
        case .plant(.desk): CGRect(x: 164.5, y: 43, width: 24.5, height: 33.5)
        }
    }

    func contains(_ point: CGPoint) -> Bool {
        if self == .plant(.desk), CGRect(x: 182, y: 73, width: 8, height: 27).contains(point) { return true }
        return area.contains(point)
    }

    func duration(surprise: Bool) -> Milliseconds {
        switch self {
        case .drawer: surprise ? 2_380 : 1_180
        case .pillow: surprise ? 2_400 : 510
        case .plant: surprise ? 3_050 : 760
        }
    }
}

struct RoomPropFrame: Equatable {
    let prop: RoomProp
    let age: Milliseconds
    let movement: CGFloat
    let surprise: Bool
}

struct RoomPropActivity {
    private struct Action {
        let start: Milliseconds
        let initial: CGFloat
        let surprise: Bool

        func movement(at now: Milliseconds, for prop: RoomProp) -> CGFloat {
            let elapsed = max(0, now - start)
            switch prop {
            case .drawer:
                let opening = interpolate(elapsed, duration: 190)
                let peak: CGFloat = surprise ? 1 : 0.61
                let closer = prop.duration(surprise: surprise) - 340
                return (initial + (peak - initial) * opening) * (1 - interpolate(elapsed - closer, duration: 340))
            case .pillow:
                if elapsed < 100 {
                    return initial + (1 - initial) * interpolate(elapsed, duration: 100)
                }
                let rebound = unit(elapsed - 100, duration: 390)
                return (1 - rebound) * cos(2 * .pi * 0.67 * rebound)
            case .plant:
                let t = unit(elapsed, duration: surprise ? 1_120 : 750)
                let swell = surprise ? 1.3 : 0.85
                return initial * (1 - t) + swell * pow(1 - t, 1.7) * sin(t * .pi * 4.0)
            }
        }

        private func unit(_ elapsed: Milliseconds, duration: Milliseconds) -> CGFloat {
            min(1, max(0, CGFloat(elapsed) / CGFloat(duration)))
        }

        private func interpolate(_ elapsed: Milliseconds, duration: Milliseconds) -> CGFloat {
            let t = unit(elapsed, duration: duration)
            return t * t * (3 - 2 * t)
        }
    }

    private struct Taps {
        var first: Milliseconds = 0
        var count = 0
        var action: Action?
    }

    private var interactions: [RoomProp: Taps] = [:]

    /// Returns true on the third tap on the same object within the short tap window.
    mutating func tap(_ prop: RoomProp, at now: Milliseconds) -> Bool {
        var state = interactions[prop] ?? Taps()
        if let current = state.action, current.surprise,
           now < current.start + prop.duration(surprise: true) { return false }

        if state.count == 0 || now - state.first > 1_800 {
            state.first = now
            state.count = 0
        }
        state.count += 1
        let surprise = state.count == 3
        let initial = state.action?.movement(at: now, for: prop) ?? 0
        state.action = Action(start: now, initial: initial, surprise: surprise)
        if surprise { state.count = 0 }
        interactions[prop] = state
        return surprise
    }

    func sample(at now: Milliseconds) -> (frames: [RoomPropFrame], next: Milliseconds?) {
        var frames: [RoomPropFrame] = []
        var next: Milliseconds?
        for prop in RoomProp.all {
            guard let action = interactions[prop]?.action else { continue }
            let end = action.start + prop.duration(surprise: action.surprise)
            guard now < end else { continue }
            frames.append(RoomPropFrame(prop: prop, age: now - action.start,
                                        movement: action.movement(at: now, for: prop), surprise: action.surprise))
            next = min(next ?? .max, end, now + 34)
        }
        return (frames, next)
    }
}
