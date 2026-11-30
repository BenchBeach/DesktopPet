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
        desktopReflection()
        mouseHand()
        screenProjects()
        catAtTheKeyboard()
        quietAndProps()
        invitingTheCat()
        floorToy()
        roomProps()
        timeOfDay()
        artAndLayout()
        print("MyCat scene checks passed.")
    }

    private static func expect(_ condition: @autoclosure () -> Bool, line: UInt = #line) {
        if !condition() {
            print("SceneChecks.swift:\(line): check failed")
            exit(1)
        }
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

        var compact = SceneState(mode: .cat, quiet: false)
        compact.setVisible(true, at: 0)
        expect(compact.update(at: 121_500).frame.sleepEffect?.kind == .bubble)
        expect(compact.update(at: 124_300).frame.sleepEffect?.kind == .burst)
        expect(compact.update(at: 126_000).frame.cat == .nap)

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
        expect(landing.cat == .land && landing.catPlacement?.paws.y == 77)
        let playing = state.update(at: 2_970).frame
        expect(playing.cat == .bat && (playing.room?.ball.x ?? 0) > YarnBall.restingX)
        expect(state.update(at: 14_000).deadline == nil)
    }

    private static func floorToy() {
        let toy = PlushToy.resting()
        expect(RoomLayout.hit(at: toy.center) == .plush)
        var state = SceneState(mode: .room, quiet: true)
        state.setVisible(true, at: 0)
        expect(state.update(at: 0).frame.room?.plush == toy)
        state.perform(.plush, at: 100)
        _ = state.update(at: 100)
        let moving = state.update(at: 200).frame.room!.plush
        expect(moving.center.x < toy.center.x && moving.center.y < toy.center.y)

        var held = false
        var released = false
        var now: Milliseconds = 200
        while now < 8_000 {
            let update = state.update(at: now)
            if let plush = update.frame.room?.plush, plush.held {
                expect(update.frame.catPlacement?.paws.y == PlushToy.floorY)
                held = true
            } else if held {
                released = true
            }
            guard let deadline = update.deadline, deadline > now else { break }
            now = deadline
        }
        let settled = state.update(at: 8_000)
        expect(held && released && settled.deadline == nil)
        expect(settled.frame.room?.plush.center.y == toy.center.y)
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
        if case .knead = play.cat { expect(play.catPlacement?.paws.x == 38) }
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
        expect(life.tiles[.wash(1)] != nil && life.tiles[.knead(2)] != nil && life.tiles[.gaze(2)] != nil)
        expect(life.tiles[.rub(1)] != nil && life.tiles[.hunt(1)] != nil && life.tiles[.mouth(2)] != nil)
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
