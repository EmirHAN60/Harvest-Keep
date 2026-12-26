import SpriteKit

/// The cards of the game. Each one is a plain layout made from `OverlayNode`'s building blocks.
extension OverlayNode {
    struct Results {
        let score: Int
        let best: Int
        let isNewBest: Bool
        let wave: Int
    }

    /// `canContinue` adds the video that brings the castle back. Only the buttons react, so a busy thumb can't skip the results.
    static func gameOver(size: CGSize, results: Results, gems: Int, canContinue: Bool) -> OverlayNode {
        let overlay = OverlayNode(size: size, defaultAction: nil)
        overlay.addPanel(height: canContinue ? 434 : 380, centerY: canContinue ? -27 : 0)
        overlay.card.position.y = canContinue ? 27 : 0
        overlay.addLine(L10n.gameOver, size: 30, at: CGPoint(x: 0, y: 146))
        overlay.addLine(L10n.wave(results.wave), size: 15, at: CGPoint(x: 0, y: 114), color: Theme.textDim)
        overlay.addLine(L10n.score, size: 14, at: CGPoint(x: 0, y: 78), color: Theme.textDim)
        overlay.addLine(results.score.formatted(), size: 58, at: CGPoint(x: 0, y: 38))
        overlay.addLine(results.isNewBest ? L10n.newBest : L10n.best(results.best), size: 18, at: CGPoint(x: 0, y: -8),
                        color: results.isNewBest ? Theme.coin : Theme.textDim)
        if canContinue {
            overlay.addMainButton(L10n.continueRun, at: CGPoint(x: 0, y: -74), icon: IconFactory.play(), width: 270, textSize: 20,
                                  color: Theme.coinDark, action: .watchVideo(.continueRun))
            overlay.addSmallButton(L10n.replay, at: CGPoint(x: 0, y: -142), width: 200, action: .replay)
            overlay.addWallet(gems, at: CGPoint(x: 0, y: -196))
        } else {
            overlay.addMainButton(L10n.replay, at: CGPoint(x: 0, y: -74), icon: IconFactory.replay(), action: .replay)
            overlay.addWallet(gems, at: CGPoint(x: 0, y: -145))
        }
        return overlay
    }

    static func paused(size: CGSize, gems: Int) -> OverlayNode {
        let overlay = OverlayNode(size: size, defaultAction: .resume)
        overlay.addPanel(height: 310)
        overlay.addLine(L10n.paused, size: 30, at: CGPoint(x: 0, y: 110))
        overlay.addMainButton(L10n.resume, at: CGPoint(x: 0, y: 30), action: .resume)
        overlay.addWallet(gems, at: CGPoint(x: 0, y: -42))
        overlay.addSmallButton(L10n.settings, at: CGPoint(x: 0, y: -94), action: .openSettings)
        return overlay
    }

    /// `showsPrivacyChoices` is true only where the law gives players a choice about ad data.
    static func settings(size: CGSize, isMuted: Bool, hasReminders: Bool, showsPrivacyChoices: Bool) -> OverlayNode {
        let overlay = OverlayNode(size: size, defaultAction: nil)
        var rows: [(title: String, action: CardAction)] = [
            (isMuted ? L10n.soundOff : L10n.soundOn, .toggleSound),
            (hasReminders ? L10n.remindersOn : L10n.remindersOff, .toggleReminders),
            (L10n.privacyPolicy, .openPrivacyPolicy)
        ]
        if showsPrivacyChoices { rows.append((L10n.privacy, .privacy)) }
        let height = 170 + CGFloat(rows.count) * 52
        let top = height / 2
        overlay.addPanel(height: height)
        overlay.addLine(L10n.settings, size: 28, at: CGPoint(x: 0, y: top - 40))
        for (index, row) in rows.enumerated() {
            overlay.addSmallButton(row.title, at: CGPoint(x: 0, y: top - 98 - CGFloat(index) * 52), width: 240, action: row.action)
        }
        overlay.addSmallButton(L10n.back, at: CGPoint(x: 0, y: -top + 42), color: Theme.positive, action: .closeSettings)
        return overlay
    }

    /// The free gems of the day. `videoGems` is nil while no rewarded video is loaded.
    static func dailyGift(size: CGSize, gems: Int, videoGems: Int?) -> OverlayNode {
        let overlay = OverlayNode(size: size, defaultAction: nil)
        // The video button joins at the bottom, so nothing moves under the player's thumb when a video finishes loading.
        let top: CGFloat = 165, height: CGFloat = videoGems == nil ? 330 : 386
        overlay.addPanel(height: height, centerY: top - height / 2)
        overlay.addLine(L10n.giftTitle, size: 28, at: CGPoint(x: 0, y: top - 42))
        overlay.add(Shape.soft(width: 230, height: 130, color: Theme.gemLight, alpha: 0.3), at: CGPoint(x: 0, y: top - 112), depth: 0.5)
        overlay.addGemAmount(gems, size: 50, at: CGPoint(x: 0, y: top - 112), depth: 2)
        overlay.addLine(L10n.giftNote, size: 14, at: CGPoint(x: 0, y: top - 168), color: Theme.textDim)
        overlay.addMainButton(L10n.giftCollect, at: CGPoint(x: 0, y: top - 232), action: .collectGift)
        if let videoGems {
            overlay.addSmallButton(L10n.giftDouble(gems: videoGems), at: CGPoint(x: 0, y: top - 306), width: 250, color: Theme.coinDark,
                                   action: .watchVideo(.dailyGift))
        }
        return overlay
    }

    /// Asked once, before iOS shows its own question.
    static func reminders(size: CGSize, gems: Int) -> OverlayNode {
        let overlay = OverlayNode(size: size, defaultAction: nil)
        overlay.addPanel(height: 330)
        overlay.addLine(L10n.reminderAskTitle, size: 23, at: CGPoint(x: 0, y: 122))
        overlay.addGemAmount(gems, size: 34, at: CGPoint(x: 0, y: 74))
        overlay.addParagraph(L10n.reminderAsk(gems: gems), size: 15, at: CGPoint(x: 0, y: 20), width: 250)
        overlay.addMainButton(L10n.reminderAskYes, at: CGPoint(x: 0, y: -56), action: .acceptReminders)
        overlay.addSmallButton(L10n.noThanks, at: CGPoint(x: 0, y: -124), action: .declineReminders)
        return overlay
    }

    /// Explains a skill before its first use, so nobody spends gems by surprise.
    static func skill(size: CGSize, skill: SkillKind, cost: Int, gems: Int, hasVideo: Bool) -> OverlayNode {
        let overlay = OverlayNode(size: size, defaultAction: nil)
        overlay.addPanel(height: hasVideo ? 390 : 330, centerY: hasVideo ? -30 : 0)
        overlay.card.position.y = hasVideo ? 30 : 0
        let disc = Shape.ellipse(width: 74, height: 74, fill: Theme.color(of: skill).shaded(0.85))
        disc.strokeColor = .white
        disc.lineWidth = 3
        overlay.add(disc, at: CGPoint(x: 0, y: 108))
        let icon = IconFactory.icon(for: skill)
        icon.setScale(1.4)
        overlay.add(icon, at: CGPoint(x: 0, y: 108), depth: 2)
        overlay.addLine(L10n.name(of: skill), size: 24, at: CGPoint(x: 0, y: 48))
        overlay.addParagraph(L10n.details(of: skill), size: 15, at: CGPoint(x: 0, y: 6), width: 250)
        overlay.addGemButton(cost, isAffordable: gems >= cost, width: 200, at: CGPoint(x: 0, y: -62), action: .use(skill))
        if hasVideo {
            overlay.addSmallButton(L10n.watchToSkip, at: CGPoint(x: 0, y: -124), width: 240, color: Theme.coinDark, action: .watchVideo(.skill(skill)))
        }
        overlay.addSmallButton(L10n.back, at: CGPoint(x: 0, y: hasVideo ? -180 : -122), action: .resume)
        return overlay
    }

    /// `videoReward` is nil while no rewarded video is loaded.
    static func lastStand(size: CGSize, boosts: [LastStandBoost], videoReward: Rescue?, gems: Int) -> OverlayNode {
        let overlay = OverlayNode(size: size, defaultAction: nil)
        let rowHeight: CGFloat = 92
        let height = 218 + CGFloat(boosts.count + (videoReward == nil ? 0 : 1)) * rowHeight
        let top = height / 2
        overlay.addPanel(width: 344, height: height)
        overlay.addLine(L10n.lastStand, size: 30, at: CGPoint(x: 0, y: top - 36), color: Theme.danger, width: 300)
        overlay.addLine(L10n.lastStandHint, size: 14, at: CGPoint(x: 0, y: top - 66), color: Theme.textDim, width: 300)
        overlay.addWallet(gems, at: CGPoint(x: 0, y: top - 100))
        for (index, boost) in boosts.enumerated() {
            let y = top - 170 - CGFloat(index) * rowHeight
            overlay.addRescue(boost.rescue, title: L10n.name(of: boost.kind), y: y)
            overlay.addGemButton(boost.gemCost, isAffordable: gems >= boost.gemCost, width: 88, at: CGPoint(x: 104, y: y), action: .boost(boost.kind))
        }
        if let videoReward {
            let y = top - 170 - CGFloat(boosts.count) * rowHeight
            overlay.addRescue(videoReward, title: L10n.watchVideo, y: y, edge: Theme.coin)
            overlay.addWatchButton(at: CGPoint(x: 104, y: y))
        }
        overlay.addSmallButton(L10n.noThanks, at: CGPoint(x: 0, y: -top + 38), width: 240, action: .declineLastStand)
        return overlay
    }

    // MARK: Rows

    /// The player's gems with a plus. Opens the shop.
    private func addWallet(_ gems: Int, at point: CGPoint) {
        let pill = Shape.roundedRect(CGRect(x: -75, y: -17, width: 150, height: 34), radius: 17, fill: Theme.panelLight)
        add(pill, at: point)
        addGemAmount(gems, size: 17, at: CGPoint(x: point.x - 12, y: point.y), depth: 2)
        addLine("+", size: 24, at: CGPoint(x: point.x + 57, y: point.y + 1), color: Theme.positive)
        addTarget(pill, size: CGSize(width: 150, height: 34), action: .openShop)
    }

    /// Spends gems when there are enough, otherwise leads to the shop.
    private func addGemButton(_ cost: Int, isAffordable: Bool, width: CGFloat, at point: CGPoint, action: CardAction) {
        let back = Shape.roundedRect(CGRect(x: -width / 2, y: -24, width: width, height: 48), radius: 17,
                                     fill: isAffordable ? Theme.positive : Theme.panel, stroke: isAffordable ? .clear : Theme.gem, lineWidth: 2)
        add(back, at: point)
        addGemAmount(cost, size: 18, at: point, color: isAffordable ? Theme.text : Theme.danger, depth: 2)
        addTarget(back, size: CGSize(width: width, height: 48), action: isAffordable ? action : .openShop)
    }

    private func addWatchButton(at point: CGPoint) {
        let back = Shape.roundedRect(CGRect(x: -44, y: -24, width: 88, height: 48), radius: 17, fill: Theme.positive)
        add(back, at: point)
        let play = Shape.polygon([CGPoint(x: -34, y: 8), CGPoint(x: -34, y: -8), CGPoint(x: -21, y: 0)], fill: .white)
        add(play, at: point, depth: 2)
        let label = Shape.label(L10n.watch, size: 15)
        label.fit(width: 52)
        add(label, at: CGPoint(x: point.x + 11, y: point.y), depth: 2)
        addTarget(back, size: CGSize(width: 88, height: 48), action: .watchVideo(.lastStand))
    }

    /// The left part of a last stand row: what arrives and how much gets repaired.
    private func addRescue(_ rescue: Rescue, title: String, y: CGFloat, edge: UIColor = .clear) {
        let row = Shape.roundedRect(CGRect(x: -156, y: -41, width: 312, height: 82), radius: 18, fill: Theme.panelLight,
                                    stroke: edge, lineWidth: 2)
        add(row, at: CGPoint(x: 0, y: y), depth: 0.5)
        addLine(title, size: 15, at: CGPoint(x: -144, y: y + 24), width: 184, align: .left)
        var x: CGFloat = -128
        for squad in rescue.troops {
            let portrait = IconFactory.portrait(squad.unit)
            portrait.setScale(0.6)
            add(portrait, at: CGPoint(x: x, y: y - 8))
            addLine("×\(squad.count)", size: 16, at: CGPoint(x: x + 16, y: y - 15), align: .left)
            x += 60
        }
        add(IconFactory.heart(size: 17), at: CGPoint(x: x, y: y - 15))
        addLine("+" + rescue.healFraction.formatted(.percent.precision(.fractionLength(0))), size: 14, at: CGPoint(x: x + 14, y: y - 15), align: .left)
    }
}
