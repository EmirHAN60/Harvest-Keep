import Foundation

// Every gameplay number lives here. To make a new game from this project, edit
// `GameConfig.standard` (rules), `Theme` (colors) and `SpriteFactory` (shapes).
// Distances are in tiles, times in seconds, speeds in tiles per second.

struct HeroConfig {
    var moveSpeed = 4.3
    var radius = 0.35
    var harvestRadius = 0.95
    var swingInterval = 0.18
    var cellsPerSwing = 4
}

/// One growth step of the farm. The field is a square of `size` x `size` cells.
struct FieldStage {
    var firstWave: Int
    var size: Int
    var carryCap: Int
}

struct FieldConfig {
    var origin = Vec2(11.5, 11.5)
    var cellSize = 0.5
    var cropsPerBundle = 4
    var regrowSeconds = 11.0
    /// Seconds until freshly opened land is ready to cut.
    var sproutSeconds = 1.5...4.0
    /// Walkable strip between the crops and the fence.
    var margin = 0.5
    /// Harder waves open more land and a bigger backpack. Sizes must not shrink.
    var stages = [
        FieldStage(firstWave: 1, size: 14, carryCap: 20),
        FieldStage(firstWave: 4, size: 16, carryCap: 26),
        FieldStage(firstWave: 7, size: 18, carryCap: 32),
        FieldStage(firstWave: 10, size: 20, carryCap: 40),
        FieldStage(firstWave: 14, size: 22, carryCap: 50)
    ]

    /// Cells per side once every stage is open. Cell indices always use this width.
    var gridSize: Int { stages.map(\.size).max() ?? 0 }
}

struct StationConfig {
    var machinePosition = Vec2(7.9, 13.4)
    var machineRadius = 1.0
    var dropZoneCenter = Vec2(9.8, 13.6)
    /// Half the side length of the square drop zone.
    var dropZoneHalfSize = 0.95
    var dropInterval = 0.055
    var processInterval = 0.12
    var coinsPerBundle = 4
}

struct CastleConfig {
    var position = Vec2(7.2, 10)
    var radius = 1.5
    var maxHP = 2000.0
    var damage = 9.0
    var attackInterval = 0.9
    var range = 6.0
    var projectileSpeed = 11.0
    var healCost = 60
    var healFraction = 0.3
    var maxLevel = 6
    var upgradeCost = 120
    var upgradeCostGrowth = 1.55
    var hpPerLevel = 500.0
    var damageGrowthPerLevel = 1.35
}

struct FighterStats {
    var maxHP: Double
    var damage: Double
    var attackInterval: Double
    var range: Double
    var moveSpeed: Double
    var radius: Double
    /// Set for ranged attackers, nil for melee.
    var projectileSpeed: Double?
}

struct UnitConfig {
    var cost: Int
    /// How far up the lane, counted from its end, this unit waits.
    var rallyDistance: Double
    var stats: FighterStats
}

struct EnemyConfig {
    var bounty: Int
    var score: Int
    /// Difficulty level (0...1) at which this enemy starts to appear.
    var unlockLevel: Double
    var spawnWeight: Double
    var stats: FighterStats
}

struct ArmyConfig {
    var capacity = 12
    /// Units engage enemies that come this close to the end of the lane.
    var guardRadius = 5.0
    var slotsPerRow = 4
    var slotSpacing = 1.0
}

struct LaneConfig {
    var spawnPoint = Vec2(-0.2, -2.4)
    /// The lane ends beside the castle, not behind it, so the castle never hides the fight.
    var endPoint = Vec2(9.7, 7.5)
    /// Enemies this close to the end of the lane turn towards the castle.
    var turnDistance = 0.6
    var halfWidth = 1.5
    /// Enemies attack units inside this distance instead of walking on.
    var enemyAggroRadius = 1.7
    var maxEnemiesAlive = 45

    /// Unit vector from the end of the lane towards the enemy spawn.
    var outward: Vec2 { (spawnPoint - endPoint).normalized }
    /// Unit vector across the lane.
    var sideways: Vec2 { Vec2(-outward.y, outward.x) }
}

struct DifficultyConfig {
    var firstSpawnDelay = 4.0
    /// Difficulty climbs until this moment and then stays at its peak forever.
    var secondsToPeak = 400.0
    var rampExponent = 1.15
    var startSpawnInterval = 3.0
    var peakSpawnInterval = 0.55
    var peakHPMultiplier = 3.0
    var peakDamageMultiplier = 2.2
    var waveSeconds = 20.0
}

struct EconomyConfig {
    var startingCoins = 50
    var pointsPerSecond = 1.0
}

struct SkinConfig {
    /// Allies and newly arriving enemies change their look every this many waves.
    var wavesPerTier = 10
}

/// Active skills. They cost gems and work at any moment of a run.
enum SkillKind: String, CaseIterable, Codable {
    case frost, meteor, rage, goldRush, shield
}

struct SkillConfig {
    var gemCost: Int
    /// How long the effect lasts. Zero for instant skills.
    var duration: Double
    var cooldown: Double
}

/// Help that arrives in the last stand.
struct Rescue {
    /// Extra troops. They may exceed the normal army limit.
    var troops: [(unit: UnitKind, count: Int)]
    /// Share of the castle's full health that gets repaired.
    var healFraction: Double
}

/// One gem offer on the last stand card.
struct LastStandBoost {
    enum Kind: String, CaseIterable { case archers, guardians, royal }

    var kind: Kind
    var gemCost: Int
    var rescue: Rescue
}

struct LastStandConfig {
    /// Castle health at which the offer appears.
    var triggerFraction = 0.25
    var offersPerRun = 1
    var boosts = [
        LastStandBoost(kind: .archers, gemCost: 90, rescue: Rescue(troops: [(.archer, 5)], healFraction: 0.25)),
        LastStandBoost(kind: .guardians, gemCost: 140, rescue: Rescue(troops: [(.guardian, 3)], healFraction: 0.25)),
        LastStandBoost(kind: .royal, gemCost: 240, rescue: Rescue(troops: [(.archer, 4), (.guardian, 3)], healFraction: 0.6))
    ]
    /// The free offer: paid with a rewarded video instead of gems.
    var videoReward = Rescue(troops: [(.militia, 3)], healFraction: 0.2)
}

struct GemConfig {
    /// Given once, so everyone can try a skill or a boost for free.
    var welcomeGift = 150
    /// Free gems for surviving: `gemsPerMilestone` every `wavesPerMilestone` waves.
    var wavesPerMilestone = 5
    var gemsPerMilestone = 10
}

struct FeelConfig {
    var maxFrameStep = 1.0 / 20.0
    var hitstopLight = 0.035
    var hitstopHeavy = 0.09
    /// Simulation speed while a hitstop is active.
    var hitstopTimeScale = 0.05
    var shakeDecay = 5.0
    /// Ignore replay taps for this long so a held joystick can't skip the results.
    var replayGuardSeconds = 0.45
    /// Cards that spend gems ignore taps for a little longer.
    var spendGuardSeconds = 0.7
}

struct GameConfig {
    var hero = HeroConfig()
    var field = FieldConfig()
    var station = StationConfig()
    var castle = CastleConfig()
    var army = ArmyConfig()
    var lane = LaneConfig()
    var difficulty = DifficultyConfig()
    var economy = EconomyConfig()
    var skins = SkinConfig()
    var lastStand = LastStandConfig()
    var gems = GemConfig()
    var feel = FeelConfig()

    /// Back corner of the area the hero can walk in. The front corner follows the field size.
    var walkableMin = Vec2(5.8, 5.8)
    var heroStart = Vec2(11, 13.6)

    var units: [UnitKind: UnitConfig] = [
        .militia: UnitConfig(
            cost: 50, rallyDistance: 2.9,
            stats: FighterStats(maxHP: 60, damage: 9, attackInterval: 0.7, range: 0.75, moveSpeed: 2.4, radius: 0.32)
        ),
        .archer: UnitConfig(
            cost: 90, rallyDistance: 2.0,
            stats: FighterStats(maxHP: 38, damage: 13, attackInterval: 1.0, range: 5.2, moveSpeed: 2.2, radius: 0.3,
                                projectileSpeed: 10)
        ),
        .guardian: UnitConfig(
            cost: 180, rallyDistance: 3.5,
            stats: FighterStats(maxHP: 240, damage: 22, attackInterval: 1.1, range: 0.9, moveSpeed: 1.9, radius: 0.42)
        )
    ]

    var enemies: [EnemyKind: EnemyConfig] = [
        .raider: EnemyConfig(
            bounty: 2, score: 10, unlockLevel: 0, spawnWeight: 1.0,
            stats: FighterStats(maxHP: 26, damage: 6, attackInterval: 0.9, range: 0.7, moveSpeed: 1.15, radius: 0.32)
        ),
        .runner: EnemyConfig(
            bounty: 2, score: 15, unlockLevel: 0.12, spawnWeight: 0.6,
            stats: FighterStats(maxHP: 16, damage: 5, attackInterval: 0.6, range: 0.65, moveSpeed: 2.1, radius: 0.28)
        ),
        .brute: EnemyConfig(
            bounty: 10, score: 60, unlockLevel: 0.3, spawnWeight: 0.22,
            stats: FighterStats(maxHP: 130, damage: 20, attackInterval: 1.4, range: 0.95, moveSpeed: 0.75, radius: 0.5)
        )
    ]

    var skills: [SkillKind: SkillConfig] = [
        .frost: SkillConfig(gemCost: 40, duration: 6, cooldown: 25),
        .meteor: SkillConfig(gemCost: 60, duration: 0, cooldown: 25),
        .rage: SkillConfig(gemCost: 50, duration: 12, cooldown: 30),
        .goldRush: SkillConfig(gemCost: 45, duration: 25, cooldown: 40),
        .shield: SkillConfig(gemCost: 50, duration: 10, cooldown: 30)
    ]
    var meteorDamage = 260.0
    /// The meteor hits every enemy this close to the end of the lane.
    var meteorRadius = 10.5
    var rageAttackSpeed = 2.0
    var goldRushMultiplier = 2

    static let standard = GameConfig()

    func skill(_ kind: SkillKind) -> SkillConfig {
        guard let config = skills[kind] else { preconditionFailure("Missing skill config: \(kind)") }
        return config
    }

    func unit(_ kind: UnitKind) -> UnitConfig {
        guard let config = units[kind] else { preconditionFailure("Missing unit config: \(kind)") }
        return config
    }

    func enemy(_ kind: EnemyKind) -> EnemyConfig {
        guard let config = enemies[kind] else { preconditionFailure("Missing enemy config: \(kind)") }
        return config
    }
}
