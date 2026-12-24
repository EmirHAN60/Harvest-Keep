import Foundation

/// Gem powered help: active skills and the last stand boosts. The simulation applies the effects;
/// the scene checks the wallet and takes the gems.
extension GameSimulation {
    var alliedAttackSpeed: Double { isActive(.rage) ? config.rageAttackSpeed : 1 }
    var coinMultiplier: Int { isActive(.goldRush) ? config.goldRushMultiplier : 1 }

    func isActive(_ skill: SkillKind) -> Bool { effectRemaining[skill, default: 0] > 0 }

    func canUse(_ skill: SkillKind) -> Bool { !isOver && skillCooldown[skill, default: 0] == 0 }

    /// Returns false, and changes nothing, while the skill is cooling down.
    @discardableResult
    func use(_ skill: SkillKind) -> Bool {
        guard canUse(skill) else { return false }
        let settings = config.skill(skill)
        skillCooldown[skill] = settings.cooldown
        effectRemaining[skill] = settings.duration
        if skill == .meteor {
            for enemy in enemies where isNearRoadEnd(enemy.position, within: config.meteorRadius) {
                hurt(enemy, by: config.meteorDamage)
            }
        }
        return true
    }

    /// True close to the end of any open road, where the fighting happens.
    func isNearRoadEnd(_ point: Vec2, within radius: Double) -> Bool {
        openRoads.contains { $0.endPoint.distance(to: point) <= radius }
    }

    func apply(_ rescue: Rescue) {
        guard !isOver else { return }
        for squad in rescue.troops {
            for _ in 0..<squad.count { spawnUnit(squad.unit) }
        }
        castleHP = min(castleMaxHP, castleHP + castleMaxHP * rescue.healFraction)
        emit(.boostArrived)
    }

    func updateSkills(_ dt: Double) {
        for skill in SkillKind.allCases {
            effectRemaining[skill] = max(0, effectRemaining[skill, default: 0] - dt)
            skillCooldown[skill] = max(0, skillCooldown[skill, default: 0] - dt)
        }
    }

    /// Offers help once when the castle is nearly lost. A single huge hit can't skip the offer.
    func updateLastStand() {
        let settings = config.lastStand
        guard lastStandOffers < settings.offersPerRun, castleHP <= castleMaxHP * settings.triggerFraction else { return }
        lastStandOffers += 1
        castleHP = max(castleHP, 1)
        emit(.lastStandReached)
    }
}
