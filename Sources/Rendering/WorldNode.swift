import SpriteKit

/// Mirrors a `GameSimulation` on screen. A new run gets a new `WorldNode`.
@MainActor
final class WorldNode: SKNode {
    private struct DyingBody {
        let node: CharacterNode
        let look: String
        var remaining: CGFloat
    }

    private struct Body {
        let node: CharacterNode
        let tier: Int
        /// Everyone with the same look can use the same body.
        let look: String
    }

    private struct FallingMeteor {
        let sprite: SKSpriteNode
        let target: Vec2
        var remaining: CGFloat
    }

    let effects: EffectsLayer
    private let parallax: ParallaxNode
    /// The skins from the shop that are worn right now.
    private var wardrobe: Wardrobe
    private let simulation: GameSimulation
    private let baker: TextureBaker
    private let ground: GroundNode
    private let field: FieldNode
    private let station: StationNode
    private let village: VillageNode
    private let castle: SKSpriteNode
    private let castleCover: Cover
    private let dome: SKSpriteNode
    private var hero: CharacterNode
    private var meteors: [FallingMeteor] = []
    private let stack: StackNode
    /// The second farmer and the pile on their back.
    private var helper: CharacterNode?
    private let helperStack: StackNode
    private let slash: SKSpriteNode
    private let guide: SKSpriteNode
    /// Ring and pointer around the soldier the player steers.
    private let selection: SKNode
    private var fighters: [Int: Body] = [:]
    private var lastCooldowns: [Int: Double] = [:]
    private var arrows: [Int: SKSpriteNode] = [:]
    private var looseCoins: [Int: SKSpriteNode] = [:]
    private var dying: [DyingBody] = []
    // Bodies, arrows and coins that wait for their next use.
    private let idleBodies = NodePool<CharacterNode>(limit: 40)
    private let idleSprites = NodePool<SKSpriteNode>(limit: 90)
    private var slashRemaining: CGFloat = 0
    private var slashDirection: CGFloat = 1
    private var castleKick: CGFloat = 0
    private var dustTimer: CGFloat = 0
    private var time: CGFloat = 0
    private static let slashSeconds: CGFloat = 0.16
    private static let deathSeconds: CGFloat = 0.3
    private static let meteorSeconds: CGFloat = 0.32

    init(simulation: GameSimulation, baker: TextureBaker, wardrobe: Wardrobe) {
        self.simulation = simulation
        self.baker = baker
        self.wardrobe = wardrobe
        parallax = ParallaxNode(baker: baker)
        effects = EffectsLayer(baker: baker)
        ground = GroundNode(simulation: simulation, baker: baker)
        field = FieldNode(simulation: simulation, baker: baker)
        station = StationNode(config: simulation.config.station, baker: baker)
        village = VillageNode(config: simulation.config, baker: baker)
        let level = simulation.castleLevel
        castle = baker.sprite(Self.castlePicture(level: level, isFrosted: wardrobe.castle))
        castleCover = Cover(castle, at: simulation.config.castle.position, halfWidth: 54, minimum: 0.7)
        dome = baker.sprite("dome", draw: SpriteFactory.dome)
        hero = CharacterNode(look: .hero(tier: simulation.skinTier, isFestive: wardrobe.farmer), baker: baker)
        stack = StackNode(baker: baker)
        helperStack = StackNode(baker: baker)
        slash = baker.sprite("slash", draw: SpriteFactory.slash)
        guide = baker.sprite("guide", draw: SpriteFactory.guideArrow)
        selection = SpriteFactory.selection()
        super.init()

        addChild(parallax)
        addChild(ground)
        addChild(field)
        addChild(station)
        addChild(village)
        village.show(level: simulation.villageLevel, towers: simulation.towers, skinTier: simulation.skinTier, roads: Array(simulation.openRoads))
        castle.position = IsoProjection.point(simulation.config.castle.position)
        castle.zPosition = IsoProjection.depth(simulation.config.castle.position)
        addChild(castle)
        dome.position = castle.position
        dome.zPosition = castle.zPosition + 40
        dome.isHidden = true
        addChild(dome)
        addChild(hero)
        addChild(stack)
        addChild(helperStack)
        if simulation.helper != nil { showHelper() }
        slash.isHidden = true
        addChild(slash)
        guide.zPosition = 900
        addChild(guide)
        selection.isHidden = true
        addChild(selection)
        addChild(effects)
        prepareNextSkins()
    }

    /// Bakes the look of the next ten waves long before it appears.
    private func prepareNextSkins() {
        let tier = simulation.skinTier + 1, ally = SkinTier(index: tier, side: .ally)
        var looks: [CharacterLook] = [.hero(tier: tier, isFestive: wardrobe.farmer), .helper(tier: tier)]
        for kind in UnitKind.allCases { looks.append(.unit(kind, tier: tier)) }
        for kind in EnemyKind.allCases { looks.append(.enemy(kind, tier: tier)) }
        var pictures: [Picture] = [TowerArt.basePicture(tier: ally), TowerArt.frontPicture(tier: ally)]
        for look in looks { pictures += [look.torsoPicture, look.weaponPicture] }
        baker.prepare(pictures)
    }

    private static func castlePicture(level: Int, isFrosted: Bool) -> Picture {
        Picture(key: "castle.\(level)" + (isFrosted ? ".frost" : ""), finish: .building) { CastleArt.draw(level: level, isFrosted: isFrosted) }
    }

    /// Changes skins in the middle of a run.
    func wear(_ new: Wardrobe) {
        guard new != wardrobe else { return }
        let old = wardrobe
        wardrobe = new
        if new.castle != old.castle { baker.apply(Self.castlePicture(level: simulation.castleLevel, isFrosted: new.castle), to: castle) }
        if new.farmer != old.farmer { dressHero() }
        prepareNextSkins()
    }

    /// Call after the camera moved.
    func updateParallax(_ dt: CGFloat, camera: CGPoint) { parallax.update(dt, camera: camera) }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Worlds are created in code")
    }

    /// The farmer, or the soldier the player steers.
    var focusPoint: CGPoint { IsoProjection.point(simulation.controlledUnit?.position ?? simulation.heroPosition) }

    /// The friendly soldier under a tap, if any.
    func soldier(at point: CGPoint) -> Int? {
        var best: (id: Int, distance: CGFloat)?
        for unit in simulation.units where unit.isAlive {
            let body = IsoProjection.point(unit.position, height: 24)
            let distance = hypot(body.x - point.x, body.y - point.y)
            if distance < best?.distance ?? 38 { best = (unit.id, distance) }
        }
        return best?.id
    }

    /// The part of the lane where the fighting happens. The camera keeps it below the top panels.
    var frontPoint: CGPoint {
        let road = simulation.config.lane.main
        let advance = simulation.stance == .attack ? simulation.config.army.attackAdvance : 0
        return IsoProjection.point((simulation.config.castle.position + road.endPoint + road.outward * advance) * 0.5, height: 205)
    }

    var skinTier: Int { simulation.skinTier }

    func update(_ dt: CGFloat) {
        time += dt
        ground.update(dt, rain: simulation.rain)
        field.update(dt, simulation: simulation)
        station.update(dt, queue: simulation.stationQueue, isHeroInside: simulation.isHeroInDropZone)
        village.update(dt, isRaging: simulation.isActive(.rage))
        updateHero(dt)
        updateHelper(dt)
        updateFighters(dt)
        updateArrows()
        updateLooseCoins()
        updateGuide()
        updateSelection()
        updateCovers(dt)
        baker.update(dt)
        castleKick = max(0, castleKick - dt * 5)
        castle.xScale = 1 + castleKick * 0.04
        castle.yScale = 1 - castleKick * 0.04
        updateSkillEffects(dt)
        castle.color = Theme.danger
        castle.colorBlendFactor = castleKick * 0.45
        effects.update(dt)
    }

    /// Lets the player see who fights behind trees, towers and the castle.
    private func updateCovers(_ dt: CGFloat) {
        var spots = simulation.units.map(\.position) + simulation.enemies.map(\.position)
        spots.append(simulation.heroPosition)
        if let worker = simulation.helper { spots.append(worker.position) }
        let hidden = spots.map { Cover.Spot(point: IsoProjection.point($0), depth: IsoProjection.depth($0)) }
        for cover in village.covers { cover.update(dt, height: TowerNode.height, spots: hidden) }
        for (cover, height) in ground.covers { cover.update(dt, height: height, spots: hidden) }
        castleCover.update(dt, height: 80 + CGFloat(simulation.castleLevel) * 12, spots: hidden)
    }

    private func updateSelection() {
        let unit = simulation.controlledUnit
        selection.isHidden = unit == nil
        guard let unit else { return }
        selection.position = IsoProjection.point(unit.position)
        selection.zPosition = IsoProjection.depth(unit.position) - 0.5
        selection.setScale(CGFloat(1 + unit.stats.radius) + sin(time * 6) * 0.05)
    }

    // MARK: Event reactions

    func showControlChange() {
        let ground = simulation.controlledUnit?.position ?? simulation.heroPosition
        sparkle(at: ground, color: Theme.guide)
    }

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

    func showHit(id: Int, at ground: Vec2, amount: Int, isCritical: Bool) {
        let isAlly = simulation.units.contains { $0.id == id }
        effects.number(amount.formatted(), at: IsoProjection.point(ground, height: 62), color: isCritical ? Theme.coin : (isAlly ? Theme.danger : .white), isBig: isCritical)
        fighters[id]?.node.flash()
        effects.burst(at: IsoProjection.point(ground, height: 24), depth: IsoProjection.depth(ground) + 5,
                      color: Theme.cropTip, count: 3, speed: 80, size: 0.6)
    }

    func showDeath(id: Int, kind: FighterKind, at ground: Vec2) {
        effects.burst(at: IsoProjection.point(ground, height: 18), depth: IsoProjection.depth(ground) + 5,
                      color: CharacterLook.fighter(kind, tier: fighters[id]?.tier ?? 0).body, count: 12, speed: 120, size: 1)
        lastCooldowns[id] = nil
        guard let body = fighters.removeValue(forKey: id) else { return }
        dying.append(DyingBody(node: body.node, look: body.look, remaining: Self.deathSeconds))
    }

    func showHeal(at ground: Vec2, amount: Int) {
        effects.number("+\(amount.formatted())", at: IsoProjection.point(ground, height: 62), color: Theme.positive, isBig: false)
        effects.burst(at: IsoProjection.point(ground, height: 26), depth: IsoProjection.depth(ground) + 5, color: Theme.positive, count: 4, speed: 60)
    }

    func showSplash(at ground: Vec2) {
        effects.burst(at: IsoProjection.point(ground, height: 12), depth: IsoProjection.depth(ground) + 6, color: Theme.potion, count: 12, speed: 150, size: 1.1)
    }

    /// Marks the moment when loose coins start flying to the hero.
    func showFever() {
        hero.pop()
        sparkle(at: simulation.heroPosition)
    }

    func showBossSummon(at ground: Vec2) {
        effects.summon(at: IsoProjection.point(ground), depth: IsoProjection.depth(ground), seconds: simulation.config.boss.summonSeconds)
    }

    func showTowerShot(_ index: Int, at target: Vec2) { village.showShot(from: index, at: target) }

    /// A new archer tower, better walls and, on some levels, another road.
    func showVillageGrown() {
        let roads = Array(simulation.openRoads)
        ground.show(roads: roads, towers: simulation.towers)
        for spot in village.show(level: simulation.villageLevel, towers: simulation.towers, skinTier: simulation.skinTier, roads: roads) {
            effects.burst(at: IsoProjection.point(spot, height: 30), depth: IsoProjection.depth(spot) + 20, color: Theme.coin, count: 22, speed: 160)
        }
    }

    func showCastleHit(at ground: Vec2) {
        castleKick = 1
        effects.burst(at: IsoProjection.point(ground, height: 20), depth: IsoProjection.depth(ground) + 30,
                      color: Theme.stone, count: 6, speed: 110, size: 0.9)
    }

    func showCastleHealed() { celebrateCastle(Theme.positive) }

    func showCastleUpgraded() {
        let level = simulation.castleLevel
        baker.apply(Self.castlePicture(level: level, isFrosted: wardrobe.castle), to: castle)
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
        dressHero()
        // Nobody will wear the old looks again.
        idleBodies.empty()
        sparkle(at: simulation.heroPosition)
        if simulation.helper != nil { showHelper() }
        for unit in simulation.units { sparkle(at: unit.position) }
        village.upgradeTowers(skinTier: simulation.skinTier)
        prepareNextSkins()
        for tower in simulation.towers { sparkle(at: tower.position) }
    }

    private func dressHero() {
        hero.removeFromParent()
        hero = CharacterNode(look: .hero(tier: simulation.skinTier, isFestive: wardrobe.farmer), baker: baker)
        hero.pop()
        addChild(hero)
    }

    func showSkill(_ skill: SkillKind) {
        switch skill {
        case .meteor:
            let targets = simulation.enemies.map(\.position).filter { simulation.isNearRoadEnd($0, within: simulation.config.meteorRadius) }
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
        hero.setGlow(simulation.rain)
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

    /// Brings the second farmer in, or dresses them in the current look.
    func showHelper() {
        helper?.removeFromParent()
        let node = CharacterNode(look: .helper(tier: simulation.skinTier), baker: baker)
        node.pop()
        addChild(node)
        helper = node
        if let worker = simulation.helper { sparkle(at: worker.position) }
    }

    func showHelperCut(at ground: Vec2) {
        showCropCut(at: ground)
        helper?.swing()
    }

    private func updateHelper(_ dt: CGFloat) {
        guard let helper, let worker = simulation.helper else { return }
        let point = IsoProjection.point(worker.position), depth = IsoProjection.depth(worker.position)
        helper.position = point
        helper.zPosition = depth
        helper.setGlow(simulation.rain)
        helper.animate(dt, velocity: worker.velocity)
        helperStack.position = CGPoint(x: point.x - helper.facing * 15, y: point.y + 14)
        helperStack.zPosition = depth - 0.2
        // No MAX sign: that one is for the player.
        helperStack.update(dt, count: worker.carried, isFull: false, velocity: worker.velocity, facing: helper.facing)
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
            // A boss rises out of its portal.
            node.setScale(fighter.summonRemaining > 0 ? CGFloat(1 - fighter.summonRemaining / simulation.config.boss.summonSeconds).squareRoot() : 1)
            node.setGlow(simulation.rain)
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
            if t == 0 {
                let body = dying.remove(at: index)
                idleBodies.give(body.node, key: body.look)
            }
        }
    }

    /// The fighter's body, rebuilt whenever it changes to a new skin tier.
    private func node(for fighter: Fighter) -> CharacterNode {
        if let body = fighters[fighter.id] {
            if body.tier == fighter.skinTier { return body.node }
            body.node.removeFromParent()
        }
        let look = CharacterLook.fighter(fighter.kind, tier: fighter.skinTier)
        let key = "\(look.name).\(look.tier.key)"
        let node = idleBodies.take(key) ?? newBody(look, isEnemy: look.tier.side == .enemy)
        node.reset()
        node.pop()
        fighters[fighter.id] = Body(node: node, tier: fighter.skinTier, look: key)
        return node
    }

    private func newBody(_ look: CharacterLook, isEnemy: Bool) -> CharacterNode {
        let node = CharacterNode(look: look, baker: baker, team: isEnemy ? .enemy : .ally)
        addChild(node)
        return node
    }

    /// A small sprite from the pool, or a new one.
    private func sprite(_ key: String, finish: Finish? = nil, draw: @MainActor () -> SKNode) -> SKSpriteNode {
        if let used = idleSprites.take(key) { return used }
        let new = baker.sprite(key, finish: finish, draw: draw)
        new.name = key
        addChild(new)
        return new
    }

    private func putAway(_ sprite: SKSpriteNode?) {
        guard let sprite, let key = sprite.name else { return }
        idleSprites.give(sprite, key: key)
    }

    private func updateArrows() {
        let live = Set(simulation.projectiles.map(\.id))
        for id in arrows.keys where !live.contains(id) {
            putAway(arrows.removeValue(forKey: id))
        }
        for projectile in simulation.projectiles {
            let height = arcHeight(projectile)
            let point = IsoProjection.point(projectile.position, height: height)
            if let arrow = arrows[projectile.id] {
                arrow.zRotation = atan2(point.y - arrow.position.y, point.x - arrow.position.x)
                arrow.position = point
                arrow.isHidden = false
            } else {
                let isFlask = projectile.splashRadius > 0
                let arrow = isFlask ? sprite("flask", draw: SpriteFactory.flask) : sprite("arrow", draw: SpriteFactory.arrow)
                arrow.position = point
                arrow.zPosition = 850
                // Hidden for one frame, until its direction is known.
                arrow.isHidden = true
                arrow.zRotation = 0
                arrows[projectile.id] = arrow
            }
        }
    }

    private func updateLooseCoins() {
        let live = Set(simulation.looseCoins.map(\.id))
        for id in looseCoins.keys where !live.contains(id) {
            putAway(looseCoins.removeValue(forKey: id))
        }
        for coin in simulation.looseCoins {
            let node = looseCoins[coin.id] ?? {
                let new = sprite("coin", finish: .figure, draw: SpriteFactory.coin)
                new.setScale(0.85)
                looseCoins[coin.id] = new
                return new
            }()
            let hop = coin.isPulled ? 26 : 9 + abs(sin(time * 4 + CGFloat(coin.id))) * 5
            node.position = IsoProjection.point(coin.position, height: hop)
            node.zPosition = coin.isPulled ? 860 : IsoProjection.depth(coin.position)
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
            isNeeded = simulation.carried == 0 && (simulation.heroPosition.x < field.origin.x || simulation.heroPosition.y < field.origin.y)
        }
        let isShown = isNeeded && simulation.controlledID == nil
        guide.isHidden = !isShown
        guard isShown else { return }
        let from = IsoProjection.point(simulation.heroPosition, height: 14)
        let to = IsoProjection.point(target)
        let angle = atan2(to.y - from.y, to.x - from.x)
        let reach = 58 + sin(time * 7) * 5
        guide.position = CGPoint(x: from.x + cos(angle) * reach, y: from.y + sin(angle) * reach)
        guide.zRotation = angle
    }
}
