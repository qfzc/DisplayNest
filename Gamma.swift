import Foundation
import CoreGraphics

// Capture the current calibration once. Always scale that baseline, never a previous adjustment.
struct Gamma {
    private let red, green, blue: [Float]

    init?(_ id: UInt32) {
        let size = CGDisplayGammaTableCapacity(id)
        guard size > 1, size <= 65536 else { return nil }
        var r = [Float](repeating: 0, count: Int(size)), g = r, b = r
        var count: UInt32 = 0
        guard CGGetDisplayTransferByTable(id, size, &r, &g, &b, &count) == .success,
              count > 1, count <= size, r[Int(count)-1] > 0 else { return nil }
        red = Array(r.prefix(Int(count)))
        green = Array(g.prefix(Int(count)))
        blue = Array(b.prefix(Int(count)))
    }

    func apply(_ id: UInt32, percent: Int) -> Bool {
        let factor = pow(Float(percent) / 100, 1 / 2.2)
        return CGSetDisplayTransferByTable(id, UInt32(red.count), red.map { $0 * factor },
            green.map { $0 * factor }, blue.map { $0 * factor }) == .success
    }
}
