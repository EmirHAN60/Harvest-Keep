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

    static func pickaxe() -> SKNode {
        let head = CGMutablePath()
        head.move(to: CGPoint(x: -19, y: 5))
        head.addQuadCurve(to: CGPoint(x: 0, y: 19), control: CGPoint(x: -9, y: 19))
        head.addQuadCurve(to: CGPoint(x: 19, y: 5), control: CGPoint(x: 9, y: 19))
        head.addQuadCurve(to: CGPoint(x: 0, y: 11.5), control: CGPoint(x: 8, y: 12))
        head.addQuadCurve(to: CGPoint(x: -19, y: 5), control: CGPoint(x: -8, y: 12))
        head.closeSubpath()
        let blade = SKShapeNode(path: head)
        blade.fillColor = Theme.steel
        blade.strokeColor = Theme.outline
        blade.lineWidth = 1.2
        let icon = Shape.group([
            Shape.stroke([(0, -20), (0, 15)], Theme.wood.shaded(0.7), 6),
            Shape.stroke([(0, -20), (0, 15)], Theme.wood.shaded(1.35), 3.5),
            blade,
            Shape.bar(-3.5, 10, 7, 10, 1.5, Theme.steel.shaded(0.7))
        ])
        icon.zRotation = -.pi / 4
        return icon
    }

    static func pause() -> SKNode {
        Shape.group([-5, 5].map { (x: CGFloat) in
            Shape.roundedRect(CGRect(x: x - 2.5, y: -8, width: 5, height: 16), radius: 2, fill: Theme.text)
        })
    }

    static func play() -> SKNode {
        Shape.polygon([CGPoint(x: -8, y: 12), CGPoint(x: -8, y: -12), CGPoint(x: 13, y: 0)], fill: .white)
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

    static func icon(for skill: SkillKind) -> SKNode {
        switch skill {
        case .frost:
            let arms = (0..<3).map { turn -> SKNode in
                let arm = Shape.group([
                    Shape.line([CGPoint(x: 0, y: -13), CGPoint(x: 0, y: 13)], color: .white, width: 3),
                    Shape.line([CGPoint(x: -4, y: 11), CGPoint(x: 0, y: 7), CGPoint(x: 4, y: 11)], color: .white, width: 2),
                    Shape.line([CGPoint(x: -4, y: -11), CGPoint(x: 0, y: -7), CGPoint(x: 4, y: -11)], color: .white, width: 2)
                ])
                arm.zRotation = CGFloat(turn) * .pi / 3
                return arm
            }
            return Shape.group(arms)
        case .meteor:
            let meteor = SpriteFactory.meteor()
            meteor.setScale(0.5)
            meteor.position = CGPoint(x: -5, y: -7)
            return Shape.group([meteor])
        case .rage:
            let blades = [-0.7, 0.7].map { (angle: CGFloat) -> SKNode in
                let blade = Shape.group([
                    Shape.polygon([CGPoint(x: -2.5, y: -5), CGPoint(x: 2.5, y: -5), CGPoint(x: 2.5, y: 11), CGPoint(x: 0, y: 16), CGPoint(x: -2.5, y: 11)], fill: .white),
                    Shape.line([CGPoint(x: -5, y: -6), CGPoint(x: 5, y: -6)], color: Theme.coin, width: 3),
                    Shape.line([CGPoint(x: 0, y: -7), CGPoint(x: 0, y: -13)], color: Theme.wood, width: 3)
                ])
                blade.zRotation = angle
                return blade
            }
            return Shape.group(blades)
        case .goldRush:
            let coin = SpriteFactory.coin()
            coin.position = CGPoint(x: -4, y: -4)
            let second = SpriteFactory.coin()
            second.position = CGPoint(x: 5, y: 4)
            return Shape.group([coin, second])
        case .shield:
            func outline(_ scale: CGFloat, _ color: UIColor) -> SKNode {
                Shape.polygon([(0, 14), (11, 9), (10, -4), (0, -14), (-10, -4), (-11, 9)].map { (x: CGFloat, y: CGFloat) in
                    CGPoint(x: x * scale, y: y * scale)
                }, fill: color)
            }
            return Shape.group([outline(1, .white), outline(0.72, Theme.color(of: .shield))])
        }
    }

    /// Shop picture for Remove Ads, a skin or a bundle.
    static func icon(for perks: Set<Perk>) -> SKNode {
        if perks.contains(.removeAds) {
            return Shape.group([
                Shape.roundedRect(CGRect(x: -17, y: -12, width: 34, height: 24), radius: 5, fill: Theme.text),
                Shape.polygon([CGPoint(x: -5, y: 7), CGPoint(x: -5, y: -7), CGPoint(x: 8, y: 0)], fill: Theme.panel),
                Shape.line([CGPoint(x: -17, y: -16), CGPoint(x: 17, y: 16)], color: Theme.danger, width: 5)
            ])
        }
        var parts: [SKNode] = []
        let isBundle = perks.count > 1
        if perks.contains(.castleSkin) {
            let castle = CastleArt.draw(level: 4, isFrosted: true)
            castle.setScale(isBundle ? 0.2 : 0.23)
            castle.position = CGPoint(x: isBundle ? -5 : 0, y: -14)
            parts.append(Shape.group([castle]))
        }
        if perks.contains(.farmerSkin) {
            let farmer = CharacterLook.hero(tier: 0, isFestive: true).drawTorso()
            farmer.setScale(isBundle ? 0.62 : 0.86)
            farmer.position = CGPoint(x: isBundle ? 13 : 0, y: isBundle ? -20 : -27)
            parts.append(Shape.group([farmer]))
        }
        return Shape.group(parts)
    }

    static func cross() -> SKNode {
        Shape.group([
            Shape.line([CGPoint(x: -6, y: -6), CGPoint(x: 6, y: 6)], color: .white, width: 4),
            Shape.line([CGPoint(x: -6, y: 6), CGPoint(x: 6, y: -6)], color: .white, width: 4)
        ])
    }

    static func portrait(_ kind: UnitKind) -> SKNode {
        let look = CharacterLook.unit(kind, tier: 0)
        let torso = look.drawTorso()
        torso.position = CGPoint(x: -3, y: -28)
        let weapon = look.drawWeapon()
        weapon.position = CGPoint(x: 8, y: -10)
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
