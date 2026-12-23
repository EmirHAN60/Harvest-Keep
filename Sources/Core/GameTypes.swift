import Foundation

enum UnitKind: String, CaseIterable {
    case militia, archer, guardian, alchemist, healer
}

enum EnemyKind: String, CaseIterable {
    case raider, runner, brute, boss
}

enum FighterKind: Equatable {
    case unit(UnitKind)
    case enemy(EnemyKind)
}

/// Everything the player can spend coins on during a run.
enum PurchaseAction: Hashable {
    case unit(UnitKind)
    case healCastle
    case upgradeCastle

    static let soldiers = UnitKind.allCases.map(PurchaseAction.unit)
    static let castle: [PurchaseAction] = [.healCastle, .upgradeCastle]
}

enum PurchaseState: Equatable {
    case available
    case tooExpensive
    /// Army is full, castle is at full HP, or castle is at max level.
    case maxedOut
}

final class Fighter {
    let id: Int
    let kind: FighterKind
    var stats: FighterStats
    /// Units hold this spot when nothing is in reach. Enemies use it as their lane offset.
    let homeSlot: Int
    let laneOffset: Double
    /// Index into `LaneConfig.roads`. Only enemies use it.
    let road: Int
    /// Which look this fighter wears. Purely visual.
    var skinTier: Int
    var position: Vec2
    var velocity: Vec2 = .zero
    var hp: Double
    var attackCooldown: Double = 0
    /// Above zero while a boss is still arriving.
    var summonRemaining: Double = 0

    init(id: Int, kind: FighterKind, stats: FighterStats, homeSlot: Int, laneOffset: Double, road: Int = 0, skinTier: Int, position: Vec2) {
        self.id = id
        self.kind = kind
        self.stats = stats
        self.homeSlot = homeSlot
        self.laneOffset = laneOffset
        self.road = road
        self.skinTier = skinTier
        self.position = position
        self.hp = stats.maxHP
    }

    var isAlive: Bool { hp > 0 }
    var canBeHit: Bool { isAlive && summonRemaining <= 0 }
}

struct Projectile {
    let id: Int
    let origin: Vec2
    let originHeight: Double
    let targetID: Int
    let damage: Double
    let isCritical: Bool
    let speed: Double
    let splashRadius: Double
    var position: Vec2
    var lastKnownTarget: Vec2

    /// 0 at launch, 1 at impact. Drives the visual arc.
    var progress: Double {
        let travelled = origin.distance(to: position)
        let remaining = position.distance(to: lastKnownTarget)
        return travelled / max(travelled + remaining, 0.001)
    }
}

/// An archer tower that shoots on its own.
struct Tower {
    let position: Vec2
    var cooldown = 0.0
}

/// A farmer who harvests and delivers without the player.
struct Helper {
    var position: Vec2
    var velocity = Vec2.zero
    var carried = 0
    var looseCrops = 0
    var swingCooldown = 0.0
    var dropCooldown = 0.0
    /// On the way to the machine, or unloading there.
    var isDelivering = false
}

/// A coin that a fallen enemy left on the ground.
struct LooseCoin {
    let id: Int
    let value: Int
    var position: Vec2
    /// Flying to the hero.
    var isPulled = false
}

/// One-shot notifications the presentation layer turns into juice.
enum GameEvent {
    case cropCut(cell: Int, position: Vec2)
    case bundleGained
    case stackFilled
    case helperArrived
    case armyGrown
    case helperCut(position: Vec2)
    case bundleDelivered
    case coinsEarned(amount: Int, position: Vec2)
    case unitSpawned(position: Vec2)
    case fighterHit(id: Int, position: Vec2, amount: Int, isCritical: Bool)
    case fighterHealed(id: Int, position: Vec2, amount: Int)
    case splash(position: Vec2)
    case fighterDied(id: Int, kind: FighterKind, position: Vec2)
    case castleShot
    case towerShot(index: Int, target: Vec2)
    case castleHit(position: Vec2)
    case shieldBlocked(position: Vec2)
    case castleHealed
    case castleUpgraded
    case waveStarted(Int)
    case bossSummoned(position: Vec2)
    case feverStarted
    case villageGrown(level: Int)
    case roadOpened
    case fieldExpanded(carryCap: Int)
    case skinsUpgraded(tier: Int)
    case gemsEarned(Int)
    case lastStandReached
    case boostArrived
    case runContinued
    case controlChanged
    case peakReached
    case bestBeaten
    case runEnded
}
