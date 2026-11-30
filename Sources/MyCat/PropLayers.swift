import AppKit
import QuartzCore

@MainActor
final class PropLayers {
    private static let crown = CGRect(x: 161.5, y: 42.5, width: 28.5, height: 19.5)

    let root = CALayer()
    let background: CGImage
    private let leaves = CALayer()
    private let layers: [RoomProp: CALayer]
    private let fronts: [RoomProp: CGImage]
    private let cushionBacking: CGImage

    init(room: CGImage) {
        let (base, tuft) = Self.splitLeaves(in: room)
        background = base
        var available: [RoomProp: CALayer] = [:]
        var crops: [RoomProp: CGImage] = [:]
        for prop in RoomProp.all {
            let layer = CALayer()
            layer.magnificationFilter = .nearest
            layer.minificationFilter = .nearest
            layer.isHidden = true
            available[prop] = layer
            if case .plant = prop { continue }
            crops[prop] = room.cropping(to: Self.pixels(prop.area))!
        }
        layers = available
        fronts = crops
        cushionBacking = room.cropping(to: CGRect(x: 85, y: 153, width: 38, height: 28))!

        root.frame = CGRect(origin: .zero, size: RoomLayout.size)
        leaves.contents = tuft
        leaves.magnificationFilter = .nearest
        leaves.minificationFilter = .nearest
        let crown = Self.crown
        let pin = CGPoint(x: 0.57, y: 0.03)
        leaves.anchorPoint = pin
        leaves.bounds = CGRect(origin: .zero, size: crown.size)
        leaves.position = CGPoint(x: crown.minX + pin.x * crown.width,
                                  y: RoomLayout.size.height - crown.maxY + pin.y * crown.height)
        root.addSublayer(leaves)
        for prop in RoomProp.all { root.addSublayer(layers[prop]!) }
    }

    func render(_ frames: [RoomPropFrame]) {
        let active = Dictionary(uniqueKeysWithValues: frames.map { ($0.prop, $0) })
        let sway = active[.plant(.desk)]?.movement ?? 0
        leaves.setAffineTransform(CGAffineTransform(rotationAngle: sway * 0.2))
        for (prop, layer) in layers {
            guard let frame = active[prop] else {
                if !layer.isHidden { layer.isHidden = true }
                continue
            }
            let area = effectArea(for: prop)
            layer.frame = CGRect(x: area.minX, y: RoomLayout.size.height - area.maxY, width: area.width, height: area.height)
            layer.contents = effect(for: frame, in: area)
            layer.isHidden = false
        }
    }

    private func effectArea(for prop: RoomProp) -> CGRect {
        switch prop {
        case .drawer: prop.area.insetBy(dx: -2, dy: -9)
        case .pillow: prop.area.insetBy(dx: -3, dy: -5)
        case .plant(.sill): CGRect(x: 7, y: 25, width: 63, height: 53)
        case .plant(.desk): CGRect(x: 117, y: 17, width: 75, height: 65)
        }
    }

    private func effect(for frame: RoomPropFrame, in area: CGRect) -> CGImage {
        let p = Pixels(width: Int(area.width * 2), height: Int(area.height * 2))
        let local = p.offset(Int((frame.prop.area.minX - area.minX) * 2),
                             Int((frame.prop.area.minY - area.minY) * 2))
        switch frame.prop {
        case .drawer:
            drawDrawer(frame, on: local)
        case .pillow:
            drawPillow(frame, on: local)
        case .plant(let place):
            drawPlant(frame, place: place, on: p, area: area)
        }
        return p.image()
    }

    private func drawDrawer(_ frame: RoomPropFrame, on p: Pixels) {
        let face = fronts[frame.prop]!
        let w = face.width
        let h = face.height
        let opened = Int((frame.movement * 7).rounded())
        if opened > 0 {
            p.rect(0, 0, w, h, 0x482731)
            p.rect(1, 2, w - 2, h - 2, 0x271a2b)
            p.rect(3, 3, w - 6, max(1, opened - 1), 0x54313e)
            p.rect(2, opened, w - 1, h + 1, 0x3a242e, alpha: 0.86)
            p.draw(face, x: 1, y: opened, width: w - 1, height: h)
            p.rect(1, opened, w - 1, 1, 0xc38a68)
        }
        if frame.surprise, (235..<2_120).contains(frame.age) {
            let lift = min(1, CGFloat(frame.age - 235) / 230)
            let fall = min(1, max(0, CGFloat(frame.age - 1_690) / 430))
            let bob = sin(CGFloat(frame.age - 235) / 125) * 0.85
            let y = max(0, 10 - Int(10 * lift * (1 - fall) + bob * lift))
            let fish = p.offset(9, y)
            fish.rect(3, 1, 7, 6, 0x7b493c)
            fish.rect(1, 2, 10, 4, 0xe5a575)
            fish.rect(2, 2, 7, 1, 0xffd295)
            fish.rect(9, 3, 4, 2, 0xdc9366)
            fish.rect(12, 1, 2, 5, 0xf3bf88)
            fish.rect(3, 3, 1, 1, 0x683c48)
            if frame.age < 1_650 {
                sparkle(p, x: 7, y: y + 1, color: 0xffce88)
                if frame.age % 450 < 260 { sparkle(p, x: 26, y: y + 1, color: 0xf5b080) }
            }
        }
    }

    private func drawPillow(_ frame: RoomPropFrame, on p: Pixels) {
        let face = fronts[frame.prop]!
        let amount = Int((max(0, frame.movement) * 5).rounded())
        if amount > 0 {
            let gap = cushionBacking.cropping(to: CGRect(x: 0, y: 0, width: face.width, height: amount))!
            p.draw(gap, x: 0, y: 0, width: face.width, height: amount)
            p.draw(face, x: 0, y: amount, width: face.width, height: face.height - amount)
        }
        if (65..<365).contains(frame.age) {
            let rise = Int((frame.age - 65) / 48)
            p.rect(8 - rise, 7 - rise, 2, 1, 0xf6c992, alpha: 0.8)
            p.rect(28 + rise, 6 - rise, 1, 2, 0xffd481, alpha: 0.72)
            p.rect(22, 3 - rise, 2, 1, 0xe8b180, alpha: 0.8)
        }
        if frame.surprise, (140..<2_270).contains(frame.age) {
            let alpha = min(1, CGFloat(frame.age - 140) / 170, CGFloat(2_270 - frame.age) / 310)
            let paw = p.offset(13, 8 + amount)
            paw.rect(3, 7, 9, 4, 0x8b414d, alpha: alpha)
            paw.rect(4, 5, 7, 3, 0xf8cf94, alpha: alpha)
            paw.rect(3, 7, 9, 2, 0xf2b577, alpha: alpha)
            for (x, y) in [(2, 2), (6, 0), (10, 2)] {
                paw.rect(x, y, 2, 3, 0xffd598, alpha: alpha)
            }
            if frame.age < 980 { sparkle(p, x: 31, y: 6, color: 0xffda8e) }
        }
    }

    private func drawPlant(_ frame: RoomPropFrame, place: PlantPlace, on p: Pixels, area: CGRect) {
        if (60..<680).contains(frame.age) {
            let t = CGFloat(frame.age - 60) / 620
            let x = place == .sill ? 20 + 6 * t : 175 - 6 * t
            let y = place == .sill ? 61 + 6 * t : 49 + 7 * t
            let petal = p.offset(Int((x - area.minX) * 2), Int((y - area.minY) * 2))
            let color: UInt32 = place == .sill ? 0xe8a9d9 : 0xc0b667
            petal.rect(1, 0, 3, 2, color, alpha: 1 - t * 0.85)
            petal.rect(0, 1, 3, 2, color, alpha: 1 - t * 0.85)
        }
        guard frame.surprise, (230..<2_870).contains(frame.age) else { return }
        let t = CGFloat(frame.age - 230) / 2_640
        let x = (place == .sill ? 25 + 31 * t : 177 - 43 * t) + sin(t * .pi * 6) * 4.5
        let y = (place == .sill ? 60 - 23 * t : 49 - 24 * t) - sin(t * .pi * 5) * 4.1
        let sprite = p.offset(Int((x - area.minX) * 2), Int((y - area.minY) * 2))
        let width = (frame.age / 95).isMultiple(of: 2) ? 5 : 3
        let gold: UInt32 = place == .sill ? 0xe6aeac : 0xf5bd76
        sprite.rect(-width, -2, width, 5, 0x653853)
        sprite.rect(1, -2, width, 5, 0x653853)
        sprite.rect(1 - width, -3, width - 1, 4, gold)
        sprite.rect(1, -3, width - 1, 4, gold)
        sprite.rect(2 - width, -2, 2, 2, 0xffdf9e)
        sprite.rect(width - 2, -2, 2, 2, 0xffdf9e)
        sprite.rect(0, -2, 1, 6, 0x593846)
        if frame.age % 360 < 180 { p.rect(Int((x - area.minX) * 2) - 7, Int((y - area.minY) * 2) + 3, 1, 1, gold) }
    }

    private func sparkle(_ p: Pixels, x: Int, y: Int, color: UInt32) {
        p.rect(x, y - 1, 1, 3, color)
        p.rect(x - 1, y, 3, 1, color)
    }

    private static func pixels(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX * 2, y: rect.minY * 2, width: rect.width * 2, height: rect.height * 2)
    }

    private static func splitLeaves(in room: CGImage) -> (CGImage, CGImage) {
        var base = SpriteRaster(room)
        let region = pixels(crown)
        var tuft = SpriteRaster(width: Int(region.width), height: Int(region.height))
        for localY in 0..<tuft.height {
            let y = Int(region.minY) + localY
            for localX in 0..<tuft.width {
                let x = Int(region.minX) + localX
                let at = (y * base.width + x) * 4
                guard base.bytes[at + 3] > 0 else { continue }
                let r = Int(base.bytes[at]), g = Int(base.bytes[at + 1]), b = Int(base.bytes[at + 2])
                guard x >= 334 || (g * 10 > r * 6 && g * 10 > b * 12) else { continue }
                let source = (y * base.width + 312) * 4
                let dest = (localY * tuft.width + localX) * 4
                for channel in 0..<4 {
                    tuft.bytes[dest + channel] = base.bytes[at + channel]
                    base.bytes[at + channel] = x < 332 ? base.bytes[source + channel] : 0
                }
            }
        }
        return (base.image(), tuft.image())
    }
}
