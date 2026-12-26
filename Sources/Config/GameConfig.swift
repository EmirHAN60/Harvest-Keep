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
    var machinePosition = Vec2(12.9, 8.3)
    var machineRadius = 1.0
    var dropZoneCenter = Vec2(13.1, 10.2)
    /// Half the side length of the square drop zone.
    var dropZoneHalfSize = 0.95
    var dropInterval = 0.055
    var processInterval = 0.12
    var coinsPerBundle = 4
}

struct CastleConfig {
    var position = Vec2(7.2, 10)
    /// Where soldiers come out and enemies gather, next to `position`.
    var gate: Vec2 { position + Vec2(radius + 0.3, 0) }
    var radius = 1.5
    /// The ground that the castle hides from the camera: half its width, and how far it reaches back.
    var hiddenWidth = 2.9
    var hiddenDepth = 6.5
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
    /// Extra army places per castle level.
    var armySlotsPerLevel = 1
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
    /// Hits also hurt everyone this close to the target.
    var splashRadius = 0.0
    /// Health given to a wounded friend per action. Healers never attack.
    var healing = 0.0
}

struct UnitConfig {
    var cost: Int
    /// How far up the road, counted from its end, this unit waits.
    var rallyDistance: Double
    var stats: FighterStats
}

struct EnemyConfig {
    var bounty: Int
    var score: Int
    /// The first wave that can bring this enemy.
    var unlockWave: Int
    var spawnWeight: Double
    /// Runs past the soldiers, hits the castle once and burns out. Keeps the castle under light pressure all the time.
    var isRaidingCastle = false
    var stats: FighterStats
}

/// What the army does while nothing is in reach.
enum Stance: String {
    /// Stay near the castle.
    case hold
    /// Move up the roads and meet enemies early.
    case attack
}

struct ArmyConfig {
    /// Places at the start. The village and the castle add more.
    var capacity = 12
    /// From this wave on there is room for `lateCapacity` soldiers, whatever the village and castle levels are.
    var lateWave = 30
    var lateCapacity = 30
    /// Units engage enemies that come this close to the end of a road.
    var guardRadius = 5.0
    /// The same while attacking.
    var attackRadius = 7.5
    /// How much further up the road the army waits while attacking.
    var attackAdvance = 2.0
    /// Soldiers away from the walls take this much more damage, so attacking is a choice and not simply better.
    var attackDamageTaken = 1.6
    var criticalChance = 0.12
    var criticalMultiplier = 2.0
}

/// One road that enemies take towards the castle.
struct Road {
    var spawnPoint: Vec2
    var endPoint: Vec2
    var halfWidth: Double
    /// The village level that opens this road. Zero is open from the start.
    var villageLevel = 0
    /// Moves the defenders of this road closer to its end (negative) or further out.
    var rallyShift = 0.0
    /// How the defenders of this road line up. `sideShift` moves the whole formation across the road.
    var slotsPerRow = 4
    var slotSpacing = 1.0
    var rowSpacing = 0.35
    var sideShift = 0.0

    /// Unit vector from the end of the road towards the enemy spawn.
    var outward: Vec2 { (spawnPoint - endPoint).normalized }
    /// Unit vector across the road.
    var sideways: Vec2 { Vec2(-outward.y, outward.x) }

    /// How far up the road a point is, counted from the end.
    func along(_ point: Vec2) -> Double {
        let offset = point - endPoint
        return offset.x * outward.x + offset.y * outward.y
    }

    func covers(_ point: Vec2, margin: Double) -> Bool {
        let offset = point - endPoint
        let across = offset.x * sideways.x + offset.y * sideways.y
        return abs(across) < halfWidth + margin && along(point) > -margin
    }
}

struct LaneConfig {
    /// Roads end beside the castle, not behind it, so the castle never hides the fight.
    /// The first one is the main road. Sort by `villageLevel`.
    var roads = [
        Road(spawnPoint: Vec2(-0.2, -2.4), endPoint: Vec2(9.7, 7.5), halfWidth: 1.5),
        Road(spawnPoint: Vec2(-3.6, 3.0), endPoint: Vec2(5.2, 11.8), halfWidth: 0.8, villageLevel: 2,
             slotsPerRow: 2, slotSpacing: 0.85, rowSpacing: 0.6, sideShift: -0.4),
        Road(spawnPoint: Vec2(17, -5), endPoint: Vec2(10.4, 6.6), halfWidth: 0.8, villageLevel: 3, rallyShift: -1.6)
    ]
    /// Enemies this far past the end of their road turn towards the castle gate.
    var turnDistance = -0.5
    /// Enemies attack units inside this distance instead of walking on.
    var enemyAggroRadius = 1.7
    var maxEnemiesAlive = 30

    var main: Road { roads[0] }
}

/// Playing as a single soldier. The soldier fights better, the farmer works alone but slower.
struct ControlConfig {
    var damage = 1.35
    var attackSpeed = 1.25
    var moveSpeed = 1.3
    /// The controlled soldier hits from a little further away.
    var reach = 1.15
    /// Walking, harvesting and unloading speed of the farmer meanwhile.
    var farmerSpeed = 0.65
}

/// The second farmer, who works alone from a late wave until the end of the run.
struct HelperConfig {
    var firstWave = 30
    /// Walking, harvesting and unloading speed compared with the player's farmer.
    var speed = 0.65
    var carryCap = 20
}

/// The village grows with every bundle the player delivers.
struct VillageConfig {
    /// Delivered bundles needed for level 1, 2 and so on.
    var deliveries = [80, 220, 420]
    var armySlotsPerLevel = 2
}

/// Archer towers that the growing village builds. They shoot on their own and improve with every new look, so every 10 waves.
struct TowerConfig {
    struct Spot {
        var position: Vec2
        /// The village level that builds this tower.
        var villageLevel: Int
    }

    /// All of them stand beside a road, none behind the castle. Sort by `villageLevel`.
    var spots = [
        Spot(position: Vec2(9.5, 4.1), villageLevel: 1),
        Spot(position: Vec2(2.9, 4.5), villageLevel: 1),
        Spot(position: Vec2(7.8, 14.3), villageLevel: 2),
        Spot(position: Vec2(2.4, 7.0), villageLevel: 2),
        Spot(position: Vec2(5.4, 0.0), villageLevel: 3)
    ]
    var damage = 12.0
    /// Every tier adds this share of the base damage.
    var damagePerTier = 0.3
    var attackInterval = 1.1
    /// Every tier multiplies the pause between shots by this.
    var intervalPerTier = 0.92
    var range = 6.0
    var projectileSpeed = 12.0
    /// Where arrows leave the tower, in points above the ground.
    var shotHeight = 66.0
    /// The hero walks around this.
    var radius = 0.6
}

struct BossConfig {
    var everyWaves = 10
    /// Seconds of summoning, during which the boss can't move or be hurt.
    var summonSeconds = 2.0
    /// How far up the main road it appears.
    var distance = 6.5
}

struct LootConfig {
    /// The hero picks up coins this close.
    var pickupRadius = 1.1
    var pullSpeed = 15.0
    /// More coins than this are paid out directly.
    var maxOnGround = 60
    /// After every wave coins fly to the hero, who then harvests faster for a moment.
    var feverSeconds = 3.0
    var feverHarvestSpeed = 2.0
}

/// Rainy evenings that come and go. Purely visual.
struct WeatherConfig {
    var firstRain = 45.0
    var rainSeconds = 35.0
    var clearSeconds = 55.0
    var fadeSeconds = 5.0

    /// 0 is a clear day, 1 a rainy evening.
    func rain(at elapsed: Double) -> Double {
        guard elapsed > firstRain else { return 0 }
        let t = (elapsed - firstRain).truncatingRemainder(dividingBy: rainSeconds + clearSeconds)
        return min(t, rainSeconds - t).clamped(to: 0...fadeSeconds) / fadeSeconds
    }
}

/// The whole difficulty of a run. Enemies step up once per wave, so there is never a sudden jump.
struct DifficultyConfig {
    /// A multiplier that grows with the waves, without an end: `base + slope * (wave - 1) ^ curve`.
    /// Soldiers never stop growing either, so a limit here would make very long runs too easy.
    struct Ramp {
        /// The multiplier in wave 1.
        var base = 1.0
        var slope: Double
        /// 1 grows evenly. Higher values start gently and get steeper.
        var curve = 1.0

        func value(wave: Int) -> Double { base + slope * pow(Double(max(wave - 1, 0)), curve) }
    }

    /// How many enemies arrive. The pause between two of them shrinks until `fullWave`.
    struct SpawnRamp {
        var startInterval = 2.1
        var endInterval = 0.9
        var fullWave = 40
        var curve = 1.0
    }

    /// Bosses use the health and damage ramps, multiplied by these.
    struct BossMultipliers {
        var health = 1.0
        var damage = 1.0
        /// Each boss has this many times the health of the one before.
        var healthPerBoss = 1.2
    }

    var spawn = SpawnRamp()
    var health = Ramp(slope: 0.13, curve: 1.18)
    var damage = Ramp(slope: 0.06)
    var boss = BossMultipliers()

    var firstSpawnDelay = 4.0
    var waveSeconds = 20.0
    /// Nobody arrives during the last seconds of a wave.
    var breatherSeconds = 4.0
    /// Every fifth wave brings enemies faster.
    var wavesPerRush = 5
    var rushSpeed = 1.25
}

struct EconomyConfig {
    var startingCoins = 100
    var pointsPerSecond = 1.0
}

struct SkinConfig {
    /// Allies and newly arriving enemies change their look every this many waves.
    var wavesPerTier = 10
    /// Every new look makes soldiers this much stronger.
    var strengthPerTier = 0.25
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
    /// How often a lost run can go on after a video.
    var continuesPerRun = 1
    /// What a continued run starts with. Enemies near the castle are swept away too.
    var continueReward = Rescue(troops: [(.militia, 2), (.guardian, 1)], healFraction: 0.5)
    var boosts = [
        LastStandBoost(kind: .archers, gemCost: 90, rescue: Rescue(troops: [(.archer, 5)], healFraction: 0.25)),
        LastStandBoost(kind: .guardians, gemCost: 140, rescue: Rescue(troops: [(.guardian, 3)], healFraction: 0.25)),
        LastStandBoost(kind: .royal, gemCost: 240, rescue: Rescue(troops: [(.archer, 4), (.guardian, 3)], healFraction: 0.6))
    ]
    /// The free offer: paid with a rewarded video instead of gems.
    var videoReward = Rescue(troops: [(.militia, 3)], healFraction: 0.2)
}

struct GemConfig {
    /// Given once, so everyone can try a skill or a boost for free. Playing never gives gems.
    var welcomeGift = 150
    /// Free gems for opening the game, once per calendar day. About 6% of the smallest pack in the shop.
    /// The daily reminder names this number too.
    var dailyGift = 5
    /// What today's gift is multiplied by after watching a video.
    var dailyGiftVideoMultiplier = 2
    /// How many skills per run can be used by watching a video instead of paying gems.
    var videoSkillsPerRun = 2
}

struct ReminderConfig {
    /// The first finished run that got this far is followed by the question about reminders.
    var firstWaveToAsk = 5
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
    var village = VillageConfig()
    var towers = TowerConfig()
    var boss = BossConfig()
    var control = ControlConfig()
    var helper = HelperConfig()
    var loot = LootConfig()
    var weather = WeatherConfig()
    var difficulty = DifficultyConfig()
    var economy = EconomyConfig()
    var skins = SkinConfig()
    var lastStand = LastStandConfig()
    var gems = GemConfig()
    var reminders = ReminderConfig()
    var feel = FeelConfig()

    /// Back corner of the area the hero can walk in. The front corner follows the field size.
    var walkableMin = Vec2(5.8, 5.8)
    var heroStart = Vec2(11.6, 11.2)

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
        ),
        .alchemist: UnitConfig(
            cost: 140, rallyDistance: 1.6,
            stats: FighterStats(maxHP: 44, damage: 17, attackInterval: 1.9, range: 4.6, moveSpeed: 2.1, radius: 0.32,
                                projectileSpeed: 7.5, splashRadius: 1.3)
        ),
        .healer: UnitConfig(
            cost: 110, rallyDistance: 1.0,
            stats: FighterStats(maxHP: 50, damage: 0, attackInterval: 1.2, range: 3.4, moveSpeed: 2.5, radius: 0.3, healing: 9)
        )
    ]

    var enemies: [EnemyKind: EnemyConfig] = [
        .raider: EnemyConfig(
            bounty: 2, score: 10, unlockWave: 1, spawnWeight: 1.0,
            stats: FighterStats(maxHP: 26, damage: 6, attackInterval: 0.9, range: 0.7, moveSpeed: 1.15, radius: 0.32)
        ),
        .runner: EnemyConfig(
            bounty: 2, score: 15, unlockWave: 4, spawnWeight: 0.6, isRaidingCastle: true,
            stats: FighterStats(maxHP: 48, damage: 45, attackInterval: 0.6, range: 0.65, moveSpeed: 3.2, radius: 0.28)
        ),
        .brute: EnemyConfig(
            bounty: 10, score: 60, unlockWave: 9, spawnWeight: 0.22,
            stats: FighterStats(maxHP: 130, damage: 20, attackInterval: 1.4, range: 0.95, moveSpeed: 0.75, radius: 0.5)
        ),
        // Summoned by `BossConfig`, never part of a normal wave.
        .boss: EnemyConfig(
            bounty: 90, score: 500, unlockWave: 1, spawnWeight: 0,
            stats: FighterStats(maxHP: 300, damage: 16, attackInterval: 1.8, range: 1.25, moveSpeed: 0.6, radius: 0.8, splashRadius: 1.5)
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
    /// The meteor hits every enemy this close to the end of a road.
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
