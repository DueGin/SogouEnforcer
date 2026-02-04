import AppKit
import Carbon
import Foundation

final class InputMethodEnforcer: NSObject {
    private let targetInputSourceIds: [String]
    private var timer: Timer?

    init(targetInputSourceIds: [String]) {
        self.targetInputSourceIds = targetInputSourceIds
        super.init()
    }

    func start() {
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleInputSourceChanged),
            name: Notification.Name("com.apple.Carbon.TISNotifySelectedKeyboardInputSourceChanged"),
            object: nil
        )

        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.ensureTargetSelected(reason: "timer")
        }
        RunLoop.main.add(timer!, forMode: .common)

        ensureTargetSelected(reason: "startup")
    }

    func stop() {
        DistributedNotificationCenter.default().removeObserver(self)
        timer?.invalidate()
        timer = nil
    }

    @objc private func handleInputSourceChanged() {
        ensureTargetSelected(reason: "notification")
    }

    private func ensureTargetSelected(reason: String) {
        guard let current = Self.currentKeyboardInputSourceId() else { return }
        if targetInputSourceIds.contains(current) { return }

        if let target = Self.firstAvailableInputSource(matchingAnyId: targetInputSourceIds) {
            _ = Self.selectInputSource(target)
        } else {
            NSLog("未找到目标输入法（原因：%@）。当前输入法：%@", reason, current)
        }
    }

    static func currentKeyboardInputSourceId() -> String? {
        guard let src = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return nil }
        return inputSourceId(src)
    }

    static func inputSourceId(_ src: TISInputSource) -> String? {
        guard let cf = TISGetInputSourceProperty(src, kTISPropertyInputSourceID) else { return nil }
        return Unmanaged<CFString>.fromOpaque(cf).takeUnretainedValue() as String
    }

    static func isSelectable(_ src: TISInputSource) -> Bool {
        guard let cf = TISGetInputSourceProperty(src, kTISPropertyInputSourceIsSelectCapable) else { return false }
        let value = Unmanaged<CFBoolean>.fromOpaque(cf).takeUnretainedValue()
        return CFBooleanGetValue(value)
    }

    static func firstAvailableInputSource(matchingAnyId ids: [String]) -> TISInputSource? {
        guard let list = TISCreateInputSourceList(nil, false)?.takeRetainedValue() as? [TISInputSource] else {
            return nil
        }
        for wanted in ids {
            if let found = list.first(where: { inputSourceId($0) == wanted && isSelectable($0) }) {
                return found
            }
        }
        return nil
    }

    static func selectInputSource(_ src: TISInputSource) -> Bool {
        let status = TISSelectInputSource(src)
        return status == noErr
    }
}

@MainActor
final class StatusBarApp: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let enforcer: InputMethodEnforcer

    init(enforcer: InputMethodEnforcer) {
        self.enforcer = enforcer
        super.init()
    }

    func run() {
        let button = statusItem.button

        // 尝试从 Resources 目录加载 logo 作为菜单栏图标
        if let resourcePath = Bundle.main.resourcePath,
           let logoImage = NSImage(contentsOfFile: "\(resourcePath)/logo.png") {
            // 调整图标大小以适应菜单栏
            logoImage.size = NSSize(width: 18, height: 18)
            button?.image = logoImage
            button?.imagePosition = .imageOnly
        } else {
            // 如果找不到 logo，使用文字作为后备
            button?.title = "搜狗锁"
        }

        button?.toolTip = "强制保持搜狗输入法"

        let menu = NSMenu()
        let statusItem = NSMenuItem(title: "状态：运行中", action: nil, keyEquivalent: "")
        statusItem.isEnabled = false
        menu.addItem(statusItem)

        let currentItem = NSMenuItem(title: "当前输入法：-",
                                     action: nil,
                                     keyEquivalent: "")
        currentItem.isEnabled = false
        menu.addItem(currentItem)

        menu.addItem(.separator())

        let forceItem = NSMenuItem(title: "立即切回搜狗", action: #selector(forceNow), keyEquivalent: "f")
        forceItem.target = self
        menu.addItem(forceItem)

        let aboutItem = NSMenuItem(title: "关于", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)

        let quitItem = NSMenuItem(title: "退出", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        self.statusItem.menu = menu

        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            let current = InputMethodEnforcer.currentKeyboardInputSourceId() ?? "-"
            DispatchQueue.main.async {
                currentItem.title = "当前输入法：\(current)"
            }
        }

        enforcer.start()
    }

    @objc private func forceNow() {
        enforcer.stop()
        enforcer.start()
    }

    @objc private func showAbout() {
        AboutWindow.shared.show()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

@MainActor
final class AboutWindow {
    static let shared = AboutWindow()
    private var window: NSWindow?

    private init() {}

    func show() {
        // 如果窗口已存在，直接显示
        if let window = window {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        // 创建窗口
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "关于搜狗锁"
        window.center()
        window.isReleasedWhenClosed = false

        // 创建内容视图
        let contentView = NSView(frame: window.contentView!.bounds)
        contentView.wantsLayer = true
        contentView.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor

        // 应用图标
        let iconView = NSImageView(frame: NSRect(x: 150, y: 200, width: 100, height: 100))

        // 尝试从 Resources 目录加载 logo
        if let resourcePath = Bundle.main.resourcePath,
           let logoImage = NSImage(contentsOfFile: "\(resourcePath)/logo.png") {
            iconView.image = logoImage
            iconView.imageScaling = .scaleProportionallyUpOrDown
        } else {
            // 如果找不到 logo，使用系统图标作为后备
            iconView.image = NSImage(systemSymbolName: "lock.shield.fill", accessibilityDescription: "搜狗锁")
            iconView.contentTintColor = .systemBlue
        }

        contentView.addSubview(iconView)

        // 应用名称
        let nameLabel = NSTextField(labelWithString: "搜狗锁")
        nameLabel.frame = NSRect(x: 0, y: 170, width: 400, height: 30)
        nameLabel.font = .systemFont(ofSize: 24, weight: .bold)
        nameLabel.alignment = .center
        contentView.addSubview(nameLabel)

        // 版本信息
        let versionLabel = NSTextField(labelWithString: "版本 1.0.0")
        versionLabel.frame = NSRect(x: 0, y: 145, width: 400, height: 20)
        versionLabel.font = .systemFont(ofSize: 14)
        versionLabel.alignment = .center
        versionLabel.textColor = .secondaryLabelColor
        contentView.addSubview(versionLabel)

        // 描述
        let descLabel = NSTextField(labelWithString: "强制保持搜狗输入法激活")
        descLabel.frame = NSRect(x: 0, y: 110, width: 400, height: 20)
        descLabel.font = .systemFont(ofSize: 13)
        descLabel.alignment = .center
        descLabel.textColor = .secondaryLabelColor
        contentView.addSubview(descLabel)

        // 作者信息
        let authorLabel = NSTextField(labelWithString: "作者：DueGin")
        authorLabel.frame = NSRect(x: 0, y: 75, width: 400, height: 20)
        authorLabel.font = .systemFont(ofSize: 13)
        authorLabel.alignment = .center
        contentView.addSubview(authorLabel)

        // GitHub 链接按钮
        let githubButton = NSButton(frame: NSRect(x: 125, y: 30, width: 150, height: 32))
        githubButton.title = "访问 GitHub"
        githubButton.bezelStyle = .rounded
        githubButton.target = self
        githubButton.action = #selector(openGitHub)
        contentView.addSubview(githubButton)

        window.contentView = contentView
        self.window = window

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func openGitHub() {
        if let url = URL(string: "https://github.com/DueGin/SogouEnforcer") {
            NSWorkspace.shared.open(url)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var app: StatusBarApp?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let targetIds = [
            "com.sogou.inputmethod.sogou.pinyin",
            "com.sogou.inputmethod.sogou",
        ]
        let enforcer = InputMethodEnforcer(targetInputSourceIds: targetIds)
        let app = StatusBarApp(enforcer: enforcer)
        self.app = app
        app.run()
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
