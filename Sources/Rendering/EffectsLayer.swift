import SpriteKit

/// Lightweight particles. Sprites are reused, so bursts never allocate during play.
@MainActor
final class EffectsLayer: SKNode {
    private final class Particle {
        let sprite: SKSpriteNode
        var velocity = CGVector.zero
        var gravity: CGFloat = 0
        var life: CGFloat = 0
        var age: CGFloat = 0
        var spin: CGFloat = 0
        var startScale: CGFloat = 1
        var endScale: CGFloat = 0
        init(sprite: SKSpriteNode) { self.sprite = sprite }
    }

    private let baker: TextureBaker
    private var active: [Particle] = []
    private var idle: [Particle] = []
    private static let limit = 320
    private struct FloatingNumber {
        let label: SKLabelNode
        var age: CGFloat
        let drift: CGFloat
    }
    private var numbers: [FloatingNumber] = []
    private var idleLabels: [SKLabelNode] = []
    private static let numberLimit = 26
    private static let numberSeconds: CGFloat = 0.65

    init(baker: TextureBaker) {
        self.baker = baker
        super.init()
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Effects are created in code")
    }

    func burst(at point: CGPoint, depth: CGFloat, color: UIColor, count: Int, speed: CGFloat, size: CGFloat = 0.7) {
        for _ in 0..<count {
            guard let particle = take() else { return }
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let force = CGFloat.random(in: 0.4...1) * speed
            particle.velocity = CGVector(dx: cos(angle) * force, dy: abs(sin(angle)) * force + speed * 0.4)
            particle.gravity = -speed * 3.2
            particle.life = CGFloat.random(in: 0.35...0.6)
            particle.spin = CGFloat.random(in: -8...8)
            particle.startScale = size * CGFloat.random(in: 0.7...1.2)
            particle.endScale = 0.1
            show(particle, at: point, depth: depth, color: color, stretch: 0.55)
        }
    }

    /// A small number that floats up from a hit or a heal.
    func number(_ text: String, at point: CGPoint, color: UIColor, isBig: Bool) {
        guard let label = idleLabels.popLast() ?? makeLabel() else { return }
        label.text = text
        label.fontColor = color
        label.fontSize = isBig ? 21 : 14
        label.position = point
        label.alpha = 1
        label.isHidden = false
        numbers.append(FloatingNumber(label: label, age: 0, drift: CGFloat.random(in: -16...16)))
    }

    private func makeLabel() -> SKLabelNode? {
        guard numbers.count < Self.numberLimit else { return nil }
        let label = Shape.label("", size: 14)
        label.zPosition = 996
        addChild(label)
        return label
    }

    private func updateNumbers(_ dt: CGFloat) {
        for index in numbers.indices.reversed() {
            numbers[index].age += dt
            let number = numbers[index]
            let t = number.age / Self.numberSeconds
            if t >= 1 {
                number.label.isHidden = true
                idleLabels.append(number.label)
                numbers.remove(at: index)
                continue
            }
            number.label.position.x += number.drift * dt
            number.label.position.y += 62 * (1 - t) * dt
            number.label.alpha = min(1, (1 - t) * 2.5)
            number.label.setScale(1 + max(0, 0.18 - number.age) * 3)
        }
    }

    /// A glowing portal, a beam of light and sparks where a boss arrives.
    func summon(at point: CGPoint, depth: CGFloat, seconds: Double) {
        let portal = Shape.group([
            Shape.soft(width: 230, height: 130, color: Theme.summon, alpha: 0.8),
            Shape.ellipse(width: 150, height: 82, fill: UIColor(hex: 0x1A0B2E)),
            Shape.ellipse(width: 112, height: 60, fill: Theme.summon.shaded(0.55))
        ])
        portal.position = point
        portal.zPosition = depth - 8
        portal.setScale(0.05)
        portal.run(.sequence([.scale(to: 1, duration: seconds * 0.3), .wait(forDuration: seconds * 0.7), .scale(to: 0.05, duration: 0.35), .removeFromParent()]))
        addChild(portal)

        let beam = Shape.soft(width: 120, height: 620, color: Theme.summon, alpha: 0, at: CGPoint(x: point.x, y: point.y + 200))
        beam.blendMode = .add
        beam.zPosition = 994
        beam.run(.sequence([.fadeAlpha(to: 0.75, duration: seconds * 0.35), .wait(forDuration: seconds * 0.45), .fadeOut(withDuration: seconds * 0.4), .removeFromParent()]))
        addChild(beam)
        burst(at: point, depth: depth + 5, color: Theme.summon, count: 30, speed: 220, size: 1.3)
    }

    func dust(at point: CGPoint, depth: CGFloat) {
        guard let particle = take() else { return }
        particle.velocity = CGVector(dx: CGFloat.random(in: -8...8), dy: CGFloat.random(in: 8...18))
        particle.gravity = 0
        particle.life = 0.45
        particle.spin = 0
        particle.startScale = 0.6
        particle.endScale = 1.6
        show(particle, at: point, depth: depth, color: Theme.laneEdge, stretch: 1)
    }

    func update(_ dt: CGFloat) {
        updateNumbers(dt)
        var remaining: [Particle] = []
        for particle in active {
            particle.age += dt
            guard particle.age < particle.life else {
                particle.sprite.isHidden = true
                idle.append(particle)
                continue
            }
            let t = particle.age / particle.life
            particle.velocity.dy += particle.gravity * dt
            particle.sprite.position.x += particle.velocity.dx * dt
            particle.sprite.position.y += particle.velocity.dy * dt
            particle.sprite.zRotation += particle.spin * dt
            particle.sprite.setScale(particle.startScale + (particle.endScale - particle.startScale) * t)
            particle.sprite.alpha = 1 - t * t
            remaining.append(particle)
        }
        active = remaining
    }

    private func take() -> Particle? {
        if let particle = idle.popLast() { return particle }
        guard active.count < Self.limit else { return nil }
        let sprite = baker.sprite("dot", draw: SpriteFactory.dot)
        addChild(sprite)
        return Particle(sprite: sprite)
    }

    private func show(_ particle: Particle, at point: CGPoint, depth: CGFloat, color: UIColor, stretch: CGFloat) {
        particle.age = 0
        particle.sprite.isHidden = false
        particle.sprite.alpha = 1
        particle.sprite.position = point
        particle.sprite.zPosition = depth
        particle.sprite.color = color
        particle.sprite.colorBlendFactor = 1
        particle.sprite.setScale(1)
        particle.sprite.size = CGSize(width: 10, height: 10 * stretch)
        particle.sprite.setScale(particle.startScale)
        active.append(particle)
    }
}
