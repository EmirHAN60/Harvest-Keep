#if DEBUG
import Foundation

/// Plays the game by itself so automated builds can take screenshots. Never part of a Release build.
///
/// - `-demo`: a normal run. `-demoLoss`: a weak castle that falls quickly.
/// - `-demoWave 21 -demoCastle 5`: start later, with a bigger castle.
/// - `-demoVillage 3`: start with a grown village. `-demoRain`: start in the rain. `-demoAttack`: attack stance.
/// - `-demoControl`: play as a soldier.
/// - `-demoLastStand`, `-demoShop`, `-demoSkill frost`: stop on that card.
/// - `-demoGift`, `-demoSettings`: stop on the daily gift or the settings. `-demoExtras`: the second half of the shop.
/// - `-demoSkins`: wear both skins from the shop.
/// - `-demoVideo`: tap "Or watch video" in the last stand.
/// - `-demoAds`: replay after every loss and allow an ad each time.
struct DemoPilot {
    private enum Mode: String { case win = "-demo", loss = "-demoLoss" }

    private let mode: Mode
    private let startWave: Int
    private let castleLevel: Int
    private let villageLevel: Int
    private let startsInRain: Bool
    private let attacks: Bool
    private let controlsSoldier: Bool
    private let staysOnLastStand: Bool
    private let watchesVideo: Bool
    private let replays: Bool
    let opensShop: Bool
    let opensExtras: Bool
    let opensSettings: Bool
    let showsGift: Bool
    let wearsSkins: Bool
    let explainedSkill: SkillKind?
    private var isDelivering = false
    private var nextUnit = 0

    init?() {
        let arguments = ProcessInfo.processInfo.arguments
        guard let mode = [Mode.win, .loss].first(where: { arguments.contains($0.rawValue) }) else { return nil }
        func value(after name: String) -> String? {
            guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
            return arguments[index + 1]
        }
        self.mode = mode
        startWave = value(after: "-demoWave").flatMap(Int.init) ?? 1
        castleLevel = value(after: "-demoCastle").flatMap(Int.init) ?? 1
        villageLevel = value(after: "-demoVillage").flatMap(Int.init) ?? 0
        startsInRain = arguments.contains("-demoRain")
        attacks = arguments.contains("-demoAttack")
        controlsSoldier = arguments.contains("-demoControl")
        staysOnLastStand = arguments.contains("-demoLastStand")
        watchesVideo = arguments.contains("-demoVideo")
        replays = arguments.contains("-demoAds")
        opensExtras = arguments.contains("-demoExtras")
        opensShop = opensExtras || arguments.contains("-demoShop")
        opensSettings = arguments.contains("-demoSettings")
        showsGift = arguments.contains("-demoGift")
        wearsSkins = arguments.contains("-demoSkins")
        explainedSkill = value(after: "-demoSkill").flatMap(SkillKind.init(rawValue:))
    }

    var adPacing: AdPacing {
        replays ? AdPacing(config: AdPacingConfig(runsBetweenAds: 1, secondsBetweenAds: 0)) : AdPacing()
    }

    func adjusted(_ config: GameConfig) -> GameConfig {
        var changed = config
        if startsInRain { changed.weather = WeatherConfig(firstRain: 0, rainSeconds: 100_000, clearSeconds: 1, fadeSeconds: 1) }
        if mode == .loss {
            changed.castle.maxHP = 30
            changed.castle.damage = 1
        }
        return changed
    }

    func prepare(_ simulation: GameSimulation) {
        simulation.prepareDemo(wave: startWave, castle: castleLevel, village: villageLevel)
        if attacks { simulation.stance = .attack }
        if controlsSoldier, let first = simulation.units.first { simulation.takeControl(of: first.id) }
    }

    /// Taps cards that would otherwise wait for a player.
    func answer(isOver: Bool, isLastStand: Bool, age: Double) -> CardAction? {
        guard age > 3 else { return nil }
        if isLastStand, watchesVideo { return .watchVideo(.lastStand) }
        if isLastStand, !staysOnLastStand { return .resume }
        if isOver, replays { return .replay }
        return nil
    }

    /// Buys what it can afford and returns the ground direction to walk in.
    mutating func play(_ simulation: GameSimulation) -> Vec2 {
        if mode == .win { shop(simulation) }
        if simulation.controlledID != nil { return .zero }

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
        let order: [PurchaseAction] = [.unit(.militia), .unit(.archer), .upgradeCastle, .unit(.guardian), .unit(.alchemist), .unit(.healer), .upgradeCastle]
        let action = order[nextUnit % order.count]
        if simulation.purchase(action) || simulation.state(of: action) == .maxedOut { nextUnit += 1 }
    }

    private func direction(to target: Vec2, _ simulation: GameSimulation) -> Vec2 {
        (target - simulation.heroPosition).normalized
    }
}
#endif
