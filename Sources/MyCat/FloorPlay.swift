import CoreGraphics

struct PlushToy: Equatable {
    static let floorY: CGFloat = 111.4
    static let homeX: CGFloat = 148.5
    static let size = CGSize(width: 11, height: 7)

    let center: CGPoint
    var angle: CGFloat = 0
    var facingLeft = false
    var held = false
    var behindPaws = false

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

    var droppedToy: PlushToy?

    private var fallTime: Milliseconds {
        guard let droppedToy else { return 0 }
        return Milliseconds(sqrt(max(0, floorY - 3 - droppedToy.center.y)) * 40)
    }
    var end: Milliseconds { start + (droppedToy == nil ? 680 : fallTime + 120) }

    func frame(at now: Milliseconds) -> PlushToy {
        if let toy = droppedToy {
            let age = max(0, now - start)
            let height = floorY - 3 - toy.center.y
            let t = min(1, CGFloat(age) / CGFloat(max(1, fallTime)))
            let bounce = min(1, max(0, CGFloat(age - fallTime) / 120))
            let lift = height * (1 - t * t) + min(1.5, height / 8) * sin(.pi * bounce)
            return PlushToy(center: CGPoint(x: destination, y: floorY - 3 - lift),
                            angle: toy.angle * (1 - t), facingLeft: toy.facingLeft)
        }
        return PlushToy.sliding(from: origin, to: destination, progress: CGFloat(now - start) / CGFloat(end - start), floorY: floorY)
    }
}

struct PlushChase {
    enum Play {
        case carry, wrestle
    }

    static let scale: CGFloat = 0.73
    private static let caughtAt: Milliseconds = 1_520
    private static let rollAt: Milliseconds = 280
    private static let releaseAt: Milliseconds = 1_720
    private static let kicks = [1, 2, 3, 1, 3, 2, 1, 2, 3, 2]

    let origin: CGFloat
    let finalToy: CGFloat
    let floorY: CGFloat
    let catScale: CGFloat
    let play: Play

    let facingLeft: Bool
    private let catchToy: CGFloat
    let startPaws: CGFloat
    private let pounceTime: Milliseconds?

    private var approachTime: Milliseconds { pounceTime ?? Self.caughtAt }
    var dropsToyAt: Milliseconds { approachTime + (play == .carry ? 1_520 : Self.releaseAt) }
    var duration: Milliseconds { approachTime + (play == .carry ? 2_240 : 2_800) }

    init(origin: CGFloat, destination: CGFloat? = nil, floorY: CGFloat = PlushToy.floorY,
         catScale: CGFloat = PlushChase.scale, play: Play = .carry) {
        self.origin = origin
        self.finalToy = destination ?? origin + (origin >= 118 ? -36 : 36)
        self.floorY = floorY
        self.catScale = catScale
        self.play = play
        facingLeft = finalToy < origin
        let sign: CGFloat = facingLeft ? -1 : 1
        startPaws = origin - sign * 11.5 * catScale / Self.scale
        catchToy = finalToy - sign * (play == .carry ? 4 : 11.5)
        pounceTime = nil
    }

    /// Leave the mouse where the hand let go. Approach from inside the canvas at its edges.
    init(droppedAt x: CGFloat, from paws: CGFloat, mode: SceneMode, play: Play) {
        origin = x
        self.play = play
        floorY = mode == .cat ? CompactLayout.floorY : PlushToy.floorY
        catScale = mode == .cat ? CompactLayout.catScale : Self.scale
        let width = mode.canvas.width
        let margin = 24 * catScale
        let reach = 11.5 * catScale / Self.scale
        facingLeft = x < margin + reach || (x <= width - margin - reach && x < paws)
        let sign: CGFloat = facingLeft ? -1 : 1
        catchToy = x
        let landing = x - sign * reach
        let run = min(14, max(0, (landing - paws) * sign))
        startPaws = landing - sign * run
        // A held mouse and all four paws must both fit when the cat puts it down.
        let lower = max(8, margin + sign * reach)
        let upper = min(width - 8, width - margin + sign * reach)
        finalToy = min(upper, max(lower, x + sign * (play == .carry ? 4 : 11.5)))
        pounceTime = 280 + Milliseconds(run * 18)
    }

    private var heading: CGFloat { facingLeft ? -1 : 1 }
    private var reachScale: CGFloat { catScale / Self.scale }
    private var mouthReach: CGFloat { 11.5 * reachScale * heading }
    private var catchPaws: CGFloat { catchToy - mouthReach }
    var finalPaws: CGFloat { play == .carry ? finalToy - mouthReach : catchPaws }

    func frame(at age: Milliseconds) -> CatRoutineFrame {
        if let pounceTime, age < pounceTime {
            let t = ease(unit(age - 100, length: pounceTime - 100))
            let arc = sin(.pi * t) * min(4, abs(catchPaws - startPaws) / 3)
            let paws = CGPoint(x: blend(startPaws, catchPaws, t), y: floorY - arc)
            let pose: CatPose = t == 0 ? .hunt(0) : (t < 0.8 ? .hunt(1) : .hunt(2))
            return CatRoutineFrame(pose: pose, placement: CatPlacement(paws: paws, scale: catScale, facingLeft: facingLeft),
                                   inAir: arc > 0.5, plush: .resting(at: catchToy, floorY: floorY, facingLeft: facingLeft))
        }
        let elapsed = age + Self.caughtAt - approachTime
        if play == .wrestle, elapsed >= Self.caughtAt {
            return wrestle(at: elapsed - Self.caughtAt)
        }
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
        case ..<Self.caughtAt:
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
            let lift = (chew == 0 ? 6.0 : 6.5) * reachScale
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

    private func wrestle(at elapsed: Milliseconds) -> CatRoutineFrame {
        let releaseAge = elapsed - Self.releaseAt
        let kickAge = max(0, elapsed - Self.rollAt)
        let roll = ease(unit(elapsed - Self.rollAt, length: 300)) * (1 - ease(unit(releaseAge - 180, length: 430)))
        let kickWindow = ease(unit(kickAge, length: 190)) * (1 - ease(unit(releaseAge + 135, length: 135)))
        let kick = sin(2 * .pi * CGFloat(kickAge) / 305) * kickWindow
        let placement = wrestlingPlacement(roll: roll, kick: kick)
        let pose: CatPose
        let toy: PlushToy
        switch elapsed {
        case ..<Self.rollAt:
            pose = .wrestle(0)
            let lift = ease(unit(elapsed, length: Self.rollAt))
            let grip = grippingToy(at: placement, kick: 0)
            toy = PlushToy(center: CGPoint(x: blend(catchToy, grip.center.x, lift),
                                           y: blend(floorY - 3, grip.center.y, lift)),
                           angle: grip.angle * lift, facingLeft: facingLeft, held: elapsed >= 90,
                           behindPaws: elapsed >= 135)
        case ..<Self.releaseAt:
            let index = min(Self.kicks.count - 1, Int(kickAge / 145))
            pose = .wrestle(Self.kicks[index])
            toy = grippingToy(at: placement, kick: kick)
        default:
            pose = releaseAge < 245 ? .wrestle(1) : (releaseAge < 610 ? .wrestle(0) : .hunt(2))
            if releaseAge < 620 {
                let grip = grippingToy(at: wrestlingPlacement(roll: 1, kick: 0), kick: 0)
                let progress = unit(releaseAge, length: 620)
                let sliding = PlushToy.sliding(from: grip.center.x, to: finalToy, progress: progress, floorY: floorY)
                toy = PlushToy(center: CGPoint(x: sliding.center.x,
                                               y: sliding.center.y + (grip.center.y - floorY + 3) * (1 - progress)),
                               angle: sliding.angle + grip.angle * (1 - progress), facingLeft: sliding.facingLeft)
            } else {
                toy = .resting(at: finalToy, floorY: floorY, facingLeft: !facingLeft)
            }
        }
        return CatRoutineFrame(pose: pose, placement: placement, plush: toy)
    }

    private func wrestlingPlacement(roll: CGFloat, kick: CGFloat) -> CatPlacement {
        CatPlacement(paws: CGPoint(x: catchPaws - (2.5 * roll - 0.6 * kick) * heading * catScale, y: floorY),
                     scale: catScale, facingLeft: facingLeft,
                     stretch: CGSize(width: 1 + 0.05 * roll, height: 1 - 0.055 * roll + 0.017 * kick),
                     tilt: -0.07 * roll + 0.035 * kick)
    }

    private func grippingToy(at placement: CatPlacement, kick: CGFloat) -> PlushToy {
        let grip = CGPoint(x: (12.3 + 1.25 * kick) * catScale * placement.stretch.width,
                           y: (4.4 + 1.05 * abs(kick)) * catScale * placement.stretch.height)
        let offset = grip.applying(CGAffineTransform(scaleX: heading, y: 1).rotated(by: placement.tilt))
        return PlushToy(center: CGPoint(x: placement.paws.x + offset.x, y: floorY - offset.y),
                        angle: heading * (-0.22 + 0.18 * kick), facingLeft: facingLeft, held: true, behindPaws: true)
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
