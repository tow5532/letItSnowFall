import SpriteKit

enum Hat: Int, CaseIterable {
    case none, beanie, topHat, bucket

    var title: String { ["없음", "털모자", "중절모", "양동이"][rawValue] }
}

struct SnowmanStyle {
    var hat: Hat = .none
    var scarf = false
    var scarfColor: NSColor = .systemRed

    static func random() -> SnowmanStyle {
        SnowmanStyle(hat: Hat.allCases.randomElement()!, scarf: .random(),
                     scarfColor: [.systemRed, .systemBlue, .systemGreen, .systemPurple].randomElement()!)
    }
}

/// 눈덩이 또는 눈사람. node.position은 바닥 가운데.
final class Toy {
    let node = SKNode()
    var body: CGFloat
    /// 있으면 눈사람(머리 반지름), 없으면 눈덩이
    var head: CGFloat?
    var style = SnowmanStyle()
    var velocity = CGVector.zero
    var restingOn: Int?
    /// 공중에 뜬 뒤 가장 높았던 바닥 높이. 떨어진 높이로 부서짐을 판단한다.
    var peakY: CGFloat = 0

    init(body: CGFloat, head: CGFloat? = nil) {
        self.body = body
        self.head = head
        node.zPosition = 3
        rebuild()
    }

    var isSnowman: Bool { head != nil }
    var height: CGFloat { head.map { body * 2 + $0 * 1.8 } ?? body * 2 }
    var frame: CGRect { CGRect(x: node.position.x - body, y: node.position.y, width: body * 2, height: height) }
    var ball: SKSpriteNode? { node.childNode(withName: "ball") as? SKSpriteNode }

    func rebuild() {
        node.removeAllChildren()
        if let head {
            SnowmanArt.build(into: node, body: body, head: head, style: style)
        } else {
            let ball = SKSpriteNode(texture: SnowmanArt.ballTexture)
            ball.name = "ball"
            node.addChild(ball)
            resizeBall()
        }
    }

    func resizeBall() {
        ball?.size = CGSize(width: body * 2, height: body * 2)
        ball?.position = CGPoint(x: 0, y: body)
    }
}

/// 눈사람과 제설차 그림. 모두 이 앱에서 새로 그린 도형이다.
enum SnowmanArt {
    static let ballTexture: SKTexture = {
        let image = NSImage(size: NSSize(width: 64, height: 64), flipped: false) { rect in
            let circle = NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1))
            NSGradient(colors: [.white, NSColor(white: 0.82, alpha: 1)])?
                .draw(in: circle, relativeCenterPosition: NSPoint(x: -0.35, y: 0.35))
            // 굴릴 때 회전이 보이도록 얼룩 몇 개
            NSColor(white: 0.75, alpha: 0.8).setFill()
            for (x, y, r) in [(20.0, 40.0, 3.0), (42, 24, 2.5), (30, 16, 2), (46, 44, 2)] {
                NSBezierPath(ovalIn: NSRect(x: x, y: y, width: r, height: r)).fill()
            }
            return true
        }
        return SKTexture(image: image)
    }()

    static func build(into node: SKNode, body r1: CGFloat, head r2: CGFloat, style: SnowmanStyle) {
        let hy = r1 * 2 + r2 * 0.8   // 머리 중심 높이
        let brown = NSColor(red: 0.42, green: 0.27, blue: 0.14, alpha: 1)

        for side: CGFloat in [-1, 1] {
            let arm = CGMutablePath()
            arm.move(to: CGPoint(x: side * r1 * 0.7, y: r1 * 1.4))
            arm.addLine(to: CGPoint(x: side * r1 * 1.6, y: r1 * 2.0))
            arm.move(to: CGPoint(x: side * r1 * 1.35, y: r1 * 1.82))
            arm.addLine(to: CGPoint(x: side * r1 * 1.45, y: r1 * 2.15))
            node.addChild(stroke(arm, brown, width: max(1.5, r1 * 0.08)))
        }
        node.addChild(ball(radius: r1, center: CGPoint(x: 0, y: r1)))
        node.addChild(ball(radius: r2, center: CGPoint(x: 0, y: hy)))

        for y in [1.55, 1.15, 0.75] {
            node.addChild(dot(CGPoint(x: 0, y: r1 * y), r1 * 0.07, .black))
        }
        for side: CGFloat in [-1, 1] {
            node.addChild(dot(CGPoint(x: side * r2 * 0.35, y: hy + r2 * 0.2), r2 * 0.1, .black))
        }
        for i in -2...2 {
            let x = CGFloat(i) * r2 * 0.16
            node.addChild(dot(CGPoint(x: x, y: hy - r2 * 0.4 + abs(x) * 0.4), r2 * 0.05, .black))
        }
        let nose = CGMutablePath()
        nose.move(to: CGPoint(x: 0, y: hy + r2 * 0.02))
        nose.addLine(to: CGPoint(x: r2 * 0.85, y: hy - r2 * 0.12))
        nose.addLine(to: CGPoint(x: 0, y: hy - r2 * 0.18))
        nose.closeSubpath()
        node.addChild(fill(nose, .systemOrange))

        if style.scarf {
            let neck = r1 * 2 - r2 * 0.1
            node.addChild(fill(CGPath(roundedRect: CGRect(x: -r2 * 0.95, y: neck - r2 * 0.17, width: r2 * 1.9, height: r2 * 0.34),
                                      cornerWidth: r2 * 0.15, cornerHeight: r2 * 0.15, transform: nil), style.scarfColor))
            node.addChild(fill(CGPath(roundedRect: CGRect(x: r2 * 0.3, y: neck - r2 * 0.95, width: r2 * 0.34, height: r2 * 0.85),
                                      cornerWidth: r2 * 0.1, cornerHeight: r2 * 0.1, transform: nil), style.scarfColor))
        }

        let top = hy + r2
        switch style.hat {
        case .none:
            break
        case .beanie:
            let cap = CGMutablePath()
            cap.addArc(center: CGPoint(x: 0, y: top - r2 * 0.55), radius: r2 * 0.92, startAngle: 0, endAngle: .pi, clockwise: false)
            cap.closeSubpath()
            node.addChild(fill(cap, .systemTeal))
            node.addChild(fill(CGPath(rect: CGRect(x: -r2 * 0.95, y: top - r2 * 0.7, width: r2 * 1.9, height: r2 * 0.25), transform: nil),
                               .white))
            node.addChild(dot(CGPoint(x: 0, y: top + r2 * 0.42), r2 * 0.2, .white))
        case .topHat:
            node.addChild(fill(CGPath(rect: CGRect(x: -r2 * 1.1, y: top - r2 * 0.25, width: r2 * 2.2, height: r2 * 0.15), transform: nil),
                               .black))
            node.addChild(fill(CGPath(rect: CGRect(x: -r2 * 0.65, y: top - r2 * 0.12, width: r2 * 1.3, height: r2 * 1.1), transform: nil),
                               .black))
            node.addChild(fill(CGPath(rect: CGRect(x: -r2 * 0.65, y: top - r2 * 0.05, width: r2 * 1.3, height: r2 * 0.18), transform: nil),
                               .systemRed))
        case .bucket:
            let pail = CGMutablePath()
            pail.move(to: CGPoint(x: -r2 * 0.85, y: top - r2 * 0.3))
            pail.addLine(to: CGPoint(x: r2 * 0.85, y: top - r2 * 0.3))
            pail.addLine(to: CGPoint(x: r2 * 0.6, y: top + r2 * 0.6))
            pail.addLine(to: CGPoint(x: -r2 * 0.6, y: top + r2 * 0.6))
            pail.closeSubpath()
            let bucket = fill(pail, NSColor(red: 0.45, green: 0.55, blue: 0.68, alpha: 1))
            bucket.zRotation = 0.15
            node.addChild(bucket)
        }
    }

    static func plow() -> SKNode {
        let node = SKNode()
        node.addChild(fill(CGPath(roundedRect: CGRect(x: 0, y: 4, width: 34, height: 13), cornerWidth: 3, cornerHeight: 3, transform: nil),
                           .systemOrange))
        node.addChild(fill(CGPath(roundedRect: CGRect(x: 5, y: 16, width: 16, height: 13), cornerWidth: 2, cornerHeight: 2, transform: nil),
                           .systemOrange))
        node.addChild(fill(CGPath(rect: CGRect(x: 12, y: 19, width: 7, height: 7), transform: nil), NSColor(calibratedRed: 0.7, green: 0.88, blue: 1, alpha: 1)))
        node.addChild(fill(CGPath(rect: CGRect(x: 10, y: 29, width: 5, height: 3), transform: nil), .systemYellow))
        node.addChild(fill(CGPath(rect: CGRect(x: 35, y: 0, width: 5, height: 20), transform: nil), .systemGray))
        node.addChild(dot(CGPoint(x: 8, y: 4), 4.5, .black))
        node.addChild(dot(CGPoint(x: 26, y: 4), 4.5, .black))
        return node
    }

    private static func ball(radius: CGFloat, center: CGPoint) -> SKNode {
        let node = SKSpriteNode(texture: ballTexture, size: CGSize(width: radius * 2, height: radius * 2))
        node.position = center
        return node
    }

    private static func dot(_ center: CGPoint, _ radius: CGFloat, _ color: NSColor) -> SKNode {
        fill(CGPath(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2), transform: nil), color)
    }

    private static func fill(_ path: CGPath, _ color: NSColor) -> SKShapeNode {
        let node = SKShapeNode(path: path)
        node.fillColor = color
        node.strokeColor = .clear
        return node
    }

    private static func stroke(_ path: CGPath, _ color: NSColor, width: CGFloat) -> SKShapeNode {
        let node = SKShapeNode(path: path)
        node.strokeColor = color
        node.lineWidth = width
        node.lineCap = .round
        return node
    }
}

/// 메뉴 항목에 클로저를 붙이기 위한 대상 객체. representedObject로 붙잡아 둔다.
final class MenuAction: NSObject {
    private let block: () -> Void
    init(_ block: @escaping () -> Void) { self.block = block }
    @objc func run() { block() }

    static func item(_ title: String, state: Bool = false, _ block: @escaping () -> Void) -> NSMenuItem {
        let action = MenuAction(block)
        let item = NSMenuItem(title: title, action: #selector(run), keyEquivalent: "")
        item.target = action
        item.representedObject = action
        item.state = state ? .on : .off
        return item
    }
}
