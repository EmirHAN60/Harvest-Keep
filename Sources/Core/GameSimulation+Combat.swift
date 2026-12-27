import Foundation

extension GameSimulation {
    var castleMaxHP: Double { config.castle.maxHP + Double(castleLevel - 1) * config.castle.hpPerLevel }
    var castleDamage: Double { config.castle.damage * pow(config.castle.damageGrowthPerLevel, Double(castleLevel - 1)) }

    /// Soldiers get stronger with every new look.
    private func soldierStats(_ kind: UnitKind) -> FighterStats {
        var stats = config.unit(kind).stats
        let growth = 1 + Double(skinTier) * config.skins.strengthPerTier
        stats.maxHP *= growth
        stats.damage *= growth
        stats.healing *= growth
        return stats
    }

    /// Gives living soldiers the look and strength of the new tier. They keep their share of health.
    func trainSoldiers() {
        for unit in units {
            guard case .unit(let kind) = unit.kind else { continue }
            let stats = soldierStats(kind)
            unit.hp *= stats.maxHP / unit.stats.maxHP
            unit.stats = stats
            unit.skinTier = skinTier
        }
    }

    // MARK: Spawning

    func spawnUnit(_ kind: UnitKind) {
        let taken = Set(units.map(\.homeSlot))
        // Gem reinforcements may exceed the army limit, so look past it for a free spot.
        let slot = (0...units.count).first { !taken.contains($0) } ?? 0
        let gate = config.castle.gate
        units.append(Fighter(id: nextID(), kind: .unit(kind), stats: soldierStats(kind),
                             homeSlot: slot, laneOffset: 0, skinTier: skinTier, position: gate))
        emit(.unitSpawned(position: gate))
    }

    func updateSpawning(_ dt: Double) {
        spawnCooldown -= dt
        guard spawnCooldown <= 0, curve.isSpawning(at: elapsed) else { return }
        // Starts from zero after a break, so missed arrivals don't come all at once.
        spawnCooldown = max(spawnCooldown, 0) + curve.spawnInterval(wave: wave)
        guard enemies.count < config.lane.maxEnemiesAlive else { return }

        let kind = randomEnemyKind()
        let stats = curve.scaled(config.enemy(kind).stats, wave: wave)
        // More roads split the same number of enemies, they don't add any.
        let index = Int.random(in: 0..<openRoads.count)
        let road = config.lane.roads[index]
        let offset = Double.random(in: -road.halfWidth...road.halfWidth)
        enemies.append(Fighter(id: nextID(), kind: .enemy(kind), stats: stats, homeSlot: 0, laneOffset: offset, road: index,
                               skinTier: skinTier, position: road.spawnPoint + road.sideways * offset))
    }

    /// The boss appears on the main road, close enough to be seen.
    func summonBoss() {
        let road = config.lane.main
        let position = road.endPoint + road.outward * config.boss.distance
        let stats = curve.scaledBoss(config.enemy(.boss).stats, wave: wave, number: wave / config.boss.everyWaves)
        let boss = Fighter(id: nextID(), kind: .enemy(.boss), stats: stats, homeSlot: 0, laneOffset: 0, skinTier: skinTier, position: position)
        boss.summonRemaining = config.boss.summonSeconds
        enemies.append(boss)
        emit(.bossSummoned(position: position))
    }

    /// Clears the surroundings of the castle after a continue. Bosses are only pushed back.
    func sweepEnemies() {
        let main = config.lane.main
        for enemy in enemies where enemy.isAlive && isNearRoadEnd(enemy.position, within: config.army.attackRadius) {
            if enemy.kind == .enemy(.boss) {
                enemy.position = main.endPoint + main.outward * config.boss.distance
            } else {
                enemy.hp = 0
                emit(.fighterDied(id: enemy.id, kind: enemy.kind, position: enemy.position))
            }
        }
        removeDead()
    }

    private func randomEnemyKind() -> EnemyKind {
        let pool = EnemyKind.allCases.filter { config.enemy($0).spawnWeight > 0 && config.enemy($0).unlockWave <= wave }
        var roll = Double.random(in: 0..<max(pool.reduce(0) { $0 + config.enemy($1).spawnWeight }, 0.001))
        for kind in pool {
            roll -= config.enemy(kind).spawnWeight
            if roll < 0 { return kind }
        }
        return .raider
    }

    // MARK: Fighting

    func updateCombat(_ dt: Double) {
        for unit in units {
            if unit.id == controlledID { updateControlled(unit, dt) } else { updateUnit(unit, dt) }
        }
        for enemy in enemies where enemy.isAlive {
            if enemy.summonRemaining > 0 {
                enemy.summonRemaining -= dt
            } else if isActive(.frost) {
                enemy.velocity = .zero
            } else {
                updateEnemy(enemy, dt)
            }
        }
        updateCastleTower(dt)
        updateTowers(dt)
        updateProjectiles(dt)
        removeDead()
        separate(units)
        separate(enemies)
    }

    private func updateUnit(_ unit: Fighter, _ dt: Double) {
        unit.attackCooldown = max(0, unit.attackCooldown - dt * alliedAttackSpeed)
        guard unit.stats.healing == 0 else { return updateHealer(unit, dt) }
        let radius = stance == .attack ? config.army.attackRadius : config.army.guardRadius
        let threats = enemies.filter { $0.canBeHit && isNearRoadEnd($0.position, within: radius) }
        guard let target = nearest(to: unit.position, in: threats) else {
            walk(unit, to: rallyPoint(for: unit), stopAt: 0.12, dt)
            return
        }
        let reach = visibleReach(of: unit, unit.stats.range + target.stats.radius)
        if unit.position.distance(to: target.position) <= reach {
            unit.velocity = .zero
            attack(from: unit, target)
        } else {
            walk(unit, to: target.position, stopAt: 0.1, dt)
        }
    }

    /// Soldiers behind the castle can't be seen, so they walk on until they stand in the open or right next to their target.
    private func visibleReach(of unit: Fighter, _ reach: Double) -> Double {
        let castle = config.castle
        let offset = unit.position - castle.position
        let across = abs(offset.x - offset.y), behind = -(offset.x + offset.y)
        let isHidden = across < castle.hiddenWidth && behind > 0 && behind < castle.hiddenDepth
        return isHidden ? min(reach, 1) : reach
    }

    /// Healers walk to the nearest wounded friend and never fight.
    private func updateHealer(_ healer: Fighter, _ dt: Double) {
        let wounded = units.filter { $0.id != healer.id && $0.isAlive && $0.hp < $0.stats.maxHP }
        guard let friend = nearest(to: healer.position, in: wounded) else {
            walk(healer, to: rallyPoint(for: healer), stopAt: 0.12, dt)
            return
        }
        guard healer.position.distance(to: friend.position) <= visibleReach(of: healer, healer.stats.range) else {
            walk(healer, to: friend.position, stopAt: 0.1, dt)
            return
        }
        healer.velocity = .zero
        heal(friend, by: healer)
    }

    func heal(_ friend: Fighter, by healer: Fighter) {
        guard healer.attackCooldown == 0 else { return }
        healer.attackCooldown = healer.stats.attackInterval
        let amount = min(healer.stats.healing, friend.stats.maxHP - friend.hp)
        friend.hp += amount
        emit(.fighterHealed(id: friend.id, position: friend.position, amount: Int(amount.rounded(.up))))
    }

    private func isRaidingCastle(_ enemy: Fighter) -> Bool {
        guard case .enemy(let kind) = enemy.kind else { return false }
        return config.enemy(kind).isRaidingCastle
    }

    private func updateEnemy(_ enemy: Fighter, _ dt: Double) {
        enemy.attackCooldown = max(0, enemy.attackCooldown - dt)
        // Raiders of the castle run past the soldiers.
        let isRaider = isRaidingCastle(enemy)
        if !isRaider, let target = nearest(to: enemy.position, in: units.filter(\.isAlive)),
           enemy.position.distance(to: target.position) <= config.lane.enemyAggroRadius {
            if enemy.position.distance(to: target.position) <= enemy.stats.range + target.stats.radius {
                enemy.velocity = .zero
                attack(from: enemy, target)
            } else {
                walk(enemy, to: target.position, stopAt: 0.1, dt)
            }
            return
        }

        let road = config.lane.roads[enemy.road]
        if road.along(enemy.position) > config.lane.turnDistance {
            walk(enemy, to: road.endPoint + road.outward * (config.lane.turnDistance - 0.2) + road.sideways * enemy.laneOffset, stopAt: 0.1, dt)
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
                if isRaider {
                    // They burn out on their only hit, without a reward for the player.
                    enemy.hp = 0
                    emit(.fighterDied(id: enemy.id, kind: enemy.kind, position: enemy.position))
                }
                emit(.castleHit(position: impact))
            }
        } else {
            // Spreads the attackers along the castle's gate wall.
            walk(enemy, to: castle.gate + Vec2(0, enemy.laneOffset * 0.6), stopAt: 0.1, dt)
        }
    }

    private func updateCastleTower(_ dt: Double) {
        castleCooldown = max(0, castleCooldown - dt * alliedAttackSpeed)
        let castle = config.castle
        guard castleCooldown == 0,
              let target = nearest(to: castle.position, in: enemies.filter(\.canBeHit)),
              target.position.distance(to: castle.position) <= castle.range else { return }
        castleCooldown = castle.attackInterval
        launch(from: castle.position, height: 100, at: target, damage: castleDamage, isCritical: false, speed: castle.projectileSpeed)
        emit(.castleShot)
    }

    /// Damage of one tower arrow with the current look.
    var towerDamage: Double { config.towers.damage * (1 + Double(skinTier) * config.towers.damagePerTier) }

    /// Seconds between two arrows of one tower with the current look.
    var towerInterval: Double { config.towers.attackInterval * pow(config.towers.intervalPerTier, Double(skinTier)) }

    private func updateTowers(_ dt: Double) {
        let settings = config.towers
        for index in towers.indices {
            towers[index].cooldown = max(0, towers[index].cooldown - dt * alliedAttackSpeed)
            let position = towers[index].position
            guard towers[index].cooldown == 0,
                  let target = nearest(to: position, in: enemies.filter(\.canBeHit)),
                  target.position.distance(to: position) <= settings.range else { continue }
            towers[index].cooldown = towerInterval
            launch(from: position, height: settings.shotHeight, at: target, damage: towerDamage, isCritical: false, speed: settings.projectileSpeed)
            emit(.towerShot(index: index, target: target.position))
        }
    }

    func attack(from attacker: Fighter, _ target: Fighter) {
        guard attacker.attackCooldown == 0 else { return }
        attacker.attackCooldown = attacker.stats.attackInterval
        var isCritical = false
        if case .unit = attacker.kind { isCritical = Double.random(in: 0..<1) < config.army.criticalChance }
        var damage = attacker.stats.damage * (isCritical ? config.army.criticalMultiplier : 1)
        if attacker.id == controlledID { damage *= config.control.damage }
        if let speed = attacker.stats.projectileSpeed {
            launch(from: attacker.position, height: 22, at: target, damage: damage, isCritical: isCritical, speed: speed,
                   splashRadius: attacker.stats.splashRadius)
        } else {
            strike(target, by: damage, isCritical: isCritical, splashRadius: attacker.stats.splashRadius)
        }
    }

    /// Hurts the target and everyone on its team within the splash.
    private func strike(_ target: Fighter, by damage: Double, isCritical: Bool, splashRadius: Double) {
        guard splashRadius > 0 else { return hurt(target, by: damage, isCritical: isCritical) }
        var team = enemies
        if case .unit = target.kind { team = units }
        explode(at: target.position, among: team, damage: damage, isCritical: isCritical, radius: splashRadius)
    }

    private func explode(at center: Vec2, among team: [Fighter], damage: Double, isCritical: Bool, radius: Double) {
        emit(.splash(position: center))
        for fighter in team where fighter.position.distance(to: center) <= radius {
            hurt(fighter, by: damage, isCritical: isCritical)
        }
    }

    private func launch(from origin: Vec2, height: Double, at target: Fighter, damage: Double, isCritical: Bool, speed: Double,
                        splashRadius: Double = 0) {
        projectiles.append(Projectile(id: nextID(), origin: origin, originHeight: height, targetID: target.id,
                                      damage: damage, isCritical: isCritical, speed: speed, splashRadius: splashRadius, position: origin,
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
                if projectile.splashRadius > 0 {
                    explode(at: projectile.lastKnownTarget, among: enemies, damage: projectile.damage, isCritical: projectile.isCritical,
                            radius: projectile.splashRadius)
                } else if let target {
                    hurt(target, by: projectile.damage, isCritical: projectile.isCritical)
                }
            } else {
                projectile.position += offset.normalized * stride
                inFlight.append(projectile)
            }
        }
        projectiles = inFlight
    }

    func hurt(_ target: Fighter, by damage: Double, isCritical: Bool = false) {
        guard target.canBeHit else { return }
        var damage = damage
        if case .unit = target.kind, stance == .attack { damage *= config.army.attackDamageTaken }
        target.hp -= damage
        emit(.fighterHit(id: target.id, position: target.position, amount: Int(damage.rounded()), isCritical: isCritical))
        guard !target.isAlive else { return }
        emit(.fighterDied(id: target.id, kind: target.kind, position: target.position))
        if case .enemy(let kind) = target.kind {
            let reward = config.enemy(kind)
            killScore += reward.score
            dropCoin(reward.bounty * coinMultiplier, at: target.position)
        }
    }

    private func removeDead() {
        units.removeAll { !$0.isAlive }
        // The farmer takes over again the moment a controlled soldier falls.
        if controlledID != nil, controlledUnit == nil { releaseControl() }
        enemies.removeAll { !$0.isAlive }
    }

    // MARK: Movement

    func rallyPoint(for unit: Fighter) -> Vec2 {
        guard case .unit(let kind) = unit.kind else { return unit.position }
        // Neighbouring slots guard different roads, so every open road has defenders.
        let road = config.lane.roads[unit.homeSlot % openRoads.count]
        let slot = unit.homeSlot / openRoads.count
        let column = slot % road.slotsPerRow
        let row = slot / road.slotsPerRow
        let side = road.sideShift + (Double(column) - Double(road.slotsPerRow - 1) / 2) * road.slotSpacing
        let advance = stance == .attack ? config.army.attackAdvance : 0
        let distance = config.unit(kind).rallyDistance + road.rallyShift + advance + Double(row) * road.rowSpacing
        return road.endPoint + road.outward * distance + road.sideways * side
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

    func nearest(to point: Vec2, in fighters: [Fighter]) -> Fighter? {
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
                let direction = offset.length > 0.001 ? offset.normalized : config.lane.main.sideways
                let push = direction * ((gap - offset.length) * 0.25)
                a.position = a.position - push
                b.position += push
            }
        }
    }
}
