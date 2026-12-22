import Foundation

/// The complete state and rules of one run. No SpriteKit here: the scene reads this and draws it.
/// A replay simply creates a new instance, so nothing can leak from one run to the next.
final class GameSimulation {
    let config: GameConfig
    let curve: DifficultyCurve
    /// Best score when this run started. The run is chasing this number.
    let bestToBeat: Int

    // Run
    private(set) var elapsed = 0.0
    private(set) var isOver = false
    private(set) var wave = 0
    private var hasReachedPeak = false
    private var hasBeatenBest = false
    var killScore = 0
    var coins: Int
    private var events: [GameEvent] = []

    // Hero and harvest
    var heroPosition: Vec2
    var heroVelocity: Vec2 = .zero
    var carried = 0
    var looseCrops = 0
    var swingCooldown = 0.0
    /// Index into `config.field.stages`.
    private(set) var fieldStage = 0
    /// Seconds until each cell is ripe. Zero means ready to cut, infinity means not opened yet.
    var cellGrowth: [Double]

    // Station
    var stationQueue = 0
    var dropCooldown = 0.0
    var processCooldown = 0.0

    // Combat
    var castleLevel = 1
    var castleHP: Double
    var castleCooldown = 0.0
    var units: [Fighter] = []
    var enemies: [Fighter] = []
    var projectiles: [Projectile] = []
    var spawnCooldown: Double
    private var lastID = 0

    // Gem powered help
    var effectRemaining: [SkillKind: Double] = [:]
    var skillCooldown: [SkillKind: Double] = [:]
    var lastStandOffers = 0

    init(config: GameConfig, bestToBeat: Int) {
        self.config = config
        self.bestToBeat = bestToBeat
        curve = DifficultyCurve(config: config.difficulty)
        coins = config.economy.startingCoins
        heroPosition = config.heroStart
        let grid = config.field.gridSize
        cellGrowth = Array(repeating: .infinity, count: grid * grid)
        castleHP = config.castle.maxHP
        spawnCooldown = config.difficulty.firstSpawnDelay
        for cell in cellGrowth.indices where isOpen(cell) { cellGrowth[cell] = 0 }
    }

    /// 0 for waves 1 to 10, 1 for waves 11 to 20, and so on.
    var skinTier: Int { max(0, (wave - 1) / config.skins.wavesPerTier) }
    var difficulty: Double { curve.level(at: elapsed) }
    var score: Int { killScore + Int(elapsed * config.economy.pointsPerSecond) }

    /// Advances the run. `move` is a ground direction with a length of 0...1.
    func step(_ dt: Double, move: Vec2) {
        guard !isOver, dt > 0 else { return }
        elapsed += dt
        updateWave()
        updateHero(dt, move: move)
        updateField(dt)
        updateStation(dt)
        updateSkills(dt)
        updateSpawning(dt)
        updateCombat(dt)
        updateRecord()
        updateLastStand()
        if castleHP <= 0 {
            castleHP = 0
            isOver = true
            emit(.runEnded)
        }
    }

    func emit(_ event: GameEvent) { events.append(event) }

    func drainEvents() -> [GameEvent] {
        defer { events.removeAll(keepingCapacity: true) }
        return events
    }

    func nextID() -> Int {
        lastID += 1
        return lastID
    }

    private func updateWave() {
        let current = Int(elapsed / config.difficulty.waveSeconds) + 1
        if current != wave {
            let oldTier = skinTier
            wave = current
            emit(.waveStarted(current))
            expandField()
            if skinTier != oldTier {
                units.forEach { $0.skinTier = skinTier }
                emit(.skinsUpgraded(tier: skinTier))
            }
            let milestone = config.gems.wavesPerMilestone
            if current > 1, (current - 1) % milestone == 0 { emit(.gemsEarned(config.gems.gemsPerMilestone)) }
        }
        if !hasReachedPeak, difficulty >= 1 {
            hasReachedPeak = true
            emit(.peakReached)
        }
    }

    /// Opens new land when the current wave has earned it.
    private func expandField() {
        guard let stage = config.field.stages.lastIndex(where: { $0.firstWave <= wave }), stage > fieldStage else { return }
        fieldStage = stage
        for cell in cellGrowth.indices where cellGrowth[cell] == .infinity && isOpen(cell) {
            cellGrowth[cell] = Double.random(in: config.field.sproutSeconds)
        }
        emit(.fieldExpanded(carryCap: carryCap))
    }

    private func updateRecord() {
        guard !hasBeatenBest, bestToBeat > 0, score > bestToBeat else { return }
        hasBeatenBest = true
        emit(.bestBeaten)
    }
}

#if DEBUG
extension GameSimulation {
    /// Jumps ahead so automated builds can take pictures of later stages.
    func prepareDemo(wave: Int, castle: Int) {
        elapsed = Double(max(wave, 1) - 1) * config.difficulty.waveSeconds
        castleLevel = min(max(castle, 1), config.castle.maxLevel)
        castleHP = castleMaxHP
        updateWave()
        guard wave > 1 else { return }
        for kind in [UnitKind.militia, .militia, .archer, .archer, .archer, .archer, .guardian, .guardian] { spawnUnit(kind) }
        coins += 400
        _ = drainEvents()
    }
}
#endif
