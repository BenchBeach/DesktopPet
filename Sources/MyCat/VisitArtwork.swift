import CoreGraphics

enum VisitArtwork {
    private static func sprite(_ rows: [String], _ colors: [Character: UInt32]) -> CGImage {
        let p = Pixels(width: rows.map(\.count).max()!, height: rows.count)
        for (y, row) in rows.enumerated() {
            for (x, mark) in row.enumerated() {
                if let color = colors[mark] { p.rect(x, y, 1, 1, color) }
            }
        }
        return p.image()
    }

    static let feather = sprite([
        "..........ss", "........sggs", ".......sggds", "......sghdgs",
        ".....sgghgss", "....stthggs.", "...stghgss..", "..ssthgss...",
        "..sthtss....", ".sshts......", "..cs........", ".cc........."
    ], ["s": 0x304957, "g": 0x69ada6, "h": 0xffe4b9, "d": 0xaddacf,
        "t": 0x477b85, "c": 0xb68b6a])

    static func bird(wingUp: Bool) -> CGImage {
        let wing = wingUp ? [
            ".....ss.........", ".....stss.......", "......stts......", ".......stts....."
        ] : Array(repeating: "................", count: 4)
        return sprite(wing + [
            ".......stttss...", "..s...sttttggs..", "...sssttttgges..",
            "..sttttgggghhobb", "....ssggghhhs...", "......sshhss....",
            wingUp ? "........ss......" : "......stts......",
            wingUp ? "................" : ".....stts......."
        ], ["s": 0x334958, "t": 0x477c85, "g": 0x75b6ae, "h": 0xf3d3a6,
            "o": 0xd8a06e, "b": 0xd4a278, "e": 0x282431])
    }

    static let featherHandle = sprite([
        "............ww", "...........wwh", "..........wwh.", ".........wwh..",
        "........wwh...", ".......wwh....", "......wwh.....", ".....twg......",
        ".....t........", "....t.........", "....t.........", "...t..........",
        "..tt.........."
    ], ["w": 0x945d46, "h": 0xebba84, "g": 0x669892, "t": 0xd8c39f])

    static func box(inverted: Bool) -> CGImage {
        let p = Pixels(width: 48, height: 26)
        let ink: UInt32 = 0x673f39
        let paper: UInt32 = 0xc48b62
        // A lighter front face and a narrow side face share a worn, corrugated corner.
        for row in 0..<17 {
            let inset = row / 7
            p.rect(2 + inset, 7 + row, 44 - inset * 2, 1, ink)
            p.rect(3 + inset, 7 + row, 30 - inset, 1, row > 13 ? 0xb77b58 : paper)
            p.rect(33, 7 + row, 12 - inset, 1, 0x9d684c)
        }
        p.rect(5, 24, 35, 1, 0x593c3e)
        p.rect(8, 25, 29, 1, 0x503541, alpha: 0.46)
        for (x, y) in [(8, 19), (11, 16), (22, 19), (27, 15), (17, 21), (36, 14), (39, 19)] {
            p.rect(x, y, 3, 1, 0x80513e, alpha: 0.32)
        }
        p.rect(32, 10, 1, 12, 0xe1ab77)
        if inverted {
            for row in 0..<6 {
                p.rect(4 - row/2, 2 + row, 37 + row, 1, row == 0 ? ink : 0xe0ad79)
            }
            p.rect(16, 3, 5, 5, 0xefd19c)
            p.rect(17, 8, 5, 7, 0xdcb788)
            p.rect(5, 21, 34, 2, 0x86573f)
            p.rect(7, 23, 19, 1, 0x4f3638)
        } else {
            for row in 0..<6 {
                p.rect(4 - row/2, 2 + row, 38 + row, 1, ink)
                p.rect(6 - row/2, 3 + row, 34 + row, 1, row < 3 ? 0x80503d : 0x573a36)
            }
            for row in 0..<4 {
                p.rect(2 - row/2, 8 + row, 30, 1, row < 3 ? 0xe6b786 : 0xa57151)
                p.rect(33 + row/2, 7 + row, 12, 1, row < 3 ? 0xd3a071 : 0x8d5f49)
            }
            for x in stride(from: 3, to: 29, by: 3) { p.rect(x, 11, 1, 1, 0xf5ca90) }
        }
        // Tiny paw stamp on the front, with enough margin to survive the smallest room size.
        p.rect(9, 17, 5, 2, ink)
        p.rect(10, 16, 3, 1, ink)
        for (x, y) in [(8,15), (10,13), (13,14)] { p.rect(x, y, 2, 2, ink) }
        return p.image()
    }

    static let tail = boxTail(for: .orange)

    static func boxTail(for coat: CatCoat) -> CGImage {
        let colors: [Character: UInt32]
        switch coat {
        case .orange: colors = ["g": 0xd99056, "s": 0x855040, "h": 0xf8bc79]
        case .xiaomi: colors = ["g": 0xc4c1bc, "s": 0x767471, "h": 0x504d4c]
        case .huahua:
            return sprite([".......ssh", "......hssh", "....ggsssh", "...gghsgs.", ".ggssgg...", "ggssgg...."],
                          ["g": 0x92765e, "s": 0x483831, "h": 0xb89e82])
        case .songshu: colors = ["g": 0xe3a369, "s": 0xbd8053, "h": 0xedc298]
        }
        return sprite(["........hh", ".......hss", "......hss.", "....ggsg..", ".ggssgg...", "ggssg....."], colors)
    }

    static func neighbor(dog: Bool, step: Int) -> CGImage {
        if dog {
            let feet = step.isMultiple(of: 2) ? "..d..d..d...." : "...d..d..d..."
            return sprite([".........dd..", ".d.....dbbbd.", "..dbbbbdbahbb", "..dbbbbhhhh..",
                           "...dhhhhdh...", feet],
                          ["d": 0x513b40, "b": 0xbb8958, "a": 0x33283b, "h": 0xffda9b])
        }
        // Both poses sit on the same baseline. The reaching pose lifts its near forepaw.
        let seated = step == 0 || step == 6
        let width = seated ? 288 : 384
        let height = seated ? 192 : 288
        let index = seated ? (step == 6 ? 1 : 0) : (step == 1 ? 11 : 4 + step - 2)
        let tileX = index % (width / 96) * 96
        let tileY = index / (width / 96) * 96
        let crop = CGRect(x: tileX, y: tileY, width: 96, height: 90)
        let source = Artwork.asset(seated ? "Tabby" : "CatLife", width: width, height: height).cropping(to: crop)!
        var fur = SpriteRaster(source)
        // A pearl-grey coat with charcoal stripes separates the visitor from the warm skyline.
        for i in stride(from: 0, to: fur.bytes.count, by: 4) {
            let alpha = Double(fur.bytes[i + 3]) / 255
            guard alpha > 0 else { continue }
            let r = Double(fur.bytes[i]) / alpha
            let g = Double(fur.bytes[i + 1]) / alpha
            let b = Double(fur.bytes[i + 2]) / alpha
            guard r > b + 12, g >= b - 4 else { continue }
            let light = min(1, (r * 0.30 + g * 0.59 + b * 0.11) / 235)
            let t = light * light * (3 - 2 * light)
            for (offset, dark, bright) in [(0, 29.0, 236.0), (1, 28.0, 227.0), (2, 46.0, 216.0)] {
                fur.bytes[i + offset] = UInt8(((dark + (bright - dark) * t) * alpha).rounded())
            }
        }
        return fur.image()
    }

    /// The near end of an iron balcony enters the view from behind the left window jamb.
    static let balcony: CGImage = {
        let p = Pixels(width: 56, height: 18)
        let iron: UInt32 = 0x493e51
        let patina: UInt32 = 0x84717b
        p.rect(0, 1, 51, 2, iron)
        p.rect(0, 0, 50, 1, patina)
        for x in [5, 16, 27, 38, 49] {
            p.rect(x, 3, 2, 7, iron)
            p.rect(x, 4, 1, 5, patina)
        }
        p.rect(0, 9, 55, 2, 0xb58d85)
        p.rect(0, 11, 55, 2, 0x594756)
        p.rect(0, 13, 51, 1, 0x3e3548)
        for x in [7, 31] {
            p.rect(x, 14, 8, 1, iron)
            p.rect(x, 15, 5, 1, iron)
            p.rect(x, 16, 2, 2, iron)
        }
        return p.image()
    }()

    static let headphones = sprite(["...ddddd...", "..dhhhhhd..", ".dh.....hd.", ".d.......d.", "gdg.....gdg",
                                    "gbg.....gbg", "gbg.....gbg", ".g.......g."],
                                   ["d": 0x49353d, "h": 0xc79260, "g": 0x443c48, "b": 0x9a694a])

    static func emptyChair() -> CGImage {
        // Keep the upholstered back, woodwork and casters of the resident's original chair.
        let p = Pixels(width: 144, height: 160)
        let sheet = Artwork.asset("Person", width: 288, height: 320)
        func copy(_ x: Int, _ y: Int, _ w: Int, _ h: Int) {
            let part = sheet.cropping(to: CGRect(x: x, y: y, width: w, height: h))!
            p.draw(part, x: x, y: y, width: w, height: h)
        }
        copy(6, 62, 17, 51)
        copy(12, 112, 47, 38)
        p.rect(17, 88, 47, 23, 0x462d35)
        p.rect(18, 88, 44, 7, 0x684048)
        p.rect(20, 89, 39, 2, 0xa16a58)
        p.rect(23, 95, 40, 4, 0x5a3940)
        p.rect(17, 106, 48, 5, 0x633b36)
        p.rect(19, 107, 41, 1, 0xb78058)
        copy(21, 84, 23, 7)
        return p.image()
    }
}
