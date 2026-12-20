import Foundation

let now = Date(timeIntervalSince1970: 1000)
var rule = Automation()
assert(!rule.stable(["dock"], now: now))
assert(!rule.stable(["dock"], now: now.addingTimeInterval(0.9)))
assert(rule.stable(["dock"], now: now.addingTimeInterval(1)))
assert(!rule.stable(["other"], now: now.addingTimeInterval(2)))
rule.reset()
assert(!rule.stable(["other"], now: now.addingTimeInterval(5)))
rule.pause = .untilChange(["a", "b"])
rule.update(["b", "a"], now: now)
assert(rule.pause != nil)
rule.update(["a"], now: now)
assert(rule.pause == nil)
rule.pause = .until(now.addingTimeInterval(1800))
rule.update([], now: now.addingTimeInterval(1799))
assert(rule.pause != nil)
rule.update(["a"], now: now.addingTimeInterval(1800))
assert(rule.pause == nil)
rule.pause = .manual
rule.update([], now: .distantFuture)
assert(rule.pause == .manual)

// Captured from the only online display after the last external was unplugged.
assert(DisplayPolicy.isVirtual(vendor: 1970170734, model: 1986622068))
assert(!DisplayPolicy.isVirtual(vendor: 1970170734, model: 1234))
assert(!DisplayPolicy.isVirtual(vendor: 1552, model: 1986622068))

for panel: UInt32? in [nil, 1] {
    for ids: Set<UInt32> in [[], [2], [2, 3]] {
        let policy = DisplayPolicy(awakeExternals: ids, panel: panel)
        var usable = ids
        if let panel { usable.insert(panel) }
        for id: UInt32 in 1...4 {
            assert(policy.canDisable(id) == (usable.contains(id) && usable.count > 1))
        }
    }
}
for manual in [false, true] {
    for auto in [false, true] {
        assert(!DisplayPolicy.keepPanelOff(manual: manual, automatic: auto, matches: ["a"], available: []))
        assert(DisplayPolicy.keepPanelOff(manual: manual, automatic: auto, matches: ["a"], available: ["a", "b"]) == (manual || auto))
        assert(DisplayPolicy.keepPanelOff(manual: manual, automatic: auto, matches: ["a"], available: ["b"]) == manual)
    }
}
print("Display policy tests passed")
