import AppKit

@MainActor
final class AppLanguage {
    static let shared = AppLanguage()
    static let didChangeNotification = Notification.Name("TailRemoteAppLanguageDidChange")

    var overrideCode: String? {
        didSet {
            guard overrideCode != oldValue else { return }
            NotificationCenter.default.post(name: Self.didChangeNotification, object: nil)
        }
    }

    private static let choiceKey = "AppLanguageChoice"
    /// Languages offered in the language menus; other supported languages still follow the system.
    static let choices: [(code: String, name: String)] = [("vi", "Tiếng Việt"), ("en", "English")]

    private init() {
        overrideCode = UserDefaults.standard.string(forKey: Self.choiceKey).flatMap(Self.matchSupported)
    }

    /// Saves the user's pick (nil follows the system) and applies it straight away.
    func choose(_ code: String?) {
        UserDefaults.standard.set(code, forKey: Self.choiceKey)
        overrideCode = code
    }

    /// A "Language" menu: follow the system, or one of `choices`, with the current pick checked.
    func makeMenu(target: AnyObject, action: Selector) -> NSMenu {
        let menu = NSMenu()
        let options: [(String?, String)] = [(nil, t("menu.languageSystem"))] + Self.choices.map { ($0.code, $0.name) }
        for (code, title) in options {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = target
            item.representedObject = code
            item.state = code == overrideCode ? .on : .off
            menu.addItem(item)
        }
        return menu
    }

    nonisolated static func resolveSystem(_ preferredLanguages: [String] = Locale.preferredLanguages) -> String {
        for raw in preferredLanguages {
            if let matched = matchSupported(raw) {
                return matched
            }
        }
        return "en"
    }

    nonisolated static func matchSupported(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let lower = trimmed.lowercased()
        if lower.hasPrefix("zh") {
            if lower.contains("hant") || lower.contains("-tw") || lower.contains("_tw")
                || lower.contains("-hk") || lower.contains("_hk")
                || lower.contains("-mo") || lower.contains("_mo") {
                return "zh-Hant"
            }
            return "zh-Hans"
        }
        let base = lower.replacingOccurrences(of: "_", with: "-").split(separator: "-").first.map(String.init) ?? lower
        switch base {
        case "en", "ja", "ko", "de", "fr", "es", "pt", "vi":
            return base
        default:
            return nil
        }
    }

    var resolvedCode: String {
        overrideCode ?? Self.resolveSystem()
    }

    func t(_ key: String, _ args: [String: String] = [:]) -> String {
        let code = resolvedCode
        let raw = Self.strings[code]?[key] ?? Self.strings["en"]?[key] ?? key
        guard !args.isEmpty else { return raw }
        var out = raw
        for (k, v) in args {
            out = out.replacingOccurrences(of: "{\(k)}", with: v)
        }
        return out
    }

    func relativeTime(from date: Date, now: Date = Date()) -> String {
        let elapsed = max(0, Int(now.timeIntervalSince(date)))
        if elapsed < 60 { return t("time.justNow") }
        if elapsed < 3600 { return t("time.minAgo", ["n": "\(elapsed / 60)"]) }
        if elapsed < 86400 { return t("time.hourAgo", ["n": "\(elapsed / 3600)"]) }
        return t("time.dayAgo", ["n": "\(elapsed / 86400)"])
    }

    static func t(_ key: String, _ args: [String: String] = [:]) -> String {
        shared.t(key, args)
    }
}
