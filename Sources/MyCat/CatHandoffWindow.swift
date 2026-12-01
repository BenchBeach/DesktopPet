import AppKit
import QuartzCore

@MainActor
final class CatHandoffWindow: NSPanel {
    let coat: CatCoat
    let artwork: CatArtwork
    let timeline: CatHandoff
    private let outgoing: CatSpriteLayer
    private let incoming: CatSpriteLayer

    init?(over parent: NSWindow, scene: SceneView, mode: SceneMode, coat: CatCoat) {
        guard let resident = scene.residentFrame, let screen = parent.screen ?? NSScreen.screens.first,
              scene.bounds.width > 0, scene.bounds.height > 0 else { return nil }
        let paw = resident.placement.paws
        let multiplier = scene.bounds.width / mode.canvas.width
        let scale = resident.placement.scale * multiplier
        let viewPoint = CGPoint(x: paw.x * multiplier, y: scene.bounds.height - paw.y * multiplier)
        let ground = parent.convertPoint(toScreen: scene.convert(viewPoint, to: nil))
        let display = screen.frame
        guard display.contains(ground), display.width >= 97 * scale else { return nil }
        let bottom = max(display.minY, floor(ground.y - 10 * scale))
        let top = min(display.maxY, ceil(ground.y + 52 * scale))
        let placement = CatPlacement(paws: CGPoint(x: ground.x - display.minX, y: top - ground.y),
                                     scale: scale, facingLeft: resident.placement.facingLeft,
                                     stretch: resident.placement.stretch, tilt: resident.placement.tilt)

        self.coat = coat
        artwork = CatArtwork(coat: coat)
        outgoing = CatSpriteLayer(artwork: scene.catArtwork)
        incoming = CatSpriteLayer(artwork: artwork)
        timeline = CatHandoff(start: FrameScheduler.now, home: CatSpriteFrame(pose: resident.pose, placement: placement),
                              displayWidth: display.width)
        let span = timeline.horizontalBounds
        let strip = CGRect(x: display.minX + span.lowerBound, y: bottom, width: span.upperBound - span.lowerBound,
                           height: top - bottom)
        super.init(contentRect: strip, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)

        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isRestorable = false
        animationBehavior = .none
        level = parent.level

        let view = NSView(frame: CGRect(origin: .zero, size: strip.size))
        view.wantsLayer = true
        view.layer?.masksToBounds = true
        let stage = CALayer()
        stage.frame = view.bounds
        stage.bounds.origin.x = span.lowerBound
        stage.addSublayer(outgoing.layer)
        stage.addSublayer(incoming.layer)
        view.layer?.addSublayer(stage)
        contentView = view
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func draw(at now: Milliseconds) -> Milliseconds? {
        guard let frame = timeline.frame(at: now), let height = contentView?.bounds.height else { return nil }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        outgoing.render(frame.outgoing, height: height)
        incoming.render(frame.incoming, height: height)
        outgoing.layer.opacity = frame.outgoingOpacity
        incoming.layer.opacity = frame.incomingOpacity
        CATransaction.commit()
        return min(max(now, timeline.start) + 32, timeline.end)
    }
}
