import CoreGraphics

enum ScreenArtwork {
    private typealias Point = (x: Int, y: Int)

    private static let fish = [
        "..........", ".....m....", "...mmmo.o.", "..mooomom.", ".moeoomm..",
        ".moooomom.", "..mooom.o.", "...mmm....", "..........",
    ]
    private static let tea = [
        "...m.m....", "....m.m...", "..........", ".mmmmmm...", ".moooommm.",
        ".moooom.m.", "..moommm..", ".mmmmmmm..", "..........",
    ]
    private static let cat = [
        ".o....o...", ".om..mo...", ".oooomo...", ".oeooem...", ".oomoom...",
        "..mmmm....", "...mm....m", "..mooom..m", ".moooommm.",
    ]

    static func monitor(_ frame: ScreenFrame) -> CGImage {
        let pixels = Pixels(width: 68, height: 45)
        let colors: (base: UInt32, bar: UInt32, light: UInt32)
        switch frame.channel {
        case .terminal: colors = (0x171a26, 0x2d2b40, 0xa6d5bf)
        case .stars: colors = (0x191b34, 0x2d2e52, 0xbfc8ff)
        case .paint: colors = (0x2c2030, 0x483247, 0xf3b788)
        case .signal: colors = (0x17252c, 0x284048, 0xeac886)
        }
        pixels.rect(0, 0, 68, 45, colors.base)
        pixels.rect(0, 0, 68, 1, colors.bar)
        pixels.rect(0, 44, 68, 1, colors.bar)
        pixels.rect(3, 3, 62, 4, colors.bar)
        for (index, channel) in ScreenChannel.allCases.enumerated() {
            pixels.rect(5 + index * 5, 4, 3, 2, channel == frame.channel ? colors.light : 0x6b657b)
        }
        pixels.rect(51, 4, 10, 2, colors.light, alpha: frame.progress > 0 ? 0.6 : 0.25)

        switch frame.channel {
        case .terminal: drawCode(pixels, frame: frame)
        case .stars: drawStarChart(pixels, frame: frame)
        case .paint: drawPaint(pixels, frame: frame)
        case .signal: drawSignal(pixels, frame: frame)
        }
        if frame.pawPrint {
            let card = pixels.offset(47, 25)
            card.rect(1, 0, 16, 17, 0x98627f, alpha: 0.94)
            card.rect(0, 1, 18, 15, 0x98627f, alpha: 0.94)
            card.rect(2, 2, 14, 13, 0x442c48)
            drawPaw(card.offset(3, 2), scale: 2)
        }
        return pixels.image()
    }

    private static func drawCode(_ p: Pixels, frame: ScreenFrame) {
        let colors: [UInt32] = [0x8acbb6, 0xeab397, 0xa598d9, 0xa8bfe2, 0x8bc5b6, 0xecc98d]
        let widths = frame.project == 0 ? [17, 11, 19, 14, 21, 9] : [14, 20, 12, 17, 13, 22]
        for (index, width) in widths.enumerated() {
            let y = 11 + index * 5
            p.rect(4, y, 2, 1, 0x70778f)
            guard index < frame.progress else { continue }
            let x = index % 3 == 0 ? 8 : 11
            p.rect(x, y, width, 1, colors[index])
            p.rect(x + width + 2, y, 3, 1, 0x69768e)
        }
        p.rect(39, 10, 24, 29, 0x3b3851)
        p.rect(40, 11, 22, 27, 0x25263d)

        guard frame.progress == ScreenChannel.terminal.steps else {
            p.rect(42, 33, frame.progress * 3, 2, 0x769f9f)
            return
        }

        let tick: Int
        if case .preview(let index) = frame.phase { tick = index }
        else { tick = 0 }
        if frame.project == 0 {
            drawStamp(.cat, on: p.offset(42, 17), scale: 2, revealed: 8)
            if tick % 6 == 3 {
                p.rect(46, 22, 2, 2, 0xf4b275)
                p.rect(52, 22, 2, 2, 0xf4b275)
                p.rect(46, 23, 2, 1, 0x693e52)
                p.rect(52, 23, 2, 1, 0x693e52)
            }
        } else {
            p.rect(48, 20, 8, 8, 0xb6bea8)
            p.rect(50, 18, 4, 12, 0xdadabb)
            p.rect(54, 20, 2, 6, 0xa7b5a0)
            p.rect(49, 25, 2, 2, 0x83968e)
            let orbit: [Point] = [(51, 14), (56, 16), (59, 22), (57, 28), (51, 32), (45, 28), (43, 23), (45, 17)]
            let craft = orbit[tick % orbit.count]
            for point in orbit { p.rect(point.x, point.y, 1, 1, 0x676a95) }
            p.rect(craft.x - 1, craft.y + 1, 4, 1, 0xc3b7e8)
            p.rect(craft.x, craft.y, 2, 2, 0x9aebdb)
        }
        p.rect(43, 35, 5, 1, 0x9cdbb6)
    }

    private static func drawPaint(_ p: Pixels, frame: ScreenFrame) {
        p.rect(4, 9, 45, 33, 0x51394d)
        p.rect(5, 10, 43, 31, 0x322639)
        for x in stride(from: 8, to: 46, by: 4) {
            for y in stride(from: 12, to: 41, by: 4) {
                p.rect(x, y, 1, 1, 0x513a53)
            }
        }
        let design = ScreenStamp(rawValue: frame.project)!
        drawStamp(design, on: p.offset(11, 12), scale: 3, revealed: frame.progress)
        let colors = stampColors(design)
        for (index, color) in [colors.fill, colors.shade, colors.eye].enumerated() {
            p.rect(54 + index * 4, 10, 3, 3, color)
        }
        if let sticker = frame.sticker {
            p.rect(51, 16, 14, 13, 0x644559)
            p.rect(52, 17, 12, 11, 0x382738)
            drawStamp(sticker, on: p.offset(53, 18), scale: 1, revealed: 8)
        }
        if frame.savedPaw { drawPaw(p.offset(55, 32), scale: 1) }
    }

    private static func stampColors(_ design: ScreenStamp) -> (fill: UInt32, shade: UInt32, eye: UInt32) {
        switch design {
        case .fish: (0xf1a974, 0xb76a6a, 0x40283b)
        case .tea: (0xa4d9c4, 0xdfcd9f, 0x64414f)
        case .cat: (0xf4b275, 0xca7771, 0x6d4b62)
        }
    }

    private static func drawStamp(_ design: ScreenStamp, on p: Pixels, scale: Int, revealed: Int) {
        let atlas: [String]
        switch design {
        case .fish: atlas = fish
        case .tea: atlas = tea
        case .cat: atlas = cat
        }
        var bits: [(x: Int, y: Int, ink: Character)] = []
        for (y, row) in atlas.enumerated() {
            for (x, ink) in row.enumerated() where ink != "." { bits.append((x, y, ink)) }
        }
        let colors = stampColors(design)
        for bit in bits.prefix((bits.count * revealed + 7) / 8) {
            let ink = bit.ink == "e" ? colors.eye : (bit.ink == "m" ? colors.shade : colors.fill)
            p.rect(bit.x * scale, bit.y * scale, scale, scale, ink)
        }
    }

    private static func drawPaw(_ p: Pixels, scale s: Int) {
        let pink: UInt32 = 0xf2aab6
        p.rect(1 * s, 1 * s, s, 2 * s, pink)
        p.rect(3 * s, 0, s, 2 * s, pink)
        p.rect(5 * s, 1 * s, s, 2 * s, pink)
        p.rect(1 * s, 4 * s, 5 * s, 2 * s, pink)
        p.rect(2 * s, 3 * s, 3 * s, s, pink)
    }

    private static func drawStarChart(_ p: Pixels, frame: ScreenFrame) {
        p.rect(4, 9, 60, 31, 0x242746)
        for (x, y) in [(7,16),(11,31),(19,12),(24,34),(37,14),(50,36),(54,13),(61,21)] {
            p.rect(x, y, 1, 1, 0x6d779c)
        }
        let constellation = Constellation(rawValue: frame.project)!
        drawConstellation(constellation, on: p.offset(13, 11), progress: frame.progress, connected: frame.phase == .finished)
    }

    private static func drawConstellation(_ shape: Constellation, on p: Pixels, progress: Int, connected: Bool) {
        let points: [Point]
        switch shape {
        case .cat: points = [(1, 16), (1, 3), (9, 8), (18, 7), (27, 8), (35, 3), (35, 16), (18, 22)]
        case .fish: points = [(1, 13), (10, 5), (22, 6), (29, 11), (38, 5), (38, 21), (29, 14), (13, 21)]
        }
        if connected {
            for (index, start) in points.enumerated() {
                let end = points[(index + 1) % points.count]
                let length = max(abs(end.x - start.x), abs(end.y - start.y))
                for step in 0..<length {
                    let x = start.x + (end.x - start.x) * step / length
                    let y = start.y + (end.y - start.y) * step / length
                    p.rect(x, y, 1, 1, 0x929bd2, alpha: 0.8)
                }
            }
            for x in shape == .cat ? [11, 25] : [10] { p.rect(x, 13, 2, 1, 0xd9e5ff) }
        }
        for (index, point) in points.enumerated() {
            let drawn = index < progress
            p.rect(point.x, point.y, 1, 1, drawn ? 0xf3ddae : 0x7d83a4, alpha: drawn ? 1 : 0.45)
            if drawn {
                p.rect(point.x - 1, point.y, 3, 1, 0xf3ddae, alpha: 0.65)
                p.rect(point.x, point.y - 1, 1, 3, 0xf9ebcd, alpha: 0.8)
            }
        }
    }

    private static func drawSignal(_ p: Pixels, frame: ScreenFrame) {
        let bits = ScreenWork.signal(frame.project)
        var selected: Int?
        var transmitting = false
        var receiving = false
        switch frame.phase {
        case .sending(let index, let lit): selected = index; transmitting = lit
        case .replying(let index, let lit): selected = index; receiving = lit
        default: break
        }
        for (index, bit) in bits.enumerated() {
            let x = 6 + index * 9
            let built = index < frame.progress
            p.rect(x, 14, 7, 12, selected == index ? 0x80b6a6 : 0x364c54)
            p.rect(x + 1, 15, 5, 10, built && bit ? 0xefbc79 : 0x25373e)
            if built { p.rect(x + 2, 21, 3, 2, bit ? 0xffe1a0 : 0x59747a) }
        }
        p.rect(15, 34, 38, 1, 0x39545b)
        for x in [30, 34, 38] { p.rect(x, 33, 1, 1, 0x86b1a6) }
        p.rect(10, 35, 9, 4, 0x526e79)
        p.rect(14, 31, 1, 6, transmitting ? 0xffdb9a : 0x7b9590)
        p.rect(53, 34, 7, 5, 0x607b82)
        p.rect(55, 31, 3, 6, receiving ? 0xffdb9a : 0x7b9590)
        if transmitting { p.rect(12, 29, 5, 1, 0xfee4a2) }
        if receiving { p.rect(54, 29, 5, 1, 0xfee4a2) }
        if frame.phase == .finished { p.rect(32, 37, 6, 2, 0xa8d9b3) }
    }

    static func sky(_ cue: ScreenSkyCue) -> CGImage {
        switch cue {
        case .constellation(let shape):
            let p = Pixels(width: 42, height: 27)
            drawConstellation(shape, on: p.offset(1, 2), progress: 8, connected: true)
            return p.image()
        case .rooftop(let lit):
            let p = Pixels(width: 15, height: 11)
            p.rect(5, 7, 5, 3, 0x57405d)
            p.rect(7, 6, 1, 2, 0x8e7181)
            if lit {
                p.rect(1, 5, 13, 3, 0xf5bc83, alpha: 0.34)
                p.rect(5, 2, 5, 8, 0xf5bc83, alpha: 0.31)
                p.rect(4, 4, 7, 4, 0xf6bd81, alpha: 0.68)
                p.rect(6, 5, 3, 3, 0xfff0b0)
            } else {
                p.rect(6, 7, 3, 1, 0x906885, alpha: 0.8)
            }
            return p.image()
        }
    }
}
