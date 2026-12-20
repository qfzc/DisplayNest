import Cocoa
import IOKit
import SwiftUI

let prefs = UserDefaults.standard

struct Screens {
    let ids: [UInt32]
    init?() {
        var list = [UInt32](repeating: 0, count: 64)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(64, &list, &count) == .success else { return nil }
        ids = list.prefix(Int(count)).filter { id in
            CGDisplayIsBuiltin(id) != 0 || !DisplayPolicy.isVirtual(
                vendor: CGDisplayVendorNumber(id), model: CGDisplayModelNumber(id))
        }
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
    private let brightnessController = BrightnessController()
    @Published private(set) var brightness: [UInt32: Brightness] = [:]

    func adjustBrightness(_ row: Monitor, to percent: Int) {
        guard !sleeping, !busy, monitors.contains(row), let current = brightness[row.id],
              let updated = brightnessController.set(percent, for: row, current: current) else { return }
        brightness[row.id] = updated
    }

    @Published var monitors: [Monitor] = []
    @Published var selected = Set(prefs.stringArray(forKey: "selected") ?? [])
    @Published var automatic = prefs.object(forKey: "automatic") as? Bool ?? false
    @Published var language = Language(rawValue: prefs.string(forKey: "language") ?? "") ?? .system {
        didSet {
            prefs.set(language.rawValue, forKey: "language")
            updateMenu()
        }
    }
    var strings: Strings { Strings(language) }
    @Published private var statusKey: Strings.Key?
    var automation = Automation() {
        willSet { if newValue.pause != automation.pause { objectWillChange.send() } }
    }
    @Published var previous = Set<String>()
    @Published var busy = false
    private let popover = NSPopover()
    private var overlays: [NSWindow] = []
    private var expected = [UInt32: Bool]()
    private var deadline = Date.distantPast

    var status: String { statusKey.map(strings.callAsFunction) ?? "" }
    var window: NSWindow?
    var disabled: [UInt32: Monitor] = [:]
    var manualOff = false
    @Published var errorMessage: Strings.Key?
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    var saved: UInt32 {
        get { UInt32(prefs.integer(forKey: "panel")) }
        set { prefs.set(Int(newValue), forKey: "panel") }
    }

    var lastHide = Date.distantPast
    var lastRestore = Date.distantPast
    @Published var blocked = false
    var sleeping = false
    private var systemSleeping = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        brightnessController.backlights.changed = { [weak self] in
            guard let self, !self.sleeping, !self.busy, let screens = Screens() else { return }
            self.refresh(screens)
        }
        if prefs.object(forKey: "selected") == nil, let screens = Screens() {
            let old = prefs.stringArray(forKey: "models")
            selected = Set(screens.external.filter { old?.contains(model($0)) ?? true }.map(key))
            prefs.set(Array(selected), forKey: "selected")
        }
        if let button = item.button {
            button.title = ""
            button.imagePosition = .imageOnly
            button.target = self
            button.action = #selector(togglePopover)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        popover.behavior = .transient
        popover.animates = false
        popover.contentViewController = NSHostingController(rootView: QuickPanel(app: self))
        manualOff = saved != 0 && !automatic
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.willSleepNotification] {
            center.addObserver(self, selector: #selector(asleep), name: name, object: nil)
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.didWakeNotification] {
            center.addObserver(self, selector: #selector(awake), name: name, object: nil)
        }
        check()
        updateMenu()
        if !prefs.bool(forKey: "introduced") {
            showSettings()
            prefs.set(true, forKey: "introduced")
        }
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.check() }
    }
    @objc func asleep(_ notification: Notification) {
        if notification.name == NSWorkspace.willSleepNotification { systemSleeping = true }
        sleeping = true
        brightnessController.reset()
    }
    @objc func awake(_ notification: Notification) {
        if notification.name == NSWorkspace.didWakeNotification { systemSleeping = false }
        guard !systemSleeping else { return }
        sleeping = false
        automation.reset()
        blocked = false
        errorMessage = nil
    }

    func draw(_ message: Strings.Key) {
        let label = errorMessage ?? message
        guard label != statusKey else { updateMenu(); return }
        statusKey = label
        updateMenu()
    }

    var symbol: String {
        if errorMessage != nil || blocked { return "exclamationmark.triangle" }
        if automation.pause != nil { return "pause.circle" }
        if monitors.first?.active == false { return "display" }
        return monitors.contains { !$0.builtin && $0.active } ? "display.2" : "laptopcomputer"
    }

    private var lastSymbol = ""
    func updateMenu() {
        guard let button = item.button else { return }
        let title = "DisplayNest · " + status + (automation.pause == nil ? "" : " · " + strings(.manual))
        guard button.toolTip != title || lastSymbol != symbol else { return }
        lastSymbol = symbol
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "DisplayNest")
        image?.isTemplate = true
        button.image = image
        button.toolTip = title
        button.setAccessibilityLabel(title)
    }

    @objc func togglePopover() {
        guard let button = item.button else { return }
        let context = NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true
        if popover.isShown {
            popover.performClose(nil)
            if !context { return }
        }
        if !context {
            check()
            brightnessController.backlights.sync()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
            return
        } else {
            let menu = NSMenu()
            menu.autoenablesItems = false
            for (title, action) in [(Strings.Key.autoMenu, #selector(enable)), (.restoreMenu, #selector(restore)),
                                    (.identify, #selector(identify)), (.settings, #selector(showSettings)), (.quitMenu, #selector(quit))] {
                if title == .settings { menu.addItem(.separator()) }
                let entry = menu.addItem(withTitle: strings(title), action: action, keyEquivalent: "")
                entry.target = self
                if title == .autoMenu { entry.state = automatic ? .on : .off }
                entry.isEnabled = !busy || title == .settings || title == .identify
                if title == .restoreMenu && !monitors.contains(where: { !$0.active && $0.canChange }) {
                    entry.isEnabled = false
                }
            }
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.minY), in: button)
        }
    }

    @objc func identify() {
        overlays.forEach { $0.orderOut(nil) }
        overlays = NSScreen.screens.compactMap { screen in
            guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? UInt32,
                  let row = monitors.first(where: { $0.id == id }) else { return nil }
            let frame = screen.visibleFrame
            let rect = NSRect(x: frame.midX - 180, y: frame.midY - 56, width: 360, height: 112)
            let panel = NSPanel(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.level = .floating
            panel.ignoresMouseEvents = true
            panel.hidesOnDeactivate = false
            panel.contentView = NSHostingView(rootView: VStack(spacing: 6) {
                Text("#" + String(row.id)).font(.system(size: 36, weight: .bold))
                Text(row.name(in: strings)).font(.title2).lineLimit(1)
            }.foregroundStyle(.white).padding().frame(width: 360, height: 112)
                .background(.black.opacity(0.82), in: RoundedRectangle(cornerRadius: 22)))
            panel.orderFrontRegardless()
            return panel
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self, windows = overlays] in
            windows.forEach { $0.orderOut(nil) }
            if self?.overlays == windows { self?.overlays = [] }
        }
    }

    @objc func showSettings() {
        popover.performClose(nil)
        brightnessController.backlights.sync()
        if window == nil {
            let view = NSHostingController(rootView: SettingsPanel(app: self))
            let panel = NSWindow(contentViewController: view)
            panel.styleMask = [.titled, .closable, .miniaturizable]
            panel.title = "DisplayNest"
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
        let mirrored = panel != 0 && CGDisplayIsInMirrorSet(panel) != 0
        let usablePanel = active.contains(panel) && !mirrored && CGDisplayIsAsleep(panel) == 0
        let policy = DisplayPolicy(awakeExternals: Set(screens.external), panel: usablePanel ? panel : nil)
        var rows = [Monitor(id: panel, deviceName: nil, key: "builtin",
            detail: active.contains(panel) ? (mirrored ? .mirror : .on) : (saved == 0 ? .disconnected : .off),
            resolution: active.contains(panel) ? modeDescription(panel) : "", active: active.contains(panel), builtin: true,
            canChange: active.contains(panel) ? policy.canDisable(panel) : saved != 0)]
        for id in screens.ids where CGDisplayIsBuiltin(id) == 0 {
            if active.contains(id) || disabled[id]?.key != key(id) { disabled[id] = nil }
            let mirror = CGDisplayIsInMirrorSet(id) != 0
            let info: Strings.Key = !active.contains(id) ? .off : mirror ? .mirror : (CGDisplayIsMain(id) != 0 ? .main : .extended)
            let resolution = active.contains(id) ? modeDescription(id) : ""
            rows.append(Monitor(id: id, deviceName: names[id], key: key(id),
                detail: info, resolution: resolution, active: active.contains(id), builtin: false,
                canChange: !mirror && (disabled[id] != nil || policy.canDisable(id))))
        }
        for (id, old) in disabled.sorted(by: { $0.key < $1.key }) where !screens.ids.contains(id) {
            rows.append(Monitor(id: id, deviceName: old.deviceName, key: old.key, detail: .off,
                active: false, builtin: false, canChange: true))
        }
        let values = brightnessController.refresh(rows)
        if values != brightness { brightness = values }
        if rows != monitors {
            monitors = rows
            previous.formIntersection(rows.filter { !$0.active }.map(\.key))
            updateMenu()
        }
    }

    func select(_ uuid: String, _ on: Bool) {
        if on { selected.insert(uuid) } else { selected.remove(uuid) }
        prefs.set(Array(selected), forKey: "selected")
        automation.reset()
        blocked = false
        errorMessage = nil
        check()
    }

    func modeDescription(_ id: UInt32) -> String {
        guard let mode = CGDisplayCopyDisplayMode(id) else { return "" }
        let hz = mode.refreshRate > 0 ? String(format: " · %.3g Hz", mode.refreshRate) : ""
        return " · \(mode.width) × \(mode.height)" + (mode.pixelWidth > mode.width ? " HiDPI" : "") + hz
    }

    func switchScreen(_ row: Monitor, on: Bool) {
        guard row.active != on else { return }
        apply([row], on: on, pause: row.builtin ? .untilChange(currentExternals) : nil)
    }

    var currentExternals: Set<String> {
        Set(monitors.filter { !$0.builtin && $0.active && $0.detail != .mirror }.map(\.key))
    }

    var canSolo: Bool {
        let active = monitors.filter(\.active)
        return active.count > 1 && active.allSatisfy(\.canChange)
    }

    func solo(_ target: Monitor) {
        guard canSolo, target.active, monitors.contains(target) else { return }
        let others = monitors.filter { $0.active && $0 != target }
        apply(others, on: false, pause: .manual, soloTarget: target)
    }

    func undoSolo() {
        apply(monitors.filter { previous.contains($0.key) && !$0.active }, on: true, pause: .manual)
    }

    @objc func restore() {
        apply(monitors.filter { !$0.active && $0.canChange }, on: true, pause: .manual)
    }

    private func apply(_ rows: [Monitor], on: Bool, pause: Automation.Pause?, soloTarget: Monitor? = nil) {
        guard !busy, !sleeping, let screens = Screens() else { return }
        refresh(screens)
        guard rows.allSatisfy({ monitors.contains($0) && $0.canChange && $0.active != on &&
            (CGDisplayIsBuiltin($0.id) != 0) == $0.builtin }),
            soloTarget.map({ monitors.contains($0) && canSolo && rows.count + 1 == monitors.filter(\.active).count }) ?? true
        else { errorMessage = .connectionError; draw(.connectionError); return }
        let changes = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, on) })
        do {
            try configureDisplays(changes)
            errorMessage = nil
            blocked = false
            previous = soloTarget == nil ? [] : Set(rows.map(\.key))
            if automatic, let pause { automation.pause = pause }
            if soloTarget != nil && saved != 0 { manualOff = true }
            automation.reset()
            for row in rows {
                if row.builtin {
                    manualOff = !on
                    if !on { saved = row.id }
                } else if !on { disabled[row.id] = row }
            }
            if !changes.isEmpty { track(changes) }
            else { check() }
        } catch { errorMessage = .connectionError; draw(.connectionError) }
    }

    private func track(_ changes: [UInt32: Bool]) {
        expected = changes
        deadline = Date().addingTimeInterval(4)
        busy = true
        draw(.switching)
    }

    func mode(_ value: Bool) {
        guard !busy else { return }
        automatic = value
        prefs.set(value, forKey: "automatic")
        resume()
    }

    func resume() {
        clearOverride()
        automation.pause = nil
        lastHide = .distantPast
        lastRestore = .distantPast
        check()
        updateMenu()
    }

    func pauseForHalfHour() {
        clearOverride()
        automation.pause = .until(Date().addingTimeInterval(1800))
        check()
    }

    private func clearOverride() {
        manualOff = false
        blocked = false
        errorMessage = nil
        automation.reset()
    }

    @objc func enable() { mode(!automatic) }
    @objc func quit() { NSApp.terminate(nil) }
    func applicationWillTerminate(_ notification: Notification) {
        brightnessController.reset()
        for id in disabled.keys where CGDisplayIsBuiltin(id) == 0 { try? setEnabled(id, true) }
        if saved != 0 && CGDisplayIsBuiltin(saved) != 0 { try? setEnabled(saved, true) }
    }

    private var lidOpen: Bool {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0 else { return false }
        defer { IOObjectRelease(root) }
        let closed = IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString,
                                                     kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool
        return closed == false
    }

    func check() {
        guard !systemSleeping, !sleeping || saved != 0, let screens = Screens() else { return }
        // With no physical desktop left, a screen-wake notification may never arrive.
        if sleeping {
            if screens.ids.isEmpty && lidOpen { restorePanel(saved, now: Date()) }
            return
        }
        let now = Date()
        if busy {
            let complete = expected.allSatisfy { id, on in
                (screens.ids.contains(id) && CGDisplayIsActive(id) != 0) == on
            }
            if !complete && now < deadline && screens.ids.contains(where: { CGDisplayIsActive($0) != 0 }) { return }
            busy = false
            if !complete {
                errorMessage = .connectionError
                blocked = true
            } else {
                errorMessage = nil
            }
            expected.removeAll()
        }
        refresh(screens)
        let externals = Set(screens.external.map(key))
        if automation.pause != nil {
            automation.update(externals, now: now)
            if automation.pause == nil { manualOff = false; updateMenu() }
        }
        if externals.isEmpty { manualOff = false }
        let matches = externals.intersection(selected)
        let enabled = automatic && automation.pause == nil
        let panelOn = screens.panel.map { CGDisplayIsActive($0) != 0 } ?? false
        if panelOn {
            if saved != 0 { saved = 0 }
            manualOff = false
        }
        if !panelOn && externals.isEmpty {
            if blocked { blocked = false }
            if !screens.ids.contains(where: { CGDisplayIsActive($0) != 0 }) {
                for id in disabled.keys where CGDisplayIsBuiltin(id) == 0 { try? setEnabled(id, true) }
            }
        }
        guard !blocked else { draw(.retryMode); return }
        if panelOn, let panel = screens.panel {
            guard enabled && !matches.isEmpty else {
                automation.reset()
                draw(enabled ? (selected.isEmpty ? .choose : .waiting) : .panelOn)
                return
            }
            guard CGDisplayIsInMirrorSet(panel) == 0 else { automation.reset(); draw(.paused); return }
            guard automation.stable(matches, now: now) else { draw(.checking); return }
            guard now.timeIntervalSince(lastHide) > 5 else {
                blocked = true
                draw(.retryMode)
                return
            }
            lastHide = now
            do {
                try setEnabled(panel, false)
                saved = panel
                track([panel: false])
            } catch { blocked = true; draw(.failed) }
            return
        }
        automation.reset()
        guard saved != 0 else { draw(.panelMissing); return }
        guard !DisplayPolicy.keepPanelOff(manual: manualOff, automatic: enabled, matches: selected, available: externals) else { draw(.panelOff); return }
        restorePanel(screens.panel ?? saved, now: now)
    }

    private func restorePanel(_ id: UInt32, now: Date) {
        guard id != 0, CGDisplayIsBuiltin(id) != 0 else { draw(.waitingPanel); return }
        guard now.timeIntervalSince(lastRestore) > 4 else { draw(.restoring); return }
        lastRestore = now
        do {
            try setEnabled(id, true)
            track([id: true])
        } catch { draw(.failed) }
    }
}

let app = NSApplication.shared
let controller = Controller()
app.delegate = controller
app.setActivationPolicy(.accessory)
app.run()
