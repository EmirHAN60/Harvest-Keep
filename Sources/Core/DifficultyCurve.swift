import Foundation

/// Maps elapsed run time to enemy pressure. The number of enemies peaks, their strength never stops growing.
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

    /// Enemy strength: 0 at the start, 1 at `secondsToPeak`, and still growing after that.
    func strength(at elapsed: Double) -> Double { pow(max(0, elapsed) / config.secondsToPeak, config.strengthExponent) }
    func hpMultiplier(strength: Double) -> Double { 1.0.lerp(to: config.peakHPMultiplier, strength) }
    func damageMultiplier(strength: Double) -> Double { 1.0.lerp(to: config.peakDamageMultiplier, strength) }

    /// False in the short break at the end of each wave.
    func isSpawning(at elapsed: Double) -> Bool {
        elapsed.truncatingRemainder(dividingBy: config.waveSeconds) <= config.waveSeconds - config.breatherSeconds
    }
}
