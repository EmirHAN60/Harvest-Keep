import Foundation

extension GameSimulation {
    func cost(of action: PurchaseAction) -> Int {
        switch action {
        case .unit(let kind):
            return config.unit(kind).cost
        case .healCastle:
            return config.castle.healCost
        case .upgradeCastle:
            let growth = pow(config.castle.upgradeCostGrowth, Double(castleLevel - 1))
            return Int((Double(config.castle.upgradeCost) * growth / 5).rounded()) * 5
        }
    }

    func state(of action: PurchaseAction) -> PurchaseState {
        let isMaxedOut: Bool
        switch action {
        case .unit: isMaxedOut = units.count >= config.army.capacity
        case .healCastle: isMaxedOut = castleHP >= castleMaxHP
        case .upgradeCastle: isMaxedOut = castleLevel >= config.castle.maxLevel
        }
        if isMaxedOut { return .maxedOut }
        return coins >= cost(of: action) ? .available : .tooExpensive
    }

    /// Returns false, and charges nothing, when the action isn't available.
    @discardableResult
    func purchase(_ action: PurchaseAction) -> Bool {
        guard !isOver, state(of: action) == .available else { return false }
        coins -= cost(of: action)
        switch action {
        case .unit(let kind):
            spawnUnit(kind)
        case .healCastle:
            castleHP = min(castleMaxHP, castleHP + castleMaxHP * config.castle.healFraction)
            emit(.castleHealed)
        case .upgradeCastle:
            castleLevel += 1
            castleHP = min(castleMaxHP, castleHP + config.castle.hpPerLevel)
            emit(.castleUpgraded)
        }
        return true
    }
}
