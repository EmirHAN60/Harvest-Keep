import Foundation

extension GameSimulation {
    var isStackFull: Bool { carried >= config.hero.carryCap }

    var isHeroInDropZone: Bool {
        let offset = heroPosition - config.station.dropZoneCenter
        let half = config.station.dropZoneHalfSize
        return abs(offset.x) <= half && abs(offset.y) <= half
    }

    func cellCenter(_ cell: Int) -> Vec2 {
        let field = config.field
        return field.origin + Vec2(
            (Double(cell % field.columns) + 0.5) * field.cellSize,
            (Double(cell / field.columns) + 0.5) * field.cellSize
        )
    }

    func updateHero(_ dt: Double, move: Vec2) {
        let strength = min(move.length, 1)
        heroVelocity = move.normalized * (strength * config.hero.moveSpeed)
        var next = heroPosition + heroVelocity * dt
        next.x = next.x.clamped(to: config.walkableMin.x...config.walkableMax.x)
        next.y = next.y.clamped(to: config.walkableMin.y...config.walkableMax.y)
        next = pushedOut(next, of: config.castle.position, radius: config.castle.radius + config.hero.radius)
        next = pushedOut(next, of: config.station.machinePosition, radius: config.station.machineRadius + config.hero.radius)
        heroPosition = next
    }

    func updateField(_ dt: Double) {
        for cell in cellGrowth.indices where cellGrowth[cell] > 0 {
            cellGrowth[cell] = max(0, cellGrowth[cell] - dt)
        }
        swingCooldown = max(0, swingCooldown - dt)
        guard swingCooldown == 0, !isStackFull else { return }

        let reach = ripeCellsInReach()
        guard !reach.isEmpty else { return }
        swingCooldown = config.hero.swingInterval
        for cell in reach.prefix(config.hero.cellsPerSwing) where !isStackFull {
            cut(cell)
        }
    }

    func updateStation(_ dt: Double) {
        dropCooldown = max(0, dropCooldown - dt)
        if isHeroInDropZone, carried > 0, dropCooldown == 0 {
            carried -= 1
            stationQueue += 1
            dropCooldown = config.station.dropInterval
            emit(.bundleDelivered)
        }

        processCooldown = max(0, processCooldown - dt)
        if stationQueue > 0, processCooldown == 0 {
            stationQueue -= 1
            processCooldown = config.station.processInterval
            coins += config.station.coinsPerBundle
            emit(.coinsEarned(amount: config.station.coinsPerBundle, position: config.station.machinePosition))
        }
    }

    private func cut(_ cell: Int) {
        cellGrowth[cell] = config.field.regrowSeconds
        emit(.cropCut(cell: cell, position: cellCenter(cell)))
        looseCrops += 1
        guard looseCrops >= config.field.cropsPerBundle else { return }
        looseCrops = 0
        carried += 1
        emit(.bundleGained)
        if isStackFull { emit(.stackFilled) }
    }

    /// Ripe cells within the sickle's reach, nearest first.
    private func ripeCellsInReach() -> [Int] {
        let field = config.field
        let radius = config.hero.harvestRadius
        let local = heroPosition - field.origin
        let firstColumn = max(0, Int(((local.x - radius) / field.cellSize).rounded(.down)))
        let lastColumn = min(field.columns - 1, Int(((local.x + radius) / field.cellSize).rounded(.down)))
        let firstRow = max(0, Int(((local.y - radius) / field.cellSize).rounded(.down)))
        let lastRow = min(field.rows - 1, Int(((local.y + radius) / field.cellSize).rounded(.down)))
        guard firstColumn <= lastColumn, firstRow <= lastRow else { return [] }

        var found: [(cell: Int, distance: Double)] = []
        for row in firstRow...lastRow {
            for column in firstColumn...lastColumn {
                let cell = row * field.columns + column
                guard cellGrowth[cell] == 0 else { continue }
                let distance = cellCenter(cell).distance(to: heroPosition)
                if distance <= radius { found.append((cell, distance)) }
            }
        }
        return found.sorted { $0.distance < $1.distance }.map(\.cell)
    }

    private func pushedOut(_ point: Vec2, of center: Vec2, radius: Double) -> Vec2 {
        let offset = point - center
        guard offset.length < radius else { return point }
        let direction = offset.length > 0.001 ? offset.normalized : Vec2(1, 0)
        return center + direction * radius
    }
}
