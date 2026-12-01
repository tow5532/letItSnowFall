import SpriteKit
import SnowCore

/// 마우스로 잡고 있는 눈덩이·눈사람
struct Drag {
    let toy: Toy
    let offset: CGVector
    var last: CGPoint
    var lastTime: TimeInterval
    var velocity = CGVector.zero
    var moved: CGFloat = 0
}

/// Dock(없으면 화면 바닥) 위를 지나가며 눈을 밀어내는 제설차
final class Plow {
    let node = SnowmanArt.plow()
    let surfaceID: Int
    var x: CGFloat = -45

    init(surfaceID: Int) { self.surfaceID = surfaceID }
}

/// 눈사람이 던진 작은 눈뭉치
final class Shot {
    let node = SKSpriteNode(texture: SnowmanArt.ballTexture, size: CGSize(width: 7, height: 7))
    let thrower: Toy
    var velocity: CGVector

    init(thrower: Toy, velocity: CGVector) {
        self.thrower = thrower
        self.velocity = velocity
    }
}

extension SnowScene {
    private static let gravity: CGFloat = 1400
    /// 이보다 높은 곳에서 떨어지면 부서진다
    private static let breakHeight: CGFloat = 220
    private static let plowSpeed: CGFloat = 160

    // MARK: - 만들기·치우기

    func spawnSnowball(atX x: CGFloat) {
        addToy(Toy(body: 8), at: CGPoint(x: x, y: dropY(atX: x, height: 16)))
    }

    func spawnSnowman(atX x: CGFloat) {
        let r = CGFloat.random(in: 20...30)
        let toy = Toy(body: r, head: r * 0.68)
        toy.style = .random()
        toy.rebuild()
        addToy(toy, at: CGPoint(x: x, y: dropY(atX: x, height: toy.height)))
    }

    /// 새로 만든 것은 바로 아래 표면에서 부서지지 않을 높이(120pt)만큼 위에서 떨어뜨린다.
    private func dropY(atX x: CGFloat, height: CGFloat) -> CGFloat {
        let ground = support(x: x, bottom: size.height)?.y ?? 0
        return min(ground + 120, size.height - height - 10)
    }

    func removeAllToys() {
        toys.forEach { $0.node.removeFromParent() }
        toys.removeAll()
        shots.forEach { $0.node.removeFromParent() }
        shots.removeAll()
        drag = nil
    }

    func callPlow() {
        guard plows.isEmpty, let s = surfaces[Self.dockID] ?? surfaces[Self.groundID] else { return }
        let id = surfaces[Self.dockID] != nil ? Self.dockID : Self.groundID
        let plow = Plow(surfaceID: id)
        plow.node.zPosition = 1
        plow.node.position = CGPoint(x: plow.x, y: 0)
        s.node.addChild(plow.node)
        plows.append(plow)
    }

    private func addToy(_ toy: Toy, at point: CGPoint) {
        toy.node.position = CGPoint(x: min(max(point.x, toy.body), size.width - toy.body), y: point.y)
        toy.peakY = point.y
        addChild(toy.node)
        toys.append(toy)
    }

    private func remove(_ toy: Toy) {
        toy.node.removeFromParent()
        toys.removeAll { $0 === toy }
        if drag?.toy === toy { drag = nil }
    }

    private func shatter(_ toy: Toy) {
        let f = toy.frame
        for _ in 0..<Int(min(70, toy.body * (toy.isSnowman ? 3 : 2))) {
            spawnDebris(at: CGPoint(x: .random(in: f.minX...f.maxX), y: f.minY + .random(in: 0...f.height)), ignore: nil)
        }
        NSSound(named: "Pop")?.play()
        remove(toy)
    }

    // MARK: - 표면과 함께 움직이기

    /// 바닥 높이 bottom(+3pt 오르막 허용) 이하에 있는 가장 높은 눈 표면.
    func support(x: CGFloat, bottom: CGFloat) -> (y: CGFloat, id: Int)? {
        var best: (y: CGFloat, id: Int)?
        for (id, s) in surfaces where x >= s.origin.x && x < s.origin.x + s.width {
            let col = s.pile.column(atX: Double(x - s.origin.x))
            guard !s.pile.blocked[col] else { continue }
            let top = s.origin.y + s.pile.heights[col]
            if top <= bottom + 3, top > (best?.y ?? -.infinity) { best = (top, id) }
        }
        return best
    }

    func moveToys(onSurface id: Int, by delta: CGVector, shaken: Bool) {
        for toy in toys where toy.restingOn == id && toy !== drag?.toy {
            toy.node.position.x += delta.dx
            toy.node.position.y += delta.dy
            if shaken {
                toy.restingOn = nil
                toy.velocity = CGVector(dx: delta.dx * 4, dy: 150)
                toy.peakY = toy.node.position.y
            }
        }
    }

    func releaseToys(onSurface id: Int) {
        for toy in toys where toy.restingOn == id {
            toy.restingOn = nil
            toy.peakY = toy.node.position.y
        }
    }

    // MARK: - 물리

    func stepToys(dt: CGFloat) {
        for toy in toys where toy !== drag?.toy {
            let prevBottom = toy.node.position.y
            var p = toy.node.position
            toy.velocity.dy -= Self.gravity * dt
            p.x += toy.velocity.dx * dt
            p.y += toy.velocity.dy * dt
            if p.x < toy.body || p.x > size.width - toy.body {
                p.x = min(max(p.x, toy.body), size.width - toy.body)
                toy.velocity.dx *= -0.3
            }
            toy.peakY = max(toy.peakY, p.y)

            // 사용자가 던진 눈덩이가 날아가다 눈사람에 맞으면 부서진다
            if !toy.isSnowman, toy.restingOn == nil, hypot(toy.velocity.dx, toy.velocity.dy) > 300,
               let target = toys.first(where: { $0.isSnowman && $0.frame.contains(CGPoint(x: p.x, y: p.y + toy.body)) }) {
                wobble(target)
                shatter(toy)
                continue
            }

            if !toy.isSnowman, toy.velocity.dy < 0, let lower = ballBelow(toy, x: p.x, prevBottom: prevBottom, bottom: p.y) {
                stack(toy, onto: lower)
                continue
            }

            if let s = support(x: p.x, bottom: prevBottom), p.y <= s.y {
                if toy.restingOn == nil, toy.peakY - s.y > Self.breakHeight {
                    shatter(toy)
                    continue
                }
                p.y = s.y
                toy.velocity.dy = 0
                toy.velocity.dx *= pow(0.02, dt)  // 마찰
                toy.restingOn = s.id
                toy.peakY = s.y
                toy.ball?.zRotation -= toy.velocity.dx * dt / toy.body
            } else {
                toy.restingOn = nil
            }
            toy.node.position = p
        }
    }

    private func ballBelow(_ toy: Toy, x: CGFloat, prevBottom: CGFloat, bottom: CGFloat) -> Toy? {
        toys.first { other in
            guard other !== toy, !other.isSnowman, other !== drag?.toy else { return false }
            let top = other.node.position.y + other.body * 2
            return abs(other.node.position.x - x) < other.body * 0.8 && prevBottom >= top - 4 && bottom <= top
        }
    }

    /// 눈덩이 두 개가 포개지면 큰 쪽이 몸통, 작은 쪽이 머리인 눈사람이 된다.
    private func stack(_ toy: Toy, onto lower: Toy) {
        let big = max(toy.body, lower.body)
        let small = min(toy.body, lower.body)
        lower.body = big
        lower.head = small < big ? max(small, big * 0.45) : big * 0.8
        lower.ball?.zRotation = 0
        lower.rebuild()
        remove(toy)
        NSSound(named: "Pop")?.play()
    }

    func stepPlows(dt: CGFloat) {
        for plow in plows {
            guard let s = surfaces[plow.surfaceID] else { continue }
            plow.x += Self.plowSpeed * dt
            plow.node.position = CGPoint(x: plow.x, y: 0)
            let front = plow.x + 40
            var taken = 0.0
            for x in stride(from: max(0, front - Self.plowSpeed * dt - 4), to: min(front, s.width), by: s.pile.columnWidth) {
                taken += s.pile.take(atX: Double(x), amount: .infinity)
            }
            if taken > 0 {
                s.dirty = true
                for _ in 0..<min(Int(taken / 3) + 1, 3) {
                    spawnDebris(at: CGPoint(x: s.origin.x + front + .random(in: 0...6), y: s.origin.y + .random(in: 12...24)),
                                ignore: plow.surfaceID)
                }
            }
        }
        for plow in plows where plow.x > (surfaces[plow.surfaceID]?.width ?? 0) + 10 {
            plow.node.removeFromParent()
        }
        plows.removeAll { $0.node.parent == nil }
    }

    // MARK: - 눈싸움

    private static let shotGravity: CGFloat = 900

    func stepFight(dt: CGFloat) {
        if fightEnabled {
            fightTimer -= dt
            if fightTimer <= 0 {
                fightTimer = .random(in: 2.5...6)
                let ready = toys.filter { $0.isSnowman && $0.restingOn != nil && $0 !== drag?.toy }
                if ready.count >= 2, let thrower = ready.randomElement(),
                   let target = ready.filter({ $0 !== thrower }).randomElement() {
                    throwShot(from: thrower, at: target)
                }
            }
        }

        var i = 0
        while i < shots.count {
            if stepShot(shots[i], dt: dt) {
                shots[i].node.removeFromParent()
                shots.remove(at: i)
            } else {
                i += 1
            }
        }
    }

    /// 포물선으로 상대 몸통을 겨냥한다. 조준에 약간 오차를 둬서 가끔 빗나간다.
    private func throwShot(from thrower: Toy, at target: Toy) {
        let dir: CGFloat = target.node.position.x >= thrower.node.position.x ? 1 : -1
        let start = CGPoint(x: thrower.node.position.x + dir * thrower.body * 1.4, y: thrower.node.position.y + thrower.body * 2)
        let aim = CGPoint(x: target.node.position.x + .random(in: -14...14), y: target.node.position.y + target.body * 1.3)
        let t = min(max(hypot(aim.x - start.x, aim.y - start.y) / 500, 0.5), 1.4)
        let shot = Shot(thrower: thrower, velocity: CGVector(dx: (aim.x - start.x) / t,
                                                             dy: (aim.y - start.y + 0.5 * Self.shotGravity * t * t) / t))
        shot.node.position = start
        shot.node.zPosition = 5
        addChild(shot.node)
        shots.append(shot)
        thrower.node.run(.sequence([.scaleY(to: 0.93, duration: 0.08), .scaleY(to: 1, duration: 0.12)]))
    }

    /// 한 프레임 이동. 맞았거나 땅에 떨어졌거나 화면 밖이면 true.
    private func stepShot(_ shot: Shot, dt: CGFloat) -> Bool {
        let prev = shot.node.position
        shot.velocity.dy -= Self.shotGravity * dt
        let p = CGPoint(x: prev.x + shot.velocity.dx * dt, y: prev.y + shot.velocity.dy * dt)

        if let target = toys.first(where: { $0.isSnowman && $0 !== shot.thrower && $0.frame.contains(p) }) {
            wobble(target)
            for _ in 0..<5 { spawnDebris(at: CGPoint(x: p.x + .random(in: -4...4), y: p.y + .random(in: -4...4)), ignore: nil) }
            NSSound(named: "Tink")?.play()
            return true
        }
        if let s = support(x: p.x, bottom: prev.y), p.y <= s.y {
            for _ in 0..<3 { spawnDebris(at: CGPoint(x: p.x + .random(in: -3...3), y: s.y + 2), ignore: nil) }
            return true
        }
        if p.y < -20 || p.x < -20 || p.x > size.width + 20 { return true }
        shot.node.position = p
        return false
    }

    /// 맞은 눈사람이 좌우로 흔들린다.
    private func wobble(_ toy: Toy) {
        guard toy.node.action(forKey: "wobble") == nil else { return }
        toy.node.run(.sequence([.rotate(toAngle: 0.14, duration: 0.06), .rotate(toAngle: -0.1, duration: 0.1),
                                .rotate(toAngle: 0.05, duration: 0.08), .rotate(toAngle: 0, duration: 0.08)]), withKey: "wobble")
    }

    // MARK: - 마우스

    /// 이 지점의 클릭을 앱이 받아야 하는지. 아니면 아래 앱으로 통과시킨다.
    func wantsMouse(at point: CGPoint) -> Bool {
        drag != nil || toy(at: point) != nil
    }

    private func toy(at point: CGPoint) -> Toy? {
        toys.last { $0.frame.insetBy(dx: -3, dy: -3).contains(point) }
    }

    override func mouseDown(with event: NSEvent) {
        let p = event.location(in: self)
        guard let toy = toy(at: p) else { return }
        drag = Drag(toy: toy, offset: CGVector(dx: toy.node.position.x - p.x, dy: toy.node.position.y - p.y),
                    last: p, lastTime: event.timestamp)
        toy.velocity = .zero
        toy.node.zPosition = 4
    }

    override func mouseDragged(with event: NSEvent) {
        guard var d = drag else { return }
        let p = event.location(in: self)
        let dt = max(event.timestamp - d.lastTime, 0.001)
        d.velocity = CGVector(dx: d.velocity.dx * 0.5 + (p.x - d.last.x) / dt * 0.5,
                              dy: d.velocity.dy * 0.5 + (p.y - d.last.y) / dt * 0.5)
        d.moved += hypot(p.x - d.last.x, p.y - d.last.y)
        d.last = p
        d.lastTime = event.timestamp
        drag = d

        let toy = d.toy
        let oldX = toy.node.position.x
        let x = min(max(p.x + d.offset.dx, toy.body), size.width - toy.body)
        let y = p.y + d.offset.dy
        guard let s = support(x: x, bottom: toy.node.position.y) else { return }

        if !toy.isSnowman && y <= s.y + 10 {
            // 눈 위에서 굴리기: 지나간 자리의 눈을 퍼 담아 커진다
            toy.node.position = CGPoint(x: x, y: s.y)
            toy.restingOn = s.id
            let rolled = x - oldX
            toy.ball?.zRotation -= rolled / toy.body
            if let surface = surfaces[s.id], toy.body < 45 {
                let taken = surface.pile.take(atX: Double(x - surface.origin.x), amount: Double(abs(rolled)) * 0.5)
                if taken > 0 {
                    surface.dirty = true
                    toy.body = min(45, sqrt(toy.body * toy.body + CGFloat(taken) * 8 / .pi))
                    toy.resizeBall()
                }
            }
        } else {
            toy.node.position = CGPoint(x: x, y: max(y, s.y))
            toy.restingOn = nil
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard let d = drag else { return }
        drag = nil
        let toy = d.toy
        toy.node.zPosition = 3
        if d.moved < 4 {
            if toy.isSnowman { NSSound(named: "Glass")?.play() }
            return
        }
        let speed = hypot(d.velocity.dx, d.velocity.dy)
        let scale = speed > 1800 ? 1800 / speed : 1
        toy.velocity = CGVector(dx: d.velocity.dx * scale, dy: toy.restingOn == nil ? d.velocity.dy * scale : 0)
        toy.peakY = toy.node.position.y
        toy.restingOn = nil
    }

    override func rightMouseDown(with event: NSEvent) {
        guard let toy = toy(at: event.location(in: self)), let view else { return }
        let menu = NSMenu()
        if toy.isSnowman {
            let hats = NSMenu()
            for hat in Hat.allCases {
                hats.addItem(MenuAction.item(hat.title, state: toy.style.hat == hat) { toy.style.hat = hat; toy.rebuild() })
            }
            let hatItem = NSMenuItem(title: "모자", action: nil, keyEquivalent: "")
            hatItem.submenu = hats
            menu.addItem(hatItem)
            menu.addItem(MenuAction.item("목도리", state: toy.style.scarf) { toy.style.scarf.toggle(); toy.rebuild() })
            let colors = NSMenu()
            for (name, color) in [("빨강", NSColor.systemRed), ("파랑", .systemBlue), ("초록", .systemGreen), ("보라", .systemPurple)] {
                colors.addItem(MenuAction.item(name, state: toy.style.scarfColor == color) {
                    toy.style.scarfColor = color
                    toy.style.scarf = true
                    toy.rebuild()
                })
            }
            let colorItem = NSMenuItem(title: "목도리 색", action: nil, keyEquivalent: "")
            colorItem.submenu = colors
            menu.addItem(colorItem)
            menu.addItem(.separator())
        }
        menu.addItem(MenuAction.item(toy.isSnowman ? "눈사람 부수기" : "눈덩이 부수기") { [weak self] in self?.shatter(toy) })
        NSMenu.popUpContextMenu(menu, with: event, for: view)
    }
}
