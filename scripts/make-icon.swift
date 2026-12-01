// 앱 아이콘 원본(1024×1024 PNG)을 그린다.
// 사용법: swift scripts/make-icon.swift <출력.png>
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024.0
let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

func rgb(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: a) }
func circle(_ x: Double, _ y: Double, _ r: Double) -> CGRect { CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2) }
func gradient(_ a: CGColor, _ b: CGColor) -> CGGradient { CGGradient(colorsSpace: nil, colors: [a, b] as CFArray, locations: [0, 1])! }

// macOS 아이콘 격자: 1024 캔버스 안의 824 둥근 사각형
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0, 0, 0, 0.35))
ctx.addPath(tilePath)
ctx.setFillColor(rgb(0.1, 0.16, 0.38))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(tilePath)
ctx.clip()

// 밤하늘
ctx.drawLinearGradient(gradient(rgb(0.07, 0.11, 0.3), rgb(0.29, 0.43, 0.75)),
                       start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY), options: [])

// 달
let moon = CGPoint(x: 735, y: 700)
ctx.drawRadialGradient(gradient(rgb(1, 1, 0.9, 0.35), rgb(1, 1, 0.9, 0)), startCenter: moon, startRadius: 40,
                       endCenter: moon, endRadius: 170, options: [])
ctx.setFillColor(rgb(1, 0.98, 0.88))
ctx.fillEllipse(in: circle(moon.x, moon.y, 48))

// 눈송이
var seed: UInt64 = 7
func rand() -> Double {
    seed = seed &* 6364136223846793005 &+ 1442695040888963407
    return Double(seed >> 11) / Double(1 << 53)
}
for _ in 0..<70 {
    let r = 4 + rand() * 9
    ctx.setFillColor(rgb(1, 1, 1, 0.55 + rand() * 0.45))
    ctx.fillEllipse(in: circle(tile.minX + rand() * tile.width, 260 + rand() * 560, r))
}

// 눈 언덕
let hill = CGMutablePath()
hill.move(to: CGPoint(x: tile.minX, y: tile.minY))
hill.addLine(to: CGPoint(x: tile.minX, y: 300))
hill.addCurve(to: CGPoint(x: tile.maxX, y: 270), control1: CGPoint(x: 380, y: 380), control2: CGPoint(x: 650, y: 220))
hill.addLine(to: CGPoint(x: tile.maxX, y: tile.minY))
hill.closeSubpath()
ctx.addPath(hill)
ctx.setFillColor(rgb(0.93, 0.96, 1))
ctx.fillPath()

// 눈사람
let snow = gradient(rgb(1, 1, 1), rgb(0.78, 0.85, 0.95))
for (x, y, r) in [(500.0, 400.0, 150.0), (500, 615, 100)] {
    ctx.saveGState()
    ctx.addEllipse(in: circle(x, y, r))
    ctx.clip()
    ctx.drawRadialGradient(snow, startCenter: CGPoint(x: x - r * 0.35, y: y + r * 0.35), startRadius: 0,
                           endCenter: CGPoint(x: x, y: y), endRadius: r * 1.1, options: [.drawsAfterEndLocation])
    ctx.restoreGState()
}
ctx.setFillColor(rgb(0.12, 0.12, 0.16))
for (x, y, r) in [(465.0, 640.0, 12.0), (535, 640, 12), (500, 430, 11), (500, 370, 11), (500, 310, 11)] {
    ctx.fillEllipse(in: circle(x, y, r))
}
for i in -2...2 {
    let x = 500 + Double(i) * 17
    ctx.fillEllipse(in: circle(x, 580 + abs(Double(i)) * 6, 5.5))
}
let nose = CGMutablePath()
nose.move(to: CGPoint(x: 500, y: 622))
nose.addLine(to: CGPoint(x: 590, y: 602))
nose.addLine(to: CGPoint(x: 500, y: 598))
nose.closeSubpath()
ctx.addPath(nose)
ctx.setFillColor(rgb(1, 0.55, 0.12))
ctx.fillPath()

// 목도리
let red = rgb(0.86, 0.15, 0.2)
ctx.setFillColor(red)
ctx.addPath(CGPath(roundedRect: CGRect(x: 405, y: 505, width: 190, height: 42), cornerWidth: 20, cornerHeight: 20, transform: nil))
ctx.fillPath()
ctx.addPath(CGPath(roundedRect: CGRect(x: 535, y: 420, width: 42, height: 105), cornerWidth: 16, cornerHeight: 16, transform: nil))
ctx.fillPath()

// 털모자
let cap = CGMutablePath()
cap.addArc(center: CGPoint(x: 500, y: 668), radius: 92, startAngle: 0, endAngle: .pi, clockwise: false)
cap.closeSubpath()
ctx.addPath(cap)
ctx.setFillColor(rgb(0.1, 0.62, 0.7))
ctx.fillPath()
ctx.setFillColor(rgb(0.97, 0.97, 1))
ctx.addPath(CGPath(roundedRect: CGRect(x: 402, y: 652, width: 196, height: 34), cornerWidth: 16, cornerHeight: 16, transform: nil))
ctx.fillPath()
ctx.fillEllipse(in: circle(500, 772, 24))

// 아이콘 윗변에 소복이 쌓인 눈
let cap2 = CGMutablePath()
cap2.move(to: CGPoint(x: tile.minX, y: tile.maxY))
cap2.addLine(to: CGPoint(x: tile.minX, y: tile.maxY - 40))
var x = tile.minX
while x < tile.maxX {
    let w = 60 + rand() * 50
    cap2.addQuadCurve(to: CGPoint(x: min(x + w, tile.maxX), y: tile.maxY - 34 - rand() * 18),
                      control: CGPoint(x: x + w / 2, y: tile.maxY - 8 - rand() * 14))
    x += w
}
cap2.addLine(to: CGPoint(x: tile.maxX, y: tile.maxY))
cap2.closeSubpath()
ctx.addPath(cap2)
ctx.setFillColor(rgb(0.97, 0.98, 1))
ctx.fillPath()

ctx.restoreGState()

let url = URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL
let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
guard CGImageDestinationFinalize(dest) else { fatalError("PNG 저장 실패") }
