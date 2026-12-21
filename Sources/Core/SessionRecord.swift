import Foundation

/// Best score for the current app session. Lives in memory only and is gone when the app quits.
final class SessionRecord {
    private(set) var best = 0

    /// Returns true when `score` sets a new best.
    @discardableResult
    func submit(_ score: Int) -> Bool {
        guard score > best else { return false }
        best = score
        return true
    }
}
