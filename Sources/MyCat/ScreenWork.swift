enum ScreenChannel: CaseIterable, Hashable {
    case terminal, stars, paint, signal

    var next: ScreenChannel {
        switch self {
        case .terminal: .stars
        case .stars: .paint
        case .paint: .signal
        case .signal: .terminal
        }
    }

    var steps: Int {
        switch self {
        case .terminal, .signal: 6
        case .paint, .stars: 8
        }
    }

    var projects: Int {
        switch self {
        case .paint: ScreenStamp.allCases.count
        case .stars: Constellation.allCases.count
        case .terminal, .signal: 2
        }
    }
}

enum ScreenStamp: Int, CaseIterable {
    case fish, tea, cat
}

enum Constellation: Int, CaseIterable {
    case cat, fish
}

struct ScreenKeepsakes: Equatable {
    var drawing: ScreenStamp?
    var paw = false
}

enum ScreenPhase: Equatable {
    case working, finished, preview(Int), waiting
    case sending(Int, lit: Bool), replying(Int, lit: Bool)
}

struct ScreenFrame: Equatable {
    let channel: ScreenChannel
    let project: Int
    let progress: Int
    let phase: ScreenPhase
    let sticker: ScreenStamp?
    let savedPaw: Bool
    let pawPrint: Bool
}

enum ScreenSkyCue: Equatable {
    case rooftop(lit: Bool)
    case constellation(Constellation)
}

struct ScreenWork {
    private struct Project {
        var design = 0
        var progress = 0
        var finishedAt: Milliseconds?
    }

    private struct Broadcast {
        let design: Int
        let startedAt: Milliseconds

        static let slot: Milliseconds = 270
        static let litFor: Milliseconds = 170
        static let flight: Milliseconds = 430
        static let count = 6
        static let length = Milliseconds(count) * slot * 2 + flight

        var sendEnd: Milliseconds { startedAt + Milliseconds(Self.count) * Self.slot }
        var replyStart: Milliseconds { sendEnd + Self.flight }
        var end: Milliseconds { replyStart + Milliseconds(Self.count) * Self.slot }

        func status(at now: Milliseconds) -> (ScreenPhase, ScreenSkyCue?, Milliseconds) {
            if now < startedAt { return (.waiting, nil, startedAt) }
            if (sendEnd..<replyStart).contains(now) { return (.waiting, nil, replyStart) }
            let replying = now >= replyStart
            let start = replying ? replyStart : startedAt
            let step = Int((now - start) / Self.slot)
            let offset = (now - start) % Self.slot
            let on = ScreenWork.signal(design)[step] && offset < Self.litFor
            let next = start + Milliseconds(step) * Self.slot + (on ? Self.litFor : Self.slot)
            return (replying ? .replying(step, lit: on) : .sending(step, lit: on),
                    replying ? .rooftop(lit: on) : nil, next)
        }
    }

    private var projects: [ScreenChannel: Project] = [:]
    private var lastStroke: Milliseconds?
    private(set) var keepsakes: ScreenKeepsakes
    private var visits = 0
    private var pawUntil: Milliseconds = 0
    private var broadcast: Broadcast?
    private var nightShow: (pattern: Constellation, end: Milliseconds)?
    private var nextNightShow: Milliseconds = 0

    private(set) var channel: ScreenChannel = .terminal

    init(keepsakes: ScreenKeepsakes = ScreenKeepsakes()) {
        self.keepsakes = keepsakes
    }

    static func signal(_ project: Int) -> [Bool] {
        project == 0 ? [true, false, true, true, false, true] : [true, true, false, true, false, true]
    }

    mutating func switchChannel() {
        channel = channel.next
    }

    mutating func handleStroke(_ stamp: Milliseconds, at now: Milliseconds) {
        guard stamp > (lastStroke ?? .min) else { return }
        lastStroke = stamp
        var project = projects[channel] ?? Project()
        if project.progress == channel.steps {
            guard let finishedAt = project.finishedAt, now >= finishedAt + showingFor(channel) else { return }
            project = Project(design: (project.design + 1) % channel.projects)
        }
        project.progress += 1
        if project.progress == channel.steps && channel != .stars {
            project.finishedAt = now
            if channel == .paint { keepsakes.drawing = ScreenStamp(rawValue: project.design) }
            if channel == .signal { broadcast = Broadcast(design: project.design, startedAt: now + 240) }
        }
        projects[channel] = project
    }

    mutating func printPaw(at now: Milliseconds) {
        pawUntil = now + 1_900
        visits += 1
        if channel == .paint || visits % 2 == 1 { keepsakes.paw = true }
    }

    mutating func clearEffects() {
        pawUntil = 0
        broadcast = nil
        nightShow = nil
    }

    mutating func update(at now: Milliseconds, typing: Bool, night: Bool)
    -> (screen: ScreenFrame, sky: ScreenSkyCue?, deadline: Milliseconds?) {
        if let broadcast, now >= broadcast.end { self.broadcast = nil }
        if let nightShow, now >= nightShow.end { self.nightShow = nil }

        if var stars = projects[.stars], stars.progress == ScreenChannel.stars.steps,
           stars.finishedAt == nil, !typing || channel != .stars {
            stars.finishedAt = now
            projects[.stars] = stars
            if channel == .stars, night, now >= nextNightShow, broadcast == nil {
                nightShow = (Constellation(rawValue: stars.design)!, now + 2_800)
                nextNightShow = now + 48_000
            }
        }

        let project = projects[channel] ?? Project()
        var phase: ScreenPhase = project.finishedAt == nil ? .working : .finished
        var sky = nightShow.map { ScreenSkyCue.constellation($0.pattern) }
        var deadline = min(pawUntil > now ? pawUntil : .max, nightShow?.end ?? .max)
        if let broadcast {
            let (radio, roof, next) = broadcast.status(at: now)
            if channel == .signal { phase = radio }
            if let roof { sky = roof }
            deadline = min(deadline, next)
        }
        if channel == .terminal, let finishedAt = project.finishedAt {
            let previewEnd = finishedAt + showingFor(.terminal)
            if now < previewEnd {
                let interval: Milliseconds = 210
                let frame = Int((now - finishedAt) / interval)
                phase = .preview(frame)
                deadline = min(deadline, previewEnd, finishedAt + Milliseconds(frame + 1) * interval)
            }
        }
        return (ScreenFrame(channel: channel, project: project.design, progress: project.progress, phase: phase,
                            sticker: channel == .paint ? keepsakes.drawing : nil, savedPaw: channel == .paint && keepsakes.paw,
                            pawPrint: pawUntil > now),
                sky, deadline == .max ? nil : deadline)
    }

    private func showingFor(_ channel: ScreenChannel) -> Milliseconds {
        switch channel {
        case .terminal: 1_890
        case .paint, .stars: 900
        case .signal: Broadcast.length + 520
        }
    }
}
