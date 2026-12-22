import Foundation

/// Every sound in the game. All of them are computed, so there are no audio files to license or lose.
enum SoundEffect: String, CaseIterable {
    case harvest, coin, build, hit, critical, defeat, splash, heal, castleHit
    case horn, fever, grow, skill, gameOver, tap, possess
}

/// Turns simple waves and noise into samples between -1 and 1.
enum SoundSynth {
    static let sampleRate = 22_050.0

    private enum Wave { case sine, triangle, square }

    /// Several versions of sounds that repeat a lot, so they never feel mechanical.
    static func variants(of effect: SoundEffect) -> [[Float]] {
        switch effect {
        case .harvest, .coin, .hit: return [0.94, 1.0, 1.07].map { render(effect, pitch: $0) }
        default: return [render(effect, pitch: 1)]
        }
    }

    /// Soft rain that loops without a click: the end fades into the beginning.
    static func rainLoop() -> [Float] {
        let length = Int(sampleRate * 3), fade = Int(sampleRate * 0.5)
        var raw = noise(seconds: 3.5, cutoff: 0.22, seed: 11)
        for index in raw.indices where index % 1_373 == 0 {
            // A few single drops on top of the hiss.
            for step in 0..<60 where index + step < raw.count { raw[index + step] += Float(sin(Double(step) * 0.55) * exp(-Double(step) / 14) * 0.35) }
        }
        var loop = Array(raw[0..<length])
        for index in 0..<fade {
            let t = Float(index) / Float(fade)
            loop[index] = raw[index] * t + raw[length + index] * (1 - t)
        }
        return normalized(loop, peak: 0.5)
    }

    private static func render(_ effect: SoundEffect, pitch: Double) -> [Float] {
        switch effect {
        case .harvest:
            return mix([tone(.sine, from: 520 * pitch, to: 980 * pitch, seconds: 0.07, decay: 0.03), scaled(noise(seconds: 0.04, cutoff: 0.6, seed: 3), 0.25)], peak: 0.5)
        case .coin:
            return mix([tone(.triangle, from: 1_320 * pitch, to: 1_320 * pitch, seconds: 0.07, decay: 0.05),
                        delayed(tone(.triangle, from: 1_980 * pitch, to: 1_980 * pitch, seconds: 0.2, decay: 0.07), by: 0.06)], peak: 0.45)
        case .build:
            return mix([tone(.sine, from: 170, to: 62, seconds: 0.24, decay: 0.09), scaled(noise(seconds: 0.09, cutoff: 0.25, seed: 5), 0.6),
                        delayed(tone(.triangle, from: 660, to: 660, seconds: 0.16, decay: 0.06), by: 0.12)], peak: 0.7)
        case .hit:
            return mix([tone(.square, from: 240 * pitch, to: 110 * pitch, seconds: 0.07, decay: 0.03), scaled(noise(seconds: 0.05, cutoff: 0.5, seed: 7), 0.7)], peak: 0.42)
        case .critical:
            return mix([tone(.square, from: 420, to: 90, seconds: 0.15, decay: 0.06), noise(seconds: 0.1, cutoff: 0.8, seed: 9),
                        tone(.triangle, from: 1_500, to: 700, seconds: 0.12, decay: 0.05)], peak: 0.7)
        case .defeat:
            return mix([tone(.triangle, from: 620, to: 120, seconds: 0.18, decay: 0.08), scaled(noise(seconds: 0.07, cutoff: 0.35, seed: 13), 0.5)], peak: 0.5)
        case .splash:
            return mix([tone(.sine, from: 320, to: 70, seconds: 0.26, decay: 0.1), noise(seconds: 0.22, cutoff: 0.3, seed: 17)], peak: 0.6)
        case .heal:
            return arpeggio([784, 988, 1_175], step: 0.06, wave: .sine, peak: 0.35)
        case .castleHit:
            return mix([tone(.sine, from: 120, to: 48, seconds: 0.2, decay: 0.08), scaled(noise(seconds: 0.1, cutoff: 0.18, seed: 19), 0.9)], peak: 0.6)
        case .horn:
            return horn()
        case .fever:
            return arpeggio([523, 659, 784, 1_047, 1_319], step: 0.055, wave: .triangle, peak: 0.5)
        case .grow:
            return arpeggio([392, 523, 659, 784, 1_047], step: 0.1, wave: .triangle, peak: 0.6)
        case .skill:
            return mix([tone(.sine, from: 260, to: 1_300, seconds: 0.32, decay: 0.2), scaled(noise(seconds: 0.3, cutoff: 0.4, seed: 23), 0.3)], peak: 0.6)
        case .gameOver:
            return arpeggio([523, 440, 349, 262], step: 0.19, wave: .triangle, peak: 0.65)
        case .possess:
            return mix([tone(.sine, from: 330, to: 660, seconds: 0.16, decay: 0.1), delayed(tone(.sine, from: 660, to: 990, seconds: 0.18, decay: 0.08), by: 0.08)], peak: 0.4)
        case .tap:
            return tone(.sine, from: 700, to: 520, seconds: 0.04, decay: 0.02).map { $0 * 0.3 }
        }
    }

    /// A two-note war horn: stacked overtones, a slow swell and a little vibrato.
    private static func horn() -> [Float] {
        func note(_ frequency: Double, _ seconds: Double) -> [Float] {
            var phase = 0.0
            return (0..<Int(seconds * sampleRate)).map { index in
                let time = Double(index) / sampleRate
                phase += 2 * .pi * frequency * (1 + 0.006 * sin(2 * .pi * 5.5 * time)) / sampleRate
                let brightness = min(time / 0.18, 1)
                var value = sin(phase)
                for overtone in 2...7 { value += sin(phase * Double(overtone)) / Double(overtone) * brightness }
                return Float(value * min(time / 0.07, 1) * min((seconds - time) / 0.22, 1))
            }
        }
        return mix([note(146.8, 0.6), delayed(note(220, 1.25), by: 0.5), delayed(scaled(note(110, 1.25), 0.6), by: 0.5)], peak: 0.85)
    }

    // MARK: Building blocks

    /// A gliding tone that fades out. `decay` is the time after which about a third is left.
    private static func tone(_ wave: Wave, from start: Double, to end: Double, seconds: Double, decay: Double) -> [Float] {
        var phase = 0.0
        return (0..<Int(seconds * sampleRate)).map { index in
            let time = Double(index) / sampleRate
            phase += (start + (end - start) * time / seconds) / sampleRate
            let turn = phase - phase.rounded(.down)
            let value: Double
            switch wave {
            case .sine: value = sin(2 * .pi * turn)
            case .triangle: value = 4 * abs(turn - 0.5) - 1
            case .square: value = turn < 0.5 ? 0.6 : -0.6
            }
            // The short ramps at both ends avoid clicks.
            return Float(value * exp(-time / decay) * min(time / 0.002, 1) * min((seconds - time) / 0.004, 1))
        }
    }

    /// Fading noise. Lower cutoffs sound duller. The fixed seed keeps every launch identical.
    private static func noise(seconds: Double, cutoff: Double, seed: UInt64) -> [Float] {
        var state = seed &* 0x9E37_79B9_7F4A_7C15 | 1
        var smooth = 0.0
        let isLong = seconds > 1
        return (0..<Int(seconds * sampleRate)).map { index in
            state ^= state << 13
            state ^= state >> 7
            state ^= state << 17
            smooth += (Double(state % 20_001) / 10_000 - 1 - smooth) * cutoff
            let time = Double(index) / sampleRate
            return Float(smooth * (isLong ? 1 : exp(-time * 3.5 / seconds)))
        }
    }

    private static func arpeggio(_ notes: [Double], step: Double, wave: Wave, peak: Float) -> [Float] {
        mix(notes.enumerated().map { index, note in
            delayed(tone(wave, from: note, to: note, seconds: step * 3, decay: step * 1.4), by: Double(index) * step)
        }, peak: peak)
    }

    private static func delayed(_ samples: [Float], by seconds: Double) -> [Float] {
        Array(repeating: 0, count: Int(seconds * sampleRate)) + samples
    }

    private static func scaled(_ samples: [Float], _ factor: Float) -> [Float] { samples.map { $0 * factor } }

    private static func mix(_ layers: [[Float]], peak: Float) -> [Float] {
        var result = [Float](repeating: 0, count: layers.map(\.count).max() ?? 0)
        for layer in layers {
            for index in layer.indices { result[index] += layer[index] }
        }
        return normalized(result, peak: peak)
    }

    private static func normalized(_ samples: [Float], peak: Float) -> [Float] {
        let loudest = samples.reduce(0) { max($0, abs($1)) }
        return loudest > 0 ? samples.map { $0 / loudest * peak } : samples
    }
}
