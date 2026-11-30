import AppKit
import QuartzCore

@MainActor
final class WindowLayers {
    let root = CALayer()
    private(set) var scene: WindowScene
    private let roomImage: CGImage
    private var artwork: WindowArtwork
    private let base = CALayer()
    private let blend = CALayer()
    private let skyMask = CALayer()
    private let clouds: [Cloud]
    private var previousLight: WindowLight?
    private var placedClouds = false
    private var driftStartedAt: CFTimeInterval?
    private var driftElapsed: CFTimeInterval = 0

    private struct Cloud {
        let layer: CALayer
        let duration: CFTimeInterval
        let offset: CFTimeInterval
    }

    init(background: CGImage, scene: WindowScene) {
        self.scene = scene
        roomImage = background
        artwork = WindowArtwork(background: background, scene: scene)
        root.bounds = CGRect(origin: .zero, size: RoomLayout.glass.size)
        let aperture = CAShapeLayer()
        aperture.frame = root.bounds
        aperture.path = RoomLayout.glassMask()
        root.mask = aperture
        for layer in [base, blend] {
            layer.frame = root.bounds
            layer.magnificationFilter = .nearest
            layer.minificationFilter = .nearest
            root.addSublayer(layer)
        }

        let atmosphere = CALayer()
        atmosphere.frame = root.bounds
        skyMask.frame = atmosphere.bounds
        skyMask.contents = artwork.skyMask
        skyMask.magnificationFilter = .nearest
        atmosphere.mask = skyMask
        root.addSublayer(atmosphere)

        clouds = [
            Self.makeCloud(near: false, y: 45, duration: 123, offset: 75),
            Self.makeCloud(near: true, y: 28, duration: 88, offset: 31),
        ]
        for cloud in clouds { atmosphere.addSublayer(cloud.layer) }
        positionClouds()
    }

    func setScene(_ scene: WindowScene) {
        guard self.scene != scene else { return }
        self.scene = scene
        artwork = WindowArtwork(background: roomImage, scene: scene)
        skyMask.contents = artwork.skyMask
        positionClouds()
        previousLight = nil
    }

    func render(light: WindowLight, moving: Bool) {
        if previousLight != light {
            base.contents = artwork.phases[light.earlier]
            blend.contents = light.blend > 0 ? artwork.phases[light.later] : nil
            blend.opacity = Float(light.blend)
            let a = Self.tint(light.earlier)
            let b = Self.tint(light.later)
            let mix = light.blend
            let color = zip(a, b).map { first, next in first + (next - first) * mix }
            for (index, cloud) in clouds.enumerated() {
                cloud.layer.backgroundColor = CGColor(
                    red: color[0], green: color[1], blue: color[2], alpha: color[3] * (index == 0 ? 0.78 : 1)
                )
            }
        }

        if !placedClouds || moving != (driftStartedAt != nil) {
            setDrift(moving)
            placedClouds = true
        }
        previousLight = light
    }

    private func positionClouds() {
        clouds[1].layer.position.y = switch scene {
        case .neighborhood: 28
        case .metropolis: 34
        case .countryside: 36
        }
    }

    private func setDrift(_ moving: Bool) {
        let now = CACurrentMediaTime()
        if let driftStartedAt { driftElapsed += now - driftStartedAt }
        driftStartedAt = moving ? now : nil
        for cloud in clouds {
            let layer = cloud.layer
            let entry = -layer.bounds.width - 2
            let exit = RoomLayout.glass.width + 2
            let age = (driftElapsed + cloud.offset).truncatingRemainder(dividingBy: cloud.duration)
            layer.removeAnimation(forKey: "drift")
            layer.position.x = entry + (exit - entry) * age / cloud.duration
            if moving {
                let drift = CABasicAnimation(keyPath: "position.x")
                drift.fromValue = entry
                drift.toValue = exit
                drift.beginTime = layer.convertTime(now, from: nil) - age
                drift.duration = cloud.duration
                drift.repeatCount = .infinity
                drift.timingFunction = CAMediaTimingFunction(name: .linear)
                drift.preferredFrameRateRange = CAFrameRateRange(minimum: 8, maximum: 20, preferred: 12)
                layer.add(drift, forKey: "drift")
            }
        }
    }

    private static func makeCloud(near: Bool, y: CGFloat, duration: CFTimeInterval, offset: CFTimeInterval) -> Cloud {
        let image = WindowArtwork.cloud(near: near)
        let layer = CALayer()
        layer.anchorPoint = .zero
        layer.position.y = y
        layer.bounds.size = CGSize(width: Double(image.width) / 2, height: Double(image.height) / 2)
        let silhouette = CALayer()
        silhouette.frame = layer.bounds
        silhouette.contents = image
        silhouette.magnificationFilter = .nearest
        layer.mask = silhouette
        return Cloud(layer: layer, duration: duration, offset: offset)
    }

    private static func tint(_ phase: WindowPhase) -> [CGFloat] {
        switch phase {
        case .night: [0.39, 0.42, 0.63, 0.39]
        case .morning: [1, 0.89, 0.79, 0.72]
        case .day: [0.97, 0.97, 0.91, 0.77]
        case .dusk: [0.97, 0.64, 0.72, 0.45]
        }
    }
}
