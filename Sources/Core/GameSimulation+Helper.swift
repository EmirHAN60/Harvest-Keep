import Foundation

/// The second farmer. Cuts wheat, carries it to the machine and starts again, all without the player.
extension GameSimulation {
    func hireHelper() {
        // Starts in the middle of the field.
        helper = Helper(position: config.field.origin + Vec2(fieldSide / 2, fieldSide / 2))
        emit(.helperArrived)
    }

    func updateHelper(_ dt: Double) {
        guard var worker = helper else { return }
        let speed = config.helper.speed
        worker.velocity = helperDirection(&worker) * (config.hero.moveSpeed * speed)
        worker.position = farmerPosition(after: worker.position + worker.velocity * dt)

        worker.swingCooldown = max(0, worker.swingCooldown - dt)
        if worker.swingCooldown == 0, worker.carried < config.helper.carryCap {
            let cells = ripeCells(near: worker.position).prefix(config.hero.cellsPerSwing)
            if !cells.isEmpty { worker.swingCooldown = config.hero.swingInterval / speed }
            for cell in cells {
                cellGrowth[cell] = config.field.regrowSeconds
                worker.looseCrops += 1
                emit(.helperCut(position: cellCenter(cell)))
            }
            worker.carried = min(config.helper.carryCap, worker.carried + worker.looseCrops / config.field.cropsPerBundle)
            worker.looseCrops %= config.field.cropsPerBundle
        }

        worker.dropCooldown = max(0, worker.dropCooldown - dt)
        if worker.carried > 0, worker.dropCooldown == 0, isInDropZone(worker.position) {
            worker.carried -= 1
            worker.dropCooldown = config.station.dropInterval / speed
            stationQueue += 1
            delivered += 1
        }
        helper = worker
    }

    /// To the machine with a full stack, otherwise to the nearest ripe wheat.
    private func helperDirection(_ worker: inout Helper) -> Vec2 {
        if worker.carried >= config.helper.carryCap { worker.isDelivering = true }
        if worker.carried == 0 { worker.isDelivering = false }
        if !worker.isDelivering {
            if let wheat = nearestRipeCell(to: worker.position) { return (wheat - worker.position).normalized }
            worker.isDelivering = worker.carried > 0
        }
        guard worker.isDelivering, !isInDropZone(worker.position) else { return .zero }
        return (config.station.dropZoneCenter - worker.position).normalized
    }
}
