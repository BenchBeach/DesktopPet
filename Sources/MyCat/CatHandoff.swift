import CoreGraphics

struct CatSpriteFrame: Equatable {
    let pose: CatPose
    let placement: CatPlacement
}

/// The cats' paws share the resident's baseline throughout the handoff.
struct CatHandoff {
    struct Frame {
        let outgoing: CatSpriteFrame
        let incoming: CatSpriteFrame
        var outgoingOpacity: Float = 1
        var incomingOpacity: Float = 1
    }

    let start: Milliseconds
    let horizontalBounds: ClosedRange<CGFloat>
    private let home: CatSpriteFrame
    private let arrivalOnRight: Bool
    private let entryX: CGFloat
    private let exitX: CGFloat
    private let oldMeetingX: CGFloat
    private let newMeetingX: CGFloat
    private let approach: Milliseconds = 480
    private let greeting: Milliseconds = 970
    private let recoil: Milliseconds = 120
    private let retreat: Milliseconds = 400
    private let follow: Milliseconds = 350
    private let settling: Milliseconds = 180

    var end: Milliseconds { start + approach + greeting + settleAt + settling }
    private var followAt: Milliseconds { recoil + retreat - 45 }
    private var settleAt: Milliseconds { followAt + follow }
    private var towardIncoming: CGFloat { arrivalOnRight ? 1 : -1 }

    init(start: Milliseconds, home: CatSpriteFrame, displayWidth: CGFloat) {
        self.start = start
        self.home = home
        let x = home.placement.paws.x
        let scale = home.placement.scale
        let edge = 27 * scale
        let noseToNose = 42 * scale
        let stepDistance = min(20 * scale, max(0, (displayWidth - 2 * edge - noseToNose) / 2))
        let nearerIsRight = x >= displayWidth / 2
        let nearerFits = min(x, displayWidth - x) >= edge + noseToNose + stepDistance
        let fromRight = nearerFits ? nearerIsRight : !nearerIsRight
        let direction: CGFloat = fromRight ? 1 : -1
        arrivalOnRight = fromRight
        let minOldX = edge + stepDistance + (fromRight ? 0 : noseToNose)
        let maxOldX = displayWidth - edge - stepDistance - (fromRight ? noseToNose : 0)
        oldMeetingX = min(max(minOldX, x), maxOldX)
        newMeetingX = oldMeetingX + noseToNose * direction
        entryX = newMeetingX + stepDistance * direction
        exitX = oldMeetingX - stepDistance * direction
        horizontalBounds = max(0, floor(min(entryX, exitX, x) - edge))...min(displayWidth, ceil(max(entryX, exitX, x) + edge))
    }

    func frame(at now: Milliseconds) -> Frame? {
        guard now < end else { return nil }
        let age = max(0, now - start)
        if age < approach { return approaching(at: age) }
        if age < approach + greeting { return meeting(at: age - approach) }
        return leaving(at: age - approach - greeting)
    }

    private func approaching(at age: Milliseconds) -> Frame {
        let notice: Milliseconds = 75
        let reaction = max(0, age - notice)
        let turn = unit(reaction, over: 180)
        let walkAge = max(0, age - 25)
        let walkDuration = approach - 65
        let progress = unit(walkAge, over: walkDuration)
        let oldFacingLeft = !arrivalOnRight
        let shift = unit(reaction - 140, over: 240)
        let oldX = mix(home.placement.paws.x, oldMeetingX, smooth(shift))
        let shifting = abs(oldMeetingX - home.placement.paws.x) > 1 && (140..<380).contains(reaction)
        let outgoing: CatSpriteFrame
        if age == 0 || age < notice {
            outgoing = home
        } else {
            let width = home.placement.facingLeft != oldFacingLeft ? 1 - 0.19 * sin(.pi * turn) : 1
            let pose: CatPose
            if home.pose == .nap && reaction < 155 {
                pose = reaction < 75 ? .between(.stir) : .wake
            } else {
                let backward = (oldMeetingX - home.placement.paws.x) * towardIncoming < 0
                pose = shifting ? step(shift, backward: backward) : .alert
            }
            outgoing = sprite(pose, x: oldX, facingLeft: turn < 0.5 ? home.placement.facingLeft : oldFacingLeft,
                              width: width, height: shifting ? strideHeight(shift) : 1)
        }
        let incoming = sprite(progress < 1 ? step(progress) : .alert, x: mix(entryX, newMeetingX, speed(progress)),
                              facingLeft: arrivalOnRight, height: strideHeight(progress))
        return Frame(outgoing: outgoing, incoming: incoming, incomingOpacity: Float(smooth(unit(age, over: 135))))
    }

    private func meeting(at age: Milliseconds) -> Frame {
        let sniff = 1.1 * sin(.pi * unit(age, over: 310))
        let flinch = 1.3 * sin(.pi * unit(age - 410, over: 420))
        let lean = (sniff - flinch) * towardIncoming * home.placement.scale
        return Frame(
            outgoing: bracing(at: age, x: oldMeetingX + lean, facingLeft: !arrivalOnRight),
            incoming: bracing(at: age - 135, x: newMeetingX - lean, facingLeft: arrivalOnRight)
        )
    }

    private func leaving(at age: Milliseconds) -> Frame {
        let walkingAge = max(0, age - recoil)
        let retreatProgress = unit(walkingAge, over: retreat)
        let oldPose: CatPose = age < 70 ? .defensive(2) : (age < recoil ? .crouch : step(retreatProgress, backward: true))
        let outgoing = sprite(oldPose, x: mix(oldMeetingX, exitX, speed(retreatProgress)), facingLeft: !arrivalOnRight,
                              height: strideHeight(retreatProgress))
        let outgoingOpacity = Float(1 - smooth(unit(walkingAge - (retreat - 125), over: 125)))

        let x = home.placement.paws.x
        let followProgress = unit(age - followAt, over: follow)
        let settle = unit(age - settleAt, over: settling)
        let incoming: CatSpriteFrame
        if age >= settleAt + 130 {
            incoming = home
        } else {
            let pose: CatPose
            switch age {
            case ..<100: pose = .defensive(2)
            case ..<followAt: pose = .crouch
            case ..<settleAt: pose = step(followProgress, backward: (x - newMeetingX) * towardIncoming > 0)
            case _ where home.pose == .nap: pose = settle < 0.35 ? .wake : .between(.stir)
            default: pose = .sit
            }
            let turns = arrivalOnRight != home.placement.facingLeft
            incoming = sprite(pose, x: mix(newMeetingX, x, smooth(followProgress)),
                              facingLeft: settle < 0.5 ? arrivalOnRight : home.placement.facingLeft,
                              width: turns ? 1 - 0.15 * sin(.pi * settle) : 1,
                              height: strideHeight(followProgress))
        }
        return Frame(outgoing: outgoing, incoming: incoming, outgoingOpacity: outgoingOpacity)
    }

    private func bracing(at age: Milliseconds, x: CGFloat, facingLeft: Bool) -> CatSpriteFrame {
        let pose: CatPose
        switch age {
        case ..<105: pose = .alert
        case ..<180: pose = .crouch
        case ..<275: pose = .defensive(1)
        case ..<375: pose = .defensive(2)
        default: pose = .defensive(3)
        }
        let arch = smooth(unit(age - 140, over: 270))
        let sway = sin(CGFloat(max(0, age - 260)) / 93) * arch
        let headTilt = (facingLeft ? -1.0 : 1.0) * (0.025 * arch + 0.021 * sway)
        return sprite(pose, x: x, facingLeft: facingLeft, width: 1 - 0.035 * arch,
                      height: 1 + 0.047 * arch + 0.018 * sway, tilt: headTilt)
    }

    private func sprite(_ pose: CatPose, x: CGFloat, facingLeft: Bool, width: CGFloat = 1,
                        height: CGFloat = 1, tilt: CGFloat = 0) -> CatSpriteFrame {
        CatSpriteFrame(pose: pose, placement: CatPlacement(paws: CGPoint(x: x, y: home.placement.paws.y),
                                                            scale: home.placement.scale, facingLeft: facingLeft,
                                                            stretch: CGSize(width: width, height: height), tilt: tilt))
    }

    private func step(_ progress: CGFloat, backward: Bool = false) -> CatPose {
        let phase = min(3, Int(progress * 4))
        return .step(backward ? 3 - phase : phase)
    }

    private func strideHeight(_ progress: CGFloat) -> CGFloat { 1 + 0.022 * sin(4 * .pi * progress) }
    private func unit(_ age: Milliseconds, over length: Milliseconds) -> CGFloat { min(1, max(0, CGFloat(age) / CGFloat(length))) }
    private func mix(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
    private func smooth(_ t: CGFloat) -> CGFloat { t * t * (3 - 2 * t) }
    private func speed(_ t: CGFloat) -> CGFloat { 0.36 * t + 0.64 * smooth(t) }
}
