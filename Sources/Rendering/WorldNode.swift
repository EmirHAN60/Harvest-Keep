import SpriteKit

/// Mirrors a `GameSimulation` on screen. A new run gets a new `WorldNode`.
@MainActor
final class WorldNode: SKNode {
    private struct DyingBody {
        let node: SKNode
        var remaining: CGFloat
    }

    let effects: EffectsLayer
    private let simulation: GameSimulation
    private let baker: TextureBaker
    private let field: FieldNode
    private let station: StationNode
    private let castle: SKSpriteNode
    private let hero: CharacterNode
    private let stack: StackNode
    private let slash: SKSpriteNode
    private let guide: SKSpriteNode
    private var fighters: [Int: CharacterNode] = [:]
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

    init(simulation: GameSimulation, baker: TextureBaker) {
        self.simulation = simulation
        self.baker = baker
        effects = EffectsLayer(baker: baker)
        field = FieldNode(simulation: simulation, baker: baker)
        station = StationNode(config: simulation.config.station, baker: baker)
        castle = baker.sprite("castle.1") { SpriteFactory.castle(level: 1) }
        hero = CharacterNode(look: .hero, baker: baker)
        stack = StackNode(baker: baker)
        slash = baker.sprite("slash", draw: SpriteFactory.slash)
        guide = baker.sprite("guide", draw: SpriteFactory.guideArrow)
        super.init()

        addChild(GroundNode(config: simulation.config, baker: baker))
        addChild(field)
        addChild(station)
        castle.position = IsoProjection.point(simulation.config.castle.position)
        castle.zPosition = IsoProjection.depth(simulation.config.castle.position)
        addChild(castle)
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

    /// Screen-space focus for the camera: mostly the hero, pulled a little towards the castle.
    var cameraFocus: CGPoint {
        let heroPoint = IsoProjection.point(simulation.heroPosition)
        let castlePoint = IsoProjection.point(simulation.config.castle.position, height: 60)
        return CGPoint(x: heroPoint.x + (castlePoint.x - heroPoint.x) * 0.35, y: heroPoint.y + (castlePoint.y - heroPoint.y) * 0.35)
    }

    func update(_ dt: CGFloat) {
        time += dt
        field.update(dt, simulation: simulation)
        station.update(dt, queue: simulation.stationQueue, isHeroInside: simulation.isHeroInDropZone)
        updateHero(dt)
        updateFighters(dt)
        updateArrows()
        updateGuide()
        castleKick = max(0, castleKick - dt * 5)
        castle.xScale = 1 + castleKick * 0.04
        castle.yScale = 1 - castleKick * 0.04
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
        fighters[id]?.flash()
        effects.burst(at: IsoProjection.point(ground, height: 24), depth: IsoProjection.depth(ground) + 5,
                      color: Theme.cropTip, count: 3, speed: 80, size: 0.6)
    }

    func showDeath(id: Int, kind: FighterKind, at ground: Vec2) {
        effects.burst(at: IsoProjection.point(ground, height: 18), depth: IsoProjection.depth(ground) + 5,
                      color: CharacterLook.fighter(kind).body, count: 12, speed: 120, size: 1)
        lastCooldowns[id] = nil
        guard let node = fighters.removeValue(forKey: id) else { return }
        dying.append(DyingBody(node: node, remaining: Self.deathSeconds))
    }

    func showCastleHit(at ground: Vec2) {
        castleKick = 1
        effects.burst(at: IsoProjection.point(ground, height: 20), depth: IsoProjection.depth(ground) + 30,
                      color: Theme.stone, count: 6, speed: 110, size: 0.9)
    }

    func showCastleHealed() { celebrateCastle(Theme.positive) }

    func showCastleUpgraded() {
        let level = simulation.castleLevel
        baker.apply("castle.\(level)", to: castle) { SpriteFactory.castle(level: level) }
        celebrateCastle(Theme.coin)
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
        stack.update(dt, count: simulation.carried, isFull: simulation.isStackFull, velocity: velocity)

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
        for fighter in simulation.units + simulation.enemies {
            let node = fighters[fighter.id] ?? makeNode(for: fighter)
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

    private func makeNode(for fighter: Fighter) -> CharacterNode {
        var barColor = Theme.positive
        if case .enemy = fighter.kind { barColor = Theme.danger }
        let node = CharacterNode(look: .fighter(fighter.kind), baker: baker, barColor: barColor)
        node.pop()
        fighters[fighter.id] = node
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
        let fieldCenter = field.origin + Vec2(field.width / 2, field.depth / 2)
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
