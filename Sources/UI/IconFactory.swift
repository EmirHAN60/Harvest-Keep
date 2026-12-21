import SpriteKit

/// Vector icons for the HUD, drawn around the origin at roughly 30 points.
@MainActor
enum IconFactory {
    static func icon(for action: PurchaseAction) -> SKNode {
        switch action {
        case .unit(let kind): return portrait(kind)
        case .healCastle: return heart(size: 26)
        case .upgradeCastle: return tower()
        }
    }

    static func heart(size: CGFloat) -> SKNode {
        let s = size / 2
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: -s))
        path.addCurve(to: CGPoint(x: 0, y: s * 0.55), control1: CGPoint(x: -s * 1.9, y: s * 0.2), control2: CGPoint(x: -s * 0.8, y: s * 1.5))
        path.addCurve(to: CGPoint(x: 0, y: -s), control1: CGPoint(x: s * 0.8, y: s * 1.5), control2: CGPoint(x: s * 1.9, y: s * 0.2))
        path.closeSubpath()
        let shape = SKShapeNode(path: path)
        shape.fillColor = Theme.danger
        shape.strokeColor = .white
        shape.lineWidth = 1.5
        return shape
    }

    static func pause() -> SKNode {
        Shape.group([-5, 5].map { (x: CGFloat) in
            Shape.roundedRect(CGRect(x: x - 2.5, y: -8, width: 5, height: 16), radius: 2, fill: Theme.text)
        })
    }

    static func replay() -> SKNode {
        let arc = CGMutablePath()
        arc.addArc(center: .zero, radius: 13, startAngle: 0.9, endAngle: 0.1, clockwise: false)
        let ring = SKShapeNode(path: arc)
        ring.strokeColor = .white
        ring.fillColor = .clear
        ring.lineWidth = 5
        ring.lineCap = .round
        return Shape.group([
            ring,
            Shape.polygon([CGPoint(x: 5, y: 3), CGPoint(x: 21, y: 3), CGPoint(x: 13, y: -8)].map {
                CGPoint(x: $0.x, y: $0.y + 2)
            }, fill: .white)
        ])
    }

    private static func portrait(_ kind: UnitKind) -> SKNode {
        let look = CharacterLook.unit(kind)
        let torso = look.drawTorso()
        torso.position = CGPoint(x: -3, y: -26)
        let weapon = look.drawWeapon()
        weapon.position = CGPoint(x: 11, y: -8)
        weapon.zRotation = -0.3
        let icon = Shape.group([torso, weapon])
        icon.setScale(0.78)
        return icon
    }

    private static func tower() -> SKNode {
        Shape.group([
            Shape.roundedRect(CGRect(x: -9, y: -14, width: 18, height: 20), radius: 1, fill: Theme.stone),
            Shape.polygon([
                CGPoint(x: -12, y: 4), CGPoint(x: 12, y: 4), CGPoint(x: 12, y: 13), CGPoint(x: 6, y: 13), CGPoint(x: 6, y: 9),
                CGPoint(x: 3, y: 9), CGPoint(x: 3, y: 13), CGPoint(x: -3, y: 13), CGPoint(x: -3, y: 9),
                CGPoint(x: -6, y: 9), CGPoint(x: -6, y: 13), CGPoint(x: -12, y: 13)
            ], fill: Theme.stone.shaded(1.1)),
            Shape.polygon([
                CGPoint(x: 0, y: 3), CGPoint(x: 7, y: -4), CGPoint(x: 3, y: -4), CGPoint(x: 3, y: -11),
                CGPoint(x: -3, y: -11), CGPoint(x: -3, y: -4), CGPoint(x: -7, y: -4)
            ], fill: Theme.positive)
        ])
    }
}
