import Foundation

// Every gameplay number lives here. To make a new game from this project, edit
// `GameConfig.standard` (rules), `Theme` (colors) and `SpriteFactory` (shapes).
// Distances are in tiles, times in seconds, speeds in tiles per second.

struct HeroConfig {
    var moveSpeed = 4.3
    var radius = 0.35
    var carryCap = 20
    var harvestRadius = 0.95
    var swingInterval = 0.18
    var cellsPerSwing = 4
}

struct FieldConfig {
    var origin = Vec2(11.5, 11.5)
    var columns = 14
    var rows = 14
    var cellSize = 0.5
    var cropsPerBundle = 4
    var regrowSeconds = 11.0

    var width: Double { Double(columns) * cellSize }
    var depth: Double { Double(rows) * cellSize }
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
    var position = Vec2(9, 9)
    var radius = 1.5
    var maxHP = 400.0
    var damage = 9.0
    var attackInterval = 0.9
    var range = 6.0
    var projectileSpeed = 11.0
    var healCost = 60
    var healFraction = 0.3
    var maxLevel = 6
    var upgradeCost = 120
    var upgradeCostGrowth = 1.55
    var hpPerLevel = 100.0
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
    /// How far in front of the castle this unit waits.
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
    /// Units engage enemies that come this close to the castle.
    var guardRadius = 6.5
    var slotsPerRow = 4
    var slotSpacing = 0.85
}

struct LaneConfig {
    var spawnPoint = Vec2(-1, -1)
    var halfWidth = 1.8
    /// Enemies attack units inside this distance instead of walking on.
    var enemyAggroRadius = 1.7
    var maxEnemiesAlive = 45
}

struct DifficultyConfig {
    var firstSpawnDelay = 4.0
    /// Difficulty climbs until this moment and then stays at its peak forever.
    var secondsToPeak = 240.0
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

struct FeelConfig {
    var maxFrameStep = 1.0 / 20.0
    var hitstopLight = 0.035
    var hitstopHeavy = 0.09
    /// Simulation speed while a hitstop is active.
    var hitstopTimeScale = 0.05
    var shakeDecay = 5.0
    /// Ignore replay taps for this long so a held joystick can't skip the results.
    var replayGuardSeconds = 0.45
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
    var feel = FeelConfig()

    /// Corners of the rectangle the hero can walk in.
    var walkableMin = Vec2(6.2, 6.2)
    var walkableMax = Vec2(19, 19)
    var heroStart = Vec2(11, 13.6)

    var units: [UnitKind: UnitConfig] = [
        .militia: UnitConfig(
            cost: 50, rallyDistance: 3.4,
            stats: FighterStats(maxHP: 60, damage: 9, attackInterval: 0.7, range: 0.75, moveSpeed: 2.4, radius: 0.32)
        ),
        .archer: UnitConfig(
            cost: 90, rallyDistance: 2.1,
            stats: FighterStats(maxHP: 38, damage: 13, attackInterval: 1.0, range: 5.2, moveSpeed: 2.2, radius: 0.3,
                                projectileSpeed: 10)
        ),
        .guardian: UnitConfig(
            cost: 180, rallyDistance: 4.2,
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

    static let standard = GameConfig()

    func unit(_ kind: UnitKind) -> UnitConfig {
        guard let config = units[kind] else { preconditionFailure("Missing unit config: \(kind)") }
        return config
    }

    func enemy(_ kind: EnemyKind) -> EnemyConfig {
        guard let config = enemies[kind] else { preconditionFailure("Missing enemy config: \(kind)") }
        return config
    }
}
