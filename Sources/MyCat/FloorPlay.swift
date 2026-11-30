import CoreGraphics

struct PlushToy: Equatable {
    static let floorY: CGFloat = 111.4
    static let homeX: CGFloat = 148.5
    static let size = CGSize(width: 11, height: 7)

    let center: CGPoint
    var angle: CGFloat = 0
    var facingLeft = false
    var held = false

    static func resting(at x: CGFloat = homeX, floorY: CGFloat = PlushToy.floorY, facingLeft: Bool? = nil) -> PlushToy {
        PlushToy(center: CGPoint(x: x, y: floorY - 3), facingLeft: facingLeft ?? (x > 118))
    }

    var hitbox: CGRect {
        CGRect(x: center.x - 6.5, y: center.y - 5, width: 13, height: 10)
    }

    static func sliding(from x: CGFloat, to target: CGFloat, progress: CGFloat, floorY: CGFloat) -> PlushToy {
        let t = min(1, max(0, progress))
        let xNow = x + (target - x) * (1 - pow(1 - t, 2.5))
        let hop = t < 0.68 ? 4.6 * sin(.pi * t / 0.68) : 1.1 * sin(.pi * (t - 0.68) / 0.32)
        let facing = target < x
        let angle: CGFloat = (facing ? 1 : -1) * 0.44 * sin(2 * .pi * t) * (1 - t)
        return PlushToy(center: CGPoint(x: xNow, y: floorY - 3 - hop), angle: angle, facingLeft: facing)
    }
}

struct PlushToss {
    let origin: CGFloat
    let destination: CGFloat
    var start: Milliseconds
    let floorY: CGFloat

    var end: Milliseconds { start + 680 }

    func frame(at now: Milliseconds) -> PlushToy {
        PlushToy.sliding(from: origin, to: destination, progress: CGFloat(now - start) / CGFloat(end - start), floorY: floorY)
    }
}

struct PlushChase {
    static let duration: Milliseconds = 3_760
    static let scale: CGFloat = 0.73

    let origin: CGFloat
    let finalToy: CGFloat
    let floorY: CGFloat
    let catScale: CGFloat

    init(origin: CGFloat, destination: CGFloat? = nil, floorY: CGFloat = PlushToy.floorY, catScale: CGFloat = PlushChase.scale) {
        self.origin = origin
        self.finalToy = destination ?? origin + (origin >= 118 ? -36 : 36)
        self.floorY = floorY
        self.catScale = catScale
    }

    var facingLeft: Bool { finalToy < origin }
    private var heading: CGFloat { facingLeft ? -1 : 1 }
    private var reachScale: CGFloat { catScale / Self.scale }
    private var mouthReach: CGFloat { 11.5 * reachScale * heading }
    private var catchToy: CGFloat { finalToy - 4 * heading }
    private var catchPaws: CGFloat { catchToy - mouthReach }
    var startPaws: CGFloat { origin - mouthReach }
    var finalPaws: CGFloat { finalToy - mouthReach }

    func frame(at elapsed: Milliseconds) -> CatRoutineFrame {
        let pose: CatPose
        var x = startPaws
        var y = floorY
        var toy = PlushToy.resting(at: origin, floorY: floorY, facingLeft: facingLeft)
        var inAir = false
        var tilt: CGFloat = 0
        var height: CGFloat = 1

        if elapsed >= 285 {
            toy = elapsed < 965
                ? PlushToy.sliding(from: origin, to: catchToy, progress: unit(elapsed - 285, length: 680), floorY: floorY)
                : PlushToy.resting(at: catchToy, floorY: floorY, facingLeft: facingLeft)
        }

        switch elapsed {
        case ..<270:
            pose = .hunt(0)
            height = 1 - 0.045 * ease(unit(elapsed, length: 270))
        case ..<410:
            pose = .hunt(1)
        case ..<930:
            let t = unit(elapsed - 410, length: 520)
            x = blend(startPaws, catchPaws - 8 * heading, t * 0.65 + ease(t) * 0.35)
            pose = .step(Int((elapsed - 410) / 88) % 4)
        case ..<1_260:
            let t = unit(elapsed - 930, length: 330)
            x = blend(catchPaws - 8 * heading, catchPaws, t)
            y -= 18 * t * (1 - t)
            tilt = 0.07 * sin(2 * .pi * t)
            inAir = true
            pose = .hunt(1)
        case ..<1_520:
            x = catchPaws
            height = 1 - 0.08 * sin(.pi * unit(elapsed - 1_260, length: 260))
            pose = .hunt(2)
        case ..<1_790:
            x = catchPaws
            pose = .mouth(0)
            let lift = ease(unit(elapsed - 1_620, length: 170))
            toy = PlushToy(center: CGPoint(x: catchToy, y: floorY - 3 - 2.6 * reachScale * lift),
                           angle: -0.2 * lift, facingLeft: facingLeft, held: lift > 0)
        case ..<3_040:
            let chew = Int((elapsed - 1_790) / 220) % 2
            let carry = ease(unit(elapsed - 2_120, length: 650))
            x = blend(catchPaws, finalPaws, carry)
            pose = .mouth(chew + 1)
            let swish = 0.1 * sin(CGFloat(elapsed - 1_790) / 135)
            let lift = (chew == 0 ? 3.5 : 3.9) * reachScale
            toy = PlushToy(center: CGPoint(x: x + mouthReach, y: floorY - 3 - lift),
                           angle: (facingLeft ? 0.24 : -0.24) + swish, facingLeft: facingLeft, held: true)
        case ..<3_410:
            x = finalPaws
            pose = .mouth(0)
            let fall = unit(elapsed - 3_040, length: 260)
            let bounce = 0.7 * sin(.pi * unit(elapsed - 3_300, length: 110))
            toy = PlushToy(center: CGPoint(x: finalToy, y: floorY - 3 - 3.6 * reachScale * (1 - fall * fall) - bounce),
                           angle: -0.19 * (1 - fall), facingLeft: facingLeft)
        default:
            x = finalPaws
            pose = .hunt(2)
            toy = .resting(at: finalToy, floorY: floorY, facingLeft: !facingLeft)
        }

        return CatRoutineFrame(
            pose: pose, placement: CatPlacement(paws: CGPoint(x: x, y: y), scale: catScale,
                                               facingLeft: facingLeft, stretch: CGSize(width: 1, height: height), tilt: tilt),
            inAir: inAir, plush: toy
        )
    }

    private func unit(_ elapsed: Milliseconds, length: Milliseconds) -> CGFloat {
        min(1, max(0, CGFloat(elapsed) / CGFloat(length)))
    }

    private func blend(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat {
        a + (b - a) * t
    }

    private func ease(_ t: CGFloat) -> CGFloat {
        t * t * (3 - 2 * t)
    }
}
