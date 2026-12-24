import SpriteKit

/// The last pass over a baked picture: a lit edge towards the sun, a shaded edge away from it,
/// a thin dark outline and fine grain. It grounds the art without costing anything while playing.
struct Finish {
    let outline: CGFloat
    let rim: CGFloat
    let grain: CGFloat

    static let figure = Finish(outline: 1, rim: 1.3, grain: 0.05)
    static let building = Finish(outline: 0.9, rim: 1.4, grain: 0.13)
    static let plant = Finish(outline: 0.7, rim: 1.6, grain: 0.16)

    /// Room for the outline on every side, in points.
    static let padding: CGFloat = 2
}

@MainActor
extension Finish {
    /// Returns the finished picture with `padding` around it, or nil if there is no memory for it.
    func apply(to picture: CGImage, scale: CGFloat) -> CGImage? {
        let pad = (Self.padding * scale).rounded()
        let width = picture.width + Int(pad) * 2, height = picture.height + Int(pad) * 2
        let full = CGRect(x: 0, y: 0, width: width, height: height)
        let inner = CGRect(x: pad, y: pad, width: CGFloat(picture.width), height: CGFloat(picture.height))
        guard let context = Self.context(width, height) else { return nil }
        context.draw(picture, in: inner)
        guard let mask = Self.mask(of: context, width: width, height: height) else { return nil }

        /// One flat color in the shape that `paint` leaves behind.
        func tinted(_ color: UIColor, paint: (CGContext) -> Void) -> CGImage? {
            guard let layer = Self.context(width, height) else { return nil }
            paint(layer)
            layer.setBlendMode(.sourceIn)
            layer.setFillColor(color.cgColor)
            layer.fill(full)
            return layer.makeImage()
        }
        /// The strip along the edges that face away from `offset`.
        func edge(_ color: UIColor, offset: CGFloat) -> CGImage? {
            tinted(color) { layer in
                layer.draw(mask, in: full)
                layer.setBlendMode(.destinationOut)
                layer.draw(mask, in: full.offsetBy(dx: offset, dy: -offset))
            }
        }

        context.setBlendMode(.sourceAtop)
        if let tile = Grain.fine {
            context.setAlpha(grain)
            let side = CGFloat(tile.width) * scale * 0.6
            context.draw(tile, in: CGRect(x: 0, y: 0, width: side, height: side), byTiling: true)
        }
        if let light = edge(UIColor(hex: 0xFFF3D6), offset: rim * scale) {
            context.setAlpha(0.42)
            context.draw(light, in: full)
        }
        if let shade = edge(UIColor(hex: 0x17131F), offset: -rim * scale) {
            context.setAlpha(0.34)
            context.draw(shade, in: full)
        }
        let border = tinted(Theme.outline) { layer in
            for step in 0..<8 {
                let angle = CGFloat(step) * .pi / 4
                layer.draw(mask, in: full.offsetBy(dx: cos(angle) * outline * scale, dy: sin(angle) * outline * scale))
            }
        }
        if let border {
            context.setBlendMode(.destinationOver)
            context.setAlpha(0.72)
            context.draw(border, in: full)
        }
        return context.makeImage()
    }

    /// White where the picture is solid. Soft shadows and glows are see-through and must not get an edge.
    private static func mask(of source: CGContext, width: Int, height: Int) -> CGImage? {
        guard let copy = context(width, height), let from = source.data, let into = copy.data else { return nil }
        let rows = min(source.bytesPerRow, copy.bytesPerRow)
        for y in 0..<height {
            let input = (from + y * source.bytesPerRow).assumingMemoryBound(to: UInt8.self)
            let output = (into + y * copy.bytesPerRow).assumingMemoryBound(to: UInt32.self)
            var x = 0
            while x < width, x * 4 < rows {
                output[x] = input[x * 4 + 3] > 225 ? .max : 0
                x += 1
            }
        }
        return copy.makeImage()
    }

    private static func context(_ width: Int, _ height: Int) -> CGContext? {
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        // Everything is drawn at its own size, so smoothing would only cost time.
        context?.interpolationQuality = .none
        return context
    }
}

/// Small repeating pictures of light and dark specks.
@MainActor
enum Grain {
    /// For characters and buildings.
    static let fine = tile(size: 128, count: 1500, longest: 2.5)
    /// For grass, soil and roads.
    static let coarse = tile(size: 256, count: 2600, longest: 5)

    private static func tile(size: Int, count: Int, longest: CGFloat) -> CGImage? {
        guard let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        // A fixed pattern, so every run looks the same.
        var seed = 7
        func random() -> CGFloat {
            seed = seed * 16807 % 2_147_483_647
            return CGFloat(seed) / 2_147_483_647
        }
        for _ in 0..<count {
            let isDark = random() < 0.55
            context.setFillColor(UIColor(white: isDark ? 0 : 1, alpha: 0.3 + random() * 0.7).cgColor)
            context.fill(CGRect(x: random() * CGFloat(size), y: random() * CGFloat(size), width: 1 + random() * longest, height: 1 + random() * 1.4))
        }
        return context.makeImage()
    }
}
