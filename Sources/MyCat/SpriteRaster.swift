import CoreGraphics
import Foundation

/// A small premultiplied sRGB bitmap used while building the room's textures.
struct SpriteRaster {
    let width: Int
    let height: Int
    var bytes: [UInt8]

    init(width: Int, height: Int) {
        self.width = width
        self.height = height
        bytes = [UInt8](repeating: 0, count: width * height * 4)
    }

    init(_ image: CGImage) {
        self.init(width: image.width, height: image.height)
        let width = self.width
        let height = self.height
        bytes.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )!
            context.interpolationQuality = .none
            context.setBlendMode(.copy)
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
    }

    func image() -> CGImage {
        CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil,
            shouldInterpolate: false, intent: .defaultIntent
        )!
    }

    private func pixel(x: Double, y: Double) -> (UInt8, UInt8, UInt8, UInt8) {
        let column = Int(x.rounded())
        let row = Int(y.rounded())
        guard (0..<width).contains(column), (0..<height).contains(row) else { return (0, 0, 0, 0) }
        let index = (row * width + column) * 4
        return (bytes[index], bytes[index + 1], bytes[index + 2], bytes[index + 3])
    }

    struct Landmark {
        let x: Double
        let y: Double
        let dx: Double
        let dy: Double
        let radius: Double

        init(_ x: Double, _ y: Double, _ dx: Double, _ dy: Double, radius: Double) {
            self.x = x
            self.y = y
            self.dx = dx
            self.dy = dy
            self.radius = radius
        }
    }

    /// Warp one solid pose at a time so an in-between never shows two outlines.
    func tween(
        to target: SpriteRaster, by amount: Double, landmarks: [Landmark], pinBelow row: Int? = nil, pinBlendRows: Int = 12
    ) -> SpriteRaster {
        precondition(width == target.width && height == target.height)
        var result = self
        for y in 0..<(row ?? height) {
            let t = amount * (row.map { min(1, Double($0 - y) / Double(pinBlendRows)) } ?? 1)
            for x in 0..<width {
                var dx = 0.0
                var dy = 0.0
                var total = 0.18
                for point in landmarks {
                    let ex = Double(x) - (point.x + point.dx * t)
                    let ey = Double(y) - (point.y + point.dy * t)
                    let weight = max(0, 1 - (ex * ex + ey * ey) / (point.radius * point.radius))
                    dx += point.dx * weight * weight
                    dy += point.dy * weight * weight
                    total += weight * weight
                }
                dx /= total
                dy /= total
                let sample = t < 0.5
                    ? pixel(x: Double(x) - dx * t, y: Double(y) - dy * t)
                    : target.pixel(x: Double(x) + dx * (1 - t), y: Double(y) + dy * (1 - t))
                let index = (y * width + x) * 4
                result.bytes[index] = sample.0
                result.bytes[index + 1] = sample.1
                result.bytes[index + 2] = sample.2
                result.bytes[index + 3] = sample.3
            }
        }
        return result
    }

}
