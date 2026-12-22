import Foundation

enum UnitKind: String, CaseIterable {
    case militia, archer, guardian
}

enum EnemyKind: String, CaseIterable {
    case raider, runner, brute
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

    static let all: [PurchaseAction] = UnitKind.allCases.map(PurchaseAction.unit) + [.healCastle, .upgradeCastle]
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
    let stats: FighterStats
    /// Units hold this spot when nothing is in reach. Enemies use it as their lane offset.
    let homeSlot: Int
    let laneOffset: Double
    /// Which look this fighter wears. Purely visual.
    var skinTier: Int
    var position: Vec2
    var velocity: Vec2 = .zero
    var hp: Double
    var attackCooldown: Double = 0

    init(id: Int, kind: FighterKind, stats: FighterStats, homeSlot: Int, laneOffset: Double, skinTier: Int, position: Vec2) {
        self.id = id
        self.kind = kind
        self.stats = stats
        self.homeSlot = homeSlot
        self.laneOffset = laneOffset
        self.skinTier = skinTier
        self.position = position
        self.hp = stats.maxHP
    }

    var isAlive: Bool { hp > 0 }
}

struct Projectile {
    let id: Int
    let origin: Vec2
    let originHeight: Double
    let targetID: Int
    let damage: Double
    let speed: Double
    var position: Vec2
    var lastKnownTarget: Vec2

    /// 0 at launch, 1 at impact. Drives the visual arc.
    var progress: Double {
        let travelled = origin.distance(to: position)
        let remaining = position.distance(to: lastKnownTarget)
        return travelled / max(travelled + remaining, 0.001)
    }
}

/// One-shot notifications the presentation layer turns into juice.
enum GameEvent {
    case cropCut(cell: Int, position: Vec2)
    case bundleGained
    case stackFilled
    case bundleDelivered
    case coinsEarned(amount: Int, position: Vec2)
    case unitSpawned(position: Vec2)
    case fighterHit(id: Int, position: Vec2)
    case fighterDied(id: Int, kind: FighterKind, position: Vec2)
    case castleShot
    case castleHit(position: Vec2)
    case shieldBlocked(position: Vec2)
    case castleHealed
    case castleUpgraded
    case waveStarted(Int)
    case fieldExpanded(carryCap: Int)
    case skinsUpgraded(tier: Int)
    case gemsEarned(Int)
    case lastStandReached
    case boostArrived
    case peakReached
    case bestBeaten
    case runEnded
}
