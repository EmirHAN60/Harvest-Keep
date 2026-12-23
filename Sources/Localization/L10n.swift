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

    static var helperArrived: String { String(localized: "hud.helper", defaultValue: "A second farmer joined you!") }
    static var newSkins: String { String(localized: "hud.newSkins", defaultValue: "New armor and towers!") }
    static var back: String { String(localized: "card.back", defaultValue: "Back") }
    static var privacy: String { String(localized: "pause.privacy", defaultValue: "Privacy choices") }
    static var lastStand: String { String(localized: "lastStand.title", defaultValue: "Last stand!") }
    static var lastStandHint: String { String(localized: "lastStand.hint", defaultValue: "The castle is about to fall. Call for help?") }
    static var watchVideo: String { String(localized: "lastStand.video", defaultValue: "Or watch video") }
    static var watch: String { String(localized: "lastStand.watch", defaultValue: "Watch") }
    static var noThanks: String { String(localized: "lastStand.decline", defaultValue: "No thanks") }
    static var continueRun: String { String(localized: "over.continue", defaultValue: "Continue") }
    static var watchToSkip: String { String(localized: "skill.video", defaultValue: "Watch video to skip price") }
    static var soundOn: String { String(localized: "pause.soundOn", defaultValue: "Sound: on") }
    static var soundOff: String { String(localized: "pause.soundOff", defaultValue: "Sound: off") }
    static var bossArrives: String { String(localized: "hud.boss", defaultValue: "The boss is here!") }
    static var controlling: String { String(localized: "control.title", defaultValue: "Controlling Unit") }
    static var returnToFarmer: String { String(localized: "control.release", defaultValue: "Return to Farmer") }
    static var roadOpened: String { String(localized: "hud.road", defaultValue: "Enemies found a new road!") }
    static var shop: String { String(localized: "shop.title", defaultValue: "Gem shop") }
    static var shopNote: String { String(localized: "shop.note", defaultValue: "Gems pay for skills and last stand help.") }
    static var shopOffline: String { String(localized: "shop.offline", defaultValue: "The shop is offline. The game still works.") }
    static var shopThanks: String { String(localized: "shop.thanks", defaultValue: "Thank you! Your gems are here.") }
    static var shopPending: String { String(localized: "shop.pending", defaultValue: "Waiting for approval.") }
    static var shopFailed: String { String(localized: "shop.failed", defaultValue: "The purchase didn't go through.") }

    static func biggerField(carry: Int) -> String {
        String(localized: "hud.biggerField", defaultValue: "Bigger field! You carry \(carry)")
    }
    static func armyGrown(places: Int) -> String {
        String(localized: "hud.army", defaultValue: "Bigger army! Soldier places: \(places)")
    }
    static func villageGrown(armyPlaces: Int) -> String {
        String(localized: "hud.village", defaultValue: "New archer tower! Army places: \(armyPlaces)")
    }
    static func gemsEarned(_ amount: Int) -> String { String(localized: "hud.gemsEarned", defaultValue: "+\(amount) gems") }
    static func best(_ score: Int) -> String { String(localized: "hud.best", defaultValue: "Best \(score)") }
    static func wave(_ number: Int) -> String { String(localized: "hud.wave", defaultValue: "Wave \(number)") }

    static func name(of action: PurchaseAction) -> String {
        switch action {
        case .unit(.militia): return String(localized: "unit.militia", defaultValue: "Militia")
        case .unit(.archer): return String(localized: "unit.archer", defaultValue: "Archer")
        case .unit(.guardian): return String(localized: "unit.guardian", defaultValue: "Guardian")
        case .unit(.alchemist): return String(localized: "unit.alchemist", defaultValue: "Alchemist")
        case .unit(.healer): return String(localized: "unit.healer", defaultValue: "Healer")
        case .healCastle: return String(localized: "action.heal", defaultValue: "Repair")
        case .upgradeCastle: return String(localized: "action.upgrade", defaultValue: "Upgrade")
        }
    }

    static func name(of stance: Stance) -> String {
        switch stance {
        case .hold: return String(localized: "stance.hold", defaultValue: "Guard")
        case .attack: return String(localized: "stance.attack", defaultValue: "Attack")
        }
    }

    static func name(of skill: SkillKind) -> String {
        switch skill {
        case .frost: return String(localized: "skill.frost", defaultValue: "Frost nova")
        case .meteor: return String(localized: "skill.meteor", defaultValue: "Meteor rain")
        case .rage: return String(localized: "skill.rage", defaultValue: "Battle rage")
        case .goldRush: return String(localized: "skill.goldRush", defaultValue: "Gold rush")
        case .shield: return String(localized: "skill.shield", defaultValue: "Magic shield")
        }
    }

    static func details(of skill: SkillKind) -> String {
        let config = GameConfig.standard
        let seconds = Int(config.skill(skill).duration)
        switch skill {
        case .frost:
            return String(localized: "skill.frost.details", defaultValue: "Freezes every enemy for \(seconds) seconds.")
        case .meteor:
            return String(localized: "skill.meteor.details", defaultValue: "Heavy damage to every enemy near the castle.")
        case .rage:
            return String(localized: "skill.rage.details", defaultValue: "Your army and castle attack twice as fast for \(seconds) seconds.")
        case .goldRush:
            return String(localized: "skill.goldRush.details", defaultValue: "Double coins for \(seconds) seconds.")
        case .shield:
            return String(localized: "skill.shield.details", defaultValue: "The castle takes no damage for \(seconds) seconds.")
        }
    }

    static func name(of boost: LastStandBoost.Kind) -> String {
        switch boost {
        case .archers: return String(localized: "boost.archers", defaultValue: "Archer volley")
        case .guardians: return String(localized: "boost.guardians", defaultValue: "Guardian wall")
        case .royal: return String(localized: "boost.royal", defaultValue: "Royal rescue")
        }
    }
}
