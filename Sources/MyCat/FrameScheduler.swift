import Dispatch

@MainActor
final class FrameScheduler {
    private var timer: (any DispatchSourceTimer)?
    private var armedDeadline: Milliseconds?
    private var armedLeeway: Milliseconds?
    private var generation: UInt64 = 0
    var onFire: (() -> Void)?

    static var now: Milliseconds {
        Milliseconds(DispatchTime.now().uptimeNanoseconds / 1_000_000)
    }

    func arm(_ deadline: Milliseconds?, leeway: Milliseconds) {
        guard let deadline else {
            cancel()
            return
        }
        guard armedDeadline != deadline || armedLeeway != leeway else { return }

        if timer == nil {
            let source = DispatchSource.makeTimerSource(queue: .main)
            let generation = self.generation
            source.setEventHandler { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, self.generation == generation else { return }
                    self.armedDeadline = nil
                    self.armedLeeway = nil
                    self.onFire?()
                }
            }
            source.activate()
            timer = source
        }
        armedDeadline = deadline
        armedLeeway = leeway
        timer?.schedule(
            deadline: DispatchTime(uptimeNanoseconds: UInt64(deadline) * 1_000_000),
            repeating: .never,
            leeway: .milliseconds(Int(leeway))
        )
    }

    func cancel() {
        guard let timer else { return }
        generation &+= 1
        timer.cancel()
        self.timer = nil
        armedDeadline = nil
        armedLeeway = nil
    }
}
