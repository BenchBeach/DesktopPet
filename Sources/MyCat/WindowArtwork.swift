import CoreGraphics

/// Build the four lighting plates and the mask that keeps drifting clouds behind the horizon.
struct WindowArtwork {
    let phases: [WindowPhase: CGImage]
    let skyMask: CGImage

    init(background: CGImage, scene: WindowScene = .neighborhood) {
        let glass = RoomLayout.glass
        let crop = CGRect(x: glass.minX * 2, y: glass.minY * 2, width: glass.width * 2, height: glass.height * 2)
        let original = SpriteRaster(background.cropping(to: crop)!)
        let landscape = Artwork.windowLandscape(scene).map(SpriteRaster.init)
        let skyline = landscape.map { Self.skyline(in: $0, scene: scene) }
        let view = landscape ?? original
        var mask = SpriteRaster(width: original.width, height: original.height)
        let relit: [WindowPhase] = [.night, .morning, .day]
        var colors: [WindowPhase: SpriteRaster] = [.dusk: original, .night: original, .morning: original, .day: original]
        let aperture = RoomLayout.glassMask()
        let depth: Double = switch scene {
        case .neighborhood: 106
        case .metropolis: 65
        case .countryside: 55
        }
        let columns = skyline == nil ? [57, 63, 69, 74, 80] : [18, 31, 57, 63, 69, 80, 107, 120]
        for y in 0..<original.height {
            let row = Int(crop.minY) + y
            let skyDepth = min(1, Double(y) / depth)
            let tones = columns.compactMap { x -> Double? in
                if let skyline, y >= skyline[x] { return nil }
                return Self.pixel(in: view, x: x, y: y).luma
            }.sorted()
            let baseline = tones.isEmpty ? 0 : tones[tones.count / 2]
            for x in 0..<original.width {
                let screenPoint = CGPoint(x: (Double(x) + 0.5) / 2, y: (Double(original.height - y) - 0.5) / 2)
                guard aperture.contains(screenPoint) else { continue }
                if skyline != nil && Self.isSillFlower(x: x, y: y) { continue }
                let source = Self.pixel(in: view, x: x, y: y)
                let sky = skyline.map { y < $0[x] } ?? Self.isSky(source, x: x, row: row, baseline: baseline)
                let index = (y * original.width + x) * 4
                if sky {
                    Self.write(RGB(255, 255, 255), into: &mask.bytes, index: index)
                }
                if skyline != nil { Self.write(source, into: &colors[.dusk]!.bytes, index: index) }
                for phase in relit {
                    let tone: RGB
                    if sky {
                        tone = Self.skyColor(phase, y: skyDepth, texture: source.luma - baseline)
                    } else if scene == .neighborhood {
                        tone = Self.streetColor(phase, original: source, x: x, row: row)
                    } else {
                        tone = Self.landscapeColor(phase, scene: scene, original: source, x: x, y: y)
                    }
                    Self.write(tone, into: &colors[phase]!.bytes, index: index)
                }
            }
        }
        Self.addNightSky(to: &colors[.night]!, mask: mask)
        phases = colors.mapValues { $0.image() }
        skyMask = mask.image()
    }

    static func cloud(near: Bool) -> CGImage {
        let rows: [[(start: Int, end: Int)]] = near ? [
            [(18, 30)], [(13, 32), (34, 39)], [(11, 40)],
            [(6, 44)], [(3, 49)], [(0, 54)], [(2, 55)], [(8, 51)], [(13, 45)], [(21, 39)],
        ] : [
            [(12, 19)], [(8, 22)], [(4, 26)], [(0, 31)], [(3, 34)], [(7, 28)],
        ]
        var raster = SpriteRaster(width: near ? 56 : 35, height: rows.count)
        let shades: [UInt8] = near ? [90, 134, 171, 201, 207, 171, 134, 108, 76, 43] : [61, 88, 110, 116, 86, 48]
        for (row, segments) in rows.enumerated() {
            for segment in segments {
                for x in segment.start..<segment.end {
                    let i = (row * raster.width + x) * 4
                    let opacity = shades[row]
                    raster.bytes[i] = opacity
                    raster.bytes[i + 1] = opacity
                    raster.bytes[i + 2] = opacity
                    raster.bytes[i + 3] = opacity
                }
            }
        }
        return raster.image()
    }

    private struct RGB {
        let r: Double
        let g: Double
        let b: Double

        init(_ r: Double, _ g: Double, _ b: Double) { self.r = r; self.g = g; self.b = b }

        var luma: Double { r * 0.24 + g * 0.61 + b * 0.15 }

        func mix(_ target: RGB, _ t: Double) -> RGB {
            RGB(r + (target.r - r) * t, g + (target.g - g) * t, b + (target.b - b) * t)
        }
    }

    private static func isSky(_ c: RGB, x: Int, row: Int, baseline: Double) -> Bool {
        switch row {
        case ..<69:
            return c.b > 102 && c.b - c.r > 51 && c.b - c.g > 51
        case ..<90:
            return (39..<132).contains(x) || (c.b > 136 && c.luma > baseline * 0.8)
        case ..<108:
            return (17..<136).contains(x) || (c.b > 133 && c.luma > baseline * 0.77)
        case ..<133:
            return c.r > 142 && c.luma > max(109, baseline - 25) && (x > 15 || row < 118)
        default: return false
        }
    }

    private static func skyline(in landscape: SpriteRaster, scene: WindowScene) -> [Int] {
        let city = scene == .metropolis
        let bottom = city ? 70 : 61
        return (0..<landscape.width).map { x in
            var lastWasLand = false
            for y in 39..<bottom {
                let c = pixel(in: landscape, x: x, y: y)
                let limit = city ? 75 + Double(y - 37) * 2.4 : 83 + Double(y - 38) * 2.7
                let skyHue = c.b - c.g > 26 || (c.r - c.g > 55 && c.b > c.g - 84)
                let isLand = c.luma < limit || !skyHue
                // A two-pixel run keeps isolated sunset highlights from cutting the sky short.
                if lastWasLand && isLand { return y - 1 }
                lastWasLand = isLand
            }
            return bottom
        }
    }

    private static func isSillFlower(x: Int, y: Int) -> Bool {
        // The sill's flowers and pot overlap the lower-left edge of the glass crop.
        let row = y - 94
        return flowerWidths.indices.contains(row) && x < flowerWidths[row]
    }

    private static let flowerWidths = [
        5, 7, 8, 9, 10, 10, 11, 14, 16, 17, 17, 18, 18, 17,
        17, 17, 17, 18, 18, 18, 17, 16, 16, 10, 10, 10, 11, 11,
    ]

    private static func skyColor(_ phase: WindowPhase, y: Double, texture: Double) -> RGB {
        let top: RGB
        let horizon: RGB
        let haze: RGB
        switch phase {
        case .night:
            (top, horizon, haze) = (RGB(13, 18, 47), RGB(59, 63, 110), RGB(108, 102, 145))
        case .morning:
            (top, horizon, haze) = (RGB(78, 128, 174), RGB(250, 180, 122), RGB(255, 218, 180))
        default:
            (top, horizon, haze) = (RGB(52, 124, 184), RGB(182, 211, 213), RGB(234, 237, 224))
        }
        let flat = top.mix(horizon, y * y * (2 - y))
        let gloss = max(-14, min(24, texture))
        let clouds = flat.mix(haze, max(0, gloss) / 138)
        return RGB(clouds.r + gloss * 0.2, clouds.g + gloss * 0.24, clouds.b + gloss * 0.18)
    }

    private static func streetColor(_ phase: WindowPhase, original c: RGB, x: Int, row: Int) -> RGB {
        // Leave the flower pot and warm joinery of the room alone.
        if x < 16 && row > 118 && c.r > 100 && c.b > c.g + 18 && c.r > c.g + 15 { return c }
        if row > 129 && c.r > 132 && c.g > 79 && c.b < c.r * 0.62 {
            switch phase {
            case .night: return c.mix(RGB(255, 205, 116), 0.26)
            case .morning: return c.mix(RGB(99, 91, 100), 0.71)
            default: return c.mix(RGB(109, 115, 120), 0.94)
            }
        }
        switch phase {
        case .night:
            return RGB(c.r * 0.51 + 3, c.g * 0.64 + 6, c.b * 0.73 + 14)
        case .morning:
            return RGB(c.r * 0.84 + 31, c.g * 0.82 + 25, c.b * 0.83 + 25)
        default:
            if (x < 54 || x > 111) && c.r > c.b * 0.88 {
                return RGB(c.r * 0.57 + 34, c.g * 0.89 + 44, c.b * 0.62 + 22)
            }
            return RGB(c.r * 0.6 + c.luma * 0.4 + 31, c.g * 0.79 + 35, c.b * 0.83 + 32)
        }
    }

    private static func landscapeColor(_ phase: WindowPhase, scene: WindowScene, original c: RGB, x: Int, y: Int) -> RGB {
        let city = scene == .metropolis
        let aroundFarmhouse = (18..<50).contains(x) && (73..<89).contains(y)
        let warmLight = c.r > 174 && c.g > 104 && c.b < c.r * 0.63 && c.g > c.b * 1.15
        switch phase {
        case .night:
            if warmLight && (city || aroundFarmhouse) { return c.mix(RGB(255, 195, 105), 0.18) }
            return RGB(c.r * 0.39 + 6, c.g * 0.49 + 8, c.b * 0.68 + 19)
        case .morning:
            return RGB(c.r * 0.88 + 26, c.g * 0.91 + 26, c.b * 0.94 + 25)
        case .day:
            if city && warmLight {
                return c.mix(RGB(c.luma + 12, c.luma + 18, c.luma + 23), 0.78)
            }
            if !city && c.g > c.b + 20 && c.r < c.g * 1.48 {
                return RGB(c.r * 0.86 + 19, c.g * 1.06 + 18, c.b * 0.86 + 21)
            }
            return RGB(c.r * 0.75 + c.luma * 0.18 + 28, c.g * 0.94 + 24, c.b * 0.93 + 29)
        case .dusk:
            return c
        }
    }

    private static func addNightSky(to raster: inout SpriteRaster, mask: SpriteRaster) {
        func light(_ x: Int, _ y: Int, _ value: RGB, by amount: Double) {
            let index = (y * raster.width + x) * 4
            guard mask.bytes[index + 3] > 0 else { return }
            let original = pixel(in: raster, x: x, y: y)
            write(original.mix(value, amount), into: &raster.bytes, index: index)
        }
        let stars = [(44, 26), (73, 15), (83, 38), (57, 54), (64, 30), (121, 53),
                     (35, 44), (100, 17), (111, 63), (90, 57), (72, 68), (128, 38), (51, 39)]
        for (index, star) in stars.enumerated() {
            let (x, y) = star
            light(x, y, RGB(216, 222, 247), by: index.isMultiple(of: 3) ? 0.81 : 0.54)
            if index.isMultiple(of: 4) {
                light(x - 1, y, RGB(155, 177, 221), by: 0.36)
                light(x, y + 1, RGB(155, 177, 221), by: 0.37)
            }
        }
        for y in -7...7 {
            for x in -7...7 {
                let outer = x * x + y * y
                let shadow = (x - 3) * (x - 3) + (y + 2) * (y + 2)
                if outer <= 44 && shadow > 31 {
                    light(104 + x, 34 + y, RGB(241, 229, 183), by: outer > 35 ? 0.73 : 0.96)
                } else if outer <= 53 && shadow > 33 {
                    light(104 + x, 34 + y, RGB(174, 170, 165), by: 0.24)
                }
            }
        }
    }

    private static func pixel(in raster: SpriteRaster, x: Int, y: Int) -> RGB {
        let index = (y * raster.width + x) * 4
        return RGB(Double(raster.bytes[index]), Double(raster.bytes[index + 1]), Double(raster.bytes[index + 2]))
    }

    private static func write(_ value: RGB, into bytes: inout [UInt8], index: Int) {
        func byte(_ channel: Double) -> UInt8 { UInt8(min(255, max(0, channel)).rounded()) }
        bytes[index] = byte(value.r)
        bytes[index + 1] = byte(value.g)
        bytes[index + 2] = byte(value.b)
        bytes[index + 3] = 255
    }
}
