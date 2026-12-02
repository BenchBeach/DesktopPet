import Foundation
import ImageIO
import UniformTypeIdentifiers

// Bake the same procedural artwork as the AppKit renderer for the Windows client.
@main
enum ExportArtwork {
    static func main() throws {
        var sprites: [String: CGImage] = [:]
        // Optional mouse contact and foreground paw bounds, in right-facing tile pixels.
        var contacts: [String: [CGFloat]] = [:]
        func tile<K>(_ atlas: Atlas<K>, _ key: K) -> CGImage {
            atlas.image.cropping(to: atlas.tiles[key]!)!
        }
        sprites["room"] = Artwork.roomBackground()
        for (i, scene) in WindowScene.allCases.enumerated() {
            let window = WindowArtwork(background: sprites["room"]!, scene: scene)
            for (phase, plate) in window.phases { sprites["sky\(i)-\(phase)"] = plate }
        }
        for (i, channel) in ScreenChannel.allCases.enumerated() {
            for progress in 0...channel.steps {
                let frame = ScreenFrame(channel: channel, project: 0, progress: progress,
                    phase: progress == channel.steps ? .finished : .working, sticker: nil,
                    savedPaw: false, pawPrint: false)
                sprites["screen\(i)-\(progress)"] = ScreenArtwork.monitor(frame)
            }
        }
        for coat in CatCoat.allCases {
            let key = coat.rawValue + "-"
            sprites[key + "tail"] = VisitArtwork.boxTail(for: coat)
            if let contact = coat.plushContacts {
                contacts[key + "hunt2"] = [contact.catchX, 86]
                for (i, bite) in contact.bites.enumerated() {
                    contacts[key + "mouth" + String(i)] = [bite.x, bite.y]
                }
                for (i, hold) in contact.holds.enumerated() {
                    let paw = hold.nearPaw
                    contacts[key + "wrestle" + String(i)] = [
                        hold.grip.x, hold.grip.y, paw.minX, paw.minY, paw.width, paw.height
                    ]
                }
            }
            let cat = CatArtwork(coat: coat)
            for atlas in [cat.base, cat.life] {
                for pose in atlas.tiles.keys {
                    if case .between = pose { continue }
                    let name = String(describing: pose).filter { $0.isLetter || $0.isNumber }
                    sprites[key + name] = tile(atlas, pose)
                }
            }
        }
        let people = Artwork.personAtlas()
        for pose in [PersonTile.rest, .wave, .type, .typeDown, .reach] {
            sprites["person-\(pose)"] = tile(people, pose)
        }
        let room = Artwork.roomAtlas()
        for i in 0..<4 {
            sprites["keyboard\(i)"] = tile(room, .keyboard(i))
            sprites["yarn\(i)"] = tile(room, .yarn(i))
        }
        sprites["mouse"] = tile(room, .mouse(false))
        sprites["bubble"] = tile(Artwork.sleepEffectAtlas(), .bubble)
        sprites["plush"] = Artwork.plushMouse()
        sprites["chair"] = VisitArtwork.emptyChair()
        sprites["headphones"] = VisitArtwork.headphones
        sprites["feather"] = VisitArtwork.feather
        sprites["balcony"] = VisitArtwork.balcony
        let walker = Artwork.asset("ClockOut", width: 224, height: 360)
        for i in 0..<4 {
            sprites["walker\(i)"] = walker.cropping(to: CGRect(x: i % 2 * 112, y: i / 2 * 180, width: 112, height: 180))
        }
        for i in 0..<2 {
            sprites["bird\(i)"] = VisitArtwork.bird(wingUp: i == 1)
            sprites["box\(i)"] = VisitArtwork.box(inverted: i == 1)
        }
        for i in 0...6 {
            sprites["neighbor\(i)"] = VisitArtwork.neighbor(dog: false, step: i)
            sprites["dog\(i)"] = VisitArtwork.neighbor(dog: true, step: i)
        }

        let width = 1024
        var x = 0, y = 0, rowHeight = 0
        var entries: [(String, CGImage, Int, Int)] = []
        for name in sprites.keys.sorted() {
            let image = sprites[name]!
            if x + image.width > width { x = 0; y += rowHeight; rowHeight = 0 }
            entries.append((name, image, x, y))
            x += image.width
            rowHeight = max(rowHeight, image.height)
        }
        let canvas = Pixels(width: width, height: y + rowHeight)
        var index = ""
        for (name, image, x, y) in entries {
            canvas.draw(image, x: x, y: y, width: image.width, height: image.height)
            let extra = (contacts[name] ?? []).map { " " + String(Double($0)) }.joined()
            index += "\(name) \(x) \(y) \(image.width) \(image.height)\(extra)\n"
        }
        let dir = URL(fileURLWithPath: "Windows/Art", isDirectory: true)
        let destination = CGImageDestinationCreateWithURL(dir.appendingPathComponent("Sprites.png") as CFURL,
                                                         UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, canvas.image(), nil)
        precondition(CGImageDestinationFinalize(destination))
        try index.write(to: dir.appendingPathComponent("Sprites.txt"), atomically: true, encoding: .utf8)
    }
}
