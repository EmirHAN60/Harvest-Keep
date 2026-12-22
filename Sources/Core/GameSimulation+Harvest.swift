import Foundation

extension GameSimulation {
    var carryCap: Int { config.field.stages[fieldStage].carryCap }
    var isStackFull: Bool { carried >= carryCap }

    /// Side length of the open field, in tiles.
    var fieldSide: Double { Double(config.field.stages[fieldStage].size) * config.field.cellSize }

    /// Front corner of the area the hero can walk in. Moves outwards as the field grows.
    var walkableMax: Vec2 {
        let reach = fieldSide + config.field.margin
        return config.field.origin + Vec2(reach, reach)
    }

    func isOpen(_ cell: Int) -> Bool {
        let size = config.field.stages[fieldStage].size
        return cell % config.field.gridSize < size && cell / config.field.gridSize < size
    }

    var isHeroInDropZone: Bool { isInDropZone(heroPosition) }

    func isInDropZone(_ point: Vec2) -> Bool {
        let offset = point - config.station.dropZoneCenter
        let half = config.station.dropZoneHalfSize
        return abs(offset.x) <= half && abs(offset.y) <= half
    }

    func cellCenter(_ cell: Int) -> Vec2 {
        let field = config.field
        return field.origin + Vec2(
            (Double(cell % field.gridSize) + 0.5) * field.cellSize,
            (Double(cell / field.gridSize) + 0.5) * field.cellSize
        )
    }

    func updateHero(_ dt: Double, move: Vec2) {
        let strength = min(move.length, 1)
        heroVelocity = move.normalized * (strength * config.hero.moveSpeed)
        heroPosition = farmerPosition(after: heroPosition + heroVelocity * dt)
    }

    /// Keeps a farmer inside the yard and out of buildings.
    func farmerPosition(after step: Vec2) -> Vec2 {
        var next = step
        next.x = next.x.clamped(to: config.walkableMin.x...walkableMax.x)
        next.y = next.y.clamped(to: config.walkableMin.y...walkableMax.y)
        next = pushedOut(next, of: config.castle.position, radius: config.castle.radius + config.hero.radius)
        next = pushedOut(next, of: config.station.machinePosition, radius: config.station.machineRadius + config.hero.radius)
        for tower in towers {
            next = pushedOut(next, of: tower.position, radius: config.towers.radius + config.hero.radius)
        }
        return next
    }

    func updateField(_ dt: Double) {
        for cell in cellGrowth.indices where cellGrowth[cell] > 0 {
            cellGrowth[cell] = max(0, cellGrowth[cell] - dt)
        }
        swingCooldown = max(0, swingCooldown - dt)
        guard swingCooldown == 0, !isStackFull else { return }

        let reach = ripeCells(near: heroPosition)
        guard !reach.isEmpty else { return }
        swingCooldown = config.hero.swingInterval / (farmerSpeed * (feverRemaining > 0 ? config.loot.feverHarvestSpeed : 1))
        for cell in reach.prefix(config.hero.cellsPerSwing) where !isStackFull {
            cut(cell)
        }
    }

    func updateStation(_ dt: Double) {
        dropCooldown = max(0, dropCooldown - dt)
        if isHeroInDropZone, carried > 0, dropCooldown == 0 {
            carried -= 1
            stationQueue += 1
            delivered += 1
            dropCooldown = config.station.dropInterval / farmerSpeed
            emit(.bundleDelivered)
        }

        processCooldown = max(0, processCooldown - dt)
        if stationQueue > 0, processCooldown == 0 {
            stationQueue -= 1
            processCooldown = config.station.processInterval
            let earned = config.station.coinsPerBundle * coinMultiplier
            coins += earned
            emit(.coinsEarned(amount: earned, position: config.station.machinePosition))
        }
    }

    /// Starts when a wave ends: loose coins fly to the hero and harvesting speeds up.
    func startFever() {
        feverRemaining = config.loot.feverSeconds
        for index in looseCoins.indices { looseCoins[index].isPulled = true }
        emit(.feverStarted)
    }

    func dropCoin(_ value: Int, at position: Vec2) {
        guard looseCoins.count < config.loot.maxOnGround else { return collect(value, at: position) }
        looseCoins.append(LooseCoin(id: nextID(), value: value, position: position))
    }

    func updateLoot(_ dt: Double) {
        feverRemaining = max(0, feverRemaining - dt)
        var remaining: [LooseCoin] = []
        for var coin in looseCoins {
            let offset = heroPosition - coin.position
            let stride = config.loot.pullSpeed * dt
            if offset.length <= max(stride, coin.isPulled ? 0.3 : config.loot.pickupRadius) {
                collect(coin.value, at: coin.position)
                continue
            }
            if coin.isPulled { coin.position += offset.normalized * stride }
            remaining.append(coin)
        }
        looseCoins = remaining
    }

    private func collect(_ value: Int, at position: Vec2) {
        coins += value
        emit(.coinsEarned(amount: value, position: position))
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
    func ripeCells(near point: Vec2) -> [Int] {
        let field = config.field
        let size = field.stages[fieldStage].size
        let radius = config.hero.harvestRadius
        let local = point - field.origin
        let firstColumn = max(0, Int(((local.x - radius) / field.cellSize).rounded(.down)))
        let lastColumn = min(size - 1, Int(((local.x + radius) / field.cellSize).rounded(.down)))
        let firstRow = max(0, Int(((local.y - radius) / field.cellSize).rounded(.down)))
        let lastRow = min(size - 1, Int(((local.y + radius) / field.cellSize).rounded(.down)))
        guard firstColumn <= lastColumn, firstRow <= lastRow else { return [] }

        var found: [(cell: Int, distance: Double)] = []
        for row in firstRow...lastRow {
            for column in firstColumn...lastColumn {
                let cell = row * field.gridSize + column
                guard cellGrowth[cell] == 0 else { continue }
                let distance = cellCenter(cell).distance(to: point)
                if distance <= radius { found.append((cell, distance)) }
            }
        }
        return found.sorted { $0.distance < $1.distance }.map(\.cell)
    }

    func pushedOut(_ point: Vec2, of center: Vec2, radius: Double) -> Vec2 {
        let offset = point - center
        guard offset.length < radius else { return point }
        let direction = offset.length > 0.001 ? offset.normalized : Vec2(1, 0)
        return center + direction * radius
    }
}
