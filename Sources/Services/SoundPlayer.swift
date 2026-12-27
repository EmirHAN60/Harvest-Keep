import AVFoundation
import OSLog

/// Plays the synthesized sounds. If audio isn't available the game just stays silent.
@MainActor
final class SoundPlayer {
    /// Turning sound off also stops the rain.
    var isMuted: Bool {
        didSet { if isMuted { rain?.volume = 0 } }
    }

    private let engine = AVAudioEngine()
    private var voices: [AVAudioPlayerNode] = []
    private var rain: AVAudioPlayerNode?
    private var rainBuffer: AVAudioPCMBuffer?
    private var buffers: [SoundEffect: [AVAudioPCMBuffer]] = [:]
    private var lastPlayed: [SoundEffect: TimeInterval] = [:]
    private var nextVoice = 0
    private var lastRestart: TimeInterval = 0
    private let log = Logger(subsystem: "HarvestKeep", category: "sound")

    init(isMuted: Bool) {
        self.isMuted = isMuted
    }

    /// Computes the sounds in the background, then starts the audio engine.
    func start() {
        Task {
            let samples = await Task.detached(priority: .utility) {
                (effects: Dictionary(uniqueKeysWithValues: SoundEffect.allCases.map { ($0, SoundSynth.variants(of: $0)) }), rain: SoundSynth.rainLoop())
            }.value
            prepare(samples.effects, rainSamples: samples.rain)
        }
    }

    /// Repeats of the same sound within `spacing` seconds are dropped, so crowds don't turn into noise.
    func play(_ effect: SoundEffect, volume: Float = 1, spacing: TimeInterval = 0.05) {
        let now = ProcessInfo.processInfo.systemUptime
        guard !isMuted, let buffer = buffers[effect]?.randomElement(), now - lastPlayed[effect, default: 0] >= spacing, isRunning(at: now) else { return }
        lastPlayed[effect] = now
        let voice = voices[nextVoice]
        nextVoice = (nextVoice + 1) % voices.count
        voice.volume = volume
        voice.scheduleBuffer(buffer, at: nil, options: .interrupts)
        voice.play()
    }

    /// `level` goes from 0, silent, to 1, a rainy evening.
    func setRain(_ level: Double) {
        guard let rain, let rainBuffer else { return }
        let volume = isMuted ? 0 : Float(level) * 0.3
        if volume > 0, !rain.isPlaying, isRunning(at: ProcessInfo.processInfo.systemUptime) {
            rain.scheduleBuffer(rainBuffer, at: nil, options: .loops)
            rain.play()
        }
        rain.volume = volume
        if volume == 0, rain.isPlaying { rain.stop() }
    }

    private func prepare(_ samples: [SoundEffect: [[Float]]], rainSamples: [Float]) {
        let output = engine.outputNode.outputFormat(forBus: 0)
        guard output.sampleRate > 0, output.channelCount > 0,
              let format = AVAudioFormat(standardFormatWithSampleRate: SoundSynth.sampleRate, channels: 1) else {
            log.info("No audio output, playing without sound")
            return
        }
        // Follows the ring/silent switch and leaves the player's own music running.
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)

        func addVoice() -> AVAudioPlayerNode {
            let voice = AVAudioPlayerNode()
            engine.attach(voice)
            engine.connect(voice, to: engine.mainMixerNode, format: format)
            return voice
        }
        voices = (0..<10).map { _ in addVoice() }
        rain = addVoice()
        engine.mainMixerNode.outputVolume = 0.8
        rainBuffer = buffer(rainSamples, format: format)
        buffers = samples.mapValues { versions in versions.compactMap { buffer($0, format: format) } }
        _ = isRunning(at: ProcessInfo.processInfo.systemUptime)
        log.info("Sound ready")
    }

    /// Calls and ads can stop the engine. This starts it again, at most once a second.
    private func isRunning(at now: TimeInterval) -> Bool {
        if engine.isRunning { return true }
        guard !voices.isEmpty, now - lastRestart > 1 else { return false }
        lastRestart = now
        do {
            try engine.start()
        } catch {
            log.error("Sound didn't start: \(error.localizedDescription)")
        }
        return engine.isRunning
    }

    private func buffer(_ samples: [Float], format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        for (index, sample) in samples.enumerated() { channel[index] = sample }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        return buffer
    }
}
