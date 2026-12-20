import Foundation

struct Automation {
    enum Pause: Equatable {
        case untilChange(Set<String>)
        case until(Date)
        case manual
    }
    var pause: Pause?
    private var candidate: Set<String>?
    private var since = Date.distantPast

    mutating func update(_ available: Set<String>, now: Date) {
        switch pause {
        case .untilChange(let original) where available != original: pause = nil
        case .until(let deadline) where now >= deadline: pause = nil
        default: break
        }
    }

    mutating func stable(_ matches: Set<String>, now: Date) -> Bool {
        if matches != candidate {
            candidate = matches
            since = now
        }
        return !matches.isEmpty && now.timeIntervalSince(since) >= 1
    }

    mutating func reset() { candidate = nil }
}

struct DisplayPolicy {
    let awakeExternals: Set<UInt32>
    let panel: UInt32?

    // CoreGraphics can leave a synthetic "unkn"/"virt" desktop after unplugging.
    static func isVirtual(vendor: UInt32, model: UInt32) -> Bool {
        vendor == 0x756e6b6e && model == 0x76697274
    }

    func canDisable(_ id: UInt32) -> Bool {
        if id == panel { return !awakeExternals.isEmpty }
        return awakeExternals.contains(id) && (panel != nil || awakeExternals.count > 1)
    }

    static func keepPanelOff(manual: Bool, automatic: Bool, matches: Set<String>, available: Set<String>) -> Bool {
        !available.isEmpty && (manual || (automatic && !matches.isDisjoint(with: available)))
    }
}
