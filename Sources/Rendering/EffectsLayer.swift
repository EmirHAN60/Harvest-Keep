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
    private static let limit = 220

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
