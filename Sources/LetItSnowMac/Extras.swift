import AppKit
import AVFoundation
import ServiceManagement
import SnowCore
import UniformTypeIdentifiers

/// 배경화면 바꾸기와 원래 배경으로 되돌리기. 처음 바꿀 때 화면별 원래 배경 경로를 기억한다.
enum Wallpapers {
    private static var folder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("LetItSnowMac/Wallpapers", isDirectory: true)
    }

    static func apply(themeIndex: Int) throws {
        let theme = WallpaperPainter.themes[themeIndex]
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for screen in NSScreen.screens {
            let w = Int(screen.frame.width * screen.backingScaleFactor)
            let h = Int(screen.frame.height * screen.backingScaleFactor)
            let url = folder.appendingPathComponent("\(themeIndex + 1)-\(w)x\(h).png")
            if !FileManager.default.fileExists(atPath: url.path) {
                guard let image = WallpaperPainter.paint(theme, width: w, height: h),
                      let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { continue }
                try png.write(to: url)
            }
            try set(url, for: screen)
        }
    }

    static func chooseOwnPhoto() throws {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.message = "배경으로 쓸 사진을 고르세요"
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        for screen in NSScreen.screens { try set(url, for: screen) }
    }

    static var canRestore: Bool {
        NSScreen.screens.contains { UserDefaults.standard.string(forKey: key(screen: $0)) != nil }
    }

    static func restore() throws {
        for screen in NSScreen.screens {
            let k = key(screen: screen)
            guard let saved = UserDefaults.standard.string(forKey: k), let url = URL(string: saved) else { continue }
            try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [:])
            UserDefaults.standard.removeObject(forKey: k)
        }
    }

    private static func set(_ url: URL, for screen: NSScreen) throws {
        let k = key(screen: screen)
        if UserDefaults.standard.string(forKey: k) == nil, let original = NSWorkspace.shared.desktopImageURL(for: screen) {
            UserDefaults.standard.set(original.absoluteString, forKey: k)
        }
        try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [:])
    }

    private static func key(screen: NSScreen) -> String {
        let id = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.stringValue ?? screen.localizedName
        return "originalWallpaper.\(id)"
    }
}

/// 합성한 캐롤을 재생한다. 「모든 곡 차례로」면 끝날 때마다 다음 곡으로 넘어간다.
final class CarolPlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var buffers: [Int: AVAudioPCMBuffer] = [:]
    /// stop() 뒤에 늦게 도착하는 완료 콜백을 무시하기 위한 번호
    private var generation = 0
    private(set) var current: Int?
    private(set) var playsAll = false
    var onChange: (() -> Void)?

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
    }

    func play(_ index: Int, all: Bool) {
        stop()
        do {
            if !engine.isRunning { try engine.start() }
        } catch {
            NSLog("캐롤 재생 실패: \(error)")
            return
        }
        current = index
        playsAll = all
        let gen = generation
        player.scheduleBuffer(buffer(index), at: nil, options: [], completionCallbackType: .dataPlayedBack) { [weak self] _ in
            DispatchQueue.main.async { self?.finished(gen) }
        }
        player.play()
        onChange?()
    }

    func stop() {
        generation += 1
        player.stop()
        current = nil
        onChange?()
    }

    private func finished(_ gen: Int) {
        guard gen == generation, let current else { return }
        if playsAll {
            play((current + 1) % Carols.all.count, all: true)
        } else {
            self.current = nil
            onChange?()
        }
    }

    private func buffer(_ index: Int) -> AVAudioPCMBuffer {
        if let cached = buffers[index] { return cached }
        let samples = Carols.render(Carols.all[index], sampleRate: format.sampleRate)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))!
        buffer.frameLength = buffer.frameCapacity
        samples.withUnsafeBufferPointer { buffer.floatChannelData![0].update(from: $0.baseAddress!, count: samples.count) }
        buffers[index] = buffer
        return buffer
    }
}

/// 로그인할 때 자동 실행 (macOS 13 이상 SMAppService)
enum LaunchAtLogin {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func toggle() throws {
        if isEnabled {
            try SMAppService.mainApp.unregister()
        } else {
            try SMAppService.mainApp.register()
            if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        }
    }
}
