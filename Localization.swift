import Foundation

enum Language: String, CaseIterable {
    case system, en, simplified = "zh-Hans", traditional = "zh-Hant"
    case ja, ko, fr, de, es, pt

    func name(in strings: Strings) -> String {
        switch self {
        case .system: return strings(.system)
        case .en: return "English"
        case .simplified: return "简体中文"
        case .traditional: return "繁體中文"
        case .ja: return "日本語"
        case .ko: return "한국어"
        case .fr: return "Français"
        case .de: return "Deutsch"
        case .es: return "Español"
        case .pt: return "Português"
        }
    }
}

struct Strings {
    enum Key: String, CaseIterable {
        case language, system, displays, enableAll, autoTitle, explanation, connect, hint
        case settings, autoMenu, restoreMenu, quitMenu, identify, solo, undo, resume, timed, choose, switching, manual, untilChange, last, retry
        case brightness, softwareBrightness, ddcBrightness, gammaBrightness
        case builtIn, on, disconnected, off, mirror, main, extended, display
        case connectionError, panelOn, waiting, paused, checking, retryMode
        case panelMissing, panelOff, waitingPanel, disabling, restoring, failed
    }

    private let bundle: Bundle

    init(_ language: Language) {
        let code = language == .system ? Bundle.main.preferredLocalizations.first ?? "en" : language.rawValue
        bundle = Bundle.main.url(forResource: code, withExtension: "lproj")
            .flatMap(Bundle.init(url:)) ?? .main
    }

    func callAsFunction(_ key: Key) -> String {
        bundle.localizedString(forKey: key.rawValue, value: nil, table: nil)
    }
}
