import SpriteKit

/// The cards of the game. Each one is a plain layout made from `OverlayNode`'s building blocks.
extension OverlayNode {
    struct Results {
        let score: Int
        let best: Int
        let isNewBest: Bool
        let wave: Int
    }

    /// `canContinue` adds the video that brings the castle back.
    static func gameOver(size: CGSize, results: Results, gems: Int, canContinue: Bool) -> OverlayNode {
        let overlay = OverlayNode(size: size, defaultAction: canContinue ? nil : .replay)
        overlay.addPanel(height: canContinue ? 434 : 380, centerY: canContinue ? -27 : 0)
        overlay.card.position.y = canContinue ? 27 : 0
        overlay.addLine(L10n.gameOver, size: 30, at: CGPoint(x: 0, y: 146))
        overlay.addLine(L10n.wave(results.wave), size: 15, at: CGPoint(x: 0, y: 114), color: Theme.textDim)
        overlay.addLine(L10n.score, size: 14, at: CGPoint(x: 0, y: 78), color: Theme.textDim)
        overlay.addLine(results.score.formatted(), size: 58, at: CGPoint(x: 0, y: 38))
        overlay.addLine(results.isNewBest ? L10n.newBest : L10n.best(results.best), size: 18, at: CGPoint(x: 0, y: -8),
                        color: results.isNewBest ? Theme.coin : Theme.textDim)
        if canContinue {
            overlay.addMainButton(L10n.continueRun, at: CGPoint(x: 0, y: -74), icon: IconFactory.play(), color: Theme.coinDark, action: .watchVideo(.continueRun))
            overlay.addSmallButton(L10n.replay, at: CGPoint(x: 0, y: -142), width: 200, action: .replay)
            overlay.addWallet(gems, at: CGPoint(x: 0, y: -196))
        } else {
            overlay.addMainButton(L10n.replay, at: CGPoint(x: 0, y: -74), icon: IconFactory.replay(), action: .replay)
            overlay.addWallet(gems, at: CGPoint(x: 0, y: -145))
        }
        return overlay
    }

    static func paused(size: CGSize, gems: Int, isMuted: Bool, showsPrivacy: Bool) -> OverlayNode {
        let overlay = OverlayNode(size: size, defaultAction: .resume)
        overlay.addPanel(height: showsPrivacy ? 360 : 310)
        let top: CGFloat = showsPrivacy ? 135 : 110
        overlay.addLine(L10n.paused, size: 30, at: CGPoint(x: 0, y: top))
        overlay.addMainButton(L10n.resume, at: CGPoint(x: 0, y: top - 80), action: .resume)
        overlay.addWallet(gems, at: CGPoint(x: 0, y: top - 152))
        overlay.addSmallButton(isMuted ? L10n.soundOff : L10n.soundOn, at: CGPoint(x: 0, y: top - 204), action: .toggleSound)
        if showsPrivacy {
            overlay.addSmallButton(L10n.privacy, at: CGPoint(x: 0, y: top - 254), action: .privacy)
        }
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

    static func shop(size: CGSize, store: GemStore, gems: Int, notice: String?, busyProduct: String?) -> OverlayNode {
        let overlay = OverlayNode(size: size, defaultAction: nil)
        let offers = store.offers
        let rowHeight: CGFloat = 76
        let height = 190 + CGFloat(max(offers.count, 1)) * rowHeight
        let top = height / 2
        overlay.addPanel(width: 350, height: height)
        overlay.addLine(L10n.shop, size: 28, at: CGPoint(x: 0, y: top - 34), width: 230)
        overlay.addGemAmount(gems, size: 18, at: CGPoint(x: 0, y: top - 68))
        for (index, offer) in offers.enumerated() {
            overlay.addOffer(offer, index: index, y: top - 128 - CGFloat(index) * rowHeight, isLoading: store.status == .loading,
                             isBusy: offer.pack.productID == busyProduct)
        }
        let status = notice ?? (store.status == .unavailable ? L10n.shopOffline : L10n.shopNote)
        overlay.addLine(status, size: 12, at: CGPoint(x: 0, y: -top + 68), color: notice == nil ? Theme.textDim : Theme.coin, width: 316)
        overlay.addSmallButton(L10n.back, at: CGPoint(x: 0, y: -top + 32), action: .closeShop)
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

    private func addOffer(_ offer: GemStore.Offer, index: Int, y: CGFloat, isLoading: Bool, isBusy: Bool) {
        let row = Shape.roundedRect(CGRect(x: -160, y: -34, width: 320, height: 68), radius: 17, fill: Theme.panelLight)
        add(row, at: CGPoint(x: 0, y: y), depth: 0.5)

        // A bigger pack shows a bigger pile.
        for pile in 0...min(index, 4) {
            let gem = SpriteFactory.gem()
            gem.setScale(1.05)
            add(gem, at: CGPoint(x: -128 + [0, 13, -13, 7, -7][pile], y: y + [-6, -8, -8, 8, 8][pile]), depth: 1 + CGFloat(pile) * 0.1)
        }
        let hasBonus = offer.bonusPercent > 0
        addLine(offer.pack.gems.formatted(), size: 22, at: CGPoint(x: -94, y: hasBonus ? y + 11 : y), width: 110, align: .left)
        if hasBonus {
            let bonus = (Double(offer.bonusPercent) / 100).formatted(.percent.precision(.fractionLength(0)))
            addLine("+" + bonus, size: 14, at: CGPoint(x: -94, y: y - 14), color: Theme.coin, align: .left)
        }

        let isBuyable = offer.price != nil && !isBusy
        let button = Shape.roundedRect(CGRect(x: -54, y: -22, width: 108, height: 44), radius: 15, fill: isBuyable ? Theme.positive : Theme.panel)
        add(button, at: CGPoint(x: 96, y: y))
        let title = isBusy || (offer.price == nil && isLoading) ? "…" : offer.price ?? "–"
        addLine(title, size: 17, at: CGPoint(x: 96, y: y), width: 94)
        if isBuyable { addTarget(button, size: CGSize(width: 108, height: 44), action: .buy(productID: offer.pack.productID)) }
    }
}
