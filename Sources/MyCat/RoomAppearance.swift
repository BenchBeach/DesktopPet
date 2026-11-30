import CoreGraphics

enum WindowScene: String, CaseIterable {
    case neighborhood, metropolis, countryside

    var title: String {
        switch self {
        case .neighborhood: "暮色小城"
        case .metropolis: "繁华都市"
        case .countryside: "乡村田园"
        }
    }

    var signalPosition: CGPoint {
        switch self {
        case .neighborhood: CGPoint(x: 41.5, y: 45)
        case .metropolis: CGPoint(x: 37.5, y: 26)
        case .countryside: CGPoint(x: 50.5, y: 25)
        }
    }

    var replyPosition: CGPoint {
        switch self {
        case .neighborhood: CGPoint(x: 25, y: 53.5)
        case .metropolis: CGPoint(x: 42, y: 28.5)
        case .countryside: CGPoint(x: 40, y: 33)
        }
    }
}

enum CatCoat: String, CaseIterable {
    case orange, brownTabby

    var title: String {
        switch self {
        case .orange: "橘猫"
        case .brownTabby: "狸花猫"
        }
    }

    /// Exchange the fur palette before layering the pet, feeding, and sleep effects.
    func tint(_ image: CGImage) -> CGImage {
        guard self == .brownTabby else { return image }
        var raster = SpriteRaster(image)
        for i in stride(from: 0, to: raster.bytes.count, by: 4) {
            let alpha = Double(raster.bytes[i + 3]) / 255
            guard alpha > 0 else { continue }
            let r = Double(raster.bytes[i]) / alpha
            let g = Double(raster.bytes[i + 1]) / alpha
            let b = Double(raster.bytes[i + 2]) / alpha
            guard r > g + 6, r > b + 18, g > b - 3 else { continue }

            let luma = r * 0.24 + g * 0.62 + b * 0.14
            let lit = max(0, luma - 75)
            let dark = min(75, luma)
            let newR = 7 + dark * 0.83 + lit * 1.03
            let newG = 5 + dark * 0.72 + lit * 0.98
            let newB = 6 + dark * 0.66 + lit * 0.80
            let earPink = r > 158 && b > 100 && max(0, g - b) < 19
            let coverage = min(0.98, (r - b - 9) / 30) * (earPink ? 0.24 : 1)
            func channel(_ old: Double, _ replacement: Double) -> UInt8 {
                UInt8(min(255, max(0, ((old + (replacement - old) * coverage) * alpha).rounded())))
            }
            raster.bytes[i] = channel(r, newR)
            raster.bytes[i + 1] = channel(g, newG)
            raster.bytes[i + 2] = channel(b, newB)
        }
        return raster.image()
    }
}

struct RoomAppearance: Equatable {
    var window: WindowScene = .neighborhood
    var coat: CatCoat = .orange
}
