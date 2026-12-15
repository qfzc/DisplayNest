import Cocoa

// Resolve both functions together so a read-only interface never enables a slider.
private struct DisplayServices {
    typealias Read = @convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32
    typealias Write = @convention(c) (UInt32, Float) -> Int32
    let read: Read
    let write: Write

    init?() {
        guard let handle = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY),
              let get = dlsym(handle, "DisplayServicesGetBrightness"),
              let set = dlsym(handle, "DisplayServicesSetBrightness") else { return nil }
        read = unsafeBitCast(get, to: Read.self)
        write = unsafeBitCast(set, to: Write.self)
    }

    func percent(_ id: UInt32) -> Int? {
        var value = Float.nan
        guard read(id, &value) == 0, (0...1).contains(value) else { return nil }
        return Int((value * 100).rounded())
    }
}

struct Brightness: Equatable {
    let percent: Int
    enum Method { case native, ddc, gamma, overlay }
    let method: Method
    var label: Strings.Key {
        switch method {
        case .native: return .brightness
        case .ddc: return .ddcBrightness
        case .gamma: return .gammaBrightness
        case .overlay: return .softwareBrightness
        }
    }
}

final class BrightnessController {
    private let services = DisplayServices()
    let backlights = Backlights()
    private var curves = [UInt32: (key: String, original: Gamma, percent: Int)]()
    private var noGamma = Set<String>()
    private var shades: [UInt32: NSPanel] = [:]
    private var levels: [String: Int] = [:]
    private var softwareOnly = Set<String>()

    private func screen(_ id: UInt32) -> NSScreen? {
        NSScreen.screens.first { $0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? UInt32 == id }
    }

    func reset() {
        backlights.reset()
        for id in Array(curves.keys) { restore(id) }
        for panel in shades.values { panel.orderOut(nil) }
        shades.removeAll()
        noGamma.removeAll()
        softwareOnly.removeAll()
    }

    private func restore(_ id: UInt32) {
        guard let curve = curves.removeValue(forKey: id), CGDisplayIsOnline(id) != 0,
              curve.key == key(id) || (curve.key == "builtin" && CGDisplayIsBuiltin(id) != 0) else { return }
        _ = curve.original.apply(id, percent: 100)
    }

    func refresh(_ rows: [Monitor]) -> [UInt32: Brightness] {
        var values = [UInt32: Brightness]()
        var targets = [UInt32: String]()
        let active = rows.filter { $0.active && $0.detail != .mirror && CGDisplayIsAsleep($0.id) == 0 }
        for row in active {
            if !softwareOnly.contains(row.key), levels[row.key] == nil,
               let percent = services?.percent(row.id) {
                values[row.id] = Brightness(percent: percent, method: .native)
            } else if !row.builtin {
                targets[row.id] = model(row.id)
            }
        }
        backlights.discover(targets)
        for id in Array(curves.keys) where !active.contains(where: { $0.id == id && $0.key == curves[id]?.key }) {
            restore(id)
        }
        for row in active where values[row.id] == nil {
            guard let display = screen(row.id) else { continue }
            if let percent = backlights.percent(row.id) {
                restore(row.id)
                levels[row.key] = nil
                values[row.id] = Brightness(percent: percent, method: .ddc)
            } else if row.builtin || !backlights.probing || levels[row.key] != nil {
                values[row.id] = software(row, display, levels[row.key] ?? 100)
            }
        }
        for id in Array(shades.keys) where values[id]?.method != .overlay || values[id]?.percent == 100 {
            shades.removeValue(forKey: id)?.orderOut(nil)
        }
        return values
    }

    func set(_ percent: Int, for row: Monitor, current: Brightness) -> Brightness? {
        guard row.active, CGDisplayIsActive(row.id) != 0, CGDisplayIsAsleep(row.id) == 0,
              CGDisplayIsInMirrorSet(row.id) == 0, let display = screen(row.id),
              row.builtin ? CGDisplayIsBuiltin(row.id) != 0 : key(row.id) == row.key else { return nil }
        let value = min(100, max(1, percent))
        switch current.method {
        case .native:
            if services?.write(row.id, Float(value) / 100) == 0 {
                return Brightness(percent: value, method: .native)
            }
            softwareOnly.insert(row.key)
        case .ddc:
            backlights.adjust(row.id, value)
            return Brightness(percent: value, method: .ddc)
        default: break
        }
        levels[row.key] = value == 100 ? nil : value
        return software(row, display, value)
    }

    private func software(_ row: Monitor, _ display: NSScreen, _ percent: Int) -> Brightness {
        let id = row.id
        if !noGamma.contains(row.key), display.maximumExtendedDynamicRangeColorComponentValue <= 1,
           CGDisplayGammaTableCapacity(id) > 1 {
            let gamma = Brightness(percent: percent, method: .gamma)
            if percent == 100 {
                restore(id)
                shades.removeValue(forKey: id)?.orderOut(nil)
                return gamma
            }
            if curves[id]?.percent == percent { return gamma }
            if let original = curves[id]?.original ?? Gamma(id), original.apply(id, percent: percent) {
                curves[id] = (row.key, original, percent)
                shades.removeValue(forKey: id)?.orderOut(nil)
                return gamma
            }
            noGamma.insert(row.key)
        }
        restore(id)
        if percent < 100 { shade(id, display, percent) }
        else { shades.removeValue(forKey: id)?.orderOut(nil) }
        return Brightness(percent: percent, method: .overlay)
    }

    private func shade(_ id: UInt32, _ screen: NSScreen, _ percent: Int) {
        let panel: NSPanel
        if let existing = shades[id] {
            panel = existing
        } else {
            panel = NSPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
            panel.backgroundColor = .black
            panel.isOpaque = false
            panel.hasShadow = false
            panel.ignoresMouseEvents = true
            panel.hidesOnDeactivate = false
            panel.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue - 1)
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            shades[id] = panel
        }
        if panel.frame != screen.frame { panel.setFrame(screen.frame, display: true) }
        panel.alphaValue = 1 - CGFloat(percent) / 100
        if !panel.isVisible { panel.orderFrontRegardless() }
    }
}
