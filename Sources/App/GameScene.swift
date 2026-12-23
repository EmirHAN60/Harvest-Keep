import os
import SpriteKit

/// Connects input, simulation and presentation. Owns the run lifecycle.
final class GameScene: SKScene {
    private enum Phase { case playing, paused, over }

    private let config: GameConfig
    private let services: GameServices
    private let haptics = Haptics()
    private let cameraNode = SKCameraNode()
    private let joystick = VirtualJoystick()
    private var baker: TextureBaker?
    private var simulation: GameSimulation
    private var world: WorldNode?
    private var hud: HUDNode?
    private var light: LightNode?
    /// The card for the current phase: pause, skill info, last stand or game over.
    private var overlay: OverlayNode?
    /// Set while the paused card is about a skill or the last stand, so it can be redrawn after a shop visit.
    private var explainedSkill: SkillKind?
    private var isLastStand = false
    private var videoSkillsLeft = 0
    /// The shop lies on top of everything, so closing it returns to where the player was.
    private var shop: OverlayNode?
    private var shopNotice: String?
    private var busyProduct: String?
    private var phase = Phase.playing
    private var isShowingAd = false
    /// A touch that may turn out to be a tap on a soldier instead of a drag.
    private var possibleTap: (touch: UITouch, start: CGPoint, time: TimeInterval)?
    private var insets = UIEdgeInsets.zero
    private var lastUpdate: TimeInterval?
    private var cameraFocus = CGPoint.zero
    private var hitstop = 0.0
    private var shake: CGFloat = 0
    private var overlayAge = 0.0
    private var overlayGuard = 0.0
    #if DEBUG
    private var demo = DemoPilot()
    #endif

    /// The game is laid out for this width and scales to fit any iPhone.
    private static let designWidth: CGFloat = 390
    private static let minimumAspect: CGFloat = 1.6

    init(config: GameConfig, services: GameServices) {
        #if DEBUG
        let config = DemoPilot()?.adjusted(config) ?? config
        #endif
        self.config = config
        self.services = services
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
        services.profile.giveWelcomeGift(config.gems.welcomeGift)
        services.store.onChange = { [weak self] in self?.redrawShop() }
        #if DEBUG
        if let demo { services.ads.pacing = demo.adPacing }
        #endif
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
        simulation = GameSimulation(config: config, bestToBeat: services.profile.best)
        #if DEBUG
        demo?.prepare(simulation)
        #endif
        let newWorld = WorldNode(simulation: simulation, baker: baker)
        addChild(newWorld)
        world = newWorld
        phase = .playing
        isLastStand = false
        explainedSkill = nil
        videoSkillsLeft = config.gems.videoSkillsPerRun
        hitstop = 0
        shake = 0
        lastUpdate = nil
        cameraNode.setScale(cameraZoom(in: newWorld))
        cameraFocus = cameraTarget(in: newWorld)
        rebuildInterface()
        newWorld.update(0)
        hud?.update(0, simulation: simulation, gems: services.profile.gems)
        updateCamera(0)
        #if DEBUG
        Logger(subsystem: "HarvestKeep", category: "art")
            .info("Baked \(baker.bakedCount) pictures in \(baker.bakeSeconds, format: .fixed(precision: 2)) s")
        if demo?.opensShop == true { openShop() }
        if let skill = demo?.explainedSkill { explain(skill) }
        #endif
    }

    private func rebuildInterface() {
        guard let baker else { return }
        joystick.cancel()
        hud?.removeFromParent()
        light?.removeFromParent()
        let newLight = LightNode(size: size)
        newLight.zPosition = 990
        cameraNode.addChild(newLight)
        light = newLight
        let newHUD = HUDNode(size: size, insets: insets, config: config, baker: baker)
        newHUD.zPosition = 1000
        cameraNode.addChild(newHUD)
        hud = newHUD
        if simulation.elapsed > 0 { newHUD.dismissHint() }
    }

    private func finishRun() {
        phase = .over
        let isNewBest = services.profile.submit(simulation.score)
        haptics.play(.failure)
        showGameOver(isNewBest: isNewBest)
        if let presenter { services.consent.askIfNeeded(from: presenter) }
    }

    private func showGameOver(isNewBest: Bool) {
        let results = OverlayNode.Results(score: simulation.score, best: services.profile.best, isNewBest: isNewBest, wave: simulation.wave)
        show(.gameOver(size: size, results: results, gems: services.profile.gems, canContinue: simulation.canContinue && services.video.isReady),
             guardedFor: config.feel.replayGuardSeconds)
    }

    /// Goes straight into the next run unless an ad is due and ready.
    private func replay() {
        services.ads.pacing.runFinished()
        showAdIfDue { $0.startRun() }
    }

    private func showAdIfDue(then next: @escaping (GameScene) -> Void) {
        isShowingAd = true
        services.ads.showIfDue(from: presenter) { [weak self] in
            guard let self else { return }
            isShowingAd = false
            next(self)
        }
    }

    private func pauseRun() {
        guard phase == .playing else { return }
        phase = .paused
        show(.paused(size: size, gems: services.profile.gems, isMuted: services.sound.isMuted, showsPrivacy: services.consent.needsPrivacyButton), guardedFor: 0)
    }

    private func resumeRun() {
        guard phase == .paused else { return }
        phase = .playing
        overlay?.removeFromParent()
        overlay = nil
    }

    private func show(_ newOverlay: OverlayNode, guardedFor seconds: Double) {
        joystick.cancel()
        overlay?.removeFromParent()
        newOverlay.zPosition = 1100
        cameraNode.addChild(newOverlay)
        newOverlay.update(0)
        overlay = newOverlay
        overlayAge = 0
        overlayGuard = seconds
    }

    @objc private func appWillResignActive() {
        pauseRun()
        lastUpdate = nil
    }

    private var presenter: UIViewController? { view?.window?.rootViewController }

    // MARK: Gems

    /// Uses a skill, explains it first if it's new, or opens the shop when gems are short.
    private func tapSkill(_ button: SkillButton) {
        let skill = button.skill
        guard simulation.canUse(skill) else { return button.press(accepted: false) }
        if services.profile.knows(skill), services.profile.gems >= config.skill(skill).gemCost {
            use(skill)
            button.press(accepted: true)
        } else {
            explain(skill)
        }
    }

    private func explain(_ skill: SkillKind) {
        guard phase == .playing else { return }
        phase = .paused
        let cost = config.skill(skill).gemCost
        let hasVideo = services.profile.gems < cost && videoSkillsLeft > 0 && services.video.isReady
        show(.skill(size: size, skill: skill, cost: cost, gems: services.profile.gems, hasVideo: hasVideo),
             guardedFor: config.feel.spendGuardSeconds)
        explainedSkill = skill
    }

    private func use(_ skill: SkillKind) {
        guard simulation.canUse(skill), services.profile.spend(config.skill(skill).gemCost) else { return }
        cast(skill)
    }

    private func cast(_ skill: SkillKind) {
        services.profile.learn(skill)
        // Drawn first, because the meteor needs to know where its victims stood.
        world?.showSkill(skill)
        simulation.use(skill)
        hud?.showToast(L10n.name(of: skill), color: Theme.color(of: skill).shaded(1.2))
        haptics.play(.thud)
        services.sound.play(.skill)
        shake = max(shake, skill == .meteor ? 11 : 3)
    }

    private func offerLastStand() {
        phase = .paused
        isLastStand = true
        haptics.play(.failure)
        // Without a loaded video, for example offline, the card simply leaves that row out.
        let videoReward = services.video.isReady ? config.lastStand.videoReward : nil
        show(.lastStand(size: size, boosts: config.lastStand.boosts, videoReward: videoReward, gems: services.profile.gems),
             guardedFor: config.feel.spendGuardSeconds)
    }

    /// The reward comes only after the whole video. Closing it early leads back to the card.
    private func watchVideo(for reward: VideoReward) {
        isShowingAd = true
        services.video.show(from: presenter) { [weak self] isEarned in
            guard let self else { return }
            isShowingAd = false
            guard isEarned else { return redrawCard() }
            services.ads.pacing.adShown(at: Date())
            grant(reward)
        }
    }

    private func grant(_ reward: VideoReward) {
        haptics.play(.success)
        switch reward {
        case .lastStand:
            isLastStand = false
            simulation.apply(config.lastStand.videoReward)
            resumeRun()
        case .continueRun:
            simulation.continueRun()
            phase = .paused
            resumeRun()
        case .skill(let skill):
            explainedSkill = nil
            videoSkillsLeft -= 1
            resumeRun()
            cast(skill)
        }
    }

    private func buyBoost(_ kind: LastStandBoost.Kind) {
        guard let boost = config.lastStand.boosts.first(where: { $0.kind == kind }), services.profile.spend(boost.gemCost) else { return }
        simulation.apply(boost.rescue)
        haptics.play(.success)
        resumeRun()
    }

    private func openShop() {
        if phase == .playing { pauseRun() }
        shopNotice = nil
        services.store.loadProducts()
        presentShop(animated: true)
    }

    private func closeShop() {
        shop?.removeFromParent()
        shop = nil
        redrawCard()
    }

    /// Shows the current card again, for example with a new number of gems.
    private func redrawCard() {
        if phase == .over {
            showGameOver(isNewBest: false)
        } else if phase == .paused, isLastStand {
            offerLastStand()
        } else if phase == .paused, let skill = explainedSkill {
            phase = .playing
            explain(skill)
        } else if phase == .paused {
            phase = .playing
            pauseRun()
        }
        overlay?.finishEntrance()
    }

    private func redrawShop() {
        guard shop != nil else { return }
        presentShop(animated: false)
    }

    private func presentShop(animated: Bool) {
        joystick.cancel()
        shop?.removeFromParent()
        let card = OverlayNode.shop(size: size, store: services.store, gems: services.profile.gems, notice: shopNotice, busyProduct: busyProduct)
        card.zPosition = 1200
        cameraNode.addChild(card)
        if animated { card.update(0) } else { card.finishEntrance() }
        shop = card
    }

    private func buy(_ productID: String) {
        guard busyProduct == nil, let windowScene = view?.window?.windowScene else { return }
        busyProduct = productID
        shopNotice = nil
        redrawShop()
        Task {
            let outcome = await services.store.purchase(productID, in: windowScene)
            busyProduct = nil
            switch outcome {
            case .purchased:
                shopNotice = L10n.shopThanks
                haptics.play(.success)
            case .pending: shopNotice = L10n.shopPending
            case .failed: shopNotice = L10n.shopFailed
            case .cancelled: break
            }
            redrawShop()
        }
    }

    private func perform(_ action: CardAction) {
        switch action {
        case .resume:
            isLastStand = false
            explainedSkill = nil
            resumeRun()
        case .replay: replay()
        case .openShop: openShop()
        case .closeShop: closeShop()
        case .privacy:
            if let presenter { services.consent.showPrivacyOptions(from: presenter) }
        case .use(let skill):
            explainedSkill = nil
            resumeRun()
            use(skill)
        case .boost(let kind):
            isLastStand = false
            buyBoost(kind)
        case .watchVideo(let reward): watchVideo(for: reward)
        case .declineLastStand:
            isLastStand = false
            showAdIfDue { $0.resumeRun() }
        case .toggleSound:
            services.profile.isMuted.toggle()
            services.sound.isMuted = services.profile.isMuted
            redrawCard()
        case .buy(let productID): buy(productID)
        }
    }

    // MARK: Frame loop

    override func update(_ currentTime: TimeInterval) {
        let elapsed = currentTime - (lastUpdate ?? currentTime)
        lastUpdate = currentTime
        let dt = elapsed.clamped(to: 0...config.feel.maxFrameStep)

        overlayAge += dt
        overlay?.update(CGFloat(dt))
        shop?.update(CGFloat(dt))
        light?.show(tier: simulation.skinTier)
        services.sound.setRain(phase == .playing ? simulation.rain : 0)
        #if DEBUG
        if let action = demo?.answer(isOver: phase == .over, isLastStand: phase == .paused && isLastStand, age: overlayAge), !isShowingAd {
            perform(action)
        }
        #endif
        guard phase != .paused else { return }

        hitstop = max(0, hitstop - dt)
        let worldStep = hitstop > 0 ? dt * config.feel.hitstopTimeScale : dt
        if phase == .playing {
            simulation.step(worldStep, move: heroMove())
            handleEvents(simulation.drainEvents())
        }
        world?.update(CGFloat(worldStep))
        light?.update(CGFloat(dt), rain: simulation.rain)
        hud?.update(CGFloat(dt), simulation: simulation, gems: services.profile.gems)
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

    // MARK: Camera

    /// Steps back a little as the farm grows and side roads open, and further when the hero is far from the battle.
    private func cameraZoom(in world: WorldNode) -> CGFloat {
        let base = 1.06 + CGFloat(simulation.fieldStage) * 0.035 + (hasSideRoads ? 0.12 : 0)
        let fitting = (world.frontPoint.y - world.focusPoint.y) / (panelBottom + buttonTop)
        return min(max(base, fitting), base * 1.3)
    }
    private var hasSideRoads: Bool { simulation.openRoads.count > 1 }

    /// How far the free part of the screen reaches up and down from its middle, between the panels and the buttons.
    private var panelBottom: CGFloat { size.height / 2 - insets.top - 78 }
    private var buttonTop: CGFloat { size.height / 2 - max(insets.bottom, 12) - HUDNode.trayHeight - 50 }

    /// Follows the farmer or the controlled soldier, but keeps the battle below the top panels for as long as the hero stays visible.
    private func cameraTarget(in world: WorldNode) -> CGPoint {
        let hero = world.focusPoint, front = world.frontPoint
        let zoom = cameraNode.xScale
        let relaxed = hero.y + (front.y - hero.y) * 0.4
        let reach = 110 * zoom
        return CGPoint(x: min(max(front.x - (hasSideRoads ? 40 : 0), hero.x - reach), hero.x + reach),
                       y: min(max(relaxed, front.y - panelBottom * zoom), hero.y + buttonTop * zoom))
    }

    private func updateCamera(_ dt: CGFloat) {
        guard let world else { return }
        let target = cameraTarget(in: world)
        let follow = min(1, dt * 6)
        cameraFocus.x += (target.x - cameraFocus.x) * follow
        cameraFocus.y += (target.y - cameraFocus.y) * follow
        cameraNode.setScale(cameraNode.xScale + (cameraZoom(in: world) - cameraNode.xScale) * min(1, dt * 2))
        shake = max(0, shake - dt * CGFloat(config.feel.shakeDecay) * max(shake, 1))
        cameraNode.position = CGPoint(
            x: cameraFocus.x + (shake > 0 ? CGFloat.random(in: -shake...shake) : 0),
            y: cameraFocus.y + (shake > 0 ? CGFloat.random(in: -shake...shake) : 0)
        )
    }

    // MARK: Juice

    private func handleEvents(_ events: [GameEvent]) {
        guard let world, let hud else { return }
        let sound = services.sound
        var didCut = false
        var didEnd = false
        var needsLastStand = false
        for event in events {
            switch event {
            case .cropCut(_, let position):
                didCut = true
                world.showCropCut(at: position)
                sound.play(.harvest, volume: 0.5, spacing: 0.09)
            case .bundleGained:
                world.showBundleGained()
            case .stackFilled:
                haptics.play(.success)
                freeze(config.feel.hitstopLight)
            case .helperArrived:
                world.showHelper()
                hud.showToast(L10n.helperArrived, color: Theme.positive)
                sound.play(.grow)
                haptics.play(.success)
            case .armyGrown:
                hud.showToast(L10n.armyGrown(places: simulation.armyCapacity), color: Theme.positive)
            case .helperCut(let position):
                world.showHelperCut(at: position)
            case .bundleDelivered:
                sound.play(.tap, spacing: 0.07)
                haptics.play(.tick)
            case .coinsEarned(_, let position):
                sound.play(.coin, volume: 0.55, spacing: 0.09)
                hud.flyCoin(from: cameraNode.convert(IsoProjection.point(position, height: 40), from: world))
            case .unitSpawned(let position):
                world.showSpawn(at: position)
                sound.play(.build, volume: 0.8)
            case .fighterHit(let id, let position, let amount, let isCritical):
                world.showHit(id: id, at: position, amount: amount, isCritical: isCritical)
                sound.play(isCritical ? .critical : .hit, volume: isCritical ? 0.6 : 0.35, spacing: 0.07)
            case .fighterHealed(_, let position, let amount):
                world.showHeal(at: position, amount: amount)
                sound.play(.heal, volume: 0.35, spacing: 0.5)
            case .splash(let position):
                world.showSplash(at: position)
                sound.play(.splash, volume: 0.5, spacing: 0.1)
            case .fighterDied(let id, let kind, let position):
                world.showDeath(id: id, kind: kind, at: position)
                sound.play(.defeat, volume: 0.5)
                reactToDeath(of: kind)
            case .castleShot:
                break
            case .towerShot(let index, let target):
                world.showTowerShot(index, at: target)
            case .castleHit(let position):
                world.showCastleHit(at: position)
                sound.play(.castleHit, volume: 0.7, spacing: 0.15)
                hud.raiseAlarm()
                haptics.play(.tick)
                shake = max(shake, 3)
            case .shieldBlocked(let position):
                world.showShieldBlock(at: position)
            case .castleHealed, .boostArrived, .runContinued:
                sound.play(.grow, volume: 0.6, spacing: 0.4)
                world.showCastleHealed()
            case .castleUpgraded:
                world.showCastleUpgraded()
                sound.play(.grow)
                freeze(config.feel.hitstopHeavy)
                shake = max(shake, 5)
                haptics.play(.success)
            case .waveStarted(let number):
                if number > 1 { hud.showToast(L10n.wave(number)) }
            case .bossSummoned(let position):
                world.showBossSummon(at: position)
                hud.showToast(L10n.bossArrives, color: Theme.danger)
                sound.play(.horn)
                haptics.play(.failure)
                shake = max(shake, 9)
            case .feverStarted:
                world.showFever()
                sound.play(.fever, volume: 0.6)
            case .villageGrown:
                world.showVillageGrown()
                hud.showToast(L10n.villageGrown(armyPlaces: simulation.armyCapacity), color: Theme.positive)
                sound.play(.grow)
                haptics.play(.success)
            case .controlChanged:
                world.showControlChange()
                if simulation.controlledID != nil { hud.showToast(L10n.controlling, color: Theme.guide) }
                sound.play(.possess, volume: 0.6)
                haptics.play(.pickup)
            case .roadOpened:
                hud.showToast(L10n.roadOpened, color: Theme.danger)
            case .fieldExpanded(let carryCap):
                world.showFieldExpanded()
                hud.showToast(L10n.biggerField(carry: carryCap), color: Theme.positive)
                haptics.play(.success)
            case .skinsUpgraded:
                world.showSkinUpgrade()
                hud.showToast(L10n.newSkins, color: Theme.coin)
                haptics.play(.success)
            case .gemsEarned(let amount):
                services.profile.earn(amount)
                hud.showToast(L10n.gemsEarned(amount), color: Theme.gemLight)
            case .peakReached:
                hud.showToast(L10n.peak, color: Theme.danger)
                shake = 7
            case .bestBeaten:
                hud.showToast(L10n.newBest, color: Theme.coin)
                haptics.play(.success)
            case .lastStandReached:
                needsLastStand = true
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
            sound.play(.gameOver)
            finishRun()
        } else if needsLastStand {
            offerLastStand()
        }
    }

    private func reactToDeath(of kind: FighterKind) {
        switch kind {
        case .enemy(.brute), .enemy(.boss):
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
        if let tap = possibleTap, touches.contains(tap.touch) {
            possibleTap = nil
            let point = tap.touch.location(in: cameraNode)
            let isTap = tap.touch.timestamp - tap.time < 0.3 && hypot(point.x - tap.start.x, point.y - tap.start.y) < 14
            if isTap, phase == .playing, let world, let id = world.soldier(at: tap.touch.location(in: world)) {
                simulation.takeControl(of: id)
            }
        }
        joystick.end(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        possibleTap = nil
        joystick.end(touches)
    }

    private func handleTouchDown(_ touch: UITouch) {
        guard !isShowingAd else { return }
        let point = touch.location(in: cameraNode)
        if let shop {
            if let action = shop.action(at: point) { perform(action) }
        } else if let overlay {
            // Ignores taps right after a card appears, so a busy thumb can't skip or buy something.
            if overlayAge >= overlayGuard, let action = overlay.action(at: point) { perform(action) }
        } else if let hud {
            if let button = hud.button(at: point) {
                let accepted = simulation.purchase(button.action)
                button.press(accepted: accepted)
                haptics.play(accepted ? .pickup : .tick)
                if !accepted { services.sound.play(.tap) }
            } else if hud.isReleaseButton(at: point) {
                simulation.releaseControl()
            } else if hud.isStanceButton(at: point) {
                simulation.stance = simulation.stance == .hold ? .attack : .hold
                haptics.play(.pickup)
                services.sound.play(.tap)
            } else if let button = hud.skillButton(at: point) {
                tapSkill(button)
            } else if hud.isGemButton(at: point) {
                openShop()
            } else if hud.isPauseButton(at: point) {
                pauseRun()
            } else if !joystick.isActive, !hud.isInTray(point) {
                hud.dismissHint()
                joystick.begin(touch, at: point)
                possibleTap = (touch, point, touch.timestamp)
            }
        }
    }
}
