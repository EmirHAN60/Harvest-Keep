import Foundation

/// Playing as one soldier while the farmer keeps working alone.
extension GameSimulation {
    var controlledUnit: Fighter? { controlledID.flatMap { id in units.first { $0.id == id && $0.isAlive } } }

    /// Working speed of the farmer. Slower while nobody steers them.
    var farmerSpeed: Double { controlledID == nil ? 1 : config.control.farmerSpeed }

    func takeControl(of id: Int) {
        guard !isOver, id != controlledID, units.contains(where: { $0.id == id && $0.isAlive }) else { return }
        controlledID = id
        isFarmerDelivering = isStackFull
        emit(.controlChanged)
    }

    /// Returns to the farmer. Safe to call at any time.
    func releaseControl() {
        guard controlledID != nil else { return }
        controlledID = nil
        controlInput = .zero
        emit(.controlChanged)
    }

    /// Where the farmer walks alone: to the nearest ripe wheat, and to the machine with a full stack.
    func farmerMove() -> Vec2 {
        if isStackFull { isFarmerDelivering = true }
        if carried == 0 { isFarmerDelivering = false }
        if isFarmerDelivering {
            guard !isHeroInDropZone else { return .zero }
            return (config.station.dropZoneCenter - heroPosition).normalized * farmerSpeed
        }
        guard let wheat = nearestRipeCell(to: heroPosition) else {
            // Nothing is ripe, so sells what is already cut.
            isFarmerDelivering = carried > 0
            return .zero
        }
        return (wheat - heroPosition).normalized * farmerSpeed
    }

    func nearestRipeCell(to point: Vec2) -> Vec2? {
        var nearest: Vec2?
        var shortest = Double.infinity
        for cell in cellGrowth.indices where cellGrowth[cell] == 0 {
            let center = cellCenter(cell), distance = center.distance(to: point)
            if distance < shortest { (nearest, shortest) = (center, distance) }
        }
        return nearest
    }

    /// Follows the joystick and strikes whatever is in reach, even while walking.
    func updateControlled(_ unit: Fighter, _ dt: Double) {
        let control = config.control
        unit.attackCooldown = max(0, unit.attackCooldown - dt * alliedAttackSpeed * control.attackSpeed)
        unit.velocity = controlInput * (unit.stats.moveSpeed * control.moveSpeed)
        let step = unit.velocity * dt
        // Slides along the edge instead of stopping there.
        for option in [step, Vec2(step.x, 0), Vec2(0, step.y)] where canStand(at: unit.position + option) {
            unit.position += option
            break
        }
        unit.position = pushedOut(unit.position, of: config.castle.position, radius: config.castle.radius + unit.stats.radius)
        unit.position = pushedOut(unit.position, of: config.station.machinePosition, radius: config.station.machineRadius + unit.stats.radius)

        let reach = unit.stats.range * control.reach
        if unit.stats.healing > 0 {
            let wounded = units.filter { $0.id != unit.id && $0.isAlive && $0.hp < $0.stats.maxHP }
            if let friend = nearest(to: unit.position, in: wounded), friend.position.distance(to: unit.position) <= reach {
                heal(friend, by: unit)
            }
        } else if let target = nearest(to: unit.position, in: enemies.filter(\.canBeHit)),
                  target.position.distance(to: unit.position) <= reach + target.stats.radius {
            attack(from: unit, target)
        }
    }

    /// Soldiers can go anywhere in the yard and some way up every open road.
    private func canStand(at point: Vec2) -> Bool {
        let low = config.walkableMin, high = walkableMax
        if point.x >= low.x, point.y >= low.y, point.x <= high.x, point.y <= high.y { return true }
        return openRoads.contains { $0.covers(point, margin: 0.4) && $0.along(point) <= config.army.attackRadius }
    }
}
