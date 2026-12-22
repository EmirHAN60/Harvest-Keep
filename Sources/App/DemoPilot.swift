#if DEBUG
import Foundation

/// Plays the game by itself so automated builds can take screenshots. Never part of a Release build.
/// Launch with `-demo` for a normal run, or `-demoLoss` for a weak castle that falls quickly.
struct DemoPilot {
    private enum Mode: String { case win = "-demo", loss = "-demoLoss" }

    private let mode: Mode
    private var isDelivering = false
    private var nextUnit = 0

    init?() {
        let arguments = ProcessInfo.processInfo.arguments
        guard let mode = [Mode.win, .loss].first(where: { arguments.contains($0.rawValue) }) else { return nil }
        self.mode = mode
    }

    func adjusted(_ config: GameConfig) -> GameConfig {
        guard mode == .loss else { return config }
        var weak = config
        weak.castle.maxHP = 30
        weak.castle.damage = 1
        return weak
    }

    /// Buys what it can afford and returns the ground direction to walk in.
    mutating func play(_ simulation: GameSimulation) -> Vec2 {
        if mode == .win { shop(simulation) }

        if simulation.isStackFull { isDelivering = true }
        if simulation.carried == 0 { isDelivering = false }
        if isDelivering {
            return simulation.isHeroInDropZone ? .zero : direction(to: simulation.config.station.dropZoneCenter, simulation)
        }
        let ripe = simulation.cellGrowth.indices
            .filter { simulation.cellGrowth[$0] == 0 }
            .map { simulation.cellCenter($0) }
        let hero = simulation.heroPosition
        guard let target = ripe.min(by: { $0.distance(to: hero) < $1.distance(to: hero) }) else { return .zero }
        return direction(to: target, simulation)
    }

    private mutating func shop(_ simulation: GameSimulation) {
        if simulation.castleHP < simulation.castleMaxHP * 0.5 { simulation.purchase(.healCastle) }
        let order: [PurchaseAction] = [.unit(.militia), .unit(.archer), .unit(.guardian), .upgradeCastle]
        let action = order[nextUnit % order.count]
        if simulation.purchase(action) || simulation.state(of: action) == .maxedOut { nextUnit += 1 }
    }

    private func direction(to target: Vec2, _ simulation: GameSimulation) -> Vec2 {
        (target - simulation.heroPosition).normalized
    }
}
#endif
