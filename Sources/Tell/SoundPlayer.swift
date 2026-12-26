import AVFoundation

/// Two synthesised sounds. Everything audio runs on one private queue so a slow or missing output
/// device can never stall the UI, and nothing here throws: on any failure sounds are just unavailable.
final class SoundPlayer: @unchecked Sendable {
    private let queue = DispatchQueue(label: "com.mialab.Tell.sound")
    private let sampleRate = 44_100.0
    private var engine: AVAudioEngine?
    private var player: AVAudioPlayerNode?
    private var tickBuffer: AVAudioPCMBuffer?
    private var verdictBuffer: AVAudioPCMBuffer?
    private var unavailable = false

    /// Written on the main actor only, read before dispatching.
    var isEnabled = true

    func tick() { play { $0.tickBuffer } }

    func verdict() { play { $0.verdictBuffer } }

    /// For the self-test report: true once the engine has started.
    var isRunning: Bool { queue.sync { engine?.isRunning ?? false } }

    private func play(_ buffer: @escaping (SoundPlayer) -> AVAudioPCMBuffer?) {
        guard isEnabled else { return }
        queue.async { [self] in
            guard startIfNeeded(), let player, let buffer = buffer(self) else { return }
            player.scheduleBuffer(buffer, at: nil, options: .interrupts)
            if !player.isPlaying { player.play() }
        }
    }

    private func startIfNeeded() -> Bool {
        if engine != nil { return engine?.isRunning ?? false }
        guard !unavailable else { return false }
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let tick = buffer(format, duration: 0.028, partials: [(1600, 1)], attack: 0, peak: 0.18),
              let verdict = buffer(format, duration: 0.7, partials: [(196, 1), (294, 1)], attack: 0.01, peak: 0.22) else {
            unavailable = true
            return false
        }
        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        do {
            try engine.start()
        } catch {
            unavailable = true
            return false
        }
        self.engine = engine
        self.player = player
        tickBuffer = tick
        verdictBuffer = verdict
        return true
    }

    /// Sum of sines under a linear attack and an exponential decay that falls 60 dB over the buffer,
    /// scaled so the loudest sample is exactly `peak`.
    private func buffer(
        _ format: AVAudioFormat, duration: Double, partials: [(frequency: Double, weight: Double)],
        attack: Double, peak: Double
    ) -> AVAudioPCMBuffer? {
        let count = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count),
              let samples = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = count
        let decay = log(1000.0) / duration
        var loudest: Float = 0
        for i in 0..<Int(count) {
            let t = Double(i) / sampleRate
            let envelope = (attack > 0 ? min(t / attack, 1) : 1) * exp(-decay * t)
            let wave = partials.reduce(0.0) { $0 + $1.weight * sin(2 * .pi * $1.frequency * t) }
            samples[i] = Float(wave * envelope)
            loudest = max(loudest, abs(samples[i]))
        }
        guard loudest > 0 else { return nil }
        let scale = Float(peak) / loudest
        for i in 0..<Int(count) { samples[i] *= scale }
        return buffer
    }
}
