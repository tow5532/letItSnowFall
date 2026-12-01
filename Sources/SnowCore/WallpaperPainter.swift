import CoreGraphics
import Foundation

/// 겨울 풍경 배경화면을 코드로 그린다. 같은 테마와 크기면 항상 같은 그림이 나온다.
public enum WallpaperPainter {
    public typealias RGB = (r: Double, g: Double, b: Double)

    public struct Theme {
        public let name: String
        let skyTop: RGB
        let skyBottom: RGB
        var stars = false
        var moon = false
        var sun = false
        var aurora = false
        /// 뒤쪽 산부터 앞쪽 산 순서
        let ridges: [RGB]
        let trees: Int
        let treeColor: RGB
        let snow: RGB
        let seed: UInt64
    }

    public static let themes: [Theme] = [
        Theme(name: "고요한 밤", skyTop: (0.03, 0.06, 0.18), skyBottom: (0.15, 0.22, 0.42), stars: true, moon: true,
              ridges: [(0.22, 0.28, 0.45), (0.14, 0.18, 0.32)], trees: 18, treeColor: (0.05, 0.12, 0.12), snow: (0.85, 0.9, 1), seed: 1),
        Theme(name: "새벽 설산", skyTop: (0.45, 0.55, 0.8), skyBottom: (0.98, 0.78, 0.75),
              ridges: [(0.75, 0.78, 0.9), (0.55, 0.6, 0.78)], trees: 10, treeColor: (0.2, 0.28, 0.35), snow: (0.97, 0.95, 0.97), seed: 2),
        Theme(name: "오로라", skyTop: (0.01, 0.03, 0.08), skyBottom: (0.05, 0.15, 0.2), stars: true, aurora: true,
              ridges: [(0.08, 0.12, 0.18)], trees: 25, treeColor: (0.02, 0.05, 0.06), snow: (0.7, 0.8, 0.85), seed: 3),
        Theme(name: "한낮 설원", skyTop: (0.35, 0.6, 0.92), skyBottom: (0.8, 0.9, 1), sun: true,
              ridges: [(0.85, 0.9, 0.97), (0.7, 0.8, 0.92)], trees: 8, treeColor: (0.15, 0.35, 0.3), snow: (1, 1, 1), seed: 4),
        Theme(name: "노을 숲", skyTop: (0.3, 0.2, 0.45), skyBottom: (1, 0.6, 0.35), sun: true,
              ridges: [(0.45, 0.3, 0.45), (0.3, 0.2, 0.35)], trees: 30, treeColor: (0.12, 0.08, 0.15), snow: (0.95, 0.85, 0.85), seed: 5),
        Theme(name: "깊은 숲", skyTop: (0.08, 0.18, 0.2), skyBottom: (0.35, 0.5, 0.5),
              ridges: [(0.2, 0.32, 0.33), (0.12, 0.22, 0.22)], trees: 60, treeColor: (0.04, 0.12, 0.1), snow: (0.85, 0.92, 0.92), seed: 6),
        Theme(name: "달빛 언덕", skyTop: (0.1, 0.12, 0.25), skyBottom: (0.35, 0.38, 0.55), stars: true, moon: true,
              ridges: [(0.4, 0.42, 0.6)], trees: 4, treeColor: (0.1, 0.1, 0.2), snow: (0.8, 0.82, 0.95), seed: 7),
        Theme(name: "흐린 눈날", skyTop: (0.6, 0.63, 0.68), skyBottom: (0.85, 0.86, 0.88),
              ridges: [(0.72, 0.74, 0.78), (0.62, 0.64, 0.68)], trees: 20, treeColor: (0.3, 0.33, 0.35), snow: (0.96, 0.96, 0.97), seed: 8),
        Theme(name: "보랏빛 황혼", skyTop: (0.15, 0.08, 0.3), skyBottom: (0.6, 0.35, 0.6), stars: true, moon: true,
              ridges: [(0.35, 0.2, 0.45), (0.25, 0.12, 0.35)], trees: 15, treeColor: (0.1, 0.05, 0.15), snow: (0.9, 0.85, 0.95), seed: 9),
        Theme(name: "별빛 침엽수", skyTop: (0, 0.02, 0.06), skyBottom: (0.05, 0.08, 0.18), stars: true,
              ridges: [(0.06, 0.09, 0.16)], trees: 40, treeColor: (0.01, 0.03, 0.05), snow: (0.55, 0.6, 0.7), seed: 10),
    ]

    public static func paint(_ theme: Theme, width: Int, height: Int) -> CGImage? {
        guard let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        var rng = SplitMix64(state: theme.seed)
        let w = Double(width), h = Double(height), unit = h / 1080

        let sky = CGGradient(colorsSpace: nil, colors: [color(theme.skyTop), color(theme.skyBottom)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(sky, start: CGPoint(x: 0, y: h), end: CGPoint(x: 0, y: h * 0.3),
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])

        if theme.stars {
            for _ in 0..<Int(w * h / 9000) {
                let r = Double.random(in: 0.5...1.8, using: &rng) * unit
                ctx.setFillColor(color((1, 1, 1), alpha: .random(in: 0.3...0.9, using: &rng)))
                ctx.fillEllipse(in: CGRect(x: .random(in: 0..<w, using: &rng) - r, y: .random(in: h * 0.4..<h, using: &rng) - r,
                                           width: r * 2, height: r * 2))
            }
        }

        if theme.aurora {
            for band in 0..<5 {
                let baseY = h * (0.62 + 0.05 * Double(band))
                let phase = Double.random(in: 0...6, using: &rng)
                let path = CGMutablePath()
                path.move(to: CGPoint(x: 0, y: baseY + sin(phase) * h * 0.05))
                for x in stride(from: 0.0, through: w, by: w / 60) {
                    path.addLine(to: CGPoint(x: x, y: baseY + sin(x / w * .pi * 3 + phase) * h * 0.05))
                }
                ctx.addPath(path)
                ctx.setStrokeColor(color(band % 2 == 0 ? (0.3, 1, 0.6) : (0.4, 0.8, 1), alpha: 0.12))
                ctx.setLineWidth(h * 0.07)
                ctx.strokePath()
            }
        }

        if theme.moon || theme.sun {
            let center = theme.moon ? CGPoint(x: w * 0.78, y: h * 0.78) : CGPoint(x: w * 0.3, y: h * 0.55)
            let r = h * (theme.moon ? 0.05 : 0.07)
            let tint: RGB = theme.moon ? (1, 1, 0.92) : (1, 0.9, 0.7)
            let glow = CGGradient(colorsSpace: nil, colors: [color(tint, alpha: 0.35), color(tint, alpha: 0)] as CFArray, locations: [0, 1])!
            ctx.drawRadialGradient(glow, startCenter: center, startRadius: r, endCenter: center, endRadius: r * 5, options: [])
            ctx.setFillColor(color(tint))
            ctx.fillEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
        }

        for (i, ridge) in theme.ridges.enumerated() {
            let depth = Double(i)
            let base = h * (0.42 - 0.1 * depth)
            let rough = h * (0.14 - 0.03 * depth)
            let path = CGMutablePath()
            path.move(to: .zero)
            for x in stride(from: 0.0, through: w + w / 10, by: w / (14 - depth * 4)) {
                path.addLine(to: CGPoint(x: x, y: base + .random(in: -0.5...1, using: &rng) * rough))
            }
            path.addLine(to: CGPoint(x: w, y: 0))
            path.closeSubpath()
            ctx.addPath(path)
            ctx.setFillColor(color(ridge))
            ctx.fillPath()
        }

        let ground = CGMutablePath()
        ground.move(to: .zero)
        ground.addLine(to: CGPoint(x: 0, y: h * 0.14))
        ground.addCurve(to: CGPoint(x: w, y: h * 0.1), control1: CGPoint(x: w * 0.35, y: h * 0.2), control2: CGPoint(x: w * 0.65, y: h * 0.04))
        ground.addLine(to: CGPoint(x: w, y: 0))
        ground.closeSubpath()
        ctx.addPath(ground)
        ctx.setFillColor(color(theme.snow))
        ctx.fillPath()

        // 먼 나무(위쪽)부터 그려야 가까운 나무가 앞을 가린다
        var trees = (0..<theme.trees).map { _ in
            (x: Double.random(in: 0..<w, using: &rng), y: Double.random(in: h * 0.02...h * 0.13, using: &rng))
        }
        trees.sort { $0.y > $1.y }
        for tree in trees {
            let size = h * (0.2 - tree.y / h) * Double.random(in: 0.6...1.1, using: &rng)
            drawPine(ctx, x: tree.x, y: tree.y, height: size, color: color(theme.treeColor), snow: color(theme.snow))
        }

        return ctx.makeImage()
    }

    private static func drawPine(_ ctx: CGContext, x: Double, y: Double, height: Double, color: CGColor, snow: CGColor) {
        let tiers = 3
        for t in 0..<tiers {
            let k = Double(t)
            let bottom = y + height * (0.1 + k * 0.25)
            let top = bottom + height * 0.45
            let half = height * (0.32 - k * 0.07)
            for (fill, scale) in [(color, 1.0), (snow, 0.35)] {
                let capBottom = top - (top - bottom) * scale
                let capHalf = half * scale
                ctx.beginPath()
                ctx.move(to: CGPoint(x: x - capHalf, y: capBottom))
                ctx.addLine(to: CGPoint(x: x + capHalf, y: capBottom))
                ctx.addLine(to: CGPoint(x: x, y: top))
                ctx.closePath()
                ctx.setFillColor(fill)
                ctx.fillPath()
            }
        }
        ctx.setFillColor(color)
        ctx.fill(CGRect(x: x - height * 0.03, y: y, width: height * 0.06, height: height * 0.12))
    }

    private static func color(_ c: RGB, alpha: Double = 1) -> CGColor {
        CGColor(srgbRed: c.r, green: c.g, blue: c.b, alpha: alpha)
    }
}

/// 테마마다 같은 그림이 나오도록 씨앗값을 받는 난수 생성기
struct SplitMix64: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
