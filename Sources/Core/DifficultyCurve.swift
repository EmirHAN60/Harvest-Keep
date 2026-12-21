import Foundation

/// Maps elapsed run time to enemy pressure. Rises smoothly, then stays at 1 for good.
struct DifficultyCurve {
    let config: DifficultyConfig

    /// 0 at the start of a run, exactly 1 from `secondsToPeak` onwards.
    func level(at elapsed: Double) -> Double {
        let t = (elapsed / config.secondsToPeak).clamped(to: 0...1)
        return pow(t, config.rampExponent)
    }

    func spawnInterval(level: Double) -> Double {
        // Interpolate the spawn rate, not the interval, so pressure grows evenly.
        1 / (1 / config.startSpawnInterval).lerp(to: 1 / config.peakSpawnInterval, level)
    }

    func hpMultiplier(level: Double) -> Double { 1.0.lerp(to: config.peakHPMultiplier, level) }
    func damageMultiplier(level: Double) -> Double { 1.0.lerp(to: config.peakDamageMultiplier, level) }
}
