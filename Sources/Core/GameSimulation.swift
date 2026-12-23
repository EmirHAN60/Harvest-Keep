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

    /// The second farmer, who works alone. Arrives in a late wave.
    var helper: Helper?

    // Station
    var stationQueue = 0
    var dropCooldown = 0.0
    /// Bundles delivered in this run. They grow the village.
    var delivered = 0
    private(set) var villageLevel = 0
    var looseCoins: [LooseCoin] = []
    var feverRemaining = 0.0
    var processCooldown = 0.0

    // Combat
    var castleLevel = 1
    var castleHP: Double
    var castleCooldown = 0.0
    var towers: [Tower] = []
    var units: [Fighter] = []
    var enemies: [Fighter] = []
    var projectiles: [Projectile] = []
    var stance = Stance.hold
    /// The soldier the player steers right now, if any.
    var controlledID: Int?
    var controlInput = Vec2.zero
    /// Whether the farmer, working alone, is on the way to the machine.
    var isFarmerDelivering = false
    var spawnCooldown: Double
    private var lastID = 0

    // Gem powered help
    var effectRemaining: [SkillKind: Double] = [:]
    var skillCooldown: [SkillKind: Double] = [:]
    var lastStandOffers = 0
    private(set) var continues = 0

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
    /// 0 is a clear day, 1 a rainy evening.
    var rain: Double { config.weather.rain(at: elapsed) }
    var armyCapacity: Int {
        let grown = config.army.capacity + villageLevel * config.village.armySlotsPerLevel + (castleLevel - 1) * config.castle.armySlotsPerLevel
        return wave >= config.army.lateWave ? max(grown, config.army.lateCapacity) : grown
    }
    /// Open roads always come first in `LaneConfig.roads`.
    var openRoads: ArraySlice<Road> { config.lane.roads.prefix { $0.villageLevel <= villageLevel } }
    var score: Int { killScore + Int(elapsed * config.economy.pointsPerSecond) }

    /// Advances the run. `move` is a ground direction with a length of 0...1.
    func step(_ dt: Double, move: Vec2) {
        guard !isOver, dt > 0 else { return }
        elapsed += dt
        updateWave()
        // The input goes to the farmer or to the controlled soldier, never to both.
        controlInput = controlledID == nil ? .zero : move
        updateHero(dt, move: controlledID == nil ? move : farmerMove())
        updateField(dt)
        updateHelper(dt)
        updateStation(dt)
        updateVillage()
        updateLoot(dt)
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
            if current > 1 { startFever() }
            if current % config.boss.everyWaves == 0 { summonBoss() }
            expandField()
            if skinTier != oldTier {
                trainSoldiers()
                emit(.skinsUpgraded(tier: skinTier))
            }
            if helper == nil, current >= config.helper.firstWave { hireHelper() }
            if current == config.army.lateWave { emit(.armyGrown) }
            let milestone = config.gems.wavesPerMilestone
            if current > 1, (current - 1) % milestone == 0 { emit(.gemsEarned(config.gems.gemsPerMilestone)) }
        }
        if !hasReachedPeak, curve.crowding(wave: wave) >= 1 {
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

    /// Grows the village once enough bundles were delivered. Higher levels open more roads.
    private func updateVillage() {
        let level = config.village.deliveries.filter { $0 <= delivered }.count
        guard level > villageLevel else { return }
        let roads = openRoads.count
        let spots = config.towers.spots.filter { $0.villageLevel > villageLevel && $0.villageLevel <= level }
        towers += spots.map { Tower(position: $0.position) }
        villageLevel = level
        emit(.villageGrown(level: level))
        if openRoads.count > roads { emit(.roadOpened) }
    }

    /// Goes on after the castle fell: repairs it, sends help and clears its surroundings.
    func continueRun() {
        guard canContinue else { return }
        continues += 1
        isOver = false
        castleHP = 0
        sweepEnemies()
        apply(config.lastStand.continueReward)
        emit(.runContinued)
    }

    var canContinue: Bool { isOver && continues < config.lastStand.continuesPerRun }

    private func updateRecord() {
        guard !hasBeatenBest, bestToBeat > 0, score > bestToBeat else { return }
        hasBeatenBest = true
        emit(.bestBeaten)
    }
}

#if DEBUG
extension GameSimulation {
    /// Jumps ahead so automated builds can take pictures of later stages.
    func prepareDemo(wave: Int, castle: Int, village: Int) {
        elapsed = Double(max(wave, 1) - 1) * config.difficulty.waveSeconds
        castleLevel = min(max(castle, 1), config.castle.maxLevel)
        castleHP = castleMaxHP
        if village > 0 { delivered = config.village.deliveries[min(village, config.village.deliveries.count) - 1] }
        updateVillage()
        updateWave()
        guard wave > 1 else { return }
        // The full army a player would have by now, already in place.
        let mix = [UnitKind.guardian, .archer, .militia, .alchemist, .archer, .healer]
        while units.count < armyCapacity { spawnUnit(mix[units.count % mix.count]) }
        for unit in units { unit.position = rallyPoint(for: unit) }
        coins += 500
        // Keeps only the boss, so earlier messages don't cover the pictures.
        events.removeAll { event in
            if case .bossSummoned = event { return false }
            return true
        }
    }
}
#endif
