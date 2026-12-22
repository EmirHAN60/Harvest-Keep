import Foundation

extension GameSimulation {
    var castleMaxHP: Double { config.castle.maxHP + Double(castleLevel - 1) * config.castle.hpPerLevel }
    var castleDamage: Double { config.castle.damage * pow(config.castle.damageGrowthPerLevel, Double(castleLevel - 1)) }

    // MARK: Spawning

    func spawnUnit(_ kind: UnitKind) {
        let taken = Set(units.map(\.homeSlot))
        // Gem reinforcements may exceed the army limit, so look past it for a free spot.
        let slot = (0...units.count).first { !taken.contains($0) } ?? 0
        let gate = config.castle.position + Vec2(config.castle.radius + 0.3, 0)
        units.append(Fighter(id: nextID(), kind: .unit(kind), stats: config.unit(kind).stats,
                             homeSlot: slot, laneOffset: 0, skinTier: skinTier, position: gate))
        emit(.unitSpawned(position: gate))
    }

    func updateSpawning(_ dt: Double) {
        spawnCooldown -= dt
        guard spawnCooldown <= 0 else { return }
        let level = difficulty
        spawnCooldown += curve.spawnInterval(level: level)
        guard enemies.count < config.lane.maxEnemiesAlive else { return }

        let kind = randomEnemyKind(level: level)
        var stats = config.enemy(kind).stats
        stats.maxHP *= curve.hpMultiplier(level: level)
        stats.damage *= curve.damageMultiplier(level: level)
        let offset = Double.random(in: -config.lane.halfWidth...config.lane.halfWidth)
        enemies.append(Fighter(id: nextID(), kind: .enemy(kind), stats: stats, homeSlot: 0, laneOffset: offset, skinTier: skinTier,
                               position: config.lane.spawnPoint + config.lane.sideways * offset))
    }

    private func randomEnemyKind(level: Double) -> EnemyKind {
        let pool = EnemyKind.allCases.filter { config.enemy($0).unlockLevel <= level }
        var roll = Double.random(in: 0..<max(pool.reduce(0) { $0 + config.enemy($1).spawnWeight }, 0.001))
        for kind in pool {
            roll -= config.enemy(kind).spawnWeight
            if roll < 0 { return kind }
        }
        return .raider
    }

    // MARK: Fighting

    func updateCombat(_ dt: Double) {
        for unit in units { updateUnit(unit, dt) }
        for enemy in enemies where enemy.isAlive {
            if isActive(.frost) { enemy.velocity = .zero } else { updateEnemy(enemy, dt) }
        }
        updateCastleTower(dt)
        updateProjectiles(dt)
        removeDead()
        separate(units)
        separate(enemies)
    }

    private func updateUnit(_ unit: Fighter, _ dt: Double) {
        unit.attackCooldown = max(0, unit.attackCooldown - dt * alliedAttackSpeed)
        let threats = enemies.filter {
            $0.isAlive && $0.position.distance(to: config.lane.endPoint) <= config.army.guardRadius
        }
        guard let target = nearest(to: unit.position, in: threats) else {
            walk(unit, to: rallyPoint(for: unit), stopAt: 0.12, dt)
            return
        }
        let isInRange = unit.position.distance(to: target.position) <= unit.stats.range + target.stats.radius
        if isInRange {
            unit.velocity = .zero
            attack(from: unit, target)
        } else if unit.stats.projectileSpeed != nil {
            walk(unit, to: rallyPoint(for: unit), stopAt: 0.12, dt)
        } else {
            walk(unit, to: target.position, stopAt: 0.1, dt)
        }
    }

    private func updateEnemy(_ enemy: Fighter, _ dt: Double) {
        enemy.attackCooldown = max(0, enemy.attackCooldown - dt)
        if let target = nearest(to: enemy.position, in: units.filter(\.isAlive)),
           enemy.position.distance(to: target.position) <= config.lane.enemyAggroRadius {
            if enemy.position.distance(to: target.position) <= enemy.stats.range + target.stats.radius {
                enemy.velocity = .zero
                attack(from: enemy, target)
            } else {
                walk(enemy, to: target.position, stopAt: 0.1, dt)
            }
            return
        }

        let lane = config.lane
        let fromEnd = enemy.position - lane.endPoint
        if fromEnd.x * lane.outward.x + fromEnd.y * lane.outward.y > lane.turnDistance {
            walk(enemy, to: lane.endPoint + lane.sideways * enemy.laneOffset, stopAt: 0.1, dt)
            return
        }

        let castle = config.castle
        if enemy.position.distance(to: castle.position) <= castle.radius + enemy.stats.range {
            enemy.velocity = .zero
            guard enemy.attackCooldown == 0 else { return }
            enemy.attackCooldown = enemy.stats.attackInterval
            let impact = castle.position + (enemy.position - castle.position).normalized * castle.radius
            if isActive(.shield) {
                emit(.shieldBlocked(position: impact))
            } else {
                castleHP -= enemy.stats.damage
                emit(.castleHit(position: impact))
            }
        } else {
            // Spreads the attackers along the castle's gate wall.
            walk(enemy, to: castle.position + lane.outward * (enemy.laneOffset * 0.6 - 0.6), stopAt: 0.1, dt)
        }
    }

    private func updateCastleTower(_ dt: Double) {
        castleCooldown = max(0, castleCooldown - dt * alliedAttackSpeed)
        let castle = config.castle
        guard castleCooldown == 0,
              let target = nearest(to: castle.position, in: enemies.filter(\.isAlive)),
              target.position.distance(to: castle.position) <= castle.range else { return }
        castleCooldown = castle.attackInterval
        launch(from: castle.position, height: 100, at: target, damage: castleDamage, speed: castle.projectileSpeed)
        emit(.castleShot)
    }

    private func attack(from attacker: Fighter, _ target: Fighter) {
        guard attacker.attackCooldown == 0 else { return }
        attacker.attackCooldown = attacker.stats.attackInterval
        if let speed = attacker.stats.projectileSpeed {
            launch(from: attacker.position, height: 22, at: target, damage: attacker.stats.damage, speed: speed)
        } else {
            hurt(target, by: attacker.stats.damage)
        }
    }

    private func launch(from origin: Vec2, height: Double, at target: Fighter, damage: Double, speed: Double) {
        projectiles.append(Projectile(id: nextID(), origin: origin, originHeight: height, targetID: target.id,
                                      damage: damage, speed: speed, position: origin,
                                      lastKnownTarget: target.position))
    }

    private func updateProjectiles(_ dt: Double) {
        var inFlight: [Projectile] = []
        for var projectile in projectiles {
            let target = enemies.first { $0.id == projectile.targetID && $0.isAlive }
            if let target { projectile.lastKnownTarget = target.position }
            let offset = projectile.lastKnownTarget - projectile.position
            let stride = projectile.speed * dt
            if offset.length <= stride + 0.15 {
                if let target { hurt(target, by: projectile.damage) }
            } else {
                projectile.position += offset.normalized * stride
                inFlight.append(projectile)
            }
        }
        projectiles = inFlight
    }

    func hurt(_ target: Fighter, by damage: Double) {
        guard target.isAlive else { return }
        target.hp -= damage
        emit(.fighterHit(id: target.id, position: target.position))
        guard !target.isAlive else { return }
        emit(.fighterDied(id: target.id, kind: target.kind, position: target.position))
        if case .enemy(let kind) = target.kind {
            let reward = config.enemy(kind)
            killScore += reward.score
            let earned = reward.bounty * coinMultiplier
            coins += earned
            emit(.coinsEarned(amount: earned, position: target.position))
        }
    }

    private func removeDead() {
        units.removeAll { !$0.isAlive }
        enemies.removeAll { !$0.isAlive }
    }

    // MARK: Movement

    private func rallyPoint(for unit: Fighter) -> Vec2 {
        guard case .unit(let kind) = unit.kind else { return unit.position }
        let army = config.army
        let column = unit.homeSlot % army.slotsPerRow
        let row = unit.homeSlot / army.slotsPerRow
        let side = (Double(column) - Double(army.slotsPerRow - 1) / 2) * army.slotSpacing
        let distance = config.unit(kind).rallyDistance + Double(row) * 0.35
        return config.lane.endPoint + config.lane.outward * distance + config.lane.sideways * side
    }

    private func walk(_ fighter: Fighter, to destination: Vec2, stopAt tolerance: Double, _ dt: Double) {
        let offset = destination - fighter.position
        guard offset.length > tolerance else {
            fighter.velocity = .zero
            return
        }
        fighter.velocity = offset.normalized * fighter.stats.moveSpeed
        fighter.position += offset.normalized * min(offset.length, fighter.stats.moveSpeed * dt)
    }

    private func nearest(to point: Vec2, in fighters: [Fighter]) -> Fighter? {
        fighters.min { $0.position.distance(to: point) < $1.position.distance(to: point) }
    }

    /// Keeps bodies on the same team from standing inside each other.
    private func separate(_ group: [Fighter]) {
        for i in group.indices {
            for j in group.indices where j > i {
                let a = group[i], b = group[j]
                let offset = b.position - a.position
                let gap = a.stats.radius + b.stats.radius
                guard offset.length < gap else { continue }
                let direction = offset.length > 0.001 ? offset.normalized : config.lane.sideways
                let push = direction * ((gap - offset.length) * 0.25)
                a.position = a.position - push
                b.position += push
            }
        }
    }
}
