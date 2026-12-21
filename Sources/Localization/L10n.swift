import Foundation

/// Every string the player can see. Translations live in `Resources/Localizable.xcstrings`;
/// iOS picks the language and falls back to English.
enum L10n {
    static var max: String { String(localized: "hud.max", defaultValue: "MAX") }
    static var full: String { String(localized: "hud.full", defaultValue: "Full") }
    static var hint: String { String(localized: "hud.hint", defaultValue: "Drag to move and harvest") }
    static var peak: String { String(localized: "hud.peak", defaultValue: "Maximum danger!") }
    static var newBest: String { String(localized: "hud.newBest", defaultValue: "New best!") }
    static var paused: String { String(localized: "pause.title", defaultValue: "Paused") }
    static var resume: String { String(localized: "pause.resume", defaultValue: "Resume") }
    static var gameOver: String { String(localized: "over.title", defaultValue: "The castle fell") }
    static var score: String { String(localized: "over.score", defaultValue: "Score") }
    static var replay: String { String(localized: "over.replay", defaultValue: "Replay") }

    static func best(_ score: Int) -> String { String(localized: "hud.best", defaultValue: "Best \(score)") }
    static func wave(_ number: Int) -> String { String(localized: "hud.wave", defaultValue: "Wave \(number)") }

    static func name(of action: PurchaseAction) -> String {
        switch action {
        case .unit(.militia): return String(localized: "unit.militia", defaultValue: "Militia")
        case .unit(.archer): return String(localized: "unit.archer", defaultValue: "Archer")
        case .unit(.guardian): return String(localized: "unit.guardian", defaultValue: "Guardian")
        case .healCastle: return String(localized: "action.heal", defaultValue: "Repair")
        case .upgradeCastle: return String(localized: "action.upgrade", defaultValue: "Upgrade")
        }
    }
}
