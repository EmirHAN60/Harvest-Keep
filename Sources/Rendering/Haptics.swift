import UIKit

/// Haptic feedback with a rate limit, so rapid harvesting feels like a purr and not a buzz saw.
@MainActor
final class Haptics {
    enum Cue { case tick, pickup, thud, success, failure }

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notice = UINotificationFeedbackGenerator()
    private var lastTick: TimeInterval = 0

    func prepare() {
        light.prepare()
        medium.prepare()
        heavy.prepare()
    }

    func play(_ cue: Cue) {
        switch cue {
        case .tick:
            let now = ProcessInfo.processInfo.systemUptime
            guard now - lastTick > 0.07 else { return }
            lastTick = now
            light.impactOccurred(intensity: 0.5)
        case .pickup: medium.impactOccurred(intensity: 0.7)
        case .thud: heavy.impactOccurred()
        case .success: notice.notificationOccurred(.success)
        case .failure: notice.notificationOccurred(.error)
        }
    }
}
