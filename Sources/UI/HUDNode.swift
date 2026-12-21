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
    private let scoreLabel = Shape.label("0", size: 30, align: .left)
    private let bestLabel = Shape.label("", size: 13, color: Theme.textDim, align: .left)
    private let coinLabel = Shape.label("0", size: 20, align: .right)
    private let coinIcon: SKSpriteNode
    private let hpFill = SKSpriteNode(color: Theme.positive, size: CGSize(width: 100, height: 12))
    private let hpLabel = Shape.label("", size: 11)
    private let armyLabel = Shape.label("", size: 13)
    private let waveLabel = Shape.label("", size: 13)
    private let toast = Shape.label("", size: 32)
    private let toastShadow = Shape.label("", size: 32, color: Theme.panel)
    private let hint = Shape.label(L10n.hint, size: 18)
    private let alarm: SKShapeNode
    private let pauseCenter: CGPoint
    private let toastWidth: CGFloat
    private var flying: [FlyingCoin] = []
    private var shownCoins = -1
    private var shownScore = -1
    private var shownBest = -1
    private var shownHP = -1
    private var shownMaxHP = -1
    private var shownArmy = -1
    private var shownWave = -1
    private var toastRemaining: CGFloat = 0
    private var coinPop: CGFloat = 0
    private var alarmLevel: CGFloat = 0
    private var hintAlpha: CGFloat = 1
    private var time: CGFloat = 0
    private static let toastSeconds: CGFloat = 1.5
    private static let flySeconds: CGFloat = 0.5

    init(size: CGSize, insets: UIEdgeInsets, baker: TextureBaker) {
        self.baker = baker
        let left = -size.width / 2 + 12
        let right = size.width / 2 - 12
        let top = size.height / 2 - max(insets.top, 14) - 4
        let bottom = -size.height / 2 + max(insets.bottom, 12) + 2

        let gap: CGFloat = 6
        let count = CGFloat(PurchaseAction.all.count)
        let buttonSize = CGSize(width: (right - left - gap * (count - 1)) / count, height: 88)
        buttons = PurchaseAction.all.enumerated().map { index, action in
            let button = ActionButton(action: action, size: buttonSize, baker: baker)
            button.position = CGPoint(x: left + buttonSize.width / 2 + CGFloat(index) * (buttonSize.width + gap),
                                      y: bottom + buttonSize.height / 2)
            return button
        }
        coinIcon = baker.sprite("coin", draw: SpriteFactory.coin)
        alarm = SKShapeNode(rect: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height))
        pauseCenter = CGPoint(x: right - 19, y: top - 19)
        toastWidth = size.width - 48
        super.init()

        for button in buttons {
            button.zPosition = 10
            addChild(button)
        }
        buildScore(left: left, top: top)
        buildCoins(top: top)
        buildCastleBar(left: left, right: right, y: top - 62)
        buildMessages(size: size, bottom: bottom + buttonSize.height)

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

    func isPauseButton(at point: CGPoint) -> Bool {
        abs(point.x - pauseCenter.x) <= 26 && abs(point.y - pauseCenter.y) <= 26
    }

    // MARK: Feedback

    func showToast(_ text: String, color: UIColor = Theme.text) {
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

    func update(_ dt: CGFloat, simulation: GameSimulation) {
        time += dt
        updateLabels(simulation)
        for button in buttons {
            button.update(dt, cost: simulation.cost(of: button.action), state: simulation.state(of: button.action))
        }
        updateFlyingCoins(dt)
        updateToast(dt)

        coinPop = max(0, coinPop - dt * 6)
        coinIcon.setScale(1.15 + coinPop * 0.35)
        alarmLevel = max(0, alarmLevel - dt * 1.8)
        let hpFraction = CGFloat(simulation.castleHP / simulation.castleMaxHP)
        let lowPulse = hpFraction < 0.3 ? 0.25 + sin(time * 6) * 0.15 : 0
        alarm.alpha = max(alarmLevel * 0.6, lowPulse)
        if hintAlpha < 1 { hintAlpha = max(0, hintAlpha - dt * 2.5) }
        hint.alpha = hintAlpha * (0.8 + sin(time * 5) * 0.2)
    }

    // MARK: Layout

    private func buildScore(left: CGFloat, top: CGFloat) {
        scoreLabel.position = CGPoint(x: left + 2, y: top - 14)
        bestLabel.position = CGPoint(x: left + 3, y: top - 37)
        for label in [scoreLabel, bestLabel] {
            label.zPosition = 11
            addChild(label)
        }
        let back = Shape.roundedRect(CGRect(x: left - 6, y: top - 48, width: 136, height: 50), radius: 14,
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

        let coinRight = pauseCenter.x - 27
        let back = Shape.roundedRect(CGRect(x: coinRight - 104, y: top - 38, width: 104, height: 38), radius: 19, fill: Theme.panel)
        back.zPosition = 10
        addChild(back)
        coinIcon.position = CGPoint(x: coinRight - 86, y: top - 19)
        coinIcon.zPosition = 11
        addChild(coinIcon)
        coinLabel.position = CGPoint(x: coinRight - 13, y: top - 19)
        coinLabel.zPosition = 11
        addChild(coinLabel)
    }

    private func buildCastleBar(left: CGFloat, right: CGFloat, y: CGFloat) {
        let armyWidth: CGFloat = 62
        let barLeft = left + 24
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
        heart.position = CGPoint(x: left + 8, y: y)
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

        let waveBack = Shape.roundedRect(CGRect(x: -52, y: y - 35, width: 104, height: 21), radius: 10.5,
                                         fill: Theme.panel.withAlphaComponent(0.72))
        waveBack.zPosition = 10
        addChild(waveBack)
        waveLabel.position = CGPoint(x: 0, y: y - 24.5)
        waveLabel.zPosition = 11
        addChild(waveLabel)
    }

    private func buildMessages(size: CGSize, bottom: CGFloat) {
        toastShadow.position = CGPoint(x: 0, y: size.height * 0.2 - 2.5)
        toast.position = CGPoint(x: 0, y: size.height * 0.2)
        toastShadow.zPosition = 20
        toast.zPosition = 21
        toast.alpha = 0
        toastShadow.alpha = 0
        addChild(toastShadow)
        addChild(toast)

        hint.fit(width: size.width - 60)
        hint.position = CGPoint(x: 0, y: bottom + 34)
        hint.zPosition = 20
        addChild(hint)
    }

    // MARK: Updates

    private func updateLabels(_ simulation: GameSimulation) {
        if simulation.score != shownScore {
            shownScore = simulation.score
            scoreLabel.text = shownScore.formatted()
            scoreLabel.fit(width: 120)
        }
        let best = max(simulation.bestToBeat, simulation.score)
        if best != shownBest {
            shownBest = best
            bestLabel.text = L10n.best(best)
            bestLabel.fit(width: 120)
            bestLabel.fontColor = simulation.bestToBeat > 0 && simulation.score >= simulation.bestToBeat ? Theme.coin : Theme.textDim
        }
        if simulation.coins != shownCoins {
            shownCoins = simulation.coins
            coinLabel.text = shownCoins.formatted()
            coinLabel.fit(width: 58)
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
        if simulation.units.count != shownArmy {
            shownArmy = simulation.units.count
            armyLabel.text = "\(shownArmy)/\(simulation.config.army.capacity)"
            armyLabel.fit(width: 34)
        }
        if simulation.wave != shownWave {
            shownWave = simulation.wave
            waveLabel.text = L10n.wave(shownWave)
            waveLabel.fit(width: 92)
        }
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
        let age = Self.toastSeconds - toastRemaining
        let alpha = min(1, min(age * 8 + 0.2, toastRemaining * 3))
        toast.alpha = alpha
        toastShadow.alpha = alpha
    }
}
