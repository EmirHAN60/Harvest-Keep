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
    static var continueRun: String { String(localized: "over.continue", defaultValue: "Watch video to continue") }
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

    // Daily gift, reminders and settings
    static var giftTitle: String { String(localized: "gift.title", defaultValue: "Daily gift") }
    static var giftNote: String { String(localized: "gift.note", defaultValue: "Come back tomorrow for more.") }
    static var giftCollect: String { String(localized: "gift.collect", defaultValue: "Collect") }
    static var reminderAskTitle: String { String(localized: "reminder.ask.title", defaultValue: "Free gems every day") }
    static var reminderAskYes: String { String(localized: "reminder.ask.yes", defaultValue: "Remind me") }
    static var settings: String { String(localized: "settings.title", defaultValue: "Settings") }
    static var remindersOn: String { String(localized: "settings.remindersOn", defaultValue: "Reminders: on") }
    static var remindersOff: String { String(localized: "settings.remindersOff", defaultValue: "Reminders: off") }
    static var privacyPolicy: String { String(localized: "settings.policy", defaultValue: "Privacy policy") }
    static var restorePurchases: String { String(localized: "shop.restore", defaultValue: "Restore purchases") }
    static var shopRestored: String { String(localized: "shop.restored", defaultValue: "Your purchases are back.") }
    static var shopNothingToRestore: String { String(localized: "shop.nothingToRestore", defaultValue: "No purchases to restore.") }
    static var shopRestoreFailed: String { String(localized: "shop.restoreFailed", defaultValue: "Restoring didn't work. Try again later.") }
    static var shopUnlocked: String { String(localized: "shop.unlocked", defaultValue: "Thank you! It's yours.") }

    // Shop
    static var shopGems: String { String(localized: "shop.gems", defaultValue: "Gems") }
    static var shopExtras: String { String(localized: "shop.extras", defaultValue: "Extras") }
    static var shopExtrasNote: String { String(localized: "shop.extrasNote", defaultValue: "Buy once, keep forever. Skins only change the look.") }
    static var removeAds: String { String(localized: "shop.removeAds", defaultValue: "Remove ads") }
    static var removeAdsNote: String { String(localized: "shop.removeAds.note", defaultValue: "Reward videos stay optional") }
    static var farmerSkin: String { String(localized: "shop.farmerSkin", defaultValue: "Festival farmer") }
    static var castleSkin: String { String(localized: "shop.castleSkin", defaultValue: "Frost castle") }
    static var skinBundle: String { String(localized: "shop.skinBundle", defaultValue: "Skin bundle") }
    static var skinBundleNote: String { String(localized: "shop.skinBundle.note", defaultValue: "Farmer and castle") }
    static var shopOwned: String { String(localized: "shop.owned", defaultValue: "Owned") }
    static var shopWear: String { String(localized: "shop.wear", defaultValue: "Wear") }
    static var shopTakeOff: String { String(localized: "shop.takeOff", defaultValue: "Take off") }

    // Notifications
    static var giftReminderTitle: String { String(localized: "notify.gift.title", defaultValue: "Your daily gift is ready") }
    static var harvestReminderTitle: String { String(localized: "notify.harvest.title", defaultValue: "The wheat is ripe") }
    static var harvestReminder: String { String(localized: "notify.harvest.body", defaultValue: "Your farmer is waiting at the field.") }
    static var castleReminderTitle: String { String(localized: "notify.castle.title", defaultValue: "The castle is quiet") }
    static var castleReminder: String { String(localized: "notify.castle.body", defaultValue: "How many waves can your army hold?") }
    static func giftDouble(gems: Int) -> String {
        String(localized: "gift.double", defaultValue: "Watch video: \(gems) gems")
    }
    static func reminderAsk(gems: Int) -> String {
        String(localized: "reminder.ask.body", defaultValue: "Shall we remind you when your \(gems) free gems are ready?")
    }
    static func giftReminder(gems: Int) -> String {
        String(localized: "notify.gift.body", defaultValue: "\(gems) free gems are waiting for you.")
    }

    static func biggerField(carry: Int) -> String {
        String(localized: "hud.biggerField", defaultValue: "Bigger field! You carry \(carry)")
    }
    static func armyGrown(places: Int) -> String {
        String(localized: "hud.army", defaultValue: "Bigger army! Soldier places: \(places)")
    }
    static func villageGrown(armyPlaces: Int) -> String {
        String(localized: "hud.village", defaultValue: "New archer tower! Army places: \(armyPlaces)")
    }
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

    static func name(of unlock: UnlockProduct) -> String {
        if unlock.grants.isSuperset(of: [.farmerSkin, .castleSkin]) { return skinBundle }
        if unlock.grants.contains(.removeAds) { return removeAds }
        return unlock.grants.contains(.castleSkin) ? castleSkin : farmerSkin
    }

    /// A short line below the name, where the name alone isn't clear.
    static func note(of unlock: UnlockProduct) -> String? {
        if unlock.grants.isSuperset(of: [.farmerSkin, .castleSkin]) { return skinBundleNote }
        return unlock.grants.contains(.removeAds) ? removeAdsNote : nil
    }

    static func name(of boost: LastStandBoost.Kind) -> String {
        switch boost {
        case .archers: return String(localized: "boost.archers", defaultValue: "Archer volley")
        case .guardians: return String(localized: "boost.guardians", defaultValue: "Guardian wall")
        case .royal: return String(localized: "boost.royal", defaultValue: "Royal rescue")
        }
    }
}
