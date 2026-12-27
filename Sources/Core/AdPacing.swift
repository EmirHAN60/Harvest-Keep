import Foundation

struct AdPacingConfig {
    /// Finished runs needed before each ad, including the first one after opening the app.
    var runsBetweenAds = 2
    var secondsBetweenAds = 180.0
}

/// Decides when an interstitial is allowed, so ads never feel constant.
struct AdPacing {
    var config = AdPacingConfig()
    private var runsSinceAd = 0
    private var lastAd: Date?

    init(config: AdPacingConfig = AdPacingConfig()) {
        self.config = config
    }

    mutating func runFinished() { runsSinceAd += 1 }

    /// Rewarded videos count too.
    mutating func adShown(at date: Date) {
        runsSinceAd = 0
        lastAd = date
    }

    func isAdDue(at date: Date, hasRemovedAds: Bool = false) -> Bool {
        guard !hasRemovedAds, runsSinceAd >= config.runsBetweenAds else { return false }
        guard let lastAd else { return true }
        return date.timeIntervalSince(lastAd) >= config.secondsBetweenAds
    }
}
