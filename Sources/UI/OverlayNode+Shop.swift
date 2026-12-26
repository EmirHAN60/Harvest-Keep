import SpriteKit

/// The two halves of the shop.
enum ShopShelf: Equatable {
    case gems, extras
}

/// Everything the shop card shows.
struct ShopContent {
    var shelf: ShopShelf
    var status: GemStore.Status
    var offers: [GemStore.Offer]
    var unlocks: [GemStore.UnlockOffer]
    var gems: Int
    var worn: Wardrobe
    var notice: String?
    var busyProduct: String?
    var isRestoring: Bool
    /// The pretend shop of Debug builds.
    var isPretend: Bool
}

extension OverlayNode {
    private static let rowHeight: CGFloat = 66
    private static let rowSize = CGSize(width: 320, height: 60)

    static func shop(size: CGSize, content: ShopContent) -> OverlayNode {
        let overlay = OverlayNode(size: size, defaultAction: nil)
        // Both halves have the same height, so nothing jumps when the player switches.
        let rows = CGFloat(max(content.offers.count, content.unlocks.count, 1))
        let height = 236 + rows * rowHeight
        let top = height / 2
        overlay.addPanel(width: 350, height: height)
        overlay.addLine(L10n.shop, size: 26, at: CGPoint(x: 0, y: top - 32), width: 230)
        overlay.addGemAmount(content.gems, size: 18, at: CGPoint(x: 0, y: top - 62))
        overlay.addTab(L10n.shopGems, isOpen: content.shelf == .gems, at: CGPoint(x: -80, y: top - 98), action: .showShelf(.gems))
        overlay.addTab(L10n.shopExtras, isOpen: content.shelf == .extras, at: CGPoint(x: 80, y: top - 98), action: .showShelf(.extras))

        let firstRow = top - 156
        switch content.shelf {
        case .gems:
            for (index, offer) in content.offers.enumerated() {
                overlay.addOffer(offer, index: index, y: firstRow - CGFloat(index) * rowHeight, content: content)
            }
        case .extras:
            for (index, offer) in content.unlocks.enumerated() {
                overlay.addUnlock(offer, y: firstRow - CGFloat(index) * rowHeight, content: content)
            }
        }

        overlay.addLine(statusLine(content), size: 12, at: CGPoint(x: 0, y: -top + 74), color: content.notice == nil ? Theme.textDim : Theme.coin, width: 316)
        overlay.addSmallButton(content.isRestoring ? "…" : L10n.restorePurchases, at: CGPoint(x: -64, y: -top + 36), width: 188, action: .restorePurchases)
        overlay.addSmallButton(L10n.back, at: CGPoint(x: 100, y: -top + 36), width: 116, color: Theme.positive, action: .closeShop)
        return overlay
    }

    private static func statusLine(_ content: ShopContent) -> String {
        if let notice = content.notice { return notice }
        if content.status == .unavailable { return L10n.shopOffline }
        if content.isPretend { return "Test shop: nothing is charged." }
        return content.shelf == .gems ? L10n.shopNote : L10n.shopExtrasNote
    }

    // MARK: Parts

    private func addTab(_ title: String, isOpen: Bool, at point: CGPoint, action: CardAction) {
        let back = Shape.roundedRect(CGRect(x: -76, y: -18, width: 152, height: 36), radius: 14, fill: isOpen ? Theme.panelLight : Theme.panel,
                                     stroke: isOpen ? Theme.gem : Theme.panelLight, lineWidth: 2)
        add(back, at: point)
        addLine(title, size: 16, at: point, color: isOpen ? Theme.text : Theme.textDim, width: 136)
        addTarget(back, size: CGSize(width: 152, height: 36), action: action)
    }

    private func addRow(y: CGFloat) {
        let size = Self.rowSize
        let row = Shape.roundedRect(CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height), radius: 17, fill: Theme.panelLight)
        add(row, at: CGPoint(x: 0, y: y), depth: 0.5)
    }

    /// The button on the right of a row. Without an action it is only a sign.
    private func addRowButton(_ title: String, y: CGFloat, color: UIColor, action: CardAction?) {
        let button = Shape.roundedRect(CGRect(x: -54, y: -21, width: 108, height: 42), radius: 15, fill: color)
        add(button, at: CGPoint(x: 96, y: y))
        addLine(title, size: 17, at: CGPoint(x: 96, y: y), width: 94)
        if let action { addTarget(button, size: CGSize(width: 108, height: 42), action: action) }
    }

    private func addPriceButton(_ price: String?, productID: String, y: CGFloat, content: ShopContent) {
        let isBusy = productID == content.busyProduct
        let isWaiting = isBusy || (price == nil && content.status == .loading)
        let isBuyable = price != nil && !isBusy
        addRowButton(isWaiting ? "…" : price ?? "–", y: y, color: isBuyable ? Theme.positive : Theme.panel,
                     action: isBuyable ? .buy(productID: productID) : nil)
    }

    private func addOffer(_ offer: GemStore.Offer, index: Int, y: CGFloat, content: ShopContent) {
        addRow(y: y)
        // A bigger pack shows a bigger pile.
        for pile in 0...min(index, 4) {
            let gem = SpriteFactory.gem()
            let spot = CGPoint(x: -128 + [0, 13, -13, 7, -7][pile], y: y + [-6, -8, -8, 8, 8][pile])
            add(gem, at: spot, depth: 1 + CGFloat(pile) * 0.1)
        }
        let hasBonus = offer.bonusPercent > 0
        addLine(offer.pack.gems.formatted(), size: 22, at: CGPoint(x: -94, y: hasBonus ? y + 11 : y), width: 110, align: .left)
        if hasBonus {
            let bonus = (Double(offer.bonusPercent) / 100).formatted(.percent.precision(.fractionLength(0)))
            addLine("+" + bonus, size: 14, at: CGPoint(x: -94, y: y - 13), color: Theme.coin, align: .left)
        }
        addPriceButton(offer.price, productID: offer.pack.productID, y: y, content: content)
    }

    private func addUnlock(_ offer: GemStore.UnlockOffer, y: CGFloat, content: ShopContent) {
        addRow(y: y)
        let grants = offer.product.grants
        add(IconFactory.icon(for: grants), at: CGPoint(x: -130, y: y))
        let note = L10n.note(of: offer.product)
        addLine(L10n.name(of: offer.product), size: 16, at: CGPoint(x: -100, y: note == nil ? y : y + 9), width: 134, align: .left)
        if let note { addLine(note, size: 11, at: CGPoint(x: -100, y: y - 11), color: Theme.textDim, width: 134, align: .left) }

        guard offer.isOwned else {
            return addPriceButton(offer.price, productID: offer.product.productID, y: y, content: content)
        }
        // A skin of its own can be put on and off. Everything else just shows that it's owned.
        if grants.count == 1, let skin = grants.first, skin.isSkin {
            let isWorn = skin == .farmerSkin ? content.worn.farmer : content.worn.castle
            addRowButton(isWorn ? L10n.shopTakeOff : L10n.shopWear, y: y, color: isWorn ? Theme.panel : Theme.gemDark, action: .toggleWearing(skin))
        } else {
            addRowButton(L10n.shopOwned, y: y, color: Theme.panel, action: nil)
        }
    }
}
