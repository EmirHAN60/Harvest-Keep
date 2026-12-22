import SpriteKit

/// Mirrors a `GameSimulation` on screen. A new run gets a new `WorldNode`.
@MainActor
final class WorldNode: SKNode {
    private struct DyingBody {
        let node: SKNode
        var remaining: CGFloat
    }

    private struct Body {
        let node: CharacterNode
        let tier: Int
    }

    private struct FallingMeteor {
        let sprite: SKSpriteNode
        let target: Vec2
        var remaining: CGFloat
    }

    let effects: EffectsLayer
    private let simulation: GameSimulation
    private let baker: TextureBaker
    private let ground: GroundNode
    private let field: FieldNode
    private let station: StationNode
    private let castle: SKSpriteNode
    private let dome: SKSpriteNode
    private var hero: CharacterNode
    private var meteors: [FallingMeteor] = []
    private let stack: StackNode
    private let slash: SKSpriteNode
    private let guide: SKSpriteNode
    private var fighters: [Int: Body] = [:]
    private var lastCooldowns: [Int: Double] = [:]
    private var arrows: [Int: SKSpriteNode] = [:]
    private var dying: [DyingBody] = []
    private var slashRemaining: CGFloat = 0
    private var slashDirection: CGFloat = 1
    private var castleKick: CGFloat = 0
    private var dustTimer: CGFloat = 0
    private var time: CGFloat = 0
    private static let slashSeconds: CGFloat = 0.16
    private static let deathSeconds: CGFloat = 0.3
    private static let meteorSeconds: CGFloat = 0.32

    init(simulation: GameSimulation, baker: TextureBaker) {
        self.simulation = simulation
        self.baker = baker
        effects = EffectsLayer(baker: baker)
        ground = GroundNode(simulation: simulation, baker: baker)
        field = FieldNode(simulation: simulation, baker: baker)
        station = StationNode(config: simulation.config.station, baker: baker)
        let level = simulation.castleLevel
        castle = baker.sprite("castle.\(level)") { CastleArt.draw(level: level) }
        dome = baker.sprite("dome", draw: SpriteFactory.dome)
        hero = CharacterNode(look: .hero(tier: simulation.skinTier), baker: baker)
        stack = StackNode(baker: baker)
        slash = baker.sprite("slash", draw: SpriteFactory.slash)
        guide = baker.sprite("guide", draw: SpriteFactory.guideArrow)
        super.init()

        addChild(ground)
        addChild(field)
        addChild(station)
        castle.position = IsoProjection.point(simulation.config.castle.position)
        castle.zPosition = IsoProjection.depth(simulation.config.castle.position)
        addChild(castle)
        dome.position = castle.position
        dome.zPosition = castle.zPosition + 40
        dome.isHidden = true
        addChild(dome)
        addChild(hero)
        addChild(stack)
        slash.isHidden = true
        addChild(slash)
        guide.zPosition = 900
        addChild(guide)
        addChild(effects)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Worlds are created in code")
    }

    var heroPoint: CGPoint { IsoProjection.point(simulation.heroPosition) }

    /// The part of the lane where the fighting happens. The camera keeps it below the top panels.
    var frontPoint: CGPoint {
        IsoProjection.point((simulation.config.castle.position + simulation.config.lane.endPoint) * 0.5, height: 205)
    }

    var skinTier: Int { simulation.skinTier }

    func update(_ dt: CGFloat) {
        time += dt
        ground.update(dt)
        field.update(dt, simulation: simulation)
        station.update(dt, queue: simulation.stationQueue, isHeroInside: simulation.isHeroInDropZone)
        updateHero(dt)
        updateFighters(dt)
        updateArrows()
        updateGuide()
        castleKick = max(0, castleKick - dt * 5)
        castle.xScale = 1 + castleKick * 0.04
        castle.yScale = 1 - castleKick * 0.04
        updateSkillEffects(dt)
        castle.color = Theme.danger
        castle.colorBlendFactor = castleKick * 0.45
        effects.update(dt)
    }

    // MARK: Event reactions

    func showCropCut(at ground: Vec2) {
        slashRemaining = Self.slashSeconds
        effects.burst(at: IsoProjection.point(ground, height: 10), depth: IsoProjection.depth(ground) + 5,
                      color: Theme.cropTip, count: 2, speed: 75)
    }

    func showSwing() {
        hero.swing()
        slashDirection *= -1
    }

    func showBundleGained() { stack.bump() }

    func showSpawn(at ground: Vec2) {
        effects.burst(at: IsoProjection.point(ground, height: 12), depth: IsoProjection.depth(ground) + 5,
                      color: .white, count: 10, speed: 90)
    }

    func showHit(id: Int, at ground: Vec2) {
        fighters[id]?.node.flash()
        effects.burst(at: IsoProjection.point(ground, height: 24), depth: IsoProjection.depth(ground) + 5,
                      color: Theme.cropTip, count: 3, speed: 80, size: 0.6)
    }

    func showDeath(id: Int, kind: FighterKind, at ground: Vec2) {
        effects.burst(at: IsoProjection.point(ground, height: 18), depth: IsoProjection.depth(ground) + 5,
                      color: CharacterLook.fighter(kind, tier: fighters[id]?.tier ?? 0).body, count: 12, speed: 120, size: 1)
        lastCooldowns[id] = nil
        guard let body = fighters.removeValue(forKey: id) else { return }
        dying.append(DyingBody(node: body.node, remaining: Self.deathSeconds))
    }

    func showCastleHit(at ground: Vec2) {
        castleKick = 1
        effects.burst(at: IsoProjection.point(ground, height: 20), depth: IsoProjection.depth(ground) + 30,
                      color: Theme.stone, count: 6, speed: 110, size: 0.9)
    }

    func showCastleHealed() { celebrateCastle(Theme.positive) }

    func showCastleUpgraded() {
        let level = simulation.castleLevel
        baker.apply("castle.\(level)", to: castle) { CastleArt.draw(level: level) }
        castleKick = 1.6
        celebrateCastle(Theme.coin)
        celebrateCastle(Theme.stone)
    }

    func showShieldBlock(at ground: Vec2) {
        effects.burst(at: IsoProjection.point(ground, height: 30), depth: IsoProjection.depth(ground) + 50,
                      color: Theme.color(of: .shield), count: 4, speed: 90, size: 0.8)
    }

    func showFieldExpanded() {
        ground.showYard(side: simulation.fieldSide)
        let side = simulation.fieldSide
        for step in stride(from: 0.5, to: side, by: 1.2) {
            for offset in [Vec2(side, step), Vec2(step, side)] {
                let spot = simulation.config.field.origin + offset
                effects.burst(at: IsoProjection.point(spot), depth: IsoProjection.depth(spot) + 5, color: Theme.soil.shaded(1.3), count: 4, speed: 90)
            }
        }
    }

    /// Dresses the hero and every ally in the new tier. Enemies keep theirs until the next ones arrive.
    func showSkinUpgrade() {
        hero.removeFromParent()
        hero = CharacterNode(look: .hero(tier: simulation.skinTier), baker: baker)
        hero.pop()
        addChild(hero)
        sparkle(at: simulation.heroPosition)
        for unit in simulation.units { sparkle(at: unit.position) }
    }

    func showSkill(_ skill: SkillKind) {
        switch skill {
        case .meteor:
            let front = simulation.config.lane.endPoint
            let targets = simulation.enemies.map(\.position).filter { $0.distance(to: front) <= simulation.config.meteorRadius }
            for target in targets.prefix(14) {
                let sprite = baker.sprite("meteor", draw: SpriteFactory.meteor)
                sprite.zPosition = 870
                addChild(sprite)
                meteors.append(FallingMeteor(sprite: sprite, target: target, remaining: Self.meteorSeconds + CGFloat.random(in: 0...0.15)))
            }
        case .frost:
            for enemy in simulation.enemies {
                effects.burst(at: IsoProjection.point(enemy.position, height: 20), depth: IsoProjection.depth(enemy.position) + 5,
                              color: Theme.color(of: .frost), count: 6, speed: 90)
            }
        case .rage:
            for unit in simulation.units { sparkle(at: unit.position, color: Theme.color(of: .rage)) }
        case .goldRush:
            sparkle(at: simulation.heroPosition)
            sparkle(at: simulation.config.station.machinePosition)
        case .shield:
            celebrateCastle(Theme.color(of: .shield))
        }
    }

    private func sparkle(at ground: Vec2, color: UIColor = Theme.coin) {
        effects.burst(at: IsoProjection.point(ground, height: 24), depth: IsoProjection.depth(ground) + 5, color: color, count: 9, speed: 120)
    }

    private func updateSkillEffects(_ dt: CGFloat) {
        dome.isHidden = !simulation.isActive(.shield)
        dome.alpha = 0.8 + sin(time * 5) * 0.2
        dome.setScale(1.05 + sin(time * 3) * 0.015)

        for index in meteors.indices.reversed() {
            meteors[index].remaining -= dt
            let meteor = meteors[index]
            let height = max(0, meteor.remaining) / Self.meteorSeconds * 420
            let point = IsoProjection.point(meteor.target, height: height + 8)
            meteor.sprite.position = CGPoint(x: point.x + height * 0.45, y: point.y)
            guard meteor.remaining <= 0 else { continue }
            effects.burst(at: IsoProjection.point(meteor.target, height: 8), depth: IsoProjection.depth(meteor.target) + 20,
                          color: Theme.warning, count: 9, speed: 190, size: 1.3)
            meteor.sprite.removeFromParent()
            meteors.remove(at: index)
        }
    }

    private func celebrateCastle(_ color: UIColor) {
        let ground = simulation.config.castle.position
        effects.burst(at: IsoProjection.point(ground, height: 60), depth: IsoProjection.depth(ground) + 30,
                      color: color, count: 26, speed: 170, size: 1.1)
    }

    // MARK: Per-frame sync

    private func updateHero(_ dt: CGFloat) {
        let ground = simulation.heroPosition
        let velocity = simulation.heroVelocity
        let point = IsoProjection.point(ground)
        let depth = IsoProjection.depth(ground)
        hero.position = point
        hero.zPosition = depth
        hero.animate(dt, velocity: velocity)

        stack.position = CGPoint(x: point.x - hero.facing * 15, y: point.y + 14)
        stack.zPosition = depth - 0.2
        stack.update(dt, count: simulation.carried, isFull: simulation.isStackFull, velocity: velocity, facing: hero.facing)

        slashRemaining = max(0, slashRemaining - dt)
        slash.isHidden = slashRemaining == 0
        if slashRemaining > 0 {
            let t = 1 - slashRemaining / Self.slashSeconds
            slash.position = CGPoint(x: point.x, y: point.y + 12)
            slash.zPosition = depth + 6
            slash.zRotation = (hero.facing > 0 ? 0 : .pi) + slashDirection * (t - 0.5) * 2.4
            slash.alpha = 1 - t * 0.6
        }

        dustTimer -= dt
        if velocity.length > 1, dustTimer <= 0 {
            dustTimer = 0.09
            effects.dust(at: point, depth: depth - 1)
        }
    }

    private func updateFighters(_ dt: CGFloat) {
        let isFrozen = simulation.isActive(.frost), isRaging = simulation.isActive(.rage)
        for fighter in simulation.units + simulation.enemies {
            let node = node(for: fighter)
            switch fighter.kind {
            case .enemy: node.statusTint = isFrozen ? Theme.color(of: .frost) : nil
            case .unit: node.statusTint = isRaging ? Theme.color(of: .rage).shaded(1.3) : nil
            }
            node.position = IsoProjection.point(fighter.position)
            node.zPosition = IsoProjection.depth(fighter.position)
            node.setHealth(fighter.hp / fighter.stats.maxHP)
            if fighter.attackCooldown > lastCooldowns[fighter.id, default: 0] { node.swing() }
            lastCooldowns[fighter.id] = fighter.attackCooldown
            node.animate(dt, velocity: fighter.velocity)
        }

        for index in dying.indices.reversed() {
            dying[index].remaining -= dt
            let t = max(0, dying[index].remaining / Self.deathSeconds)
            dying[index].node.alpha = t
            dying[index].node.setScale(0.4 + 0.6 * t)
            if t == 0 { dying.remove(at: index).node.removeFromParent() }
        }
    }

    /// The fighter's body, rebuilt whenever it changes to a new skin tier.
    private func node(for fighter: Fighter) -> CharacterNode {
        if let body = fighters[fighter.id] {
            if body.tier == fighter.skinTier { return body.node }
            body.node.removeFromParent()
        }
        var team = CharacterNode.Team.ally
        if case .enemy = fighter.kind { team = .enemy }
        let node = CharacterNode(look: .fighter(fighter.kind, tier: fighter.skinTier), baker: baker, team: team)
        node.pop()
        fighters[fighter.id] = Body(node: node, tier: fighter.skinTier)
        addChild(node)
        return node
    }

    private func updateArrows() {
        let live = Set(simulation.projectiles.map(\.id))
        for id in arrows.keys where !live.contains(id) {
            arrows.removeValue(forKey: id)?.removeFromParent()
        }
        for projectile in simulation.projectiles {
            let height = arcHeight(projectile)
            let point = IsoProjection.point(projectile.position, height: height)
            if let arrow = arrows[projectile.id] {
                arrow.zRotation = atan2(point.y - arrow.position.y, point.x - arrow.position.x)
                arrow.position = point
                arrow.isHidden = false
            } else {
                let arrow = baker.sprite("arrow", draw: SpriteFactory.arrow)
                arrow.position = point
                arrow.zPosition = 850
                // Hidden for one frame, until its direction is known.
                arrow.isHidden = true
                addChild(arrow)
                arrows[projectile.id] = arrow
            }
        }
    }

    private func arcHeight(_ projectile: Projectile) -> CGFloat {
        let t = projectile.progress
        let line = projectile.originHeight.lerp(to: 18, t)
        return CGFloat(line + sin(t * .pi) * 26)
    }

    /// Points at the next useful place: the station when loaded, the field when empty.
    private func updateGuide() {
        let field = simulation.config.field
        let fieldCenter = field.origin + Vec2(simulation.fieldSide / 2, simulation.fieldSide / 2)
        let target: Vec2
        let isNeeded: Bool
        if simulation.isStackFull {
            target = simulation.config.station.dropZoneCenter
            isNeeded = !simulation.isHeroInDropZone
        } else {
            target = fieldCenter
            isNeeded = simulation.carried == 0 && simulation.heroPosition.x < field.origin.x
        }
        guide.isHidden = !isNeeded
        guard isNeeded else { return }
        let from = IsoProjection.point(simulation.heroPosition, height: 14)
        let to = IsoProjection.point(target)
        let angle = atan2(to.y - from.y, to.x - from.x)
        let reach = 58 + sin(time * 7) * 5
        guide.position = CGPoint(x: from.x + cos(angle) * reach, y: from.y + sin(angle) * reach)
        guide.zRotation = angle
    }
}
