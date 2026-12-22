import SpriteKit

/// Connects input, simulation and presentation. Owns the run lifecycle.
final class GameScene: SKScene {
    private enum Phase { case playing, paused, over }

    private let config: GameConfig
    private let record = SessionRecord()
    private let haptics = Haptics()
    private let cameraNode = SKCameraNode()
    private let joystick = VirtualJoystick()
    private var baker: TextureBaker?
    private var simulation: GameSimulation
    private var world: WorldNode?
    private var hud: HUDNode?
    private var overlay: OverlayNode?
    private var phase = Phase.playing
    private var insets = UIEdgeInsets.zero
    private var lastUpdate: TimeInterval?
    private var cameraFocus = CGPoint.zero
    private var hitstop = 0.0
    private var shake: CGFloat = 0
    private var overlayAge = 0.0
    #if DEBUG
    private var demo = DemoPilot()
    #endif

    /// The game is laid out for this width and scales to fit any iPhone.
    private static let designWidth: CGFloat = 390
    private static let minimumAspect: CGFloat = 1.6

    init(config: GameConfig) {
        #if DEBUG
        let config = DemoPilot()?.adjusted(config) ?? config
        #endif
        self.config = config
        simulation = GameSimulation(config: config, bestToBeat: 0)
        super.init(size: CGSize(width: GameScene.designWidth, height: 844))
        scaleMode = .aspectFit
        backgroundColor = Theme.grass
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("The scene is created in code")
    }

    // MARK: Lifecycle

    override func didMove(to view: SKView) {
        baker = TextureBaker(view: view)
        camera = cameraNode
        addChild(cameraNode)
        joystick.zPosition = 1050
        cameraNode.addChild(joystick)
        NotificationCenter.default.addObserver(self, selector: #selector(appWillResignActive),
                                               name: UIApplication.willResignActiveNotification, object: nil)
        haptics.prepare()
        startRun()
    }

    func layout(viewSize: CGSize, viewInsets: UIEdgeInsets) {
        let aspect = max(viewSize.height / viewSize.width, Self.minimumAspect)
        let newSize = CGSize(width: Self.designWidth, height: (Self.designWidth * aspect).rounded())
        let scale = newSize.height / viewSize.height
        let newInsets = UIEdgeInsets(top: viewInsets.top * scale, left: 0, bottom: viewInsets.bottom * scale, right: 0)
        guard newSize != size || newInsets != insets else { return }
        size = newSize
        insets = newInsets
        if world != nil { rebuildInterface() }
    }

    /// Starts from a brand new simulation and world, which resets coins, units, castle, waves and difficulty.
    private func startRun() {
        guard let baker else { return }
        overlay?.removeFromParent()
        overlay = nil
        world?.removeFromParent()
        simulation = GameSimulation(config: config, bestToBeat: record.best)
        let newWorld = WorldNode(simulation: simulation, baker: baker)
        addChild(newWorld)
        world = newWorld
        phase = .playing
        hitstop = 0
        shake = 0
        lastUpdate = nil
        cameraFocus = newWorld.cameraFocus
        rebuildInterface()
        newWorld.update(0)
        hud?.update(0, simulation: simulation)
        updateCamera(0)
    }

    private func rebuildInterface() {
        guard let baker else { return }
        joystick.cancel()
        hud?.removeFromParent()
        let newHUD = HUDNode(size: size, insets: insets, baker: baker)
        newHUD.zPosition = 1000
        cameraNode.addChild(newHUD)
        hud = newHUD
        if simulation.elapsed > 0 { newHUD.dismissHint() }
    }

    private func finishRun() {
        phase = .over
        let isNewBest = record.submit(simulation.score)
        haptics.play(.failure)
        show(.gameOver(size: size, score: simulation.score, best: record.best, isNewBest: isNewBest, wave: simulation.wave))
    }

    private func pauseRun() {
        guard phase == .playing else { return }
        phase = .paused
        show(.paused(size: size))
    }

    private func resumeRun() {
        phase = .playing
        overlay?.removeFromParent()
        overlay = nil
    }

    private func show(_ newOverlay: OverlayNode) {
        joystick.cancel()
        overlay?.removeFromParent()
        newOverlay.zPosition = 1100
        cameraNode.addChild(newOverlay)
        newOverlay.update(0)
        overlay = newOverlay
        overlayAge = 0
    }

    @objc private func appWillResignActive() {
        pauseRun()
        lastUpdate = nil
    }

    // MARK: Frame loop

    override func update(_ currentTime: TimeInterval) {
        let elapsed = currentTime - (lastUpdate ?? currentTime)
        lastUpdate = currentTime
        let dt = elapsed.clamped(to: 0...config.feel.maxFrameStep)

        overlayAge += dt
        overlay?.update(CGFloat(dt))
        guard phase != .paused else { return }

        hitstop = max(0, hitstop - dt)
        let worldStep = hitstop > 0 ? dt * config.feel.hitstopTimeScale : dt
        if phase == .playing {
            simulation.step(worldStep, move: heroMove())
            handleEvents(simulation.drainEvents())
        }
        world?.update(CGFloat(worldStep))
        hud?.update(CGFloat(dt), simulation: simulation)
        updateCamera(CGFloat(dt))
    }

    private func heroMove() -> Vec2 {
        #if DEBUG
        if let move = demo?.play(simulation) {
            hud?.dismissHint()
            return move
        }
        #endif
        return IsoProjection.groundDirection(fromScreen: joystick.push)
    }

    private func updateCamera(_ dt: CGFloat) {
        guard let world else { return }
        let target = world.cameraFocus
        let follow = min(1, dt * 6)
        cameraFocus.x += (target.x - cameraFocus.x) * follow
        cameraFocus.y += (target.y - cameraFocus.y) * follow
        shake = max(0, shake - dt * CGFloat(config.feel.shakeDecay) * max(shake, 1))
        cameraNode.position = CGPoint(
            x: cameraFocus.x + (shake > 0 ? CGFloat.random(in: -shake...shake) : 0),
            y: cameraFocus.y + (shake > 0 ? CGFloat.random(in: -shake...shake) : 0)
        )
    }

    // MARK: Juice

    private func handleEvents(_ events: [GameEvent]) {
        guard let world, let hud else { return }
        var didCut = false
        var didEnd = false
        for event in events {
            switch event {
            case .cropCut(_, let position):
                didCut = true
                world.showCropCut(at: position)
            case .bundleGained:
                world.showBundleGained()
            case .stackFilled:
                haptics.play(.success)
                freeze(config.feel.hitstopLight)
            case .bundleDelivered:
                haptics.play(.tick)
            case .coinsEarned(_, let position):
                hud.flyCoin(from: cameraNode.convert(IsoProjection.point(position, height: 40), from: world))
            case .unitSpawned(let position):
                world.showSpawn(at: position)
            case .fighterHit(let id, let position):
                world.showHit(id: id, at: position)
            case .fighterDied(let id, let kind, let position):
                world.showDeath(id: id, kind: kind, at: position)
                reactToDeath(of: kind)
            case .castleShot:
                break
            case .castleHit(let position):
                world.showCastleHit(at: position)
                hud.raiseAlarm()
                haptics.play(.tick)
                shake = max(shake, 3)
            case .castleHealed:
                world.showCastleHealed()
            case .castleUpgraded:
                world.showCastleUpgraded()
                freeze(config.feel.hitstopLight)
            case .waveStarted(let number):
                if number > 1 { hud.showToast(L10n.wave(number)) }
            case .peakReached:
                hud.showToast(L10n.peak, color: Theme.danger)
                shake = 7
            case .bestBeaten:
                hud.showToast(L10n.newBest, color: Theme.coin)
                haptics.play(.success)
            case .runEnded:
                didEnd = true
            }
        }
        if didCut {
            world.showSwing()
            haptics.play(.tick)
        }
        if didEnd {
            shake = 14
            finishRun()
        }
    }

    private func reactToDeath(of kind: FighterKind) {
        switch kind {
        case .enemy(.brute):
            freeze(config.feel.hitstopHeavy)
            shake = max(shake, 7)
            haptics.play(.thud)
        case .enemy:
            haptics.play(.tick)
        case .unit:
            haptics.play(.pickup)
        }
    }

    private func freeze(_ seconds: Double) { hitstop = max(hitstop, seconds) }

    // MARK: Touch

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { handleTouchDown(touch) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        joystick.move(touches, in: cameraNode)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        joystick.end(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        joystick.end(touches)
    }

    private func handleTouchDown(_ touch: UITouch) {
        let point = touch.location(in: cameraNode)
        switch phase {
        case .over:
            if overlayAge >= config.feel.replayGuardSeconds { startRun() }
        case .paused:
            resumeRun()
        case .playing:
            guard let hud else { return }
            if let button = hud.button(at: point) {
                let accepted = simulation.purchase(button.action)
                button.press(accepted: accepted)
                haptics.play(accepted ? .pickup : .tick)
            } else if hud.isPauseButton(at: point) {
                pauseRun()
            } else if !joystick.isActive {
                hud.dismissHint()
                joystick.begin(touch, at: point)
            }
        }
    }
}
