import Cocoa
import IOKit

// Only use the brightness VCP (0x10). All bus transactions run off the UI thread.
final class DDC {
    struct Reading: Equatable {
        let value: Int
        let maximum: Int
        var percent: Int { (value * 100 + maximum / 2) / maximum }

        init?(_ bytes: [UInt8]) {
            guard bytes.count >= 11, bytes.starts(with: [0x6e, 0x88, 2, 0, 0x10]),
                  bytes.prefix(11).reduce(0x50, ^) == 0 else { return nil }
            maximum = Int(bytes[6]) * 256 + Int(bytes[7])
            value = Int(bytes[8]) * 256 + Int(bytes[9])
            guard maximum > 0, value <= maximum else { return nil }
        }
    }

    private typealias Create = @convention(c) (CFAllocator?, UInt32) -> Unmanaged<CFTypeRef>?
    private typealias CopyEDID = @convention(c) (CFTypeRef, UnsafeMutablePointer<Unmanaged<CFData>?>) -> Int32
    private typealias Transfer = @convention(c) (CFTypeRef, UInt32, UInt32, UnsafeMutableRawPointer, UInt32) -> Int32
    private static func symbol<T>(_ name: String) -> T? {
        guard let pointer = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
        return unsafeBitCast(pointer, to: T.self)
    }
    private static let create: Create? = symbol("IOAVServiceCreateWithService")
    private static let copyEDID: CopyEDID? = symbol("IOAVServiceCopyEDID")
    private static let send: Transfer? = symbol("IOAVServiceWriteI2C")
    private static let receive: Transfer? = symbol("IOAVServiceReadI2C")

    private let service: CFTypeRef
    let model: String
    private init?(_ entry: io_service_t) {
        guard let service = Self.create?(nil, entry)?.takeRetainedValue() else { return nil }
        self.service = service
        var result: Unmanaged<CFData>?
        guard Self.copyEDID?(service, &result) == 0, let result else { return nil }
        let bytes = result.takeRetainedValue() as Data
        guard bytes.count >= 128, bytes.prefix(128).reduce(UInt8(0), &+) == 0 else { return nil }
        model = "\(Int(bytes[8]) * 256 + Int(bytes[9]))-\(Int(bytes[11]) * 256 + Int(bytes[10]))"
    }

    static func devices() -> [DDC] {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(0, IOServiceMatching("DCPAVServiceProxy"), &iterator) == 0 else { return [] }
        defer { IOObjectRelease(iterator) }
        var devices = [DDC]()
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            defer { IOObjectRelease(entry) }
            guard IORegistryEntryCreateCFProperty(entry, "Location" as CFString, nil, 0)?.takeRetainedValue() as? String == "External",
                  let device = DDC(entry) else { continue }
            devices.append(device)
        }
        return devices
    }

    private func request(_ bytes: [UInt8]) -> Bool {
        var data = bytes + [bytes.reduce(0x6e ^ 0x51, ^)]
        // Some USB-C links only deliver a valid reply after a repeated request.
        for _ in 0..<2 {
            usleep(10000)
            guard Self.send?(service, 0x37, 0x51, &data, UInt32(bytes.count + 1)) == 0 else { return false }
        }
        return true
    }

    func read() -> Reading? {
        for delay: UInt32 in [50000, 90000, 150000] {
            guard request([0x82, 1, 0x10]) else { continue }
            usleep(delay)
            var bytes = [UInt8](repeating: 0, count: 12)
            if Self.receive?(service, 0x37, 0x51, &bytes, 12) == 0, let reading = Reading(bytes) { return reading }
        }
        return nil
    }

    func write(_ value: Int) -> Bool {
        guard (0...65535).contains(value) else { return false }
        return request([0x84, 3, 0x10, UInt8(value >> 8), UInt8(value & 255)])
    }
}

final class Backlights {
    private let queue = DispatchQueue(label: "ScreenPilot.DDC", qos: .userInitiated)
    private var targets = [UInt32: String]()
    private var devices = [UInt32: DDC]()
    private var readings = [UInt32: DDC.Reading]()
    private var pending = [UInt32: DispatchWorkItem]()
    private var generation = 0
    private var requested = [UInt32: Int]()
    private(set) var probing = false
    var changed: (() -> Void)?

    func reset() {
        generation += 1
        pending.values.forEach { $0.cancel() }
        pending.removeAll()
        requested.removeAll()
        targets.removeAll()
        readings.removeAll()
        devices.removeAll()
        probing = false
    }

    func discover(_ models: [UInt32: String]) {
        guard models != targets else { return }
        reset()
        targets = models
        guard !models.isEmpty else { return }
        probing = true
        queue.async { [weak self, generation] in
            let available = DDC.devices()
            for (id, model) in models {
                // Never choose by enumeration order when identical monitors are connected.
                let matches = available.filter { $0.model == model }
                guard matches.count == 1, models.values.filter({ $0 == model }).count == 1,
                      let device = matches.first, let reading = device.read() else { continue }
                DispatchQueue.main.async {
                    guard let self, generation == self.generation else { return }
                    self.devices[id] = device
                    self.readings[id] = reading
                }
            }
            DispatchQueue.main.async {
                guard let self, generation == self.generation else { return }
                self.probing = false
                self.changed?()
            }
        }
    }

    // Refresh hardware changes made with the monitor's own buttons.
    func sync() {
        guard !probing else { return }
        for (id, device) in devices where pending[id] == nil {
            queue.async { [weak self, generation] in
                guard let reading = device.read() else { return }
                DispatchQueue.main.async {
                    guard let self, generation == self.generation, self.pending[id] == nil,
                          self.devices[id] === device, self.readings[id] != reading else { return }
                    self.readings[id] = reading
                    self.changed?()
                }
            }
        }
    }

    func percent(_ id: UInt32) -> Int? { requested[id] ?? readings[id]?.percent }

    func adjust(_ id: UInt32, _ percent: Int) {
        guard let device = devices[id], let reading = readings[id] else { return }
        requested[id] = percent
        pending[id]?.cancel()
        let value = max(1, (percent * reading.maximum + 50) / 100)
        let work = DispatchWorkItem { [weak self, generation] in
            guard CGDisplayIsActive(id) != 0, CGDisplayIsInMirrorSet(id) == 0,
                  model(id) == device.model else { return }
            let sent = device.write(value)
            usleep(120000)
            let actual = device.read()
            DispatchQueue.main.async {
                guard let self, generation == self.generation, self.requested[id] == percent else { return }
                self.pending[id] = nil
                self.requested[id] = nil
                if sent, let actual, actual.value == value {
                    self.readings[id] = actual
                } else {
                    self.devices[id] = nil
                    self.readings[id] = nil
                }
                self.changed?()
            }
        }
        pending[id] = work
        queue.asyncAfter(deadline: .now() + 0.055, execute: work)
    }
}
