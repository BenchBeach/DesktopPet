import CoreGraphics
import Darwin
import Foundation

@main
enum SceneChecks {
    static func main() {
        storyAndCooldown()
        expiryAndFold()
        ambientAndVisibility()
        catLifeAndPlane()
        compactCatLife()
        faceWashing()
        idleStrolls()
        catHandoff()
        desktopReflection()
        mouseHand()
        screenProjects()
        catAtTheKeyboard()
        quietAndProps()
        invitingTheCat()
        floorToy()
        alternatingPlushPlay()
        fittedPlushContacts()
        plushReplayAndDrag()
        roomProps()
        timeOfDay()
        artAndLayout()
        roomAppearance()
        lifeWithTheCat()
        print("MyCat scene checks passed.")
    }

    private static func expect(_ condition: @autoclosure () -> Bool, line: UInt = #line) {
        if !condition() {
            print("SceneChecks.swift:\(line): check failed")
            exit(1)
        }
    }

    private static func lifeWithTheCat() {
        var state = SceneState(mode: .cat, quiet: true)
        state.setWindowContext(.metropolis, day: 100)
        state.setVisible(true, at: 0)
        let rest = state.update(at: 0).frame.catPlacement
        let nose = CGPoint(x: rest.paws.x + 10, y: rest.paws.y - 19)
        expect(state.pointer(nose, at: 0))
        expect(state.update(at: 100).deadline == 850)
        expect(state.pointer(nil, at: 300))
        expect(state.update(at: 850).frame.visit.cat == nil)
        expect(state.pointer(nose, at: 900))
        _ = state.update(at: 1_750)
        let nuzzle = state.update(at: 2_750).frame
        expect(nuzzle.cat == .rub(1))
        _ = state.pointer(CGPoint(x: nose.x + 7, y: nose.y), at: 2_800)
        let firstStep = state.update(at: 2_840).frame.catPlacement.paws.x
        let followed = state.update(at: 3_200).frame.catPlacement.paws.x
        expect(firstStep >= nuzzle.catPlacement.paws.x && firstStep < followed)
        expect(state.update(at: 5_050).frame.catPlacement == rest)

        state.perform(.gift, at: 6_000)
        let arrival = state.update(at: 6_000).frame.visit
        expect(arrival.birdCenter != nil && arrival.gift == nil)
        let airborne = state.update(at: 6_550).frame.visit
        expect(airborne.giftCenter!.x == airborne.birdCenter!.x && airborne.gift == .feather)
        expect(airborne.featherAction == nil)
        let fallen = state.update(at: 8_200).frame.visit
        expect(airborne.giftCenter!.y < fallen.giftCenter!.y && fallen.birdCenter == nil)
        expect(state.visits.mementos.gift == nil)
        let carry = state.update(at: 12_000).frame.visit
        expect(carry.giftCenter!.y < fallen.giftCenter!.y && carry.giftCenter!.x < fallen.giftCenter!.x)
        let delivered = state.update(at: 15_600).frame.visit
        expect(state.visits.mementos.gift == .feather)
        expect(state.update(at: 16_000).frame.visit.giftCenter == delivered.giftCenter)
        state.setMode(.room, at: 16_200)
        expect(state.update(at: 16_200).frame.visit.gift == .feather)

        state.perform(.placeBox(CGPoint(x: 48, y: 83)), at: 17_000)
        _ = state.update(at: 17_000)
        let inside = state.update(at: 20_000).frame
        expect(inside.visit.box?.onCushion == true && inside.cat == .crouch)
        state.perform(.placeBox(CGPoint(x: 158, y: 111)), at: 20_300)
        let moved = state.update(at: 20_300).frame
        expect(moved.catPlacement.paws == inside.catPlacement.paws)
        state.perform(.box, at: 20_300)
        _ = state.update(at: 20_300)
        let crossing = state.update(at: 22_600).frame
        expect(abs(crossing.catPlacement.paws.y - PlushToy.floorY) < 1)
        let under = state.update(at: 25_500).frame.visit
        expect(under.underBox && under.box?.onCushion == false)
        _ = state.update(at: 34_000)

        state.perform(.neighbor, at: 35_000)
        let entry = state.update(at: 35_000).frame.visit
        expect(entry.neighborOffset < -20)
        expect(state.update(at: 38_000).frame.visit.neighborOffset == 0)
        state.setVisible(false, at: 39_000)
        expect(state.update(at: 239_000).deadline == nil)
        state.setVisible(true, at: 240_000)
        expect(state.update(at: 240_000).frame.visit.neighborOffset == 0)
        expect(state.update(at: 250_000).frame.visit.neighborOffset == 0)
        expect(state.update(at: 255_000).frame.visit.neighborOffset < -20)
        expect(state.update(at: 256_000).frame.visit.neighborStep == nil)
        let saved = try! JSONEncoder().encode(state.visits.mementos)
        let restored = try! JSONDecoder().decode(CatMementos.self, from: saved)
        expect(restored == state.visits.mementos)
        var tomorrow = SceneState(mode: .room, quiet: true, mementos: restored)
        tomorrow.setVisible(true, at: 0)
        tomorrow.setWindowContext(.metropolis, day: 101)
        tomorrow.perform(.neighbor, at: 0)
        _ = tomorrow.update(at: 0)
        expect(tomorrow.update(at: 6_200).frame.cat == .bat)
        expect(tomorrow.update(at: 7_800).frame.visit.neighborStep == 1)
        tomorrow.perform(.workday, at: 8_100)
        _ = tomorrow.update(at: 8_100)
        expect(tomorrow.update(at: 9_000).frame.visit.neighborLeft)
        _ = tomorrow.update(at: 9_400)
        _ = tomorrow.update(at: 9_401)
        expect(tomorrow.visits.finishing)

        state.perform(.workday, at: 257_000)
        _ = state.update(at: 257_000)
        let fading = state.update(at: 259_500).frame.visit
        expect(fading.screenFade > 0 && fading.screenFade < 1)
        expect(state.update(at: 262_100).frame.visit.walkingPerson != nil)
        expect(state.update(at: 264_000).frame.cat == .leap)
        let done = state.update(at: 269_000)
        expect(done.frame.cat == .nap && done.frame.visit.personLeaving == 1 && done.deadline == nil)
        state.perform(.workday, at: 270_000)
        let waking = state.update(at: 270_000)
        expect(waking.frame.catPlacement == done.frame.catPlacement && waking.frame.visit.darkScreen)
        expect(state.update(at: 273_500).frame.visit.walkingPerson != nil)
        expect(!state.update(at: 276_000).frame.visit.darkScreen && !state.visits.finishing)

        var delayed = SceneState(mode: .room, quiet: true)
        delayed.setVisible(true, at: 0)
        delayed.perform(.neighbor, at: 0)
        _ = delayed.update(at: 0)
        delayed.accountForLateDraw(at: 90_000)
        let firstDraw = delayed.update(at: 90_000)
        expect(firstDraw.frame.visit.neighborStep != nil && firstDraw.frame.visit.neighborOffset < -20)
        expect(delayed.update(at: 94_000).frame.visit.neighborOffset == 0)

        var automatic = SceneState(mode: .cat, quiet: false)
        automatic.setVisible(true, at: 0)
        expect(automatic.update(at: 65_000).frame.visit.birdCenter != nil)
        _ = automatic.update(at: 70_000)
        automatic.setMode(.room, at: 70_500)
        expect(automatic.update(at: 70_500).frame.visit.gift == .feather)
        automatic.perform(.useFeather, at: 70_550)
        let thanks = automatic.update(at: 70_550).frame.visit
        expect(automatic.visits.mementos.gift == .featherToy && thanks.giftCenter != nil)
        expect(automatic.update(at: 73_750).frame.cat == .bat)
        _ = automatic.update(at: 76_850)
        let wand = automatic.update(at: 76_851).frame.visit
        expect(wand.wandVisible && wand.featherAction == .useFeather)
        let collected = try! JSONDecoder().decode(CatMementos.self, from: JSONEncoder().encode(automatic.visits.mementos))
        var replay = SceneState(mode: .room, quiet: true, mementos: collected)
        replay.setVisible(true, at: 0)
        expect(replay.update(at: 0).frame.visit.wandVisible)
        replay.perform(.useFeather, at: 0)
        _ = replay.update(at: 0)
        let swat = replay.update(at: 1_600).frame
        expect(swat.cat == .bat && swat.visit.giftCenter != wand.giftCenter)
        _ = replay.update(at: 4_600)
        expect(replay.update(at: 4_601).frame.visit.giftCenter == wand.giftCenter)
        replay.setMode(.cat, at: 5_000)
        replay.setQuiet(false, at: 5_000)
        expect(replay.update(at: 80_000).frame.visit.birdCenter == nil)

        for legacy in [CatGift.leaf, .receipt] {
            var old = CatMementos()
            old.gift = legacy
            var upgraded = SceneState(mode: .cat, quiet: true, mementos: old)
            upgraded.setVisible(true, at: 0)
            upgraded.perform(.gift, at: 0)
            expect(upgraded.update(at: 0).frame.visit.birdCenter != nil)
        }
        automatic.setWindowContext(.countryside, day: 1)
        let dog = automatic.update(at: 130_500).frame.visit
        expect(dog.neighborStep != nil && dog.neighborOffset < -20)
        expect(automatic.update(at: 150_000).frame.visit.neighborOffset > 55)
    }

    private static func storyAndCooldown() {
        var state = SceneState(mode: .room, quiet: true)
        state.setVisible(true, at: 0)
        for index in 0..<3 {
            let time = Milliseconds(index) * 700
            state.perform(.glass, at: time)
            expect(state.update(at: time).frame.room?.signal == index + 1)
        }
        state.perform(.glass, at: 2_999)
        expect(state.update(at: 2_999).frame.room?.saucer != nil)
        expect(state.update(at: 3_699).frame.cat == .defensive(1))
        expect(state.update(at: 4_199).frame.cat == .defensive(3))
        expect(state.update(at: 4_199).frame.room?.beam == true)
        state.perform(.monitor, at: 4_200)
        expect(state.update(at: 6_599).frame.cat == .sit)
        expect(state.update(at: 6_599).frame.room?.saucer == nil)
        expect(state.update(at: 6_599).frame.room?.screen.channel == .stars)
        state.perform(.glass, at: 36_598)
        expect(state.update(at: 36_598).frame.room?.signal == 3)
        expect(state.update(at: 36_598).frame.room?.saucer == nil)
        state.perform(.glass, at: 36_599)
        expect(state.update(at: 36_799).frame.room?.signal == 1)
    }

    private static func expiryAndFold() {
        var state = SceneState(mode: .room, quiet: true)
        state.setVisible(true, at: 0)
        for time: Milliseconds in [0, 500, 1_000] { state.perform(.glass, at: time) }
        state.perform(.glass, at: 3_001)
        expect(state.update(at: 3_001).frame.room?.signal == 1)
        for time: Milliseconds in [3_100, 3_200, 3_300] { state.perform(.glass, at: time) }
        expect(state.update(at: 4_000).frame.cat == .defensive(1))
        state.setMode(.cat, at: 4_001)
        let folded = state.update(at: 4_001)
        expect(folded.frame.cat == .sit)
        expect(folded.frame.room == nil)
        expect(folded.deadline == nil)
        state.setMode(.room, at: 4_002)
        expect(state.update(at: 4_002).frame.room?.saucer == nil)
    }

    private static func ambientAndVisibility() {
        var state = SceneState(mode: .room, quiet: false)
        state.setVisible(true, at: 10_000)
        expect(state.update(at: 14_300).frame.cat == .nap)
        expect(state.update(at: 21_000).frame.room?.person == .stretch(0))
        expect(state.update(at: 30_000).frame.room?.movingClouds == true)
        state.setVisible(false, at: 30_260)
        expect(state.update(at: 30_260).deadline == nil)
        expect(state.update(at: 30_260).frame.room?.movingClouds == false)
    }

    private static func catLifeAndPlane() {
        var state = SceneState(mode: .room, quiet: false)
        state.setVisible(true, at: 0)
        expect(state.update(at: 4_300).frame.cat == .nap)
        let first = state.update(at: 5_200).frame.sleepEffect
        let large = state.update(at: 8_450).frame.sleepEffect
        expect(first?.kind == .bubble && large?.kind == .bubble)
        expect(large!.frame.width > first!.frame.width)
        expect(state.update(at: 8_610).frame.sleepEffect?.kind == .burst)
        expect(state.update(at: 9_100).frame.cat == .shake(1))
        let asleepAgain = state.update(at: 10_020).frame
        expect(asleepAgain.cat == .nap && asleepAgain.sleepEffect == nil)
        expect(state.update(at: 23_000).frame.room?.airplane == nil)
        let passing = state.update(at: 24_000).frame
        expect(passing.room?.airplane?.start == 24_000)
        expect(state.update(at: 29_800).frame.room?.airplane == nil)

        var routine = CatRoutine(chooseIndex: { _ in 0 })
        routine.reset(at: 0)
        var now: Milliseconds = 0
        var washed = false
        var kneaded = false
        var rubbed = false
        var napSpots: Set<CGFloat> = []
        while now < 95_000 {
            let update = routine.advance(at: now, paused: false, daylight: .day)
            switch update.frame.pose {
            case .wash: washed = true
            case .knead: kneaded = true
            case .nap: napSpots.insert(update.frame.placement.paws.x)
            case .rub(1):
                rubbed = update.frame.placement.paws.y == PlushToy.floorY && update.frame.placement.paws.x > 112
            default: break
            }
            guard let next = update.deadline else { break }
            expect(next > now)
            now = next
        }
        expect(washed && kneaded && rubbed && napSpots.count == 2)
    }

    private static func compactCatLife() {
        var state = SceneState(mode: .room, quiet: false)
        state.setVisible(true, at: 0)
        state.setMode(.cat, at: 100)
        let folded = state.update(at: 100)
        expect(folded.frame.cat == .sit && folded.frame.room == nil)
        expect(folded.deadline == 1_900)
        let canvas = CGRect(origin: .zero, size: SceneMode.cat.canvas)
        var poses: Set<CatPose> = []
        var sleepEffects: Set<SleepEffect.Kind> = []
        var stretchedAfterSleep = false
        var carriedToy = false
        var now: Milliseconds = 1_900
        while now < 48_000 {
            let update = state.update(at: now)
            let frame = update.frame
            expect(frame.room == nil && canvas.contains(frame.catPlacement.frame) && canvas.contains(frame.plush.hitbox))
            if let effect = frame.sleepEffect {
                expect(canvas.contains(effect.frame))
                sleepEffects.insert(effect.kind)
            }
            if frame.cat == .stretch && poses.contains(.nap) { stretchedAfterSleep = true }
            carriedToy = carriedToy || frame.plush.held
            poses.insert(frame.cat)
            guard let next = update.deadline else { break }
            expect(next > now)
            now = next
        }
        expect(poses.contains(.nap) && sleepEffects == [.bubble, .burst] && stretchedAfterSleep)
        expect(poses.contains(.scratch(1)) && poses.contains(.scratch(2)))
        expect(poses.contains(.step(1)) && poses.contains(.hunt(1)) && carriedToy)

        var quiet = SceneState(mode: .cat, quiet: true)
        quiet.setVisible(true, at: 0)
        let resting = quiet.update(at: 0)
        let cat = resting.frame.catPlacement
        let toy = resting.frame.plush
        expect(resting.deadline == nil)
        let catPoint = CGPoint(x: cat.hitBox.midX, y: cat.hitBox.midY)
        expect(CompactLayout.hit(at: catPoint, cat: cat, plush: toy) == .pet)
        expect(CompactLayout.hit(at: toy.center, cat: cat, plush: toy) == .plush)
        quiet.perform(.plush, at: 100)
        expect(quiet.update(at: 100).deadline != nil)
        let moving = quiet.update(at: 200).frame.plush
        expect(moving.center.x < toy.center.x && moving.center.y < toy.center.y)
        quiet.setDragging(true, at: 200)
        _ = quiet.update(at: 200)
        let dragging = quiet.update(at: 700)
        expect(dragging.frame.cat == .held && dragging.frame.plush == moving && dragging.deadline == nil)
        quiet.setDragging(false, at: 700)
        expect(quiet.update(at: 700).frame.plush == moving)
        let carrying = quiet.update(at: 3_300).frame
        expect(carrying.plush.held)
        expect(CompactLayout.hit(at: carrying.plush.center, cat: carrying.catPlacement, plush: carrying.plush) == .plush)
        let settled = quiet.update(at: 8_000)
        expect(settled.deadline == nil && !settled.frame.plush.held && settled.frame.plush.center.y == toy.center.y)
        quiet.perform(.pet, at: 8_100)
        expect(quiet.update(at: 8_100).frame.cat == .pet(0))
        quiet.setVisible(false, at: 8_200)
        expect(quiet.update(at: 8_200).deadline == nil)
    }

    private static func faceWashing() {
        for mode in [SceneMode.room, .cat] {
            var state = SceneState(mode: mode, quiet: true)
            state.setVisible(true, at: 0)
            let rest = state.update(at: 0).frame
            state.perform(.wash, at: 100)
            var now: Milliseconds = 100
            var poses: [CatPose] = []
            while now < 5_000 {
                let update = state.update(at: now)
                expect(update.frame.catPlacement == rest.catPlacement && update.frame.plush == rest.plush)
                if update.frame.cat != poses.last { poses.append(update.frame.cat) }
                guard case .wash = update.frame.cat else { break }
                guard let next = update.deadline, next > now else { fatalError("Missing wash frame deadline") }
                now = next
            }
            expect(poses == [.wash(3), .wash(0), .wash(1), .wash(2), .wash(1), .wash(0),
                             .wash(1), .wash(2), .wash(1), .wash(3), .sit])
        }
    }

    private static func idleStrolls() {
        var room = CatRoutine(chooseIndex: { _ in 0 })
        room.reset(at: 0)
        let waiting = room.advance(at: 0, paused: false)
        expect(waiting.frame.pose == .sit && waiting.deadline == 2_300)
        expect(room.advance(at: 2_300, paused: false).frame.pose == .step(0))
        let walking = room.advance(at: 2_840, paused: false).frame
        expect(walking.placement.paws.x > waiting.frame.placement.paws.x)
        expect(walking.placement.paws.y == waiting.frame.placement.paws.y)
        let finished = room.advance(at: 3_380, paused: false)
        expect(finished.frame.pose == .sit && finished.frame.placement.paws.x > walking.placement.paws.x)
        expect(finished.deadline == 4_300)
        expect(room.advance(at: 4_300, paused: false).frame.pose == .nap)

        var compact = CatRoutine(chooseIndex: { _ in 0 })
        compact.reset(at: 0, mode: .cat)
        _ = compact.advance(at: 1_800, paused: false)
        let resting = compact.advance(at: 3_400, paused: false)
        expect(resting.frame.pose == .sit && resting.deadline == 5_700)
        expect(compact.advance(at: 4_000, paused: true).deadline == nil)
        expect(compact.advance(at: 7_000, paused: false).deadline == 8_700)
        expect(compact.advance(at: 8_700, paused: false).frame.pose == .step(0))
        let strolling = compact.advance(at: 9_240, paused: false).frame
        expect(strolling.placement.paws.x > resting.frame.placement.paws.x)
        expect(CGRect(origin: .zero, size: CompactLayout.size).contains(strolling.placement.frame))
        let parked = compact.advance(at: 9_780, paused: false)
        expect(parked.frame.pose == .sit && parked.deadline == 12_000)
    }

    private static func catHandoff() {
        let width: CGFloat = 1_440
        for x: CGFloat in [24, 150, 730, 1_410] {
            let home = CatSpriteFrame(pose: .sit, placement: CatPlacement(paws: CGPoint(x: x, y: 73), scale: 1.8))
            let handoff = CatHandoff(start: 100, home: home, displayWidth: width)
            let start = handoff.frame(at: 100)!
            expect(start.outgoing == home && start.outgoingOpacity == 1 && start.incomingOpacity == 0)
            expect(handoff.end - handoff.start < 2_600)
            expect(handoff.horizontalBounds.upperBound - handoff.horizontalBounds.lowerBound < 140 * home.placement.scale)

            var faceoff: CatHandoff.Frame?
            var firstRetreatStep: CatHandoff.Frame?
            var entrySteps: [Int] = []
            var retreatSteps: [Int] = []
            for t in stride(from: handoff.start, to: handoff.end, by: 28) {
                let frame = handoff.frame(at: t)!
                if frame.outgoing.pose == .defensive(3), frame.incoming.pose == .defensive(3) {
                    expect(frame.outgoing.placement.facingLeft != frame.incoming.placement.facingLeft)
                    expect(frame.outgoing.placement.paws.y == frame.incoming.placement.paws.y)
                    expect(abs(frame.outgoing.placement.paws.x - frame.incoming.placement.paws.x) < 46 * home.placement.scale)
                    expect(frame.outgoingOpacity == 1 && frame.incomingOpacity == 1)
                    if faceoff == nil { faceoff = frame }
                }
                if faceoff == nil, case let .step(index) = frame.incoming.pose, entrySteps.last != index {
                    entrySteps.append(index)
                }
                if faceoff != nil, frame.outgoingOpacity > 0, case let .step(index) = frame.outgoing.pose {
                    if firstRetreatStep == nil { firstRetreatStep = frame }
                    if retreatSteps.last != index { retreatSteps.append(index) }
                }
            }
            expect(faceoff != nil && firstRetreatStep != nil)
            expect(entrySteps == [0, 1, 2, 3] && retreatSteps == [3, 2, 1, 0])
            let entryDistance = abs(start.incoming.placement.paws.x - faceoff!.incoming.placement.paws.x)
            expect(entryDistance > 15 * home.placement.scale && entryDistance <= 21 * home.placement.scale)

            let backingAway = firstRetreatStep!.outgoing.placement
            let finished = handoff.frame(at: handoff.end - 1)!
            let endX = finished.outgoing.placement.paws.x
            let delta = endX - backingAway.paws.x
            expect(abs(delta) > 15 * home.placement.scale && abs(delta) <= 21 * home.placement.scale)
            expect(backingAway.facingLeft == (delta > 0) && finished.outgoing.placement.facingLeft == backingAway.facingLeft)
            expect(handoff.horizontalBounds.contains(endX) && finished.outgoingOpacity == 0)
            expect(finished.incoming == home && handoff.frame(at: handoff.end) == nil)
        }

        var state = SceneState(mode: .cat, quiet: false)
        state.setVisible(true, at: 0)
        let before = state.update(at: 500)
        expect(state.canHandOffCat(at: 500))
        state.setCatHandoff(true, at: 500)
        state.perform(.plush, at: 1_000)
        let waiting = state.update(at: 3_500)
        expect(waiting.frame == before.frame && waiting.deadline == nil)
        state.setCatHandoff(false, at: 3_500)
        expect(state.update(at: 3_500).deadline == 4_800)
    }

    private static func desktopReflection() {
        var sampler = ActivitySampler()
        var counters = ActivityCounters(keys: 12, movement: 0, clicks: 0)
        var state = SceneState(mode: .room, quiet: false)
        state.setVisible(true, at: 0)
        expect(sampler.poll(at: 0, enabled: true, read: { counters })?.pulse == nil)
        counters = ActivityCounters(keys: 13, movement: 0, clicks: 0)
        expect(sampler.poll(at: 219, enabled: true, read: { counters }) == nil)
        guard let typed = sampler.poll(at: 220, enabled: true, read: { counters }) else { exit(1) }
        expect(typed.pulse == .typing)
        state.reflect(typed, at: 220)
        expect(state.update(at: 325).frame.room?.person == .lean(2))
        expect(state.update(at: 505).frame.room?.person == .type(1))
        expect(state.update(at: 505).frame.room?.keyLight == 2)
        expect(state.update(at: 590).frame.room?.person == .type(0))
        expect(state.update(at: 590).frame.room?.keyLight == 0)
        let resting = state.update(at: 890).frame.room?.person
        expect(resting == .lean(3))
        state.reflect(typed, at: 890)
        expect(state.update(at: 890).frame.room?.person == resting)
        expect(state.update(at: 1_050).frame.room?.person == .type(1))
        expect(state.update(at: 1_741).frame.room?.person == .sit)

        guard let idle = sampler.poll(at: 13_001, enabled: true, read: { counters }) else { exit(1) }
        expect(idle.idle)
        state.reflect(idle, at: 13_001)
        state.setLowPower(true)
        expect(state.update(at: 13_001).frame.room?.screenIdle == true)
        expect(state.update(at: 13_001).frame.room?.lowPower == true)
        state.reflect(typed, at: 13_500)
        expect(state.update(at: 13_785).frame.room?.keyLight == 2)
        guard let protected = sampler.poll(at: 14_001, enabled: true, read: { nil }) else { exit(1) }
        state.reflect(protected, at: 14_001)
        expect(state.update(at: 14_001).frame.room?.secureInput == true)
        expect(state.update(at: 14_001).frame.room?.person == .sit)
        expect(sampler.poll(at: 14_002, enabled: false, read: { preconditionFailure("Read during pause") }) == nil)
        expect(sampler.deadline == nil)
    }

    private static func quietAndProps() {
        var state = SceneState(mode: .room, quiet: true)
        state.setVisible(true, at: 0)
        expect(state.update(at: 0).deadline == nil)
        state.perform(.keyboard, at: 100)
        expect(state.update(at: 210).frame.room?.person == .lean(2))
        expect(state.update(at: 395).frame.room?.keyLight == 2)
        state.perform(.mouse, at: 400)
        expect(state.update(at: 400).frame.room?.pointer == nil)
        expect(state.update(at: 400).frame.room?.person == .type(0))
        let clicking = state.update(at: 875).frame.room
        expect(clicking?.person == .holdingMouse(.click) && clicking?.pointer != nil)
        expect(clicking?.mousePressed == true)
        expect(state.update(at: 1_700).deadline == nil)
        expect(state.update(at: 1_700).frame.room?.movingClouds == false)
    }

    private static func mouseHand() {
        var motion = MouseMotion()
        motion.engage(at: 100, click: false)
        expect(motion.frame(at: 100)?.pose == .sit)
        if case .reachingMouse = motion.frame(at: 218)?.pose {} else { expect(false) }
        let start = motion.frame(at: 323)?.pointer
        let later = motion.frame(at: 442)?.pointer
        expect(start != nil && later != nil)
        expect(start!.point.x < later!.point.x)
        expect(motion.frame(at: 610)?.pose == .holdingMouse(.resting))

        let pullingBack = motion.frame(at: 835)?.pose
        expect(pullingBack != .sit && pullingBack != .holdingMouse(.resting))
        motion.engage(at: 835, click: false)
        expect(motion.frame(at: 835)?.pose == pullingBack)
        expect(motion.frame(at: 1_140)?.pose == .holdingMouse(.resting))
        expect(motion.giveWayToTyping(at: 1_140) == 1_315)
        expect(motion.frame(at: 1_315) == nil)
    }

    private static func invitingTheCat() {
        var state = SceneState(mode: .room, quiet: true)
        state.setVisible(true, at: 0)
        expect(state.update(at: 100).deadline == nil)
        state.perform(.yarn, at: 100)
        expect(state.update(at: 100).frame.cat == .between(.gather))
        let invited = state.update(at: 270)
        expect((invited.frame.room?.ball.x ?? 0) > YarnBall.restingX)
        expect(invited.deadline != nil)
        expect(state.update(at: 500).frame.cat == .leap)
        let landing = state.update(at: 890).frame
        expect(landing.cat == .land && landing.catPlacement.paws.y == 77)
        let playing = state.update(at: 2_970).frame
        expect(playing.cat == .bat && (playing.room?.ball.x ?? 0) > YarnBall.restingX)
        expect(state.update(at: 14_000).deadline == nil)
    }

    private static func floorToy() {
        let toy = PlushToy.resting()
        expect(RoomLayout.hit(at: toy.center) == .plush)
        var state = SceneState(mode: .room, quiet: true)
        state.setVisible(true, at: 0)
        expect(state.update(at: 0).frame.plush == toy)
        state.perform(.plush, at: 100)
        _ = state.update(at: 100)
        let moving = state.update(at: 200).frame.plush
        expect(moving.center.x < toy.center.x && moving.center.y < toy.center.y)

        var held = false
        var released = false
        var now: Milliseconds = 200
        while now < 8_000 {
            let update = state.update(at: now)
            if update.frame.plush.held {
                expect(update.frame.catPlacement.paws.y == PlushToy.floorY)
                held = true
            } else if held {
                released = true
            }
            guard let deadline = update.deadline, deadline > now else { break }
            now = deadline
        }
        let settled = state.update(at: 8_000)
        expect(held && released && settled.deadline == nil)
        expect(settled.frame.plush.center.y == toy.center.y)
    }

    private static func alternatingPlushPlay() {
        for mode in [SceneMode.cat, .room] {
            var state = SceneState(mode: mode, quiet: true)
            state.setVisible(true, at: 0)
            var now: Milliseconds = 100
            for round in 0..<3 {
                state.perform(.plush, at: now)
                let limit = now + 12_000
                var poses: Set<CatPose> = []
                var grip: CGPoint?
                var movedAfterRelease = false
                while true {
                    let update = state.update(at: now)
                    let toy = update.frame.plush
                    poses.insert(update.frame.cat)
                    if toy.behindPaws && toy.held { grip = toy.center }
                    if let grip, !toy.held, abs(toy.center.x - grip.x) > 5 { movedAfterRelease = true }
                    guard let deadline = update.deadline else { break }
                    expect(deadline > now && deadline <= limit)
                    now = deadline
                }
                if round == 1 {
                    expect(poses.isSuperset(of: [.wrestle(1), .wrestle(2), .wrestle(3)]))
                    expect(grip != nil && movedAfterRelease && !poses.contains(.mouth(1)))
                } else {
                    expect(poses.contains(.mouth(1)) && !poses.contains(.wrestle(2)))
                }
                now += 100
            }
        }
    }

    private static func fittedPlushContacts() {
        for coat in [CatCoat.xiaomi, .huahua, .songshu] {
            let contacts = coat.plushContacts!
            for mode in [SceneMode.room, .cat] {
                let canvas = CGRect(origin: .zero, size: mode.canvas)
                for x in [CGFloat(8), canvas.maxX - 8] {
                    for play in [PlushChase.Play.carry, .wrestle] {
                        let chase = PlushChase(droppedAt: x, from: canvas.midX, mode: mode, play: play, coat: coat)
                        var attachedPoses: Set<CatPose> = []
                        for t in stride(from: Milliseconds(0), through: chase.duration, by: 23) {
                            let frame = chase.frame(at: t, contacts: contacts)
                            let toy = frame.plush!
                            expect(canvas.contains(frame.placement.frame) && canvas.contains(toy.hitbox))
                            guard toy.held else { continue }
                            let contact: CGPoint
                            let mousePixel: CGPoint
                            switch frame.pose {
                            case .mouth(let i) where i > 0:
                                contact = contacts.bites[i]
                                mousePixel = CGPoint(x: 13.5, y: 7)
                            case .wrestle(let i) where i > 0:
                                contact = contacts.holds[i].grip
                                mousePixel = CGPoint(x: 14, y: 11)
                                expect(toy.coveringPaw == contacts.holds[i].nearPaw && toy.behindPaws)
                            default: continue
                            }
                            let target = frame.placement.scenePoint(for: contact)
                            let expected = PlushToy.attached(at: target, mousePixel: mousePixel, angle: toy.angle,
                                                             facingLeft: chase.facingLeft)
                            expect(hypot(toy.center.x - expected.center.x, toy.center.y - expected.center.y) < 0.001)
                            attachedPoses.insert(frame.pose)
                        }
                        expect(attachedPoses == (play == .carry ? [.mouth(1), .mouth(2)] : [.wrestle(1), .wrestle(2), .wrestle(3)]))
                    }
                }
            }
        }
    }

    private static func plushReplayAndDrag() {
        for mode in [SceneMode.cat, .room] {
            var state = SceneState(mode: mode, quiet: true)
            state.setVisible(true, at: 0)
            _ = state.update(at: 0)
            state.perform(.plush, at: 20)
            var held = false
            var queuedAt: Milliseconds?
            var previousHold = false
            var catches = 0
            var completedKicks = Set<CatPose>()
            var now: Milliseconds = 20
            while now < 20_000 {
                let update = state.update(at: now)
                let toy = update.frame.plush
                if toy.held && !previousHold { catches += 1 }
                previousHold = toy.held
                if toy.held && queuedAt == nil {
                    held = true
                    expect(!state.pickUpPlush(at: now))
                } else if held && !toy.held && queuedAt == nil {
                    queuedAt = now
                    for _ in 0..<4 { state.perform(.plush, at: now) }
                }
                if toy.behindPaws { completedKicks.insert(update.frame.cat) }
                guard update.deadline != nil else { break }
                now += 20
            }
            expect(queuedAt != nil && completedKicks.isSuperset(of: [.wrestle(1), .wrestle(2), .wrestle(3)]))
            expect(catches == 2 && now < 20_000)
            let idle = state.update(at: now).frame
            expect(state.pickUpPlush(at: now))
            let high = CGPoint(x: mode.canvas.width + 20, y: -12)
            state.perform(.movePlush(high), at: now)
            let tracked = state.update(at: now).frame
            expect(tracked.cat == .gaze(1) && !tracked.catPlacement.facingLeft)
            expect(tracked.plush.center == CGPoint(x: mode.canvas.width - 8, y: 5))
            expect(!state.canHandOffCat(at: now))
            state.perform(.cancelPlushDrag, at: now)
            expect(state.update(at: now).frame.plush == idle.plush)

            for near in [false, true] {
                let paws = state.update(at: now).frame.catPlacement.paws
                let target = near ? CGPoint(x: paws.x - 4, y: paws.y - 4) : CGPoint(x: 8, y: 7)
                expect(state.pickUpPlush(at: now))
                state.perform(.movePlush(target), at: now)
                let inHand = state.update(at: now).frame
                expect(inHand.catPlacement.facingLeft && inHand.plush.center == target)
                state.perform(.dropPlush(target), at: now)
                let first = state.update(at: now)
                expect(first.frame.plush.center == target && first.deadline != nil)
                var caught = false, landed = false
                var poses = Set<CatPose>()
                let canvas = CGRect(origin: .zero, size: mode.canvas)
                let start = now
                repeat {
                    now += 20
                    let update = state.update(at: now)
                    let frame = update.frame
                    expect(canvas.contains(frame.catPlacement.frame) && canvas.contains(frame.plush.hitbox))
                    if !caught && !frame.plush.held {
                        if frame.cat != .wrestle(0) {
                            expect(abs(frame.plush.center.x - target.x) < 0.01)
                        }
                        let floor = mode == .cat ? CompactLayout.floorY : PlushToy.floorY
                        if abs(frame.plush.center.y - (floor - 3)) < 0.05 { landed = true }
                    }
                    if frame.plush.held {
                        caught = true
                        poses.insert(frame.cat)
                    }
                    if update.deadline == nil { break }
                } while now - start < 12_000
                expect(landed && caught && now - start < 12_000)
                if near { expect(poses.isSuperset(of: [.wrestle(1), .wrestle(2), .wrestle(3)])) }
                else { expect(poses.contains(.mouth(1))) }
            }
            expect(state.pickUpPlush(at: now))
            state.perform(.movePlush(high), at: now)
            state.setVisible(false, at: now)
            state.setVisible(true, at: now + 2_000)
            expect(state.update(at: now + 2_000).frame.plush == PlushToy.resting(
                at: mode == .cat ? CompactLayout.rightToyX : PlushToy.homeX,
                floorY: mode == .cat ? CompactLayout.floorY : PlushToy.floorY, facingLeft: true))
            expect(state.pickUpPlush(at: now + 2_000))
            state.setMode(mode == .cat ? .room : .cat, at: now + 2_100)
            state.perform(.dropPlush(high), at: now + 2_150)
            expect(state.update(at: now + 2_150).deadline == nil)
        }
    }

    private static func roomProps() {
        var taps = RoomPropActivity()
        let drawer = RoomProp.drawer(.middle)
        let pillow = RoomProp.pillow(.left)
        let plant = RoomProp.plant(.desk)
        for prop in RoomProp.all {
            expect(RoomLayout.hit(at: CGPoint(x: prop.area.midX, y: prop.area.midY)) == .prop(prop))
        }
        expect(!taps.tap(drawer, at: 10))
        expect(taps.sample(at: 250).frames.first?.movement ?? 0 > 0.5)
        expect(!taps.tap(plant, at: 260))
        expect(!taps.tap(drawer, at: 300))
        expect(taps.tap(drawer, at: 520))
        let active = taps.sample(at: 630)
        expect(active.frames.first { $0.prop == drawer }?.surprise == true)
        expect(active.frames.first { $0.prop == plant }?.surprise == false)
        expect(!taps.tap(plant, at: 2_100))
        expect(!taps.tap(plant, at: 2_320))
        expect(taps.tap(plant, at: 2_550))
        expect(taps.sample(at: 6_100).frames.isEmpty)

        var scene = SceneState(mode: .room, quiet: true)
        scene.setVisible(true, at: 0)
        for moment: Milliseconds in [100, 360, 610] {
            scene.perform(.prop(pillow), at: moment)
            _ = scene.update(at: moment)
        }
        let play = scene.update(at: 1_600).frame
        expect(play.room?.props.first?.surprise == true)
        if case .knead = play.cat { expect(play.catPlacement.paws.x == 38) }
        else { expect(false) }
        scene.setMode(.cat, at: 1_900)
        expect(scene.update(at: 1_900).frame.room == nil)
    }

    private static func timeOfDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        func reading(_ hour: Int, _ minute: Int = 0, _ second: Int = 0) -> (light: WindowLight, next: Milliseconds) {
            let date = Date(timeIntervalSince1970: Double(hour * 3_600 + minute * 60 + second))
            return WindowLight.reading(date, calendar: calendar)
        }
        expect(reading(0).light.earlier == .night)
        expect(reading(8, 0, 43).next == 17_000)
        expect(reading(8).light.earlier == .morning)
        expect(reading(12).light.earlier == .day)
        expect(reading(18).light == .dusk)
        expect(reading(23, 59).light == reading(0).light)
        let earlier = reading(16).light
        let later = reading(17, 30).light
        expect(earlier.earlier == .day && earlier.later == .dusk)
        expect(earlier.blend > 0 && earlier.blend < later.blend && later.blend < 1)
        let utcEvening = reading(18).light
        calendar.timeZone = TimeZone(secondsFromGMT: 8 * 3_600)!
        expect(reading(18).light != utcEvening)
        expect(reading(18).light.earlier == .night)
        var state = SceneState(mode: .room, quiet: true)
        state.setVisible(true, at: 0)
        state.setWindowLight(utcEvening)
        expect(state.update(at: 0).frame.room?.light == utcEvening)
        state.setWindowLight(reading(18).light)
        expect(state.update(at: 100).frame.room?.light.earlier == .night)
    }

    private static func screenProjects() {
        var scene = SceneState(mode: .room, quiet: true)
        scene.setVisible(true, at: 0)
        scene.perform(.keyboard, at: 100)
        expect(scene.update(at: 100).frame.room?.screen.progress == 0)
        expect(scene.update(at: 370).frame.room?.screen.progress == 1)
        expect(scene.update(at: 391).frame.room?.screen.progress == 1)
        expect(scene.update(at: 505).frame.room?.screen.progress == 2)
        expect(scene.update(at: 1_200).frame.room?.screen.progress == 2)
        for index in 0..<4 { scene.perform(.monitor, at: 1_201 + Milliseconds(index)) }
        expect(scene.update(at: 1_205).frame.room?.screen.progress == 2)

        var work = ScreenWork()
        func strokes(_ count: Int, from start: Milliseconds) {
            for index in 0..<count {
                let time = start + Milliseconds(index) * 100
                work.handleStroke(time, at: time)
            }
        }
        strokes(6, from: 100)
        let preview = work.update(at: 850, typing: true, night: false).screen
        expect(preview.phase == .preview(1) && preview.progress == 6)
        expect(ScreenArtwork.monitor(preview).width == 68)

        work.switchChannel()
        strokes(8, from: 3_000)
        expect(work.update(at: 3_701, typing: true, night: true).sky == nil)
        let stars = work.update(at: 4_200, typing: false, night: true)
        expect(stars.screen.phase == .finished && stars.sky == .constellation(.cat))
        expect(ScreenArtwork.sky(stars.sky!).height == 27)

        work.switchChannel()
        strokes(8, from: 7_100)
        expect(work.keepsakes.drawing == .fish)
        let paint = work.update(at: 7_810, typing: false, night: false).screen
        expect(paint.sticker == .fish && paint.progress == 8)
        expect(ScreenArtwork.monitor(paint).height == 45)

        work.switchChannel()
        strokes(6, from: 8_000)
        let start: Milliseconds = 8_740
        let answer: Milliseconds = 10_790
        let rhythm = ScreenWork.signal(0)
        for index in rhythm.indices {
            let sample = work.update(at: start + Milliseconds(index) * 270, typing: false, night: false)
            expect(sample.screen.phase == .sending(index, lit: rhythm[index]) && sample.sky == nil)
        }
        for index in rhythm.indices {
            let sample = work.update(at: answer + Milliseconds(index) * 270, typing: false, night: false)
            expect(sample.screen.phase == .replying(index, lit: rhythm[index]))
            expect(sample.sky == .rooftop(lit: rhythm[index]))
        }
        expect(work.update(at: 12_420, typing: false, night: false).sky == nil)
    }

    private static func catAtTheKeyboard() {
        var scene = SceneState(mode: .room, quiet: false)
        scene.setVisible(true, at: 0)
        scene.perform(.keyboard, at: 100)
        var now: Milliseconds = 100
        var stepped = false
        while now < 30_000 {
            let update = scene.update(at: now)
            if let room = update.frame.room, room.person == .makeRoom, room.keyLight > 0, room.screen.pawPrint {
                stepped = true
                break
            }
            guard let next = update.deadline, next > now else { break }
            now = next
        }
        expect(stepped && scene.screenKeepsakes.paw)
    }

    private static func artAndLayout() {
        let atlas = Artwork.catAtlas()
        expect(atlas.textureRect(for: .sit).minY > atlas.textureRect(for: .defensive(3)).minY)
        let backdrop = Artwork.roomBackground()
        expect(backdrop.width == 384)
        expect(alpha(in: backdrop, x: 254, y: 47) == 0)
        expect(alpha(in: backdrop, x: 283, y: 192) == 0)
        expect(alpha(in: backdrop, x: 118, y: 228) >= 250)
        expect(alpha(in: backdrop, x: 232, y: 125) == 0)
        expect(alpha(in: backdrop, x: 250, y: 86) >= 250)
        let person = Artwork.personAtlas()
        expect(person.tiles.count == PersonTile.allCases.count)
        let seated = SpriteRaster(person.image.cropping(to: person.tiles[.rest]!)!)
        for tile in person.tiles.values {
            let frame = person.image.cropping(to: tile)!
            expect((33..<58).contains { alpha(in: frame, x: $0, y: 148) > 128 })
            expect((68..<110).contains { alpha(in: frame, x: $0, y: 148) > 128 })
        }
        for tile in [PersonTile.lean1, .lean2, .lean3, .lean4, .type, .typeDown, .typeUp] {
            let leaning = SpriteRaster(person.image.cropping(to: person.tiles[tile]!)!)
            let feet = 125 * leaning.width * 4
            expect(leaning.bytes[feet...] == seated.bytes[feet...])
        }
        let life = Artwork.catLifeAtlas()
        expect((0..<4).allSatisfy { life.tiles[.wash($0)] != nil })
        expect(life.tiles[.knead(2)] != nil && life.tiles[.gaze(2)] != nil)
        expect(life.tiles[.rub(1)] != nil && life.tiles[.hunt(1)] != nil && life.tiles[.mouth(2)] != nil)
        expect((0..<4).allSatisfy { life.tiles[.scratch($0)] != nil && life.tiles[.wrestle($0)] != nil })
        expect(atlas.tiles[.nap] != nil && atlas.tiles[.shake(1)] != nil)
        let window = WindowArtwork(background: backdrop)
        expect(window.phases.count == WindowPhase.allCases.count)
        expect(alpha(in: window.skyMask, x: 70, y: 34) == 255)
        expect(alpha(in: window.skyMask, x: 70, y: 116) == 0)
        let day = SpriteRaster(window.phases[.day]!)
        let night = SpriteRaster(window.phases[.night]!)
        let skyPixel = (44 * day.width + 70) * 4
        expect(Int(day.bytes[skyPixel + 1]) > Int(night.bytes[skyPixel + 1]) + 70)
        expect(Artwork.roomAtlas().tiles[.keyboard(2)] != nil)
        let glass = RoomLayout.glassMask()
        expect(!glass.contains(CGPoint(x: 1, y: 59)))
        expect(glass.contains(CGPoint(x: 35, y: 59)))
        expect(RoomLayout.hit(at: CGPoint(x: 48, y: 38)) == .glass)
        expect(RoomLayout.hit(at: CGPoint(x: 49, y: 62)) == .pet)
        expect(RoomLayout.hit(at: CGPoint(x: 149, y: 54)) == .monitor)
        expect(RoomLayout.hit(at: CGPoint(x: 139, y: 76)) == .keyboard)
        expect(RoomLayout.hit(at: CGPoint(x: 151, y: 76)) == .mouse)
        expect(RoomLayout.hit(at: CGPoint(x: YarnBall.restingX, y: 74)) == .yarn)
    }

    private static func roomAppearance() {
        let backdrop = Artwork.roomBackground()
        let skylinePixel = (70 * 140 + 110) * 4
        let flowerPixel = (101 * 140 + 4) * 4
        let skylineSamples = skylinePixel..<(skylinePixel + 3)
        let flower = flowerPixel..<(flowerPixel + 4)
        let scenes = WindowScene.allCases.map { WindowArtwork(background: backdrop, scene: $0) }
        let dusk = scenes.map { SpriteRaster($0.phases[.dusk]!) }
        expect(Set(dusk.map { Array($0.bytes[skylineSamples]) }).count == 3)
        for (window, plate) in zip(scenes, dusk) {
            expect(window.phases.count == WindowPhase.allCases.count)
            expect(plate.bytes[flower] == dusk[0].bytes[flower])
            expect(alpha(in: window.skyMask, x: 70, y: 24) == 255)
            expect(alpha(in: window.skyMask, x: 70, y: 116) == 0)
            let sky = (30 * plate.width + 70) * 4 + 1
            let day = SpriteRaster(window.phases[.day]!)
            let night = SpriteRaster(window.phases[.night]!)
            expect(Int(day.bytes[sky]) > Int(night.bytes[sky]) + 70)
        }
        expect(alpha(in: scenes[1].skyMask, x: 79, y: 57) == 0)
        expect(alpha(in: scenes[2].skyMask, x: 8, y: 51) == 0)
        expect(alpha(in: scenes[2].skyMask, x: 65, y: 54) == 255)
        expect(CatCoat.allCases.map(\.title) == ["橘猫", "小咪", "花花", "松鼠"])
        expect(CatCoat(savedValue: "brownTabby") == .huahua && CatCoat(savedValue: nil) == .orange)
        let orange = CatArtwork(coat: .orange)
        var drawings: [CatPose: Set<Data>] = [:]
        for coat in CatCoat.allCases {
            expect(CatCoat(savedValue: coat.rawValue) == coat)
            let cat = coat == .orange ? orange : CatArtwork(coat: coat)
            expect(cat.base.tiles == orange.base.tiles && cat.life.tiles == orange.life.tiles)
            for pose in [CatPose.sit, .blink, .defensive(3), .nap, .step(1), .wash(2), .knead(1),
                         .gaze(2), .mouth(1), .scratch(1), .wrestle(2)] {
                let atlas = cat.base.tiles[pose] == nil ? cat.life : cat.base
                let tile = SpriteRaster(atlas.image.cropping(to: atlas.tiles[pose]!)!)
                expect(tile.bytes[3] == 0 && stride(from: 3, to: tile.bytes.count, by: 4).contains { tile.bytes[$0] > 200 })
                expect(drawings[pose, default: []].insert(Data(tile.bytes)).inserted)
            }
        }
    }

    private static func alpha(in image: CGImage, x: Int, y: Int) -> UInt8 {
        guard let pixel = image.cropping(to: CGRect(x: x, y: y, width: 1, height: 1)),
              let context = CGContext(
                data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { fatalError("Could not sample artwork") }
        context.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return context.data!.assumingMemoryBound(to: UInt8.self)[3]
    }
}
