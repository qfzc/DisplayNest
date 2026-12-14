import Cocoa
import SwiftUI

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

func key(_ id: UInt32) -> String {
    guard let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return model(id) }
    return CFUUIDCreateString(nil, uuid) as String
}

final class Controller: NSObject, NSApplicationDelegate, ObservableObject {
    @Published var monitors: [Monitor] = []
    @Published var selected = Set(prefs.stringArray(forKey: "selected") ?? [])
    @Published var automatic = prefs.object(forKey: "automatic") as? Bool ?? true
    @Published var status = ""
    var window: NSWindow?
    var disabled: [UInt32: Monitor] = [:]
    var manualOff = false
    var errorMessage: String?
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    var saved: UInt32 {
        get { UInt32(prefs.integer(forKey: "panel")) }
        set { prefs.set(Int(newValue), forKey: "panel") }
    }

    var pending = 0
    var lastHide = Date.distantPast
    var lastRestore = Date.distantPast
    var blocked = false
    var sleeping = false


    func applicationDidFinishLaunching(_ notification: Notification) {
        if prefs.object(forKey: "selected") == nil, let screens = Screens() {
            let old = prefs.stringArray(forKey: "models")
            selected = Set(screens.external.filter { old?.contains(model($0)) ?? true }.map(key))
            prefs.set(Array(selected), forKey: "selected")
        }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.willSleepNotification] {
            center.addObserver(self, selector: #selector(asleep), name: name, object: nil)
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.didWakeNotification] {
            center.addObserver(self, selector: #selector(awake), name: name, object: nil)
        }
        check()
        showSettings()
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.check() }
    }
    @objc func asleep() { sleeping = true }
    @objc func awake() { sleeping = false; pending = 0; blocked = false }

    func draw(_ message: String) {
        let label = errorMessage ?? message
        guard label != status else { return }
        status = label
        item.button?.title = NSLocalizedString("内屏", comment: "")
        item.button?.toolTip = label
        let menu = NSMenu()
        menu.addItem(withTitle: label, action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        for (title, action) in [(NSLocalizedString("显示器设置…", comment: ""), #selector(showSettings)),
                                (NSLocalizedString("自动关闭内屏", comment: ""), #selector(enable)),
                                (NSLocalizedString("全部开启并暂停自动关闭", comment: ""), #selector(restore)),
                                (NSLocalizedString("恢复全部并退出", comment: ""), #selector(quit))] {
            let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            entry.target = self
            if action == #selector(enable) { entry.state = automatic ? .on : .off }
        }
        item.menu = menu
    }
    @objc func showSettings() {
        if window == nil {
            let view = NSHostingController(rootView: SettingsPanel(app: self))
            let panel = NSWindow(contentViewController: view)
            panel.styleMask = [.titled, .closable, .miniaturizable]
            panel.title = "LidOpen"
            panel.isReleasedWhenClosed = false
            panel.center()
            window = panel
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    func refresh(_ screens: Screens) {
        let names = Dictionary(uniqueKeysWithValues: NSScreen.screens.compactMap { screen -> (UInt32,String)? in
            guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? UInt32 else { return nil }
            return (id, screen.localizedName)
        })
        let active = screens.ids.filter { CGDisplayIsActive($0) != 0 }
        let panel = screens.panel ?? saved
        var rows = [Monitor(id: panel, name: NSLocalizedString("MacBook 内置显示屏", comment: ""), key: "builtin",
            detail: active.contains(panel) ? NSLocalizedString("已开启", comment: "") : (saved == 0 ? NSLocalizedString("未连接", comment: "") : NSLocalizedString("已关闭", comment: "")),
            active: active.contains(panel), builtin: true,
            canChange: active.contains(panel) ? !screens.external.isEmpty && CGDisplayIsInMirrorSet(panel) == 0 : saved != 0)]
        for id in screens.ids where CGDisplayIsBuiltin(id) == 0 {
            if active.contains(id) { disabled[id] = nil }
            let mirror = CGDisplayIsInMirrorSet(id) != 0
            let info = mirror ? NSLocalizedString("镜像模式", comment: "") : (CGDisplayIsMain(id) != 0 ? NSLocalizedString("主显示器", comment: "") : NSLocalizedString("扩展显示器", comment: ""))
            let resolution = CGDisplayCopyDisplayMode(id).map { "  ·  \($0.pixelWidth) × \($0.pixelHeight)" } ?? ""
            rows.append(Monitor(id: id, name: names[id] ?? String(format: NSLocalizedString("显示器 %u", comment: "Fallback display name"), id), key: key(id),
                detail: info + resolution, active: active.contains(id), builtin: false,
                canChange: !mirror && active.count > 1 && screens.external.contains(id)))
        }
        for (id, old) in disabled.sorted(by: { $0.key < $1.key }) where !screens.ids.contains(id) {
            rows.append(Monitor(id: id, name: old.name, key: old.key, detail: NSLocalizedString("已关闭", comment: ""),
                active: false, builtin: false, canChange: true))
        }
        if rows != monitors { monitors = rows }
    }

    func select(_ uuid: String, _ on: Bool) {
        if on { selected.insert(uuid) } else { selected.remove(uuid) }
        prefs.set(Array(selected), forKey: "selected")
        if automatic { mode(true) }
    }

    func switchScreen(_ row: Monitor, on: Bool) {
        guard let screens = Screens() else { return }
        refresh(screens)
        guard monitors.contains(row), row.canChange, row.active != on else { return }
        guard (CGDisplayIsBuiltin(row.id) != 0) == row.builtin else { return }
        errorMessage = nil
        do {
            try setEnabled(row.id, on)
            if row.builtin {
                saved = on ? 0 : row.id
                manualOff = !on
                automatic = false
                prefs.set(false, forKey: "automatic")
                blocked = false
            } else {
                if !on { disabled[row.id] = row }
            }
        } catch { errorMessage = NSLocalizedString("切换失败，请检查显示器连接", comment: "") }
        check()
    }

    func restoreExternals() {
        for row in Array(disabled.values) { switchScreen(row, on: true) }
    }

    func mode(_ value: Bool) {
        manualOff = false
        errorMessage = nil
        lastHide = .distantPast
        lastRestore = .distantPast
        automatic = value
        prefs.set(value, forKey: "automatic")
        pending = 0
        blocked = false
        status = ""
        check()
    }
    @objc func enable() { mode(!automatic) }
    @objc func restore() { mode(false); restoreExternals() }
    @objc func quit() { NSApp.terminate(nil) }
    func applicationWillTerminate(_ notification: Notification) {
        for id in disabled.keys where CGDisplayIsBuiltin(id) == 0 { try? setEnabled(id, true) }
        if saved != 0 && CGDisplayIsBuiltin(saved) != 0 { try? setEnabled(saved, true) }
    }
    func check() {
        guard !sleeping, let screens = Screens() else { return }
        refresh(screens)
        guard !blocked else { return }
        if screens.external.isEmpty { manualOff = false }
        if !screens.ids.contains(where: { CGDisplayIsActive($0) != 0 }), saved == 0 {
            for id in disabled.keys where CGDisplayIsBuiltin(id) == 0 { try? setEnabled(id, true) }
        }
        let usable = screens.external.contains { selected.contains(key($0)) }
        let hide = manualOff || (automatic && usable)
        if let panel = screens.panel, CGDisplayIsActive(panel) != 0 {
            if manualOff { manualOff = false; draw(NSLocalizedString("内屏已开启", comment: "")); saved = 0; return }
            saved = 0
            guard hide else {
                pending = 0
                draw(automatic ? NSLocalizedString("等待选中的外接屏", comment: "") : NSLocalizedString("内屏已开启", comment: ""))
                return
            }
            guard CGDisplayIsInMirrorSet(panel) == 0 else { draw(NSLocalizedString("镜像模式下暂停", comment: "")); return }
            pending += 1
            guard pending >= 2 else { draw(NSLocalizedString("正在确认外接屏", comment: "")); return }
            guard Date().timeIntervalSince(lastHide) > 5 else {
                blocked = true
                draw(NSLocalizedString("内屏未能保持关闭，请重新选择模式", comment: ""))
                return
            }
            lastHide = Date()
            saved = panel
        } else if hide || saved == 0 {
            pending = 0
            draw(saved == 0 ? NSLocalizedString("内屏未连接", comment: "") : NSLocalizedString("内屏已关闭", comment: ""))
            return
        }
        pending = 0
        guard saved != 0, CGDisplayIsBuiltin(saved) != 0 else { draw(NSLocalizedString("等待内屏可用", comment: "")); return }
        if !hide {
            guard Date().timeIntervalSince(lastRestore) > 4 else { return }
            lastRestore = Date()
        }
        do {
            try setEnabled(saved, !hide)
            draw(hide ? NSLocalizedString("正在关闭内屏", comment: "") : NSLocalizedString("正在恢复内屏", comment: ""))
        } catch {
            blocked = hide
            draw(NSLocalizedString("切换失败，请重新选择模式", comment: ""))
        }
    }
}

let app = NSApplication.shared
let controller = Controller()
app.delegate = controller
app.setActivationPolicy(.accessory)
app.run()
