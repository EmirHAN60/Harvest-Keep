import Foundation

/// A point or direction on the ground plane, measured in tiles.
struct Vec2: Equatable {
    var x: Double
    var y: Double

    static let zero = Vec2(x: 0, y: 0)

    init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    init(_ x: Double, _ y: Double) {
        self.init(x: x, y: y)
    }

    var length: Double { (x * x + y * y).squareRoot() }

    var normalized: Vec2 {
        let magnitude = length
        return magnitude > 0.000_1 ? self * (1 / magnitude) : .zero
    }

    func distance(to other: Vec2) -> Double { (self - other).length }

    static func + (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x + b.x, a.y + b.y) }
    static func - (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x - b.x, a.y - b.y) }
    static func * (a: Vec2, scale: Double) -> Vec2 { Vec2(a.x * scale, a.y * scale) }
    static func += (a: inout Vec2, b: Vec2) { a = a + b }
}

extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }

    /// Linear interpolation from `self` to `end`.
    func lerp(to end: Double, _ t: Double) -> Double { self + (end - self) * t }
}
