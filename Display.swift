import Cocoa

// Private CoreGraphics entry point. Fail safely if macOS removes it.
func setEnabled(_ id: CGDirectDisplayID, _ enabled: Bool) throws {
    typealias Configure = @convention(c) (CGDisplayConfigRef, UInt32, Int32) -> CGError
    guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGSConfigureDisplayEnabled") else {
        throw DisplayFailure("macOS 未提供显示器开关接口")
    }
    let configure = unsafeBitCast(symbol, to: Configure.self)
    var config: CGDisplayConfigRef?
    guard CGBeginDisplayConfiguration(&config) == .success, let config else {
        throw DisplayFailure("无法开始配置")
    }
    let result = configure(config, id, enabled ? 1 : 0)
    guard result == .success else {
        CGCancelDisplayConfiguration(config)
        throw DisplayFailure("配置失败 \(result.rawValue)")
    }
    let commit = CGCompleteDisplayConfiguration(config, .forSession)
    guard commit == .success else { throw DisplayFailure("提交失败 \(commit.rawValue)") }
}

struct DisplayFailure: Error {
    let message: String
    init(_ message: String) { self.message = message }
}
