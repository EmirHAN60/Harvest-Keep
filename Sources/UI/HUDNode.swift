import SpriteKit

/// Everything pinned to the screen during a run. Origin is the center of the screen.
@MainActor
final class HUDNode: SKNode {
    private struct FlyingCoin {
        let sprite: SKSpriteNode
        let start: CGPoint
        var age: CGFloat
    }

    private let baker: TextureBaker
    private let buttons: [ActionButton]
    private let stanceButton: StanceButton
    private let releaseButton = SKNode()
    private static let releaseSize = CGSize(width: 214, height: 46)
    /// Height of all controls above the bottom safe area. The camera keeps the hero clear of them.
    static let trayHeight: CGFloat = 192
    private let skillButtons: [SkillButton]
    private let scoreLabel = Shape.label("0", size: 22, align: .left)
    private let bestLabel = Shape.label("", size: 11, color: Theme.textDim, align: .left)
    private let coinLabel = Shape.label("0", size: 18, align: .right)
    private let gemLabel = Shape.label("0", size: 18, align: .right)
    private let carryLabel = Shape.label("", size: 14, align: .left)
    private let coinIcon: SKSpriteNode
    private let gemIcon: SKSpriteNode
    private let hpFill = SKSpriteNode(color: Theme.positive, size: CGSize(width: 100, height: 12))
    private let hpLabel = Shape.label("", size: 11)
    private let armyLabel = Shape.label("", size: 13)
    private let waveLabel = Shape.label("", size: 13)
    private let toast = Shape.label("", size: 27)
    private let toastShadow = Shape.label("", size: 27, color: Theme.panel)
    private let hint = Shape.label(L10n.hint, size: 18)
    private let alarm: SKShapeNode
    private let pauseCenter: CGPoint
    private let gemCenter: CGPoint
    private let toastWidth: CGFloat
    private let trayTop: CGFloat
    private var flying: [FlyingCoin] = []
    private var shownCoins = -1
    private var shownScore = -1
    private var shownBest = -1
    private var shownHP = -1
    private var shownMaxHP = -1
    private var shownArmy = (count: -1, cap: -1)
    private var shownGems = -1
    private var shownCarry = (count: -1, cap: -1)
    private var shownWave = -1
    private var toastRemaining: CGFloat = 0
    private var waitingToasts: [(text: String, color: UIColor)] = []
    private var gemPop: CGFloat = 0
    private var coinPop: CGFloat = 0
    private var alarmLevel: CGFloat = 0
    private var hintAlpha: CGFloat = 1
    private var time: CGFloat = 0
    private static let toastSeconds: CGFloat = 1.5
    private static let flySeconds: CGFloat = 0.5
    private let waveLabelWidth: CGFloat = 64

    init(size: CGSize, insets: UIEdgeInsets, config: GameConfig, baker: TextureBaker) {
        self.baker = baker
        let left = -size.width / 2 + 12
        let right = size.width / 2 - 12
        let top = size.height / 2 - max(insets.top, 14) - 4
        let bottom = -size.height / 2 + max(insets.bottom, 12) + 2

        let gap: CGFloat = 6
        // Three rows in one tray: soldiers at the bottom, castle and army controls, gem skills on top.
        func column(_ index: Int, of count: Int) -> (x: CGFloat, width: CGFloat) {
            let width = (right - left - gap * CGFloat(count - 1)) / CGFloat(count)
            return (left + width / 2 + CGFloat(index) * (width + gap), width)
        }
        let soldierHeight: CGFloat = 86, pillHeight: CGFloat = 38
        let pillY = bottom + soldierHeight + gap + pillHeight / 2
        let skillY = pillY + pillHeight / 2 + gap + SkillButton.radius + 6
        let soldiers = PurchaseAction.soldiers.enumerated().map { index, action in
            let place = column(index, of: PurchaseAction.soldiers.count)
            let button = ActionButton(action: action, size: CGSize(width: place.width, height: soldierHeight), baker: baker)
            button.position = CGPoint(x: place.x, y: bottom + soldierHeight / 2)
            return button
        }
        let castleButtons = PurchaseAction.castle.enumerated().map { index, action in
            let place = column(index + 2, of: 4)
            let button = ActionButton(action: action, size: CGSize(width: place.width, height: pillHeight), baker: baker)
            button.position = CGPoint(x: place.x, y: pillY)
            return button
        }
        buttons = soldiers + castleButtons
        let stancePlace = column(1, of: 4)
        stanceButton = StanceButton(size: CGSize(width: stancePlace.width, height: pillHeight))
        stanceButton.position = CGPoint(x: stancePlace.x, y: pillY)
        skillButtons = SkillKind.allCases.enumerated().map { index, skill in
            let button = SkillButton(skill: skill, cost: config.skill(skill).gemCost, baker: baker)
            button.position = CGPoint(x: column(index, of: SkillKind.allCases.count).x, y: skillY)
            return button
        }
        coinIcon = baker.sprite("coin", draw: SpriteFactory.coin)
        gemIcon = baker.sprite("gem", draw: SpriteFactory.gem)
        alarm = SKShapeNode(rect: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height))
        pauseCenter = CGPoint(x: right - 19, y: top - 19)
        gemCenter = CGPoint(x: pauseCenter.x - 27 - 46, y: top - 19)
        toastWidth = size.width - 50
        trayTop = bottom + Self.trayHeight
        super.init()

        let trayBottom = -size.height / 2 - 30
        let tray = Shape.roundedRect(CGRect(x: -size.width / 2 + 3, y: trayBottom, width: size.width - 6, height: bottom + Self.trayHeight - trayBottom),
                                     radius: 24, fill: Theme.tray)
        tray.zPosition = 9
        addChild(tray)
        stanceButton.zPosition = 10
        addChild(stanceButton)
        for button in buttons {
            button.zPosition = 10
            addChild(button)
        }
        for button in skillButtons {
            button.zPosition = 10
            addChild(button)
        }
        buildScore(left: left, top: top)
        buildCoins(top: top)
        buildReleaseButton(y: top - 100)
        buildCastleBar(left: left, right: right, y: top - 56)
        buildCarry(place: column(0, of: 4), y: pillY, height: pillHeight, baker: baker)
        buildMessages(size: size, bottom: bottom + Self.trayHeight + 6)

        alarm.strokeColor = Theme.danger
        alarm.fillColor = .clear
        alarm.lineWidth = 26
        alarm.alpha = 0
        alarm.zPosition = 5
        addChild(alarm)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("The HUD is created in code")
    }

    // MARK: Input

    func button(at point: CGPoint) -> ActionButton? {
        buttons.first { $0.contains(hudPoint: point) }
    }

    func skillButton(at point: CGPoint) -> SkillButton? {
        skillButtons.first { $0.contains(hudPoint: point) }
    }

    func isReleaseButton(at point: CGPoint) -> Bool {
        !releaseButton.isHidden && abs(point.x - releaseButton.position.x) <= Self.releaseSize.width / 2 + 4
            && abs(point.y - releaseButton.position.y) <= Self.releaseSize.height / 2 + 4
    }

    func isStanceButton(at point: CGPoint) -> Bool { stanceButton.contains(hudPoint: point) }

    /// Taps between the buttons shouldn't start the joystick.
    func isInTray(_ point: CGPoint) -> Bool { point.y < trayTop }

    func isGemButton(at point: CGPoint) -> Bool {
        abs(point.x - gemCenter.x) <= 49 && abs(point.y - gemCenter.y) <= 24
    }

    func isPauseButton(at point: CGPoint) -> Bool {
        abs(point.x - pauseCenter.x) <= 26 && abs(point.y - pauseCenter.y) <= 26
    }

    // MARK: Feedback

    /// Messages that arrive together are shown one after another.
    func showToast(_ text: String, color: UIColor = Theme.text) {
        if toastRemaining > 0 {
            if waitingToasts.count < 4 { waitingToasts.append((text, color)) }
        } else {
            present(text, color: color)
        }
    }

    private func present(_ text: String, color: UIColor) {
        for label in [toast, toastShadow] {
            label.text = text
            label.fit(width: toastWidth)
        }
        toast.fontColor = color
        toastRemaining = Self.toastSeconds
        updateToast(0)
    }

    func flyCoin(from point: CGPoint) {
        guard flying.count < 24 else { return }
        let sprite = baker.sprite("coin", draw: SpriteFactory.coin)
        sprite.position = point
        sprite.zPosition = 30
        addChild(sprite)
        flying.append(FlyingCoin(sprite: sprite, start: point, age: 0))
    }

    func raiseAlarm() { alarmLevel = 1 }
    func dismissHint() { hintAlpha = min(hintAlpha, 0.99) }

    func update(_ dt: CGFloat, simulation: GameSimulation, gems: Int) {
        time += dt
        updateLabels(simulation)
        updateGems(gems, dt)
        for button in skillButtons {
            button.update(dt, active: simulation.effectRemaining[button.skill, default: 0],
                          cooldown: simulation.skillCooldown[button.skill, default: 0],
                          isAffordable: gems >= simulation.config.skill(button.skill).gemCost)
        }
        for button in buttons {
            button.update(dt, cost: simulation.cost(of: button.action), state: simulation.state(of: button.action))
        }
        stanceButton.show(simulation.stance)
        releaseButton.isHidden = simulation.controlledID == nil
        updateFlyingCoins(dt)
        updateToast(dt)

        coinPop = max(0, coinPop - dt * 6)
        coinIcon.setScale(1 + coinPop * 0.35)
        alarmLevel = max(0, alarmLevel - dt * 1.8)
        let hpFraction = CGFloat(simulation.castleHP / simulation.castleMaxHP)
        let lowPulse = hpFraction < 0.3 ? 0.25 + sin(time * 6) * 0.15 : 0
        alarm.alpha = max(alarmLevel * 0.6, lowPulse)
        if hintAlpha < 1 { hintAlpha = max(0, hintAlpha - dt * 2.5) }
        hint.alpha = hintAlpha * (0.8 + sin(time * 5) * 0.2)
    }

    // MARK: Layout

    private func buildScore(left: CGFloat, top: CGFloat) {
        scoreLabel.position = CGPoint(x: left + 4, y: top - 13)
        bestLabel.position = CGPoint(x: left + 4, y: top - 29.5)
        for label in [scoreLabel, bestLabel] {
            label.zPosition = 11
            addChild(label)
        }
        let back = Shape.roundedRect(CGRect(x: left - 4, y: top - 38, width: 112, height: 38), radius: 13,
                                     fill: Theme.panel.withAlphaComponent(0.72))
        back.zPosition = 10
        addChild(back)
    }

    private func buildCoins(top: CGFloat) {
        let pauseBack = Shape.roundedRect(CGRect(x: -19, y: -19, width: 38, height: 38), radius: 12, fill: Theme.panel)
        pauseBack.position = pauseCenter
        pauseBack.zPosition = 10
        addChild(pauseBack)
        let pauseIcon = IconFactory.pause()
        pauseIcon.position = pauseCenter
        pauseIcon.zPosition = 11
        addChild(pauseIcon)

        let gemBack = Shape.roundedRect(CGRect(x: -46, y: -19, width: 92, height: 38), radius: 19, fill: Theme.panel, stroke: Theme.gemDark, lineWidth: 2)
        gemBack.position = gemCenter
        gemBack.zPosition = 10
        addChild(gemBack)
        gemIcon.position = CGPoint(x: gemCenter.x - 30, y: gemCenter.y)
        gemIcon.zPosition = 11
        addChild(gemIcon)
        gemLabel.position = CGPoint(x: gemCenter.x + 18, y: gemCenter.y)
        gemLabel.zPosition = 11
        addChild(gemLabel)
        let plus = Shape.label("+", size: 20, color: Theme.positive)
        plus.position = CGPoint(x: gemCenter.x + 31, y: gemCenter.y + 1)
        plus.zPosition = 11
        addChild(plus)

        let coinRight = gemCenter.x - 46 - 6
        let back = Shape.roundedRect(CGRect(x: coinRight - 90, y: top - 38, width: 90, height: 38), radius: 19, fill: Theme.panel)
        back.zPosition = 10
        addChild(back)
        coinIcon.position = CGPoint(x: coinRight - 73, y: top - 19)
        coinIcon.zPosition = 11
        addChild(coinIcon)
        coinLabel.position = CGPoint(x: coinRight - 13, y: top - 19)
        coinLabel.zPosition = 11
        addChild(coinLabel)
    }

    private func buildCastleBar(left: CGFloat, right: CGFloat, y: CGFloat) {
        let armyWidth: CGFloat = 62, waveWidth: CGFloat = 76
        let barLeft = left + waveWidth + 28
        let barWidth = right - armyWidth - 8 - barLeft
        let back = Shape.roundedRect(CGRect(x: barLeft - 3, y: y - 9, width: barWidth + 6, height: 18), radius: 5, fill: Theme.panel)
        back.zPosition = 10
        addChild(back)
        hpFill.size = CGSize(width: barWidth, height: 12)
        hpFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        hpFill.position = CGPoint(x: barLeft, y: y)
        hpFill.zPosition = 11
        addChild(hpFill)
        hpLabel.position = CGPoint(x: barLeft + barWidth / 2, y: y)
        hpLabel.zPosition = 12
        addChild(hpLabel)
        let heart = IconFactory.heart(size: 20)
        heart.position = CGPoint(x: left + waveWidth + 13, y: y)
        heart.zPosition = 13
        addChild(heart)

        let armyBack = Shape.roundedRect(CGRect(x: right - armyWidth, y: y - 12, width: armyWidth, height: 24), radius: 12, fill: Theme.panel)
        armyBack.zPosition = 10
        addChild(armyBack)
        let armyIcon = Shape.group([
            Shape.roundedRect(CGRect(x: -6, y: -8, width: 12, height: 8), radius: 4, fill: Theme.roof),
            Shape.ellipse(width: 9, height: 9, fill: Theme.skin, at: CGPoint(x: 0, y: 3))
        ])
        armyIcon.position = CGPoint(x: right - armyWidth + 13, y: y)
        armyIcon.zPosition = 11
        addChild(armyIcon)
        armyLabel.position = CGPoint(x: right - 24, y: y)
        armyLabel.zPosition = 11
        addChild(armyLabel)

        let waveBack = Shape.roundedRect(CGRect(x: left - 4, y: y - 12, width: waveWidth, height: 24), radius: 12, fill: Theme.panel)
        waveBack.zPosition = 10
        addChild(waveBack)
        waveLabel.position = CGPoint(x: left - 4 + waveWidth / 2, y: y)
        waveLabel.zPosition = 11
        addChild(waveLabel)
    }

    /// Shown only while the player steers a soldier.
    private func buildReleaseButton(y: CGFloat) {
        let size = Self.releaseSize
        releaseButton.position = CGPoint(x: 0, y: y)
        releaseButton.zPosition = 14
        releaseButton.isHidden = true
        releaseButton.addChild(Shape.roundedRect(CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height),
                                                 radius: 17, fill: Theme.panel, stroke: Theme.guide, lineWidth: 3))
        let hat = Shape.group([
            Shape.ellipse(width: 30, height: 10, fill: Theme.cropRipe, at: CGPoint(x: 0, y: -4)),
            Shape.roundedRect(CGRect(x: -8, y: -4, width: 16, height: 10), radius: 5, fill: Theme.cropTip),
            Shape.roundedRect(CGRect(x: -8, y: -4, width: 16, height: 3.5), radius: 1, fill: Theme.bundleBand)
        ])
        hat.position = CGPoint(x: -size.width / 2 + 25, y: 0)
        hat.zPosition = 1
        releaseButton.addChild(hat)
        let title = Shape.label(L10n.controlling, size: 11, color: Theme.textDim)
        title.position = CGPoint(x: 18, y: 11)
        let action = Shape.label(L10n.returnToFarmer, size: 16)
        action.position = CGPoint(x: 18, y: -6)
        for label in [title, action] {
            label.fit(width: size.width - 60)
            label.zPosition = 1
            releaseButton.addChild(label)
        }
        addChild(releaseButton)
    }

    /// How much the hero carries. Shows the bigger backpack after every field upgrade.
    private func buildCarry(place: (x: CGFloat, width: CGFloat), y: CGFloat, height: CGFloat, baker: TextureBaker) {
        let left = place.x - place.width / 2 + 4
        let back = Shape.roundedRect(CGRect(x: left - 4, y: y - height / 2, width: place.width, height: height), radius: 14, fill: Theme.panel)
        back.zPosition = 10
        addChild(back)
        let bundle = baker.sprite("bundle", draw: SpriteFactory.bundle)
        bundle.position = CGPoint(x: left + 13, y: y - 4)
        bundle.setScale(0.75)
        bundle.zPosition = 11
        addChild(bundle)
        carryLabel.position = CGPoint(x: left + 30, y: y)
        carryLabel.zPosition = 11
        addChild(carryLabel)
    }

    private func buildMessages(size: CGSize, bottom: CGFloat) {
        toastShadow.position = CGPoint(x: 0, y: bottom + 57.5)
        toast.position = CGPoint(x: 0, y: bottom + 60)
        toastShadow.zPosition = 20
        toast.zPosition = 21
        toast.alpha = 0
        toastShadow.alpha = 0
        addChild(toastShadow)
        addChild(toast)

        hint.fit(width: size.width - 50)
        hint.position = CGPoint(x: 0, y: bottom + 22)
        hint.zPosition = 20
        addChild(hint)
    }

    // MARK: Updates

    private func updateLabels(_ simulation: GameSimulation) {
        if simulation.score != shownScore {
            shownScore = simulation.score
            scoreLabel.text = shownScore.formatted()
            scoreLabel.fit(width: 100)
        }
        let best = max(simulation.bestToBeat, simulation.score)
        if best != shownBest {
            shownBest = best
            bestLabel.text = L10n.best(best)
            bestLabel.fit(width: 100)
            bestLabel.fontColor = simulation.bestToBeat > 0 && simulation.score >= simulation.bestToBeat ? Theme.coin : Theme.textDim
        }
        if simulation.coins != shownCoins {
            shownCoins = simulation.coins
            coinLabel.text = shownCoins.formatted()
            coinLabel.fit(width: 50)
        }
        let hp = Int(simulation.castleHP.rounded(.up)), maxHP = Int(simulation.castleMaxHP)
        if hp != shownHP || maxHP != shownMaxHP {
            shownHP = hp
            shownMaxHP = maxHP
            hpLabel.text = "\(hp.formatted()) / \(maxHP.formatted())"
            let fraction = CGFloat(hp) / CGFloat(maxHP)
            hpFill.xScale = max(fraction, 0.001)
            hpFill.color = fraction > 0.6 ? Theme.positive : (fraction > 0.3 ? Theme.warning : Theme.danger)
        }
        if simulation.carried != shownCarry.count || simulation.carryCap != shownCarry.cap {
            shownCarry = (simulation.carried, simulation.carryCap)
            carryLabel.text = "\(shownCarry.count)/\(shownCarry.cap)"
            carryLabel.fit(width: 50)
            carryLabel.fontColor = simulation.isStackFull ? Theme.coin : Theme.text
        }
        if simulation.units.count != shownArmy.count || simulation.armyCapacity != shownArmy.cap {
            shownArmy = (simulation.units.count, simulation.armyCapacity)
            armyLabel.text = "\(shownArmy.count)/\(shownArmy.cap)"
            armyLabel.fit(width: 34)
        }
        if simulation.wave != shownWave {
            shownWave = simulation.wave
            waveLabel.text = L10n.wave(shownWave)
            waveLabel.fit(width: waveLabelWidth)
        }
    }

    private func updateGems(_ gems: Int, _ dt: CGFloat) {
        if gems != shownGems {
            if shownGems >= 0 { gemPop = 1 }
            shownGems = gems
            gemLabel.text = gems.formatted()
            gemLabel.fit(width: 40)
        }
        gemPop = max(0, gemPop - dt * 3)
        gemIcon.setScale(1 + gemPop * 0.4)
    }

    private func updateFlyingCoins(_ dt: CGFloat) {
        for index in flying.indices.reversed() {
            flying[index].age += dt
            let coin = flying[index]
            let t = min(coin.age / Self.flySeconds, 1)
            let eased = t * t
            let target = coinIcon.position
            coin.sprite.position = CGPoint(
                x: coin.start.x + (target.x - coin.start.x) * eased,
                y: coin.start.y + (target.y - coin.start.y) * eased + sin(t * .pi) * 40
            )
            if t >= 1 {
                coin.sprite.removeFromParent()
                flying.remove(at: index)
                coinPop = 1
            }
        }
    }

    private func updateToast(_ dt: CGFloat) {
        toastRemaining = max(0, toastRemaining - dt)
        if toastRemaining == 0, !waitingToasts.isEmpty {
            let next = waitingToasts.removeFirst()
            return present(next.text, color: next.color)
        }
        let age = Self.toastSeconds - toastRemaining
        let alpha = min(1, min(age * 8 + 0.2, toastRemaining * 3))
        toast.alpha = alpha
        toastShadow.alpha = alpha
    }
}
