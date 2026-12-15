// swiftc Display.swift DDC.swift Tests/DDC/main.swift -o .build/test-ddc
func reply(maximum: UInt16, current: UInt16, code: UInt8 = 0x10, status: UInt8 = 0) -> [UInt8] {
    var packet: [UInt8] = [0x6e, 0x88, 2, status, code, 0,
                           UInt8(maximum >> 8), UInt8(maximum & 255),
                           UInt8(current >> 8), UInt8(current & 255)]
    packet.append(packet.reduce(0x50, ^))
    return packet
}

let valid = reply(maximum: 100, current: 26)
assert(DDC.Reading(valid + [70])?.percent == 26)
assert(DDC.Reading(reply(maximum: 1023, current: 512))?.percent == 50)
assert(DDC.Reading(reply(maximum: 100, current: 0))?.percent == 0)
assert(DDC.Reading(reply(maximum: 100, current: 101)) == nil)
assert(DDC.Reading(reply(maximum: 0, current: 0)) == nil)
assert(DDC.Reading(reply(maximum: 100, current: 26, code: 0x12)) == nil)
assert(DDC.Reading(reply(maximum: 100, current: 26, status: 1)) == nil)
assert(DDC.Reading([0x6e, 0x80, 0xbe]) == nil)
var corrupted = valid
corrupted[9] ^= 1
assert(DDC.Reading(corrupted) == nil)
print("DDC reply tests passed")
