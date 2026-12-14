import Cocoa

let prefs = UserDefaults.standard
func model(_ id: UInt32) -> String {
    "\(CGDisplayVendorNumber(id))-\(CGDisplayModelNumber(id))"
}

struct Screens {
    let ids: [UInt32]
    init?() {
        var list = [UInt32](repeating: 0, count: 64)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(64, &list, &count) == .success else { return nil }
        ids = Array(list.prefix(Int(count)))
    }
    var panel: UInt32? { ids.first { CGDisplayIsBuiltin($0) != 0 } }
    var external: [UInt32] {
        ids.filter { CGDisplayIsBuiltin($0) == 0 && CGDisplayIsActive($0) != 0
            && CGDisplayIsAsleep($0) == 0 && CGDisplayIsInMirrorSet($0) == 0 }
    }
}

final class Controller: NSObject, NSApplicationDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    var automatic = prefs.object(forKey: "automatic") as? Bool ?? true
    var saved: UInt32 {
        get { UInt32(prefs.integer(forKey: "panel")) }
        set { prefs.set(Int(newValue), forKey: "panel") }
    }
    var trusted = prefs.stringArray(forKey: "models") ?? []
    var pending = 0
    var lastHide = Date.distantPast
    var lastRestore = Date.distantPast
    var blocked = false
    var sleeping = false
    var status = ""

    func applicationDidFinishLaunching(_ notification: Notification) {
        if trusted.isEmpty { remember() }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.willSleepNotification] {
            center.addObserver(self, selector: #selector(asleep), name: name, object: nil)
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.didWakeNotification] {
            center.addObserver(self, selector: #selector(awake), name: name, object: nil)
        }
        draw("正在检测")
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.check() }
    }
    @objc func asleep() { sleeping = true }
    @objc func awake() { sleeping = false; pending = 0; blocked = false }

    func draw(_ message: String) {
        guard message != status else { return }
        status = message
        item.button?.title = "内屏"
        item.button?.toolTip = message
        let menu = NSMenu()
        menu.addItem(withTitle: message, action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        for (title, action) in [("自动关闭内屏", #selector(enable)),
                                ("恢复内屏并暂停自动关闭", #selector(restore)),
                                ("记住当前外接屏并启用", #selector(remember)),
                                ("恢复内屏并退出", #selector(quit))] {
            let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            entry.target = self
            if action == #selector(enable) { entry.state = automatic ? .on : .off }
        }
        item.menu = menu
    }
    @objc func remember() {
        guard let screens = Screens(), !screens.external.isEmpty else {
            draw("请先连接并扩展外接屏")
            return
        }
        trusted = screens.external.map(model)
        prefs.set(trusted, forKey: "models")
        enable()
    }
    func mode(_ value: Bool) {
        automatic = value
        prefs.set(value, forKey: "automatic")
        pending = 0
        blocked = false
        status = ""
        check()
    }
    @objc func enable() { mode(true) }
    @objc func restore() { mode(false) }
    @objc func quit() { NSApp.terminate(nil) }
    func applicationWillTerminate(_ notification: Notification) {
        if saved != 0 && CGDisplayIsBuiltin(saved) != 0 { try? setEnabled(saved, true) }
    }
    func check() {
        guard !sleeping, !blocked, let screens = Screens() else { return }
        let usable = screens.external.contains { trusted.contains(model($0)) }
        let hide = automatic && usable
        if let panel = screens.panel, CGDisplayIsActive(panel) != 0 {
            saved = 0
            guard hide else {
                pending = 0
                draw(automatic ? "等待已记住的外接屏" : "内屏已开启")
                return
            }
            guard CGDisplayIsInMirrorSet(panel) == 0 else { draw("镜像模式下暂停"); return }
            pending += 1
            guard pending >= 2 else { draw("正在确认外接屏"); return }
            guard Date().timeIntervalSince(lastHide) > 5 else {
                blocked = true
                draw("内屏未能保持关闭，请重新选择模式")
                return
            }
            lastHide = Date()
            saved = panel
        } else if hide || saved == 0 {
            pending = 0
            draw(saved == 0 ? "内屏未连接" : "内屏已关闭")
            return
        }
        pending = 0
        guard saved != 0, CGDisplayIsBuiltin(saved) != 0 else { draw("等待内屏可用"); return }
        if !hide {
            guard Date().timeIntervalSince(lastRestore) > 4 else { return }
            lastRestore = Date()
        }
        do {
            try setEnabled(saved, !hide)
            draw(hide ? "正在关闭内屏" : "正在恢复内屏")
        } catch {
            blocked = hide
            draw("切换失败，请重新选择模式")
        }
    }
}

let app = NSApplication.shared
let controller = Controller()
app.delegate = controller
app.setActivationPolicy(.accessory)
app.run()
