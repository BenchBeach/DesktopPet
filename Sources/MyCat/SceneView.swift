import AppKit
import QuartzCore

@MainActor
private func makeLayer(image: CGImage? = nil) -> CALayer {
    let layer = CALayer()
    layer.contents = image
    layer.magnificationFilter = .nearest
    layer.minificationFilter = .nearest
    layer.contentsGravity = .resize
    return layer
}

private func layerRect(_ rect: CGRect, height: CGFloat) -> CGRect {
    CGRect(x: rect.minX, y: height - rect.maxY, width: rect.width, height: rect.height)
}

@MainActor
final class CatSpriteLayer {
    let layer = makeLayer()
    var artwork: CatArtwork {
        didSet {
            previous = nil
            usesLifeAtlas = nil
        }
    }
    private var previous: CatSpriteFrame?
    private var usesLifeAtlas: Bool?

    init(artwork: CatArtwork) {
        self.artwork = artwork
        layer.anchorPoint = CGPoint(x: 0.5, y: 5.0 / 48)
    }

    func render(_ frame: CatSpriteFrame, height: CGFloat) {
        let placement = frame.placement
        let size = placement.frame.size
        if layer.bounds.size != size { layer.bounds = CGRect(origin: .zero, size: size) }
        let position = CGPoint(x: placement.paws.x, y: height - placement.paws.y)
        if layer.position != position { layer.position = position }
        if placement.facingLeft != previous?.placement.facingLeft || placement.tilt != previous?.placement.tilt {
            let direction = CGAffineTransform(scaleX: placement.facingLeft ? -1 : 1, y: 1)
            layer.setAffineTransform(direction.rotated(by: placement.tilt))
        }
        if frame.pose != previous?.pose {
            let usesLife = artwork.base.tiles[frame.pose] == nil
            let atlas = usesLife ? artwork.life : artwork.base
            if usesLifeAtlas != usesLife { layer.contents = atlas.image }
            layer.contentsRect = atlas.textureRect(for: frame.pose)
            usesLifeAtlas = usesLife
        }
        previous = frame
    }
}

@MainActor
private final class RoomLayers {
    let root = CALayer()
    private let atlas = Artwork.roomAtlas()
    private let people = Artwork.personAtlas()
    private let window: WindowLayers
    private let props: PropLayers
    private let signal: CALayer
    private let screenSky: CALayer
    private let ship: CALayer
    private let beam: CALayer
    private let airplane: CALayer
    private let windowGlow: CALayer
    private let screen: CALayer
    private let cursor: CALayer
    private let transmission: CALayer
    private let keyboard: CALayer
    private let mouse: CALayer
    private let person: CALayer
    private let deskShadow: CALayer
    private let plushShadow: CALayer
    private let ball: CALayer
    private let screenDim: CALayer
    private let battery: CALayer
    private let padlock: CALayer
    private var previousShip: SkyFlight?
    private var previousAirplane: SkyFlight?
    private var previousScreen: ScreenFrame?
    private var previousScreenSky: ScreenSkyCue?
    private var previousProps: [RoomPropFrame] = []

    init(windowScene: WindowScene) {
        let background = Artwork.roomBackground()
        let propLayers = PropLayers(room: background)
        props = propLayers
        let base = makeLayer(image: propLayers.background)
        base.frame = CGRect(origin: .zero, size: RoomLayout.size)
        root.frame = base.frame
        root.masksToBounds = true
        root.addSublayer(base)

        window = WindowLayers(background: background, scene: windowScene)
        let sky = window.root
        sky.frame = layerRect(RoomLayout.glass, height: RoomLayout.size.height)
        root.addSublayer(sky)

        signal = makeLayer(image: atlas.image)
        screenSky = makeLayer()
        screenSky.isHidden = true
        ship = CALayer()
        ship.anchorPoint = CGPoint(x: 0.5, y: 1)
        ship.bounds = CGRect(x: 0, y: 0, width: 22, height: 42)
        let hull = makeLayer(image: atlas.image)
        hull.contentsRect = atlas.textureRect(for: .ship)
        hull.frame = CGRect(x: 0, y: 30, width: 22, height: 12)
        beam = makeLayer(image: atlas.image)
        beam.contentsRect = atlas.textureRect(for: .beam)
        beam.frame = CGRect(x: 0, y: 0, width: 22, height: 30)
        beam.opacity = 0
        ship.addSublayer(beam)
        ship.addSublayer(hull)
        airplane = makeLayer(image: atlas.image)
        airplane.contentsRect = atlas.textureRect(for: .airplane)
        airplane.anchorPoint = CGPoint(x: 0.5, y: 1)
        airplane.bounds = CGRect(x: 0, y: 0, width: 19, height: 8)
        ship.isHidden = true
        airplane.isHidden = true
        for layer in [screenSky, signal, airplane, ship] { sky.addSublayer(layer) }

        windowGlow = makeLayer(image: atlas.image)
        screen = makeLayer()
        screen.frame = layerRect(RoomLayout.monitor, height: RoomLayout.size.height)
        cursor = makeLayer(image: atlas.image)
        transmission = makeLayer(image: atlas.image)
        keyboard = makeLayer(image: atlas.image)
        mouse = makeLayer(image: atlas.image)
        person = makeLayer(image: people.image)
        deskShadow = makeLayer(image: atlas.image)
        plushShadow = makeLayer(image: atlas.image)
        ball = makeLayer(image: atlas.image)
        screenDim = CALayer()
        screenDim.backgroundColor = CGColor(gray: 0.025, alpha: 1)
        screenDim.frame = layerRect(RoomLayout.monitor, height: RoomLayout.size.height)
        screenDim.opacity = 0
        battery = makeLayer(image: atlas.image)
        padlock = makeLayer(image: atlas.image)
        let cushionShadow = makeLayer(image: atlas.image)
        for layer in [
            windowGlow, screen, cursor, transmission, screenDim, battery, padlock, props.root, keyboard, mouse,
            cushionShadow, person, deskShadow, plushShadow, ball
        ] {
            root.addSublayer(layer)
        }
        place(cushionShadow, .cushionShadow, x: 34, y: 90.5)
    }

    func setWindowScene(_ scene: WindowScene) {
        window.setScene(scene)
        previousScreenSky = nil
    }

    func render(_ frame: RoomFrame) {
        window.render(light: frame.light, moving: frame.movingClouds)
        let beacon = window.scene.signalPosition
        place(signal, .signal(frame.signal), x: beacon.x, y: beacon.y, inSky: true)
        if previousShip != frame.saucer {
            fly(ship, flight: frame.saucer, heights: [16, 11, 17, 16, 9], drift: true)
            previousShip = frame.saucer
        }
        if previousAirplane != frame.airplane {
            fly(airplane, flight: frame.airplane, heights: [23, 21, 19, 19, 19], drift: false)
            previousAirplane = frame.airplane
        }
        fade(beam, to: frame.beam ? 1 : 0, duration: 0.23)
        place(windowGlow, .windowGlow, x: 17.5, y: 73.5)
        fade(windowGlow, to: frame.beam ? 0.8 : 0, duration: 0.3)
        if previousScreen != frame.screen {
            screen.contents = ScreenArtwork.monitor(frame.screen)
            previousScreen = frame.screen
        }
        if previousScreenSky != frame.screenSky {
            renderSkyCue(frame.screenSky)
            previousScreenSky = frame.screenSky
        }
        let display = RoomLayout.monitor
        if let pointer = frame.pointer {
            let x = display.minX + 1.5 + pointer.point.x * (display.width - 7)
            let y = display.minY + 1.5 + pointer.point.y * (display.height - 8)
            place(cursor, .cursor(frame.mousePressed), x: x, y: y, size: CGSize(width: 4.8, height: 6.3))
            cursor.opacity = pointer.opacity
        } else if !cursor.isHidden {
            cursor.isHidden = true
        }
        place(transmission, frame.beam ? .transmission : nil, x: display.maxX - 11.5, y: display.minY + 1.5)
        fade(screenDim, to: frame.screenIdle ? 0.68 : 0, duration: 0.27)
        place(battery, frame.lowPower ? .battery : nil, x: display.maxX - 9, y: display.maxY - 6)
        place(padlock, frame.secureInput ? .padlock : nil, x: display.minX + 3, y: display.midY + 2)
        if previousProps != frame.props {
            props.render(frame.props)
            previousProps = frame.props
        }
        place(keyboard, .keyboard(frame.keyLight), in: RoomLayout.keyboard)
        place(mouse, .mouse(frame.mousePressed), in: RoomLayout.mouse)
        placePerson(frame.person)
        place(ball, .yarn(frame.ball.turn), x: frame.ball.x - 4.5, y: 69)
    }

    func placePlushShadow(_ toy: PlushToy) {
        let lift = max(0, PlushToy.floorY - 3 - toy.center.y)
        if toy.held {
            plushShadow.isHidden = true
        } else {
            place(plushShadow, .cushionShadow, x: toy.center.x - 5.5, y: PlushToy.floorY - 0.7,
                  size: CGSize(width: 11, height: 1.8))
            plushShadow.opacity = Float(max(0.18, 0.73 - 0.11 * lift))
        }
    }

    func placeCatShadow(_ placement: CatPlacement?) {
        guard let placement else {
            deskShadow.isHidden = true
            return
        }
        let paws = placement.paws
        if placement.scale < 0.82, paws.y >= 96 {
            let height = max(0, PlushToy.floorY - paws.y)
            let width = 24 - height * 0.45
            place(deskShadow, .cushionShadow, x: paws.x - width / 2, y: PlushToy.floorY - 1.0,
                  size: CGSize(width: width, height: 2.2))
            deskShadow.opacity = Float(0.78 * max(0, 1 - height / 15))
            return
        }
        let height = max(0, 77 - paws.y)
        guard paws.x >= 120, height < 15 else {
            deskShadow.isHidden = true
            return
        }
        let width = 24 - height * 0.45
        place(deskShadow, .cushionShadow, x: paws.x - width / 2, y: 75.4, size: CGSize(width: width, height: 2.4))
        deskShadow.opacity = Float(0.71 * (1 - height / 15))
    }

    private func renderSkyCue(_ cue: ScreenSkyCue?) {
        guard let cue else {
            screenSky.isHidden = true
            return
        }
        let area: CGRect
        switch cue {
        case .constellation:
            area = CGRect(x: 19, y: 20, width: 34, height: 22)
            screenSky.opacity = 0.82
        case .rooftop:
            area = CGRect(origin: window.scene.replyPosition, size: CGSize(width: 7.5, height: 5.5))
            screenSky.opacity = 1
        }
        screenSky.frame = layerRect(area, height: RoomLayout.glass.height)
        screenSky.contents = ScreenArtwork.sky(cue)
        screenSky.isHidden = false
    }

    private func fly(_ layer: CALayer, flight: SkyFlight?, heights: [CGFloat], drift: Bool) {
        layer.removeAnimation(forKey: "flight")
        guard let flight else {
            layer.isHidden = true
            return
        }
        layer.isHidden = false
        let width = RoomLayout.glass.width
        let points: [CGFloat] = [-17, width * 0.15, width * 0.42, width * 0.72, width + 18]
        let positions = zip(points, heights).map { x, top in
            CGPoint(x: flight.fromRight ? width - x : x, y: RoomLayout.glass.height - top)
        }
        layer.setAffineTransform(CGAffineTransform(scaleX: flight.fromRight ? -1 : 1, y: 1))
        layer.position = positions[positions.count - 1]
        let motion = CAKeyframeAnimation(keyPath: "position")
        motion.values = positions.map { NSValue(point: $0) }
        motion.keyTimes = drift ? [0, 0.21, 0.46, 0.76, 1] : [0, 0.26, 0.48, 0.72, 1]
        motion.calculationMode = .cubic
        motion.duration = Double(flight.duration) / 1_000
        let elapsed = Double(max(0, FrameScheduler.now - flight.start)) / 1_000
        motion.beginTime = layer.convertTime(CACurrentMediaTime() - elapsed, from: nil)
        layer.add(motion, forKey: "flight")
    }

    private func fade(_ layer: CALayer, to value: Float, duration: Double) {
        guard layer.opacity != value else { return }
        let previous = layer.presentation()?.opacity ?? layer.opacity
        layer.opacity = value
        let animation = CABasicAnimation(keyPath: "opacity")
        animation.fromValue = previous
        animation.toValue = value
        animation.duration = duration
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(animation, forKey: "fade")
    }

    private func placePerson(_ pose: PersonPose) {
        let tile: PersonTile
        switch pose {
        case .sit: tile = .rest
        case .look: tile = .wave
        case .makeRoom: tile = .makeRoom
        case .stretch(let step): tile = step == 0 ? .rest : .restBreath
        case .wave(let step): tile = step == 0 ? .wave : .waveRaised
        case .lean(let step): tile = [.lean1, .lean2, .lean3, .lean4][step - 1]
        case .type(let step): tile = [.type, .typeDown, .typeUp][step]
        case .reachingMouse(let step): tile = [.reach1, .reach2, .reach3, .reach4, .reach5, .reach6][step - 1]
        case .holdingMouse(let grip):
            tile = switch grip {
            case .resting: .reach
            case .forward: .reachForward
            case .back: .reachBack
            case .click: .reachClick
            }
        }
        let contents = people.textureRect(for: tile)
        let destination = layerRect(RoomLayout.person, height: RoomLayout.size.height)
        if person.contentsRect != contents { person.contentsRect = contents }
        if person.frame != destination { person.frame = destination }
    }

    private func place(_ layer: CALayer, _ sprite: RoomSprite, in area: CGRect) {
        place(layer, sprite, x: area.minX, y: area.minY, size: area.size)
    }

    private func place(
        _ layer: CALayer, _ sprite: RoomSprite?, x: CGFloat, y: CGFloat, size: CGSize? = nil, inSky: Bool = false
    ) {
        guard let sprite, let tile = atlas.tiles[sprite] else {
            if !layer.isHidden { layer.isHidden = true }
            return
        }
        let contents = atlas.textureRect(for: sprite)
        let area = CGRect(origin: CGPoint(x: x, y: y), size: size ?? tile.size)
        let destination = layerRect(area, height: inSky ? RoomLayout.glass.height : RoomLayout.size.height)
        if layer.contentsRect != contents { layer.contentsRect = contents }
        if layer.frame != destination { layer.frame = destination }
        if layer.isHidden { layer.isHidden = false }
    }
}

@MainActor
final class SceneView: NSView {
    var onAction: ((SceneAction) -> Void)?
    var onDrag: ((Bool) -> Void)?
    var onContextMenu: ((NSEvent) -> Void)?
    private let stage = CALayer()
    private var roomAppearance: RoomAppearance
    private let cat: CatSpriteLayer
    private let plush = makeLayer(image: Artwork.plushMouse())
    private let sleepEffects = Artwork.sleepEffectAtlas()
    private let sleepEffect = makeLayer()
    private var room: RoomLayers?
    private var previousFrame: SceneFrame?

    private struct Press {
        let action: SceneAction
        let screenPoint: CGPoint
        let origin: CGPoint
        var moved = false
        var dragging = false
    }
    private var press: Press?

    private var mode: SceneMode { room == nil ? .cat : .room }
    var catArtwork: CatArtwork { cat.artwork }
    var residentFrame: CatSpriteFrame? {
        previousFrame.map { CatSpriteFrame(pose: $0.cat, placement: $0.catPlacement) }
    }

    init(frame frameRect: NSRect, appearance: RoomAppearance) {
        roomAppearance = appearance
        cat = CatSpriteLayer(artwork: CatArtwork(coat: appearance.coat))
        super.init(frame: frameRect)
        wantsLayer = true
        stage.anchorPoint = .zero
        layer?.addSublayer(stage)
        cat.layer.zPosition = 2
        stage.addSublayer(cat.layer)
        plush.isHidden = true
        plush.zPosition = 3
        plush.bounds = CGRect(origin: .zero, size: PlushToy.size)
        stage.addSublayer(plush)
        sleepEffect.contents = sleepEffects.image
        sleepEffect.isHidden = true
        sleepEffect.zPosition = 4
        stage.addSublayer(sleepEffect)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel("MyCat")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("SceneView is created programmatically")
    }

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fitStage()
        CATransaction.commit()
    }

    func applyAppearance(_ appearance: RoomAppearance, artwork: CatArtwork? = nil) {
        guard roomAppearance != appearance else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if roomAppearance.window != appearance.window { room?.setWindowScene(appearance.window) }
        if roomAppearance.coat != appearance.coat {
            cat.artwork = artwork ?? CatArtwork(coat: appearance.coat)
        }
        roomAppearance = appearance
        if let frame = previousFrame {
            previousFrame = nil
            render(frame)
        }
        CATransaction.commit()
    }

    func hideResident(_ hidden: Bool) {
        guard cat.layer.isHidden != hidden else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        cat.layer.isHidden = hidden
        sleepEffect.isHidden = hidden || previousFrame?.sleepEffect == nil
        room?.placeCatShadow(hidden ? nil : previousFrame?.catPlacement)
        CATransaction.commit()
    }

    func render(_ frame: SceneFrame) {
        guard previousFrame != frame else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let roomFrame = frame.room {
            if room == nil {
                let newRoom = RoomLayers(windowScene: roomAppearance.window)
                stage.insertSublayer(newRoom.root, below: cat.layer)
                room = newRoom
                fitStage()
            }
            if frame.room != previousFrame?.room { room?.render(roomFrame) }
            if !cat.layer.isHidden, frame.catPlacement != previousFrame?.catPlacement { room?.placeCatShadow(frame.catPlacement) }
            if frame.plush != previousFrame?.plush { room?.placePlushShadow(frame.plush) }
        } else if let room {
            room.root.removeFromSuperlayer()
            self.room = nil
            fitStage()
        }

        let placement = frame.catPlacement
        cat.render(CatSpriteFrame(pose: frame.cat, placement: placement), height: mode.canvas.height)
        if frame.plush != previousFrame?.plush {
            let toy = frame.plush
            plush.position = CGPoint(x: toy.center.x, y: mode.canvas.height - toy.center.y)
            plush.zPosition = toy.behindPaws ? 1 : 3
            let pose = CGAffineTransform(rotationAngle: toy.angle).scaledBy(x: toy.facingLeft ? -1 : 1, y: 1)
            plush.setAffineTransform(pose)
            plush.isHidden = false
        }
        if !cat.layer.isHidden, let effect = frame.sleepEffect {
            sleepEffect.setAffineTransform(CGAffineTransform(scaleX: placement.facingLeft ? -1 : 1, y: 1))
            sleepEffect.frame = layerRect(effect.frame, height: mode.canvas.height)
            sleepEffect.contentsRect = sleepEffects.textureRect(for: effect.kind)
            sleepEffect.opacity = effect.opacity
            sleepEffect.isHidden = false
        } else if !sleepEffect.isHidden {
            sleepEffect.isHidden = true
        }
        previousFrame = frame
        CATransaction.commit()
    }

    func cancelPress() {
        press = nil
    }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        press = Press(
            action: action(at: event.locationInWindow),
            screenPoint: window.convertPoint(toScreen: event.locationInWindow),
            origin: window.frame.origin
        )
    }

    override func rightMouseDown(with event: NSEvent) {
        if let onContextMenu { onContextMenu(event) }
        else { super.rightMouseDown(with: event) }
    }

    override func mouseDragged(with event: NSEvent) {
        guard let window, var press else { return }
        let screenPoint = window.convertPoint(toScreen: event.locationInWindow)
        let dx = screenPoint.x - press.screenPoint.x
        let dy = screenPoint.y - press.screenPoint.y
        if !press.moved && dx * dx + dy * dy > 16 {
            press.moved = true
            if press.action == .dragArea || (mode == .cat && press.action == .pet) {
                press.dragging = true
                onDrag?(true)
            }
        }
        self.press = press
        guard press.dragging else { return }
        let scale = window.backingScaleFactor
        let origin = CGPoint(
            x: ((press.origin.x + dx) * scale).rounded() / scale,
            y: ((press.origin.y + dy) * scale).rounded() / scale
        )
        if origin != window.frame.origin { window.setFrameOrigin(origin) }
    }

    override func mouseUp(with event: NSEvent) {
        guard let press else { return }
        self.press = nil
        if press.dragging {
            onDrag?(false)
        } else if !press.moved, let window {
            let current = window.convertPoint(toScreen: event.locationInWindow)
            let dx = current.x - press.screenPoint.x
            let dy = current.y - press.screenPoint.y
            let movingTarget = press.action == .pet || (mode == .cat && press.action == .plush)
            let sameTarget = movingTarget || action(at: event.locationInWindow) == press.action
            if dx * dx + dy * dy <= 16 && sameTarget {
                onAction?(press.action)
            }
        }
    }

    private func fitStage() {
        let canvas = mode.canvas
        stage.bounds = CGRect(origin: .zero, size: canvas)
        stage.setAffineTransform(CGAffineTransform(scaleX: bounds.width / canvas.width, y: bounds.height / canvas.height))
    }

    private func action(at windowPoint: CGPoint) -> SceneAction {
        guard let frame = previousFrame else { return .dragArea }
        let point = convert(windowPoint, from: nil)
        let canvas = mode.canvas
        let canvasPoint = CGPoint(
            x: point.x * canvas.width / bounds.width,
            y: (bounds.height - point.y) * canvas.height / bounds.height
        )
        if let room = frame.room {
            return RoomLayout.hit(at: canvasPoint, cat: frame.catPlacement, ball: room.ball, plush: frame.plush)
        }
        return CompactLayout.hit(at: canvasPoint, cat: frame.catPlacement, plush: frame.plush)
    }
}
