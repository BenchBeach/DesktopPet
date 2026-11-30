import CoreGraphics

struct SleepEffect: Equatable {
    enum Kind: Hashable { case bubble, burst }

    let kind: Kind
    let frame: CGRect
    let opacity: Float
}

enum CatSleep {
    private static let bubbleAt: Milliseconds = 850
    private static let burstAt: Milliseconds = 4_280
    private static let liftAt: Milliseconds = 4_430
    private static let burstEnd: Milliseconds = 4_555
    private static let shakeAt: Milliseconds = 4_680
    private static let shakeEnd: Milliseconds = 5_060
    private static let lowerAt: Milliseconds = 5_250
    static let settledAt: Milliseconds = 5_550

    static func frame(at elapsed: Milliseconds, placement: CatPlacement, showsBubble: Bool) -> CatRoutineFrame {
        let pose: CatPose
        switch (showsBubble, elapsed) {
        case (true, burstAt..<liftAt), (true, lowerAt..<settledAt): pose = .between(.stir)
        case (true, liftAt..<shakeAt), (true, shakeEnd..<lowerAt): pose = .wake
        case (true, shakeAt..<shakeEnd): pose = .shake(Int((elapsed - shakeAt) / 76) % 2)
        default: pose = .nap
        }

        var settled = placement
        if pose == .nap {
            let breath = sin(2 * .pi * CGFloat(elapsed % 2_800) / 2_800)
            settled.stretch = CGSize(width: 1 + 0.008 * breath, height: 1 + 0.023 * breath)
        }
        return CatRoutineFrame(
            pose: pose, placement: settled,
            sleepEffect: showsBubble ? effect(at: elapsed, placement: settled) : nil
        )
    }

    static func nextSample(after elapsed: Milliseconds, before end: Milliseconds, showsBubble: Bool) -> Milliseconds {
        guard showsBubble else { return min(end, elapsed + 200) }
        if elapsed < bubbleAt { return min(bubbleAt, elapsed + 200) }
        if elapsed < burstAt { return min(burstAt, elapsed + 60) }
        if elapsed < burstEnd { return min(elapsed < liftAt ? liftAt : burstEnd, elapsed + 35) }
        if elapsed < shakeAt { return shakeAt }
        if elapsed < shakeEnd { return min(shakeEnd, shakeAt + ((elapsed - shakeAt) / 76 + 1) * 76) }
        if elapsed < lowerAt { return lowerAt }
        if elapsed < settledAt { return settledAt }
        return min(end, elapsed + 200)
    }

    private static func effect(at elapsed: Milliseconds, placement: CatPlacement) -> SleepEffect? {
        guard (bubbleAt..<burstEnd).contains(elapsed) else { return nil }
        let bursting = elapsed >= burstAt
        let fraction = CGFloat(elapsed - bubbleAt) / CGFloat(burstAt - bubbleAt)
        let swell = 0.7 * sin(.pi * fraction * 3) * min(1, fraction * 3)
        let age = CGFloat(elapsed - burstAt) / CGFloat(burstEnd - burstAt)
        let size = (bursting ? 12 + 5 * age : 2 + 9.5 * fraction + swell) * placement.scale
        let direction: CGFloat = placement.facingLeft ? -1 : 1
        let nose = CGPoint(x: placement.paws.x + direction * 13 * placement.scale,
                           y: placement.paws.y - 6.4 * placement.scale)
        let center = CGPoint(x: nose.x + direction * size * (bursting ? 0.24 : 0.42), y: nose.y - size * 0.25)
        let frame = CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)
        return SleepEffect(kind: bursting ? .burst : .bubble, frame: frame,
                           opacity: bursting ? Float(1 - age) : min(1, Float(fraction * 8 + 0.28)))
    }
}
