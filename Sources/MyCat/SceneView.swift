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
    private let chair = makeLayer(image: VisitArtwork.emptyChair())
    private let walker = makeLayer(image: Artwork.asset("ClockOut", width: 224, height: 360))
    private let headphones = makeLayer(image: VisitArtwork.headphones)
    private let balcony = makeLayer(image: VisitArtwork.balcony)
    private let neighbor = makeLayer()
    private let night = CAGradientLayer()
    private let neighborImages = [false, true].map { dog in
        (0..<(dog ? 2 : 7)).map { VisitArtwork.neighbor(dog: dog, step: $0) }
    }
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
        for layer in [balcony, neighbor, screenSky, signal, airplane, ship] { sky.addSublayer(layer) }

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
            cushionShadow, chair, person, walker, headphones, deskShadow, plushShadow, ball, night
        ] {
            root.addSublayer(layer)
        }
        chair.frame = layerRect(RoomLayout.person, height: RoomLayout.size.height)
        night.frame = root.bounds
        night.colors = [CGColor(red: 0.07, green: 0.06, blue: 0.16, alpha: 0.68),
                        CGColor(red: 0.1, green: 0.09, blue: 0.2, alpha: 0)]
        night.locations = [0.1, 0.63]
        night.startPoint = CGPoint(x: 0.5, y: 0)
        night.endPoint = CGPoint(x: 0.5, y: 1)
        let silhouette = makeLayer(image: background)
        silhouette.frame = root.bounds
        night.mask = silhouette
        place(cushionShadow, .cushionShadow, x: 34, y: 90.5)
    }

    func setWindowScene(_ scene: WindowScene) {
        window.setScene(scene)
        previousScreenSky = nil
    }

    func render(_ frame: RoomFrame, visit: VisitFrame) {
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
        if visit.headphoneTravel != nil {
            screenDim.removeAnimation(forKey: "fade")
            screenDim.opacity = max(frame.screenIdle ? 0.68 : 0, Float(visit.screenFade))
        } else {
            fade(screenDim, to: frame.screenIdle ? 0.68 : 0, duration: 0.27)
        }
        place(battery, frame.lowPower ? .battery : nil, x: display.maxX - 9, y: display.maxY - 6)
        place(padlock, frame.secureInput ? .padlock : nil, x: display.minX + 3, y: display.midY + 2)
        if previousProps != frame.props {
            props.render(frame.props)
            previousProps = frame.props
        }
        place(keyboard, .keyboard(frame.keyLight), in: RoomLayout.keyboard)
        place(mouse, .mouse(frame.mousePressed), in: RoomLayout.mouse)
        placePerson(visit.headphoneTravel != nil ? .look : frame.person)
        person.opacity = Float(1 - visit.personLeaving)
        chair.opacity = Float(visit.personLeaving)
        walker.isHidden = visit.walkingPerson == nil
        if let tile = visit.walkingPerson {
            walker.contentsRect = CGRect(x: CGFloat(tile % 2) / 2, y: CGFloat(1 - tile / 2) / 2, width: 0.5, height: 0.5)
            walker.bounds = CGRect(x: 0, y: 0, width: 56, height: 90)
            walker.position = CGPoint(x: 119 + visit.walkingX, y: 52 + visit.walkingLift)
            walker.setAffineTransform(CGAffineTransform(scaleX: visit.returning && visit.walkingX > 0.2 ? -1 : 1, y: 1))
            walker.opacity = Float(visit.walkingOpacity)
        }
        night.opacity = Float(visit.nightShade)
        headphones.isHidden = visit.headphoneTravel == nil
        if let t = visit.headphoneTravel {
            headphones.frame = layerRect(CGRect(x: 100 + 15 * t, y: 51 + 20 * t - sin(t * .pi) * 4,
                                                width: 7, height: 5), height: RoomLayout.size.height)
        }
        balcony.isHidden = window.scene == .countryside
        if !balcony.isHidden {
            let feet = window.scene.neighborRect(step: 0).maxY - 1
            balcony.frame = layerRect(CGRect(x: 0, y: feet - 4.5, width: 28, height: 9),
                                      height: RoomLayout.glass.height)
        }
        neighbor.isHidden = visit.neighborStep == nil
        if let step = visit.neighborStep {
            let dog = window.scene == .countryside
            neighbor.contents = neighborImages[dog ? 1 : 0][step]
            let area = window.scene.neighborRect(step: 0).offsetBy(dx: visit.neighborOffset, dy: 0)
            neighbor.bounds = CGRect(origin: .zero, size: area.size)
            neighbor.position = CGPoint(x: area.midX, y: RoomLayout.glass.height - area.midY)
            neighbor.setAffineTransform(CGAffineTransform(scaleX: visit.neighborLeft ? -1 : 1, y: 1))
            let light = frame.light
            let nightWeight = (light.earlier == .night ? 1 - light.blend : 0) + (light.later == .night ? light.blend : 0)
            neighbor.opacity = Float(0.97 - 0.12 * nightWeight)
        }
        if visit.darkScreen {
            cursor.isHidden = true
            battery.isHidden = true
            padlock.isHidden = true
        }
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
    var onPointer: ((CGPoint?) -> Void)?
    var onDrag: ((Bool) -> Void)?
    var onPickUpPlush: (() -> Bool)?
    var onContextMenu: ((NSEvent) -> Void)?
    private let stage = CALayer()
    private var roomAppearance: RoomAppearance
    private let cat: CatSpriteLayer
    private let plush = makeLayer(image: Artwork.plushMouse())
    private let nearPaw = makeLayer()
    private let pawMask = CALayer()
    private let sleepEffects = Artwork.sleepEffectAtlas()
    private let sleepEffect = makeLayer()
    private var room: RoomLayers?
    private var previousFrame: SceneFrame?
    private let gift = makeLayer(image: VisitArtwork.feather)
    private let bird = makeLayer()
    private let birdImages = [VisitArtwork.bird(wingUp: false), VisitArtwork.bird(wingUp: true)]
    private let featherHandle = makeLayer(image: VisitArtwork.featherHandle)
    private let box = makeLayer()
    private let tail = makeLayer()
    private let boxes = [VisitArtwork.box(inverted: false), VisitArtwork.box(inverted: true)]
    private var previewBox: CatBox?
    private var pointerArea: NSTrackingArea?

    private struct Press {
        let action: SceneAction
        let screenPoint: CGPoint
        let origin: CGPoint
        var grabOffset = CGPoint.zero
        var moved = false
        var dragging = false
        var carryingPlush = false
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
        nearPaw.isHidden = true
        nearPaw.zPosition = 3.5
        nearPaw.anchorPoint = cat.layer.anchorPoint
        pawMask.backgroundColor = CGColor(gray: 1, alpha: 1)
        nearPaw.mask = pawMask
        stage.addSublayer(nearPaw)
        sleepEffect.contents = sleepEffects.image
        sleepEffect.isHidden = true
        sleepEffect.zPosition = 4
        stage.addSublayer(sleepEffect)
        for prop in [bird, featherHandle, gift, box, tail] {
            prop.zPosition = 4
            prop.isHidden = true
            stage.addSublayer(prop)
        }
        tail.contents = VisitArtwork.boxTail(for: appearance.coat)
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
            tail.contents = VisitArtwork.boxTail(for: appearance.coat)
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
        if let frame = previousFrame { placeNearPaw(in: frame) }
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
            if frame.room != previousFrame?.room || frame.visit != previousFrame?.visit {
                room?.render(roomFrame, visit: frame.visit)
            }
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
            plush.zPosition = toy.behindPaws && toy.coveringPaw == nil ? 1 : 3
            let pose = CGAffineTransform(rotationAngle: toy.angle).scaledBy(x: toy.facingLeft ? -1 : 1, y: 1)
            plush.setAffineTransform(pose)
            plush.isHidden = false
        }
        placeNearPaw(in: frame)
        if !cat.layer.isHidden, let effect = frame.sleepEffect {
            sleepEffect.setAffineTransform(CGAffineTransform(scaleX: placement.facingLeft ? -1 : 1, y: 1))
            sleepEffect.frame = layerRect(effect.frame, height: mode.canvas.height)
            sleepEffect.contentsRect = sleepEffects.textureRect(for: effect.kind)
            sleepEffect.opacity = effect.opacity
            sleepEffect.isHidden = false
        } else if !sleepEffect.isHidden {
            sleepEffect.isHidden = true
        }
        bird.isHidden = frame.visit.birdCenter == nil
        if let center = frame.visit.birdCenter {
            bird.contents = birdImages[frame.visit.wingUp ? 1 : 0]
            bird.bounds = CGRect(x: 0, y: 0, width: 13, height: 10)
            bird.position = CGPoint(x: center.x, y: mode.canvas.height - center.y)
            bird.setAffineTransform(CGAffineTransform(scaleX: frame.visit.birdLeft ? -1 : 1, y: 1))
        }
        gift.isHidden = frame.visit.gift == nil
        featherHandle.isHidden = !frame.visit.wandVisible
        if !gift.isHidden, let center = frame.visit.giftCenter {
            gift.bounds = CGRect(x: 0, y: 0, width: 9, height: 8)
            gift.position = CGPoint(x: center.x, y: mode.canvas.height - center.y)
            gift.opacity = Float(frame.visit.giftOpacity)
            gift.setAffineTransform(CGAffineTransform(rotationAngle: frame.visit.giftAngle))
            if frame.visit.wandVisible {
                let quill = CGPoint(x: -3.4, y: -3).applying(CGAffineTransform(rotationAngle: frame.visit.giftAngle))
                featherHandle.frame = CGRect(x: gift.position.x + quill.x - 1.5,
                                             y: gift.position.y + quill.y, width: 10, height: 11)
                featherHandle.opacity = gift.opacity
            }
        }
        let featherMoved = frame.visit.featherAction != previousFrame?.visit.featherAction ||
            (frame.visit.featherAction != nil && frame.visit.giftCenter != previousFrame?.visit.giftCenter)
        cat.layer.opacity = Float(1 - frame.visit.concealment)
        drawBox(previewBox ?? frame.visit.box, tailVisible: previewBox == nil && frame.visit.underBox)
        if previewBox == nil {
            box.setAffineTransform(CGAffineTransform(rotationAngle: frame.visit.boxTilt))
            tail.opacity = Float(frame.visit.concealment)
        }
        previousFrame = frame
        if featherMoved { window?.invalidateCursorRects(for: self) }
        CATransaction.commit()
    }

    private func placeNearPaw(in frame: SceneFrame) {
        guard !cat.layer.isHidden, case .wrestle = frame.cat, let pixels = frame.plush.coveringPaw else {
            nearPaw.isHidden = true
            return
        }
        // Redraw just the near paw over the mouse. The far paw and belly stay underneath it.
        let body = cat.layer
        nearPaw.bounds = body.bounds
        nearPaw.position = body.position
        nearPaw.setAffineTransform(body.affineTransform())
        nearPaw.contents = body.contents
        nearPaw.contentsRect = body.contentsRect
        let sx = body.bounds.width / 96, sy = body.bounds.height / 96
        pawMask.frame = CGRect(x: pixels.minX * sx, y: (96 - pixels.maxY) * sy,
                               width: pixels.width * sx, height: pixels.height * sy)
        pawMask.cornerRadius = min(pawMask.bounds.width, pawMask.bounds.height) / 2
        nearPaw.isHidden = false
    }

    private func drawBox(_ value: CatBox?, tailVisible: Bool) {
        box.isHidden = value == nil
        tail.isHidden = !tailVisible
        guard let value else { return }
        box.contents = boxes[value.inverted ? 1 : 0]
        box.bounds = CGRect(origin: .zero, size: value.rect.size)
        box.position = CGPoint(x: value.rect.midX, y: RoomLayout.size.height - value.rect.midY)
        box.setAffineTransform(CGAffineTransform(rotationAngle: 0))
        tail.frame = layerRect(CGRect(x: value.rect.maxX - 2, y: value.feet.y - 5, width: 8, height: 5),
                               height: RoomLayout.size.height)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let pointerArea { removeTrackingArea(pointerArea) }
        let area = NSTrackingArea(rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseMoved, .mouseEnteredAndExited],
                                  owner: self, userInfo: nil)
        addTrackingArea(area)
        pointerArea = area
    }

    override func mouseMoved(with event: NSEvent) {
        guard press == nil else { return }
        let point = canvasPoint(event.locationInWindow)
        let hint: String? = previousFrame.flatMap { frame in
            if featherHitArea(frame)?.contains(point) == true {
                return frame.visit.wandVisible ? "和猫玩羽毛" : "收下猫送的羽毛"
            }
            if !frame.plush.held, frame.visit.cat == nil, !frame.visit.darkScreen,
               frame.plush.hitbox.contains(point), action(at: event.locationInWindow) == .plush {
                return "点一下陪猫玩，按住拖动布老鼠"
            }
            return nil
        }
        if toolTip != hint { toolTip = hint }
        onPointer?(point)
    }

    override func mouseEntered(with event: NSEvent) { mouseMoved(with: event) }
    override func mouseExited(with event: NSEvent) {
        toolTip = nil
        onPointer?(nil)
    }

    func cancelPress() {
        let carryingPlush = press?.carryingPlush == true
        press = nil
        if carryingPlush { onAction?(.cancelPlushDrag) }
        if previewBox != nil {
            previewBox = nil
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            drawBox(previousFrame?.visit.box, tailVisible: previousFrame?.visit.underBox == true)
            CATransaction.commit()
        }
        onPointer?(nil)
    }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        if press?.carryingPlush == true { cancelPress() }
        onPointer?(nil)
        press = Press(
            action: action(at: event.locationInWindow),
            screenPoint: window.convertPoint(toScreen: event.locationInWindow),
            origin: window.frame.origin
        )
        if press?.action == .plush, let toy = previousFrame?.plush {
            let point = canvasPoint(event.locationInWindow)
            press?.grabOffset = CGPoint(x: toy.center.x - point.x, y: toy.center.y - point.y)
        }
        if press?.action == .box, let box = previousFrame?.visit.box {
            let point = canvasPoint(event.locationInWindow)
            press?.grabOffset = CGPoint(x: box.feet.x - point.x, y: box.feet.y - point.y)
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        if press?.carryingPlush == true { cancelPress() }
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
            if press.action == .plush { press.carryingPlush = onPickUpPlush?() == true }
            if press.action == .dragArea || (mode == .cat && press.action == .pet) {
                press.dragging = true
                onDrag?(true)
            }
        }
        self.press = press
        if press.carryingPlush {
            onAction?(.movePlush(plushPoint(event, press)))
            return
        }
        if press.moved, press.action == .box, var value = previousFrame?.visit.box {
            let point = canvasPoint(event.locationInWindow)
            value.move(to: CGPoint(x: point.x + press.grabOffset.x, y: point.y + press.grabOffset.y))
            previewBox = value
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            drawBox(value, tailVisible: false)
            CATransaction.commit()
            return
        }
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
        if press.carryingPlush {
            onAction?(.dropPlush(plushPoint(event, press)))
        } else if let previewBox {
            self.previewBox = nil
            onAction?(.placeBox(previewBox.feet))
        } else if press.dragging {
            onDrag?(false)
        } else if !press.moved, let window {
            let current = window.convertPoint(toScreen: event.locationInWindow)
            let dx = current.x - press.screenPoint.x
            let dy = current.y - press.screenPoint.y
            let movingTarget = press.action == .pet || press.action == .plush
            let sameTarget = movingTarget || action(at: event.locationInWindow) == press.action
            if dx * dx + dy * dy <= 16 && sameTarget {
                onAction?(press.action)
            }
        }
    }

    private func plushPoint(_ event: NSEvent, _ press: Press) -> CGPoint {
        let point = canvasPoint(event.locationInWindow)
        return CGPoint(x: point.x + press.grabOffset.x, y: point.y + press.grabOffset.y)
    }

    private func fitStage() {
        let canvas = mode.canvas
        stage.bounds = CGRect(origin: .zero, size: canvas)
        stage.setAffineTransform(CGAffineTransform(scaleX: bounds.width / canvas.width, y: bounds.height / canvas.height))
    }

    private func canvasPoint(_ windowPoint: CGPoint) -> CGPoint {
        let point = convert(windowPoint, from: nil)
        let canvas = mode.canvas
        return CGPoint(
            x: point.x * canvas.width / bounds.width,
            y: (bounds.height - point.y) * canvas.height / bounds.height
        )
    }

    private func featherHitArea(_ frame: SceneFrame) -> CGRect? {
        guard frame.visit.featherAction != nil, let center = frame.visit.giftCenter else { return nil }
        return CGRect(x: center.x - 6, y: center.y - (frame.visit.wandVisible ? 10 : 6),
                      width: 13, height: frame.visit.wandVisible ? 16 : 12)
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        guard let frame = previousFrame, let hit = featherHitArea(frame) else { return }
        let rect = layerRect(hit, height: mode.canvas.height)
        addCursorRect(rect.applying(CGAffineTransform(scaleX: bounds.width / mode.canvas.width,
                                                      y: bounds.height / mode.canvas.height)), cursor: .pointingHand)
    }

    private func action(at windowPoint: CGPoint) -> SceneAction {
        guard let frame = previousFrame else { return .dragArea }
        let canvasPoint = canvasPoint(windowPoint)
        if featherHitArea(frame)?.contains(canvasPoint) == true { return .useFeather }
        if let room = frame.room {
            if !frame.visit.darkScreen, frame.visit.box?.rect.contains(canvasPoint) == true { return .box }
            return RoomLayout.hit(at: canvasPoint, cat: frame.catPlacement, ball: room.ball, plush: frame.plush)
        }
        return CompactLayout.hit(at: canvasPoint, cat: frame.catPlacement, plush: frame.plush)
    }
}
