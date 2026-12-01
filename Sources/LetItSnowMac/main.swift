import AppKit
import Carbon
import SpriteKit
import SnowCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var overlays: [(window: NSWindow, scene: SnowScene)] = []
    private let hotKeys = HotKeys()
    private let carols = CarolPlayer()

    private var amount = SnowAmount(rawValue: UserDefaults.standard.object(forKey: "amount") as? Int ?? 1) ?? .normal
    private var backgroundOnly = false
    private var hidden = false
    private var paused = false
    private var fightEnabled = UserDefaults.standard.object(forKey: "snowballFight") as? Bool ?? true
    private var pollTimer: Timer?
    private var mouseTimer: Timer?
    private var pollTick = 0
    private var dockFrame: CGRect?
    private var axTrusted = AXIsProcessTrusted()

    func applicationDidFinishLaunching(_ notification: Notification) {
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in self?.poll() }
        mouseTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.updateMousePassThrough() }
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "snowflake", accessibilityDescription: "렛잇스노우맥")
        carols.onChange = { [weak self] in self?.rebuildMenu() }

        hotKeys.register(keyCode: kVK_ANSI_B) { [weak self] in self?.toggleBackgroundOnly() }
        hotKeys.register(keyCode: kVK_ANSI_S) { [weak self] in self?.toggleHidden() }
        hotKeys.register(keyCode: kVK_ANSI_P) { [weak self] in self?.togglePaused() }
        hotKeys.register(keyCode: kVK_ANSI_C) { [weak self] in self?.clearSnow() }
        hotKeys.register(keyCode: kVK_ANSI_N) { [weak self] in self?.makeSnowman() }
        hotKeys.register(keyCode: kVK_ANSI_R) { [weak self] in self?.callPlow() }

        NotificationCenter.default.addObserver(self, selector: #selector(buildOverlays),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        buildOverlays()
    }

    // MARK: - 오버레이 창

    @objc private func buildOverlays() {
        overlays.forEach { $0.window.orderOut(nil) }
        overlays = NSScreen.screens.map { screen in
            // 눈덩이를 클릭해도 사용 중인 앱의 포커스를 뺏지 않도록 비활성 패널을 쓴다
            let window = NSPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                                 backing: .buffered, defer: false)
            window.hidesOnDeactivate = false
            window.becomesKeyOnlyIfNeeded = true
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.ignoresMouseEvents = true
            window.isReleasedWhenClosed = false
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]

            let view = OverlayView(frame: NSRect(origin: .zero, size: screen.frame.size))
            view.allowsTransparency = true
            view.ignoresSiblingOrder = true
            let scene = SnowScene(size: screen.frame.size)
            scene.amount = amount
            view.presentScene(scene)
            window.contentView = view
            window.setFrame(screen.frame, display: false)
            return (window, scene)
        }
        applyState()
    }

    /// 0.1초마다 창 위치를, 1초마다 Dock 위치와 권한 상태를 읽어 장면에 넘긴다.
    private func poll() {
        guard !hidden else { return }
        if pollTick % 10 == 0 {
            dockFrame = WindowTracker.dockFrame()
            if axTrusted != AXIsProcessTrusted() {
                axTrusted.toggle()
                rebuildMenu()
            }
        }
        pollTick += 1

        let windows = WindowTracker.windows()
        let mainHeight = NSScreen.screens.first?.frame.height ?? 0
        for (window, scene) in overlays {
            scene.updateSurfaces(windows: windows, dock: dockFrame, screenFrame: window.frame, mainHeight: mainHeight)
        }
    }

    /// 커서가 눈덩이·눈사람 위에 있을 때만 클릭을 받고, 나머지는 아래 앱으로 통과시킨다.
    private func updateMousePassThrough() {
        let p = NSEvent.mouseLocation
        for (window, scene) in overlays {
            let local = CGPoint(x: p.x - window.frame.minX, y: p.y - window.frame.minY)
            let wants = !hidden && window.frame.contains(p) && scene.wantsMouse(at: local)
            if window.ignoresMouseEvents == wants { window.ignoresMouseEvents = !wants }
        }
    }

    /// 마우스가 있는 화면. 없으면 첫 화면.
    private var activeOverlay: (window: NSWindow, scene: SnowScene)? {
        let p = NSEvent.mouseLocation
        return overlays.first { $0.window.frame.contains(p) } ?? overlays.first
    }

    private func mouseX(in window: NSWindow) -> CGFloat {
        NSEvent.mouseLocation.x - window.frame.minX
    }

    private func makeSnowman() {
        guard let o = activeOverlay else { return }
        o.scene.spawnSnowman(atX: mouseX(in: o.window))
    }

    private func callPlow() { overlays.forEach { $0.scene.callPlow() } }

    @objc private func menuSnowball() {
        guard let o = activeOverlay else { return }
        o.scene.spawnSnowball(atX: mouseX(in: o.window))
    }

    @objc private func menuSnowman() { makeSnowman() }
    @objc private func menuPlow() { callPlow() }
    @objc private func menuRemoveToys() { overlays.forEach { $0.scene.removeAllToys() } }

    private func applyState() {
        // 배경 모드: 바탕화면 그림 바로 위(아이콘·앱 창 아래), 기본: 메뉴 막대까지 덮음
        let level = backgroundOnly
            ? NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
            : .statusBar
        for (window, scene) in overlays {
            window.level = level
            scene.amount = amount
            scene.surfacesEnabled = !backgroundOnly
            scene.fightEnabled = fightEnabled
            scene.isPaused = hidden || paused
            hidden ? window.orderOut(nil) : window.orderFrontRegardless()
        }
        rebuildMenu()
    }

    // MARK: - 동작

    private func toggleBackgroundOnly() { backgroundOnly.toggle(); applyState() }
    private func toggleHidden() { hidden.toggle(); applyState() }
    private func togglePaused() { paused.toggle(); applyState() }
    private func clearSnow() { overlays.forEach { $0.scene.clearPile() } }

    @objc private func menuSetAmount(_ sender: NSMenuItem) {
        amount = SnowAmount(rawValue: sender.tag) ?? .normal
        UserDefaults.standard.set(amount.rawValue, forKey: "amount")
        applyState()
    }

    @objc private func menuBackgroundOnly() { toggleBackgroundOnly() }
    @objc private func menuHidden() { toggleHidden() }
    @objc private func menuPaused() { togglePaused() }
    @objc private func menuClear() { clearSnow() }
    @objc private func menuRequestAX() { WindowTracker.requestAccessibility() }

    // MARK: - 메뉴

    private func rebuildMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "눈 양", action: nil, keyEquivalent: ""))
        for a in SnowAmount.allCases {
            let item = addItem(to: menu, title: "   " + a.title, action: #selector(menuSetAmount(_:)), key: "")
            item.tag = a.rawValue
            item.state = a == amount ? .on : .off
        }
        menu.addItem(.separator())
        addItem(to: menu, title: "배경에만 눈 내리기", action: #selector(menuBackgroundOnly), key: "b").state = backgroundOnly ? .on : .off
        addItem(to: menu, title: "눈 잠깐 숨기기", action: #selector(menuHidden), key: "s").state = hidden ? .on : .off
        addItem(to: menu, title: "눈 멈추기", action: #selector(menuPaused), key: "p").state = paused ? .on : .off
        addItem(to: menu, title: "쌓인 눈 치우기", action: #selector(menuClear), key: "c")
        menu.addItem(.separator())
        addItem(to: menu, title: "눈덩이 만들기", action: #selector(menuSnowball), key: "").keyEquivalentModifierMask = []
        addItem(to: menu, title: "눈사람 만들기", action: #selector(menuSnowman), key: "n")
        addItem(to: menu, title: "제설차 부르기", action: #selector(menuPlow), key: "r")
        menu.addItem(MenuAction.item("눈사람끼리 눈싸움", state: fightEnabled) { [weak self] in
            guard let self else { return }
            fightEnabled.toggle()
            UserDefaults.standard.set(fightEnabled, forKey: "snowballFight")
            applyState()
        })
        addItem(to: menu, title: "눈덩이·눈사람 모두 치우기", action: #selector(menuRemoveToys), key: "").keyEquivalentModifierMask = []
        if !axTrusted {
            menu.addItem(.separator())
            addItem(to: menu, title: "Dock 위에도 쌓기 (손쉬운 사용 권한 허용)…", action: #selector(menuRequestAX), key: "")
                .keyEquivalentModifierMask = []
        }
        menu.addItem(.separator())
        menu.addItem(submenuItem("배경화면", wallpaperMenu()))
        menu.addItem(submenuItem("캐롤", carolMenu()))
        menu.addItem(MenuAction.item("로그인할 때 자동 실행", state: LaunchAtLogin.isEnabled) { [weak self] in
            self?.attempt { try LaunchAtLogin.toggle() }
            self?.rebuildMenu()
        })
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "끝내기", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    private func wallpaperMenu() -> NSMenu {
        let menu = NSMenu()
        for (i, theme) in WallpaperPainter.themes.enumerated() {
            menu.addItem(MenuAction.item(theme.name) { [weak self] in
                self?.attempt { try Wallpapers.apply(themeIndex: i) }
                self?.rebuildMenu()
            })
        }
        menu.addItem(.separator())
        menu.addItem(MenuAction.item("내 사진으로…") { [weak self] in
            self?.attempt { try Wallpapers.chooseOwnPhoto() }
            self?.rebuildMenu()
        })
        let restore = MenuAction.item("원래 배경으로 되돌리기") { [weak self] in
            self?.attempt { try Wallpapers.restore() }
            self?.rebuildMenu()
        }
        restore.isEnabled = Wallpapers.canRestore
        menu.autoenablesItems = false
        menu.addItem(restore)
        return menu
    }

    private func carolMenu() -> NSMenu {
        let menu = NSMenu()
        for (i, carol) in Carols.all.enumerated() {
            menu.addItem(MenuAction.item(carol.title, state: carols.current == i && !carols.playsAll) { [weak self] in
                self?.carols.play(i, all: false)
            })
        }
        menu.addItem(.separator())
        menu.addItem(MenuAction.item("모든 곡 차례로 재생", state: carols.playsAll) { [weak self] in
            self?.carols.play(0, all: true)
        })
        let stop = MenuAction.item("멈추기") { [weak self] in self?.carols.stop() }
        stop.isEnabled = carols.current != nil
        menu.autoenablesItems = false
        menu.addItem(stop)
        return menu
    }

    private func submenuItem(_ title: String, _ submenu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = submenu
        return item
    }

    /// 실패하면 알림창으로 알려 준다.
    private func attempt(_ body: () throws -> Void) {
        do {
            try body()
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }

    @discardableResult
    private func addItem(to menu: NSMenu, title: String, action: Selector, key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = [.control, .option]
        item.target = self
        menu.addItem(item)
        return item
    }
}

/// 비활성 상태에서도 첫 클릭부터 받고, 오른쪽 클릭을 장면으로 넘긴다.
final class OverlayView: SKView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func rightMouseDown(with event: NSEvent) { scene?.rightMouseDown(with: event) }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
