import SpriteKit
import SnowCore

enum SnowAmount: Int, CaseIterable {
    case light, normal, heavy

    var title: String { ["조금", "보통", "펑펑"][rawValue] }
    var flakeCount: Int { [80, 200, 450][rawValue] }
}

/// 투명 배경 위로 눈송이를 내리고, 화면 바닥·창 윗면·Dock 위에 쌓는다.
final class SnowScene: SKScene {
    var amount: SnowAmount = .normal
    /// false면(배경에만 눈 내리기) 창과 Dock 위에는 쌓지 않는다.
    var surfacesEnabled = true

    static let groundID = -1
    static let dockID = -2
    static let texture = makeFlakeTexture()

    /// 눈이 쌓이는 수평 면. origin은 윗변 왼쪽 끝(장면 좌표).
    final class Surface {
        var pile: SnowPile
        var origin: CGPoint
        let width: CGFloat
        let node = SKShapeNode()
        var dirty = true

        init(pile: SnowPile, origin: CGPoint, width: CGFloat) {
            self.pile = pile
            self.origin = origin
            self.width = width
            node.position = origin
            node.fillColor = NSColor(white: 1, alpha: 0.95)
            node.strokeColor = .clear
            node.zPosition = 1
        }
    }

    private struct Flake {
        let node: SKSpriteNode
        var speed: CGFloat = 0
        var drift: CGFloat = 0
        var phase: CGFloat = 0
        /// 털려 떨어지는 덩어리가 원래 표면에 다시 앉지 않도록
        var ignore: Int?
    }

    var surfaces: [Int: Surface] = [:]
    private var flakes: [Flake] = []
    private var debris: [Flake] = []
    private var lastTime: TimeInterval = 0
    private var sinceRedraw: TimeInterval = 0
    var toys: [Toy] = []
    var drag: Drag?
    var plows: [Plow] = []
    var shots: [Shot] = []
    /// 눈사람끼리 눈싸움
    var fightEnabled = true
    var fightTimer: TimeInterval = 3

    override init(size: CGSize) {
        super.init(size: size)
        backgroundColor = .clear
        anchorPoint = .zero
        scaleMode = .resizeFill
        addSurface(id: Self.groundID, pile: SnowPile(width: Double(max(size.width, 1))), origin: .zero, width: size.width)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    func clearPile() {
        for s in surfaces.values {
            s.pile.clear()
            s.dirty = true
        }
    }

    // MARK: - 표면 동기화

    /// 창·Dock 위치(CG 전역 좌표, 앞쪽 창 먼저)를 받아 표면을 만들고, 옮기고, 털고, 지운다.
    func updateSurfaces(windows: [WindowTracker.TrackedWindow], dock: CGRect?, screenFrame: CGRect, mainHeight: CGFloat) {
        func toScene(_ r: CGRect) -> CGRect {
            CGRect(x: r.minX - screenFrame.minX, y: mainHeight - r.maxY - screenFrame.minY, width: r.width, height: r.height)
        }

        // Dock은 모든 창보다 앞에 있다
        var ordered: [(id: Int, rect: CGRect)] = []
        if surfacesEnabled {
            if let dock { ordered.append((Self.dockID, toScene(dock))) }
            ordered += windows.map { ($0.id, toScene($0.rect)) }
        }

        var seen: Set<Int> = [Self.groundID]
        for (k, item) in ordered.enumerated() {
            let r = item.rect
            guard r.maxY > 0, r.maxY <= size.height, r.maxX > 0, r.minX < size.width else { continue }
            seen.insert(item.id)
            let top = CGPoint(x: r.minX, y: r.maxY)

            if let s = surfaces[item.id], abs(s.width - r.width) > 1 {
                removeSurface(item.id, dropSnow: true)  // 크기가 바뀌면 눈을 털고 새로 만든다
            }
            if let s = surfaces[item.id] {
                let moved = hypot(top.x - s.origin.x, top.y - s.origin.y)
                if moved > 0 {
                    moveToys(onSurface: item.id, by: CGVector(dx: top.x - s.origin.x, dy: top.y - s.origin.y), shaken: moved > 25)
                    s.origin = top
                    s.node.position = top
                    // 0.1초에 25pt 넘게 움직이면 흔든 것으로 보고, 빠를수록 많이 털어낸다
                    if moved > 25 { dropSnow(from: s, id: item.id, fraction: min(1, (moved - 25) / 100)) }
                }
            } else {
                let isDock = item.id == Self.dockID
                let pile = SnowPile(width: Double(r.width), maxHeight: isDock ? 30 : 14, taper: isDock ? 20 : 12)
                addSurface(id: item.id, pile: pile, origin: top, width: r.width)
            }
            updateBlocked(surfaces[item.id]!, occluders: ordered[..<k].map { $0.rect })
        }
        updateBlocked(surfaces[Self.groundID]!, occluders: ordered.map { $0.rect })

        for id in surfaces.keys where !seen.contains(id) {
            // 창이 닫히거나 최소화되면 눈이 떨어진다. 배경 모드로 바꾼 경우는 조용히 지운다.
            removeSurface(id, dropSnow: surfacesEnabled)
        }
    }

    private func addSurface(id: Int, pile: SnowPile, origin: CGPoint, width: CGFloat) {
        let s = Surface(pile: pile, origin: origin, width: width)
        surfaces[id] = s
        addChild(s.node)
    }

    private func removeSurface(_ id: Int, dropSnow drop: Bool) {
        guard let s = surfaces.removeValue(forKey: id) else { return }
        releaseToys(onSurface: id)
        plows.removeAll { $0.surfaceID == id }
        if drop { dropSnow(from: s, id: id, fraction: 1) }
        s.node.removeFromParent()
    }

    private func updateBlocked(_ s: Surface, occluders: [CGRect]) {
        for i in s.pile.blocked.indices {
            let p = CGPoint(x: s.origin.x + (CGFloat(i) + 0.5) * s.pile.columnWidth, y: s.origin.y + 1)
            let blocked = occluders.contains { $0.contains(p) }
            if s.pile.blocked[i] != blocked {
                s.pile.blocked[i] = blocked
                s.dirty = true
            }
        }
    }

    private func dropSnow(from s: Surface, id: Int, fraction: Double) {
        let removed = s.pile.shake(fraction: fraction)
        s.dirty = true
        for (i, h) in removed.enumerated() where h > 0.5 && !s.pile.blocked[i] && debris.count < 800 {
            for _ in 0..<min(Int(h / 2) + 1, 3) {
                spawnDebris(at: CGPoint(x: s.origin.x + (CGFloat(i) + 0.5) * s.pile.columnWidth,
                                        y: s.origin.y + .random(in: 0...CGFloat(h)) + 1), ignore: id)
            }
        }
    }

    /// 빠르게 떨어지는 눈 조각 하나. 내려앉은 표면에 다시 쌓인다.
    func spawnDebris(at point: CGPoint, ignore: Int?) {
        guard debris.count < 800 else { return }
        let d = CGFloat.random(in: 3...6)
        let node = SKSpriteNode(texture: Self.texture, size: CGSize(width: d, height: d))
        node.zPosition = 2
        node.position = point
        addChild(node)
        debris.append(Flake(node: node, speed: .random(in: 160...260), drift: 5, phase: 0, ignore: ignore))
    }

    // MARK: - 프레임 갱신

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 0 : min(currentTime - lastTime, 0.1)
        lastTime = currentTime
        syncFlakeCount()
        stepToys(dt: dt)
        stepPlows(dt: dt)
        stepFight(dt: dt)

        for i in flakes.indices where step(&flakes[i], dt: dt) {
            respawn(&flakes[i])
        }
        var i = 0
        while i < debris.count {
            if step(&debris[i], dt: dt) {
                debris[i].node.removeFromParent()
                debris.swapAt(i, debris.count - 1)
                debris.removeLast()
            } else {
                i += 1
            }
        }

        sinceRedraw += dt
        if sinceRedraw > 0.15 {
            sinceRedraw = 0
            for s in surfaces.values where s.dirty {
                redraw(s)
                s.dirty = false
            }
        }
    }

    /// 한 프레임 이동. 표면에 내려앉았거나 화면 밖으로 나가면 true.
    private func step(_ f: inout Flake, dt: CGFloat) -> Bool {
        f.phase += dt
        let p = f.node.position
        var x = p.x + sin(f.phase * 1.3) * f.drift * dt
        let y = p.y - f.speed * dt
        if x < 0 { x += size.width } else if x > size.width { x -= size.width }

        if let s = landingSurface(x: x, prevY: p.y, y: y, ignoring: f.ignore) {
            s.pile.add(atX: Double(x - s.origin.x), amount: Double(f.node.size.width) * 0.12)
            s.dirty = true
            return true
        }
        if y < -10 { return true }
        f.node.position = CGPoint(x: x, y: y)
        return false
    }

    /// 이번 프레임에 윗면을 지나친 표면 중 가장 높은 것.
    private func landingSurface(x: CGFloat, prevY: CGFloat, y: CGFloat, ignoring: Int?) -> Surface? {
        var best: Surface?
        for (id, s) in surfaces where id != ignoring && x >= s.origin.x && x < s.origin.x + s.width {
            let col = s.pile.column(atX: Double(x - s.origin.x))
            guard !s.pile.blocked[col], prevY > s.origin.y - 1, y <= s.origin.y + s.pile.heights[col] else { continue }
            if best == nil || s.origin.y > best!.origin.y { best = s }
        }
        return best
    }

    private func syncFlakeCount() {
        while flakes.count < amount.flakeCount {
            let node = SKSpriteNode(texture: Self.texture)
            node.zPosition = 2
            addChild(node)
            var flake = Flake(node: node)
            respawn(&flake)
            flakes.append(flake)
        }
        while flakes.count > amount.flakeCount {
            flakes.removeLast().node.removeFromParent()
        }
    }

    private func respawn(_ flake: inout Flake) {
        let d = CGFloat.random(in: 3...9)
        flake.node.size = CGSize(width: d, height: d)
        flake.node.alpha = .random(in: 0.6...1)
        flake.node.position = CGPoint(x: .random(in: 0...size.width), y: size.height + .random(in: 0...60))
        flake.speed = 25 + d * 8 + .random(in: 0...20)
        flake.drift = .random(in: 10...35)
        flake.phase = .random(in: 0...(2 * .pi))
    }

    /// 가려진 열과 빈 열에서 끊어 여러 조각의 언덕 모양을 그린다.
    private func redraw(_ s: Surface) {
        let cw = s.pile.columnWidth
        let path = CGMutablePath()
        var open = false
        for (i, h) in s.pile.heights.enumerated() {
            let left = Double(i) * cw
            if s.pile.blocked[i] || h < 0.05 {
                if open { path.addLine(to: CGPoint(x: left, y: 0)); path.closeSubpath(); open = false }
                continue
            }
            if !open { path.move(to: CGPoint(x: left, y: 0)); open = true }
            path.addLine(to: CGPoint(x: left + cw / 2, y: h))
        }
        if open {
            path.addLine(to: CGPoint(x: min(Double(s.pile.heights.count) * cw, Double(s.width)), y: 0))
            path.closeSubpath()
        }
        s.node.path = path
    }

    private static func makeFlakeTexture() -> SKTexture {
        let image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
            NSGradient(colors: [.white, NSColor.white.withAlphaComponent(0)])?
                .draw(in: NSBezierPath(ovalIn: rect), relativeCenterPosition: .zero)
            return true
        }
        return SKTexture(image: image)
    }
}
