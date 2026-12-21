import Foundation

/// The complete state and rules of one run. No SpriteKit here: the scene reads this and draws it.
/// A replay simply creates a new instance, so nothing can leak from one run to the next.
final class GameSimulation {
    let config: GameConfig
    let curve: DifficultyCurve
    /// Session best when this run started. The run is chasing this number.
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
    /// Seconds until each cell is ripe. Zero means ready to cut.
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

    init(config: GameConfig, bestToBeat: Int) {
        self.config = config
        self.bestToBeat = bestToBeat
        curve = DifficultyCurve(config: config.difficulty)
        coins = config.economy.startingCoins
        heroPosition = config.heroStart
        cellGrowth = Array(repeating: 0, count: config.field.columns * config.field.rows)
        castleHP = config.castle.maxHP
        spawnCooldown = config.difficulty.firstSpawnDelay
    }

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
        updateSpawning(dt)
        updateCombat(dt)
        updateRecord()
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
            wave = current
            emit(.waveStarted(current))
        }
        if !hasReachedPeak, difficulty >= 1 {
            hasReachedPeak = true
            emit(.peakReached)
        }
    }

    private func updateRecord() {
        guard !hasBeatenBest, bestToBeat > 0, score > bestToBeat else { return }
        hasBeatenBest = true
        emit(.bestBeaten)
    }
}
