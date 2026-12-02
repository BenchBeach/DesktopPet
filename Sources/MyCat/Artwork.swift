import CoreGraphics
import Foundation
import ImageIO

enum CompactLayout {
    static let size = CGSize(width: 96, height: 48)
    static let floorY: CGFloat = 43
    static let catScale: CGFloat = 0.88
    static let leftCatX: CGFloat = 32
    static let rightCatX: CGFloat = 64
    static let leftToyX: CGFloat = 36
    static let rightToyX: CGFloat = 60

    static func otherToyPosition(from x: CGFloat) -> CGFloat {
        x >= size.width / 2 ? leftToyX : rightToyX
    }

    static func hit(at point: CGPoint, cat: CatPlacement, plush: PlushToy) -> SceneAction {
        if plush.hitbox.contains(point) { return .plush }
        return cat.hitBox.contains(point) ? .pet : .dragArea
    }
}

enum RoomLayout {
    static let size = CGSize(width: 192, height: 120)
    static let glass = CGRect(x: 17.5, y: 12, width: 70, height: 61)
    static let person = CGRect(x: 88, y: 36.5, width: 72, height: 80)
    static let monitor = CGRect(x: 123.5, y: 41.5, width: 39.5, height: 23.5)
    static let keyboard = CGRect(x: 122.5, y: 74.5, width: 21, height: 4.5)
    static let mouse = CGRect(x: 146, y: 74, width: 7.5, height: 5)

    private static let hotspots: [(SceneAction, CGRect)] = [
        (.monitor, monitor.insetBy(dx: -2, dy: -2)),
        (.keyboard, keyboard.insetBy(dx: -1, dy: -1)),
        (.mouse, mouse.insetBy(dx: -1, dy: -1)),
        (.person, CGRect(x: 92, y: 41, width: 31, height: 66)),
    ]

    static func hit(
        at point: CGPoint, cat: CatPlacement = .cushion, ball: YarnBall = YarnBall(), plush: PlushToy = .resting()
    ) -> SceneAction {
        if CGRect(x: ball.x - 4.5, y: 68.5, width: 9, height: 9).contains(point) { return .yarn }
        if !plush.held && plush.hitbox.contains(point) { return .plush }
        if let prop = RoomProp.all.first(where: { $0.contains(point) }) { return .prop(prop) }
        if cat.hitBox.contains(point) { return .pet }
        if let hotspot = hotspots.first(where: { $0.1.contains(point) }) { return hotspot.0 }
        if glass.contains(point) {
            let local = CGPoint(x: point.x - glass.minX, y: glass.maxY - point.y)
            if glassMask().contains(local) { return .glass }
        }
        return .dragArea
    }

    static func glassMask() -> CGPath {
        let w = glass.width
        let h = glass.height
        let shoulder = h - 25
        let path = CGMutablePath()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: 0, y: shoulder))
        path.addCurve(to: CGPoint(x: w / 2, y: h),
                      control1: CGPoint(x: 0, y: shoulder + 15),
                      control2: CGPoint(x: 16, y: h))
        path.addCurve(to: CGPoint(x: w, y: shoulder),
                      control1: CGPoint(x: w - 16, y: h),
                      control2: CGPoint(x: w, y: shoulder + 15))
        path.addLine(to: CGPoint(x: w, y: 0))
        path.closeSubpath()
        return path.copy()!
    }
}

struct Pixels {
    let context: CGContext
    let height: Int
    let x: Int
    let y: Int

    init(width: Int, height: Int) {
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            preconditionFailure("Could not allocate a sprite artwork buffer")
        }
        context.setAllowsAntialiasing(false)
        context.interpolationQuality = .none
        self.init(context: context, height: height, x: 0, y: 0)
    }

    private init(context: CGContext, height: Int, x: Int, y: Int) {
        self.context = context
        self.height = height
        self.x = x
        self.y = y
    }

    func offset(_ x: Int, _ y: Int) -> Pixels {
        Pixels(context: context, height: height, x: self.x + x, y: self.y + y)
    }

    func rect(_ x: Int, _ y: Int, _ width: Int, _ height: Int, _ rgb: UInt32, alpha: CGFloat = 1) {
        context.setFillColor(
            red: CGFloat((rgb >> 16) & 255) / 255,
            green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255,
            alpha: alpha
        )
        context.fill(area(x, y, width, height))
    }

    func draw(_ image: CGImage, x: Int, y: Int, width: Int, height: Int) {
        context.draw(image, in: area(x, y, width, height))
    }

    func shift(_ image: CGImage, x: Int, y: Int, width: Int, height: Int, by delta: Int) {
        let rect = CGRect(x: x, y: y, width: width, height: height)
        guard let patch = image.cropping(to: rect) else { return }
        context.clear(area(x, y, width, height))
        draw(patch, x: x, y: y + delta, width: width, height: height)
    }

    private func area(_ x: Int, _ y: Int, _ width: Int, _ height: Int) -> CGRect {
        CGRect(x: self.x + x, y: self.height - (self.y + y + height), width: width, height: height)
    }

    func image() -> CGImage {
        guard let image = context.makeImage() else { preconditionFailure("Could not create a sprite texture") }
        return image
    }
}

struct Atlas<Key: Hashable> {
    let image: CGImage
    let tiles: [Key: CGRect]

    func textureRect(for key: Key) -> CGRect {
        guard let tile = tiles[key] else { preconditionFailure("Missing sprite frame: \(key)") }
        return CGRect(
            x: tile.minX / CGFloat(image.width),
            // Atlas tiles are laid out from the top. AppKit layers address image contents from the bottom.
            y: (CGFloat(image.height) - tile.maxY) / CGFloat(image.height),
            width: tile.width / CGFloat(image.width),
            height: tile.height / CGFloat(image.height)
        )
    }
}

struct CatArtwork {
    let base: Atlas<CatPose>
    let life: Atlas<CatPose>

    init(coat: CatCoat) {
        base = Artwork.catAtlas(coat: coat)
        life = Artwork.catLifeAtlas(coat: coat)
    }
}

private struct AtlasBuilder<Key: Hashable> {
    private let canvas: Pixels
    private let width: Int
    private let height: Int
    private var x = 0
    private var y = 0
    private var rowHeight = 0
    private var tiles: [Key: CGRect] = [:]

    init(width: Int, height: Int) {
        self.width = width
        self.height = height
        canvas = Pixels(width: width, height: height)
    }

    mutating func add(_ key: Key, width: Int, height: Int, draw: (Pixels) -> Void) {
        if x + width > self.width {
            x = 0
            y += rowHeight
            rowHeight = 0
        }
        precondition(y + height <= self.height && tiles[key] == nil)
        tiles[key] = CGRect(x: x, y: y, width: width, height: height)
        canvas.context.saveGState()
        canvas.context.clip(to: CGRect(x: x, y: self.height - y - height, width: width, height: height))
        draw(canvas.offset(x, y))
        canvas.context.restoreGState()
        x += width
        rowHeight = max(rowHeight, height)
    }

    func makeAtlas() -> Atlas<Key> {
        Atlas(image: canvas.image(), tiles: tiles)
    }
}

enum RoomSprite: Hashable {
    case windowGlow, cushionShadow
    case signal(Int), ship, beam, airplane, yarn(Int)
    case cursor(Bool), transmission, battery, padlock
    case keyboard(Int), mouse(Bool)
}

enum PersonTile: Int, CaseIterable {
    case rest, wave, type, reach, typeDown, typeUp, waveRaised, restBreath, reachClick
    case lean1, lean2, lean3, lean4
    case makeRoom
    case reach1, reach2, reach3, reach4, reach5, reach6, reachForward, reachBack
}

enum Artwork {
    static func icon() -> CGImage {
        let p = Pixels(width: 16, height: 16)
        p.rect(3, 3, 2, 4, 0x000000)
        p.rect(11, 3, 2, 4, 0x000000)
        p.rect(3, 6, 10, 3, 0x000000)
        p.rect(2, 8, 3, 3, 0x000000)
        p.rect(7, 8, 2, 3, 0x000000)
        p.rect(11, 8, 3, 3, 0x000000)
        p.rect(4, 11, 8, 2, 0x000000)
        p.rect(6, 13, 4, 1, 0x000000)
        return p.image()
    }

    static func catAtlas(coat: CatCoat = .orange) -> Atlas<CatPose> {
        let sheet = asset("Tabby", width: 288, height: 192, subdirectory: coat.artDirectory)
        let frames = (0..<6).map { index in
            sheet.cropping(to: CGRect(x: index % 3 * 96, y: index / 3 * 96, width: 96, height: 96))!
        }
        var atlas = AtlasBuilder<CatPose>(width: 576, height: 384)
        let poses: [CatPose] = [.sit, .blink, .held, .alert]
            + (0..<4).map(CatPose.pet) + (0..<6).map(CatPose.eat) + (1...3).map(CatPose.defensive)
        for pose in poses {
            atlas.add(pose, width: 96, height: 96) { drawCat($0, pose, frames: frames) }
        }
        addSleepFrames(to: &atlas, coat: coat)
        return atlas.makeAtlas()
    }

    private static func addSleepFrames(to atlas: inout AtlasBuilder<CatPose>, coat: CatCoat) {
        let life = asset("CatLife", width: 384, height: 288, subdirectory: coat.artDirectory)
        let nap = life.cropping(to: CGRect(x: 0, y: 0, width: 96, height: 96))!
        let wake = life.cropping(to: CGRect(x: 96, y: 0, width: 96, height: 96))!
        let awakePixels = SpriteRaster(wake)
        let (_, _, landmarks) = catLandmarks(for: .stir)
        let stirring = SpriteRaster(nap).tween(to: awakePixels, by: 0.53, landmarks: landmarks).image()
        let sleeping: [(CatPose, CGImage)] = [(.nap, nap), (.wake, wake), (.between(.stir), stirring)]
        for (pose, frame) in sleeping {
            atlas.add(pose, width: 96, height: 96) { $0.draw(frame, x: 0, y: 0, width: 96, height: 96) }
        }
        for (step, direction) in [-1.0, 1.0].enumerated() {
            let face = awakePixels.tween(to: awakePixels, by: 0.45,
                landmarks: [.init(63, 49, 9 * direction, -3, radius: 20),
                            .init(73, 63, 7 * direction, 2 * direction, radius: 17)]).image()
            atlas.add(.shake(step), width: 96, height: 96) { $0.draw(face, x: 0, y: 0, width: 96, height: 96) }
        }
    }

    static func catLifeAtlas(coat: CatCoat = .orange) -> Atlas<CatPose> {
        let image = asset("CatLife", width: 384, height: 288, subdirectory: coat.artDirectory)
        let poses: [CatPose] = [
            .nap, .wake, .stretch, .rise, .step(0), .step(1), .step(2), .step(3),
            .crouch, .leap, .land, .bat
        ]
        var atlas = AtlasBuilder<CatPose>(width: 768, height: 576)
        var frames: [CatPose: SpriteRaster] = [:]
        for (index, pose) in poses.enumerated() where pose != .nap && pose != .wake {
            let tile = CGRect(x: index % 4 * 96, y: index / 4 * 96, width: 96, height: 96)
            let frame = image.cropping(to: tile)!
            frames[pose] = SpriteRaster(frame)
            atlas.add(pose, width: 96, height: 96) { $0.draw(frame, x: 0, y: 0, width: 96, height: 96) }
        }
        for transition in CatTransition.allCases where transition != .stir {
            let (from, to, marks) = catLandmarks(for: transition)
            let frame = frames[from]!.tween(to: frames[to]!, by: 0.53, landmarks: marks).image()
            atlas.add(.between(transition), width: 96, height: 96) { $0.draw(frame, x: 0, y: 0, width: 96, height: 96) }
        }
        let habitPoses = (0..<3).map(CatPose.knead) + (0..<3).map(CatPose.gaze)
        let floorPoses = (0..<3).map(CatPose.rub) + (0..<3).map(CatPose.hunt) + (0..<3).map(CatPose.mouth)
        let playPoses = (0..<4).map(CatPose.scratch) + (0..<4).map(CatPose.wrestle)
        for (name, columns, rows, poses) in [("CatWash", 2, 2, (0..<4).map(CatPose.wash)),
                                             ("CatHabits", 3, 2, habitPoses), ("CatFloor", 3, 3, floorPoses),
                                             ("CatPlay", 4, 2, playPoses)] {
            let sheet = asset(name, width: columns * 96, height: rows * 96, subdirectory: coat.artDirectory)
            for (index, pose) in poses.enumerated() {
                let tile = CGRect(x: index % columns * 96, y: index / columns * 96, width: 96, height: 96)
                let frame = sheet.cropping(to: tile)!
                atlas.add(pose, width: 96, height: 96) { $0.draw(frame, x: 0, y: 0, width: 96, height: 96) }
            }
        }
        return atlas.makeAtlas()
    }

    private static func catLandmarks(for transition: CatTransition) -> (CatPose, CatPose, [SpriteRaster.Landmark]) {
        switch transition {
        case .stir:
            (.nap, .wake, [.init(66, 66, 4, -7, radius: 21), .init(32, 62, 2, 5, radius: 25)])
        case .release:
            (.stretch, .rise, [.init(68, 68, 2, -12, radius: 21), .init(29, 49, -2, 5, radius: 22),
                               .init(79, 84, -11, -2, radius: 16), .init(19, 42, 0, 24, radius: 18)])
        case .gather:
            (.rise, .crouch, [.init(70, 56, 0, 11, radius: 24), .init(31, 59, 4, 7, radius: 23),
                              .init(17, 67, -1, -17, radius: 18)])
        case .takeOff:
            (.crouch, .leap, [.init(68, 67, 5, -12, radius: 22), .init(51, 81, 27, -11, radius: 20),
                              .init(31, 80, -10, -5, radius: 16), .init(16, 57, -1, 7, radius: 17)])
        case .prepareLanding:
            (.leap, .land, [.init(73, 54, -4, 7, radius: 22), .init(79, 70, -7, 14, radius: 19),
                            .init(24, 73, 8, -3, radius: 18), .init(16, 60, -1, -13, radius: 18)])
        case .settle:
            (.land, .step(1), [.init(69, 61, 2, -2, radius: 22), .init(32, 63, 4, 4, radius: 22),
                               .init(17, 46, -5, 22, radius: 18)])
        case .reach:
            (.step(1), .bat, [.init(73, 57, -5, -4, radius: 20), .init(68, 82, 12, -15, radius: 17),
                             .init(24, 66, 5, 9, radius: 24)])
        }
    }

    static func personAtlas() -> Atlas<PersonTile> {
        let sheet = asset("Person", width: 288, height: 320)
        let base = (0..<4).map { index in
            sheet.cropping(to: CGRect(x: index % 2 * 144, y: index / 2 * 160, width: 144, height: 160))!
        }
        let sit = SpriteRaster(base[0])
        let keys = SpriteRaster(base[2])
        let lean: [SpriteRaster.Landmark] = [
            .init(33, 31, 17, 1, radius: 25), .init(48, 39, 15, 6, radius: 25),
            .init(35, 58, 8, -3, radius: 19), .init(42, 76, 1, -1, radius: 18),
            .init(68, 78, 10, -5, radius: 17),
        ]
        let typing = sit.tween(to: keys, by: 1, landmarks: lean, pinBelow: 94).image()
        let toMouse: [SpriteRaster.Landmark] = [
            .init(35, 31, 4, -1, radius: 25), .init(40, 58, 7, -4, radius: 23),
            .init(47, 75, 11, -5, radius: 20), .init(63, 78, 27, -4, radius: 28),
            .init(75, 79, 42, -4, radius: 32),
        ]
        let reach = SpriteRaster(reachArtwork(from: base[3]))
        let hand = sit.tween(to: reach, by: 1, landmarks: toMouse, pinBelow: 84, pinBlendRows: 3)
        var atlas = AtlasBuilder<PersonTile>(width: 576, height: 960)
        for tile in PersonTile.allCases {
            let image: CGImage
            switch tile {
            case .rest, .restBreath: image = base[0]
            case .wave, .waveRaised: image = base[1]
            case .reach1, .reach2, .reach3, .reach4, .reach5, .reach6:
                let t = Double(tile.rawValue - PersonTile.reach1.rawValue + 1) / 7
                image = sit.tween(to: reach, by: t, landmarks: toMouse, pinBelow: 84, pinBlendRows: 3).image()
            case .reach:
                image = hand.image()
            case .reachClick, .reachForward, .reachBack:
                let movement: (x: Double, y: Double)
                switch tile {
                case .reachClick: movement = (1, 3)
                case .reachForward: movement = (4, -2)
                default: movement = (-4, 0)
                }
                image = hand.tween(to: hand, by: 0.46,
                    landmarks: [.init(113, 75, movement.x, movement.y, radius: 19)],
                    pinBelow: 84, pinBlendRows: 3).image()
            case .type, .typeDown, .typeUp: image = typing
            case .makeRoom:
                image = sit.tween(to: sit, by: 0.45, landmarks: [
                    .init(68, 80, 5, -21, radius: 21), .init(51, 76, 0, -9, radius: 16),
                    .init(42, 34, -5, -2, radius: 19),
                ], pinBelow: 94).image()
            case .lean1, .lean2, .lean3, .lean4:
                let t = Double(tile.rawValue - PersonTile.lean1.rawValue + 1) / 5
                image = sit.tween(to: keys, by: t, landmarks: lean, pinBelow: 94).image()
            }
            atlas.add(tile, width: 144, height: 160) { pixels in
                pixels.draw(image, x: 0, y: 0, width: 144, height: 160)
                switch tile {
                case .typeDown: pixels.shift(image, x: 61, y: 64, width: 22, height: 11, by: 1)
                case .typeUp: pixels.shift(image, x: 70, y: 74, width: 23, height: 13, by: -2)
                case .waveRaised: pixels.shift(image, x: 53, y: 36, width: 24, height: 20, by: -2)
                case .restBreath: pixels.shift(image, x: 25, y: 39, width: 21, height: 19, by: -1)
                default: break
                }
            }
        }
        return atlas.makeAtlas()
    }

    private static func reachArtwork(from image: CGImage) -> CGImage {
        let pixels = Pixels(width: 144, height: 160)
        pixels.draw(image, x: 0, y: 0, width: 144, height: 160)
        let sleeve = image.cropping(to: CGRect(x: 68, y: 71, width: 12, height: 10))!
        let hand = image.cropping(to: CGRect(x: 80, y: 71, width: 23, height: 10))!
        pixels.context.clear(CGRect(x: 68, y: 79, width: 55, height: 10))
        pixels.draw(sleeve, x: 68, y: 71, width: 31, height: 10)
        pixels.draw(hand, x: 99, y: 71, width: 23, height: 10)
        return pixels.image()
    }

    static func roomBackground() -> CGImage {
        asset("DuskRoom", width: 384, height: 240)
    }

    static func windowLandscape(_ scene: WindowScene) -> CGImage? {
        switch scene {
        case .neighborhood: nil
        case .metropolis: asset("WindowCity", width: 140, height: 122)
        case .countryside: asset("WindowFields", width: 140, height: 122)
        }
    }

    static func plushMouse() -> CGImage {
        let p = Pixels(width: 27, height: 18)
        p.rect(0, 12, 2, 2, 0x5b4856)
        p.rect(1, 14, 5, 2, 0x775d65)
        p.rect(4, 12, 5, 3, 0x7f616b)
        p.rect(8, 6, 13, 11, 0x3c3446)
        p.rect(5, 8, 20, 8, 0x3c3446)
        p.rect(22, 10, 5, 3, 0x463646)
        p.rect(7, 8, 12, 7, 0x78948f)
        p.rect(9, 7, 8, 3, 0xa0b7a3)
        p.rect(7, 12, 14, 3, 0x5d7778)
        p.rect(16, 7, 7, 8, 0x8ba3a0)
        p.rect(21, 10, 4, 3, 0x93acaa)
        p.rect(16, 3, 6, 6, 0x443949)
        p.rect(17, 4, 4, 4, 0xc18f92)
        p.rect(17, 3, 3, 1, 0xad9ca1)
        p.rect(20, 9, 2, 2, 0x453a4a)
        p.rect(25, 11, 2, 2, 0xe7a9a1)
        p.rect(10, 11, 1, 2, 0xbcc4ac)
        p.rect(12, 10, 1, 2, 0xbcc4ac)
        p.rect(14, 11, 1, 2, 0xbcc4ac)
        p.rect(9, 16, 3, 1, 0x615465)
        return p.image()
    }

    static func sleepEffectAtlas() -> Atlas<SleepEffect.Kind> {
        var atlas = AtlasBuilder<SleepEffect.Kind>(width: 44, height: 22)
        atlas.add(.bubble, width: 22, height: 22) { p in
            for y in 0..<22 {
                for x in 0..<22 {
                    let dx = (Double(x) - 11.3) / 9.8
                    let dy = (Double(y) - 10.1) / 9.2
                    let radius = dx * dx + dy * dy
                    if (0.72...1.0).contains(radius) {
                        let highlight = x < 13 && y < 12
                        p.rect(x, y, 1, 1, highlight ? 0xe1f9f4 : 0x8baec9, alpha: highlight ? 0.9 : 0.75)
                    } else if radius < 0.72 {
                        p.rect(x, y, 1, 1, y > 12 ? 0x77afc8 : 0xb0e2e2, alpha: y > 12 ? 0.3 : 0.22)
                    }
                }
            }
            p.rect(2, 13, 2, 2, 0x9cc8d4, alpha: 0.64)
            p.rect(6, 6, 4, 1, 0xf8fff9, alpha: 0.97)
            p.rect(5, 7, 2, 2, 0xeefaf3, alpha: 0.9)
            p.rect(15, 15, 2, 1, 0xb8dbe0, alpha: 0.76)
        }
        atlas.add(.burst, width: 22, height: 22) { p in
            p.rect(11, 1, 1, 3, 0xdcf9f4, alpha: 0.9)
            p.rect(6, 4, 2, 2, 0xb5ddeb, alpha: 0.85)
            p.rect(18, 5, 2, 2, 0xe0f3f3, alpha: 0.86)
            p.rect(1, 10, 3, 1, 0x9ecadb, alpha: 0.8)
            p.rect(19, 12, 3, 1, 0xb7e3e7, alpha: 0.8)
            p.rect(16, 16, 2, 3, 0x9fc5df, alpha: 0.77)
            p.rect(7, 18, 2, 2, 0xcfe9ee, alpha: 0.8)
        }
        return atlas.makeAtlas()
    }

    static func roomAtlas() -> Atlas<RoomSprite> {
        var atlas = AtlasBuilder<RoomSprite>(width: 384, height: 96)
        atlas.add(.windowGlow, width: 70, height: 4) {
            $0.rect(1, 0, 68, 1, 0xa4d8be, alpha: 0.15)
            $0.rect(0, 1, 70, 1, 0x99e5bf, alpha: 0.55)
            $0.rect(2, 2, 66, 2, 0x76cbaa, alpha: 0.17)
        }
        for lights in 0...3 {
            atlas.add(.signal(lights), width: 5, height: 2) { p in
                for light in 0..<lights {
                    p.rect(light * 2, 0, 1, 1, 0xffe1a0)
                    p.rect(light * 2, 1, 1, 1, 0xe99a75, alpha: 0.52)
                }
            }
        }
        atlas.add(.ship, width: 22, height: 12) { drawShip($0) }
        atlas.add(.beam, width: 22, height: 30) {
            $0.rect(8, 0, 6, 7, 0xbfeecb, alpha: 0.32)
            $0.rect(7, 7, 8, 7, 0xa9e5c5, alpha: 0.25)
            $0.rect(5, 14, 12, 8, 0xa9e5c5, alpha: 0.17)
            $0.rect(3, 22, 16, 8, 0xa9e5c5, alpha: 0.10)
        }
        atlas.add(.airplane, width: 21, height: 9) { drawAirplane($0) }
        for turn in 0..<4 {
            atlas.add(.yarn(turn), width: 9, height: 9) { drawYarn($0, turn: turn) }
        }
        atlas.add(.battery, width: 8, height: 5) {
            $0.rect(0, 0, 7, 1, 0x806b61)
            $0.rect(0, 1, 1, 3, 0x806b61)
            $0.rect(0, 4, 7, 1, 0x806b61)
            $0.rect(6, 1, 1, 3, 0x806b61)
            $0.rect(7, 2, 1, 1, 0x806b61)
            $0.rect(2, 2, 3, 1, 0xffbe7a)
        }
        atlas.add(.padlock, width: 7, height: 8) {
            $0.rect(2, 0, 3, 1, 0xb19cba)
            $0.rect(1, 1, 1, 3, 0xb19cba)
            $0.rect(5, 1, 1, 3, 0xb19cba)
            $0.rect(0, 3, 7, 5, 0x927f9f)
            $0.rect(3, 4, 1, 3, 0x41344b)
        }
        for pressed in [false, true] {
            atlas.add(.cursor(pressed), width: 10, height: 13) { p in
                let outline: UInt32 = 0x262335
                let tint: UInt32 = pressed ? 0xffc77f : 0xf8e6ce
                for y in 0..<8 { p.rect(1, y, y + 1, 1, outline) }
                p.rect(1, 8, 7, 1, outline)
                p.rect(1, 9, 3, 1, outline)
                p.rect(4, 8, 3, 3, outline)
                p.rect(5, 10, 3, 2, outline)
                for y in 2..<8 { p.rect(2, y, y - 1, 1, tint) }
                p.rect(2, 8, 2, 1, tint)
                p.rect(4, 7, 2, 3, tint)
                p.rect(5, 10, 2, 1, tint)
            }
        }
        atlas.add(.transmission, width: 10, height: 5) {
            $0.rect(1, 0, 8, 5, 0x314f60)
            $0.rect(3, 1, 4, 1, 0xace6c2)
            $0.rect(1, 2, 8, 1, 0xeac5a3)
            $0.rect(2, 3, 6, 1, 0x7fabad)
        }
        for light in 0...3 {
            atlas.add(.keyboard(light), width: 54, height: 9) { drawKeyboard($0, light: light) }
        }
        for pressed in [false, true] {
            atlas.add(.mouse(pressed), width: 16, height: 10) { drawMouse($0, pressed: pressed) }
        }
        atlas.add(.cushionShadow, width: 35, height: 4) {
            $0.rect(3, 0, 28, 1, 0x2c1833, alpha: 0.27)
            $0.rect(0, 1, 35, 2, 0x2c1833, alpha: 0.36)
            $0.rect(4, 3, 26, 1, 0x2c1833, alpha: 0.21)
        }
        return atlas.makeAtlas()
    }

    static func asset(_ name: String, width: Int, height: Int, subdirectory: String = "Art") -> CGImage {
        let file = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: subdirectory)
            ?? URL(fileURLWithPath: "support").appendingPathComponent(subdirectory).appendingPathComponent(name + ".png")
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary),
              image.width == width, image.height == height else {
            preconditionFailure("Missing or invalid MyCat artwork: \(name).png")
        }
        return image
    }

    private static func drawCat(_ p: Pixels, _ pose: CatPose, frames: [CGImage]) {
        let index: Int
        switch pose {
        case .sit: index = 0
        case .blink, .pet: index = 1
        case .held: index = 3
        case .alert: index = 4
        case .eat(let stage): index = stage < 3 ? 0 : 1
        case .defensive: index = 5
        case .nap, .wake, .stretch, .rise, .step, .crouch, .leap, .land, .bat, .between, .wash, .knead, .gaze, .shake,
             .rub, .hunt, .mouth, .scratch, .wrestle:
            preconditionFailure("This pose belongs to the cat's animated artwork.")
        }
        if case let .defensive(stage) = pose {
            let cropSize = 96 - (3 - stage) * 4
            let displacement = (96 - cropSize) / 2
            p.draw(frames[index], x: displacement, y: 96 - cropSize, width: cropSize, height: cropSize)
        } else {
            p.draw(frames[index], x: 0, y: 0, width: 96, height: 96)
        }

        if case let .pet(stage) = pose {
            let effect = p.offset(72 + stage, 16 - stage * 3)
            effect.rect(0, 2, 14, 5, 0x8f455d)
            effect.rect(2, 0, 4, 5, 0xf89e9d)
            effect.rect(8, 0, 4, 5, 0xf89e9d)
            effect.rect(1, 3, 12, 3, 0xfb9fa0)
            effect.rect(3, 6, 8, 2, 0xea7b89)
            effect.rect(5, 8, 4, 2, 0xea7b89)
            effect.rect(3, 1, 2, 2, 0xffd0ae)
        }
        if case let .eat(stage) = pose {
            if stage < 3 {
                let effect = p.offset(78 - stage * 3, 68 - stage * 11)
                effect.rect(0, 3, 12, 5, 0x435c66)
                effect.rect(2, 2, 8, 4, 0xbbe2d5)
                effect.rect(10, 3, 4, 4, 0x8dc9bf)
                effect.rect(13, 1, 2, 7, 0x759f9d)
                effect.rect(3, 3, 1, 1, 0x405863)
            } else if stage < 5 {
                p.rect(74 + stage, 43 + stage, 2, 2, 0xf6ca89)
                p.rect(77 + stage, 47 + stage, 1, 1, 0xffda9b)
            }
        }
    }

    private static func drawShip(_ p: Pixels) {
        p.rect(7, 0, 8, 1, 0x506375)
        p.rect(6, 1, 10, 4, 0x649c9b)
        p.rect(8, 1, 3, 1, 0xc3ecd0)
        p.rect(7, 3, 9, 1, 0x8cd2b3)
        p.rect(4, 4, 14, 4, 0x493848)
        p.rect(2, 6, 18, 3, 0x9a7789)
        p.rect(0, 7, 22, 1, 0xb9a5b0)
        p.rect(2, 8, 18, 1, 0x777084)
        p.rect(5, 9, 12, 1, 0x473b51)
        p.rect(8, 10, 6, 1, 0x93c9ae)
        for x in [4, 8, 13, 17] { p.rect(x, 7, 1, 1, 0xffd19b) }
    }

    private static func drawAirplane(_ p: Pixels) {
        p.rect(2, 0, 2, 3, 0xb4a4c2)
        p.rect(4, 2, 2, 2, 0xb4a4c2)
        p.rect(1, 3, 16, 2, 0xa7a7c9)
        p.rect(3, 3, 13, 1, 0xdfb6bd)
        p.rect(17, 4, 4, 1, 0xd9b2bd)
        p.rect(5, 5, 13, 1, 0x6f6d9e)
        p.rect(10, 5, 5, 1, 0x8f88b4)
        p.rect(9, 6, 4, 1, 0x8f88b4)
        p.rect(8, 7, 3, 1, 0x8381a9)
        p.rect(7, 8, 2, 1, 0xd77d83)
        for x in [7, 10, 13] { p.rect(x, 4, 1, 1, 0xf6d4ac) }
    }

    private static func drawYarn(_ p: Pixels, turn: Int) {
        p.rect(2, 1, 5, 7, 0x2d4650)
        p.rect(1, 2, 7, 5, 0x2d4650)
        p.rect(2, 2, 5, 4, 0x528f86)
        p.rect(3, 1, 3, 1, 0x8db8a1)
        p.rect(2 + turn % 2, 3, 4, 1, 0xa6ccb0)
        p.rect(2 + (turn + 1) % 2, 5, 4, 1, 0x3a6f71)
        p.rect(4 + turn % 2, 6, 2, 1, 0x6aab9a)
        p.rect(2, 8, 5, 1, 0x382135, alpha: 0.44)
    }

    private static func drawKeyboard(_ p: Pixels, light: Int) {
        p.rect(3, 0, 48, 2, 0x8c5b53)
        p.rect(1, 2, 52, 5, 0x3d2735)
        p.rect(0, 7, 54, 2, 0x654153)
        for column in 0..<11 {
            let x = 3 + column * 4
            let active = light > 0 && column % 3 == light - 1
            p.rect(x, 2, 3, 2, active ? 0xf6c687 : 0xa3818e)
            p.rect(x + 2, 5, 3, 1, active ? 0xe3ad77 : 0x725265)
        }
        p.rect(16, 7, 22, 1, 0xa9828e)
        p.rect(48, 3, 2, 1, 0xc49b8b)
    }

    private static func drawMouse(_ p: Pixels, pressed: Bool) {
        p.rect(4, 0, 8, 2, 0xa6767c)
        p.rect(2, 2, 12, 2, 0x76505f)
        p.rect(1, 4, 14, 4, 0x644152)
        p.rect(4, 8, 9, 2, 0x432d3d)
        p.rect(3, pressed ? 4 : 2, 4, 2, pressed ? 0xf4bf88 : 0xb8818c)
        p.rect(8, 2, 1, 3, 0x332936)
        p.rect(11, 4, 2, 2, 0x89586b)
    }

}
