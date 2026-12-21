import SpriteKit

/// A floating joystick that appears wherever the thumb lands and follows it when dragged far.
@MainActor
final class VirtualJoystick: SKNode {
    private let knob: SKShapeNode
    private var touch: UITouch?
    private static let radius: CGFloat = 46
    private static let deadZone: CGFloat = 0.12

    /// Screen direction with a length of 0...1.
    private(set) var push = CGVector.zero

    override init() {
        knob = Shape.ellipse(width: 44, height: 44, fill: UIColor.white.withAlphaComponent(0.95))
        super.init()
        let ring = SKShapeNode(circleOfRadius: Self.radius)
        ring.fillColor = UIColor(hex: 0x000000, alpha: 0.12)
        ring.strokeColor = UIColor.white.withAlphaComponent(0.85)
        ring.lineWidth = 2.5
        addChild(ring)
        knob.zPosition = 0.1
        addChild(knob)
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("The joystick is created in code")
    }

    var isActive: Bool { touch != nil }

    func begin(_ touch: UITouch, at point: CGPoint) {
        self.touch = touch
        position = point
        knob.position = .zero
        push = .zero
        isHidden = false
    }

    func move(_ touches: Set<UITouch>, in space: SKNode) {
        guard let touch, touches.contains(touch) else { return }
        let point = touch.location(in: space)
        var offset = CGVector(dx: point.x - position.x, dy: point.y - position.y)
        let distance = (offset.dx * offset.dx + offset.dy * offset.dy).squareRoot()
        if distance > Self.radius {
            let excess = 1 - Self.radius / distance
            position.x += offset.dx * excess
            position.y += offset.dy * excess
            offset.dx -= offset.dx * excess
            offset.dy -= offset.dy * excess
        }
        knob.position = CGPoint(x: offset.dx, y: offset.dy)
        let strength = min(distance / Self.radius, 1)
        push = strength < Self.deadZone ? .zero : CGVector(dx: offset.dx / Self.radius, dy: offset.dy / Self.radius)
    }

    func end(_ touches: Set<UITouch>) {
        guard let touch, touches.contains(touch) else { return }
        cancel()
    }

    func cancel() {
        touch = nil
        push = .zero
        isHidden = true
    }
}
