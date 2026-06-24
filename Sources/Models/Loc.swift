import Foundation

/// FR-first strings with EN fallback, chosen from the system's preferred language.
/// Kept as a tiny in-code table so the whole app ships in one file set with no
/// .strings round-tripping needed for UI copy.
enum Loc {
    static let isFrench: Bool = {
        let langs = Locale.preferredLanguages
        guard let first = langs.first else { return true }
        return first.lowercased().hasPrefix("fr")
    }()

    static func t(_ fr: String, _ en: String) -> String { isFrench ? fr : en }
}
