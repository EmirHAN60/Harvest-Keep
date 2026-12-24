import Foundation

/// Maps the current wave to enemy pressure. Everything grows in one small step per wave.
struct DifficultyCurve {
    let config: DifficultyConfig

    /// How far the number of enemies has grown: 0 in the first wave, exactly 1 from `fullWave` on.
    func crowding(wave: Int) -> Double {
        let spawn = config.spawn
        let t = (Double(wave - 1) / Double(max(spawn.fullWave - 1, 1))).clamped(to: 0...1)
        return pow(t, spawn.curve)
    }

    /// Seconds between two enemies.
    func spawnInterval(wave: Int) -> Double {
        // Interpolates the spawn rate, not the interval, so pressure grows evenly.
        let rate = (1 / config.spawn.startInterval).lerp(to: 1 / config.spawn.endInterval, crowding(wave: wave))
        // Every fifth wave is a rush.
        return 1 / rate / (wave % config.wavesPerRush == 0 ? config.rushSpeed : 1)
    }

    /// Enemies of this wave: the base stats, multiplied by the health and damage ramps.
    func scaled(_ stats: FighterStats, wave: Int) -> FighterStats {
        var stats = stats
        stats.maxHP *= config.health.value(wave: wave)
        stats.damage *= config.damage.value(wave: wave)
        return stats
    }

    /// `number` is 1 for the first boss of a run.
    func scaledBoss(_ stats: FighterStats, wave: Int, number: Int) -> FighterStats {
        var stats = scaled(stats, wave: wave)
        stats.maxHP *= config.boss.health * pow(config.boss.healthPerBoss, Double(number - 1))
        stats.damage *= config.boss.damage
        return stats
    }

    /// False in the short break at the end of each wave.
    func isSpawning(at elapsed: Double) -> Bool {
        elapsed.truncatingRemainder(dividingBy: config.waveSeconds) <= config.waveSeconds - config.breatherSeconds
    }
}
