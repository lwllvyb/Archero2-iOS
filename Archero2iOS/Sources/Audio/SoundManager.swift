import AVFoundation
import UIKit

enum GameSoundEffect {
    case shootArrow
    case shootBeam
    case shootClaw
    case hitEnemy
    case critHit
    case explosion
    case swordStrike
    case levelUp
    case bossAlert
    case heal
    case coin
    case playerHurt
    case chestOpen
    case buttonTap
}

final class SoundManager {
    static let shared = SoundManager()

    var isSoundEnabled: Bool = true
    var isHapticsEnabled: Bool = true

    private let audioQueue = DispatchQueue(label: "com.custom.archero2.audio", qos: .userInitiated)
    private var engine: AVAudioEngine?
    private var players: [AVAudioPlayerNode] = []
    private var currentPlayerIndex = 0
    private var buffers: [GameSoundEffect: AVAudioPCMBuffer] = [:]
    private let sampleRate: Double = 22050
    private var lastPlayTime: [GameSoundEffect: CFTimeInterval] = [:]
    private var didAttemptSetup = false

    private init() {
        // Intentionally lightweight: never block main thread during cold app launch
    }

    private func setupAudioIfNeeded() {
        guard !didAttemptSetup else { return }
        didAttemptSetup = true

        #if targetEnvironment(simulator)
        // Headless CI / VM iOS Simulators may have no audio output hardware and deadlock CoreAudio RPC.
        return
        #else
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            return
        }

        guard !session.currentRoute.outputs.isEmpty else { return }

        let engine = AVAudioEngine()
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }

        for _ in 0..<8 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            players.append(player)
        }
        engine.mainMixerNode.outputVolume = 0.45

        do {
            try engine.start()
            self.engine = engine
            prebakeBuffers(format: format)
        } catch {
            self.engine = nil
            self.players.removeAll()
        }
        #endif
    }

    private func prebakeBuffers(format: AVAudioFormat) {
        buffers[.shootArrow] = makeSweepBuffer(format: format, duration: 0.065, fStart: 620, fEnd: 260, volume: 0.30, noise: 0.12)
        buffers[.shootBeam] = makeSweepBuffer(format: format, duration: 0.095, fStart: 1200, fEnd: 480, volume: 0.28, noise: 0.04)
        buffers[.shootClaw] = makeSweepBuffer(format: format, duration: 0.055, fStart: 420, fEnd: 170, volume: 0.34, noise: 0.22)
        buffers[.hitEnemy] = makeSweepBuffer(format: format, duration: 0.04, fStart: 300, fEnd: 150, volume: 0.22, noise: 0.15)
        buffers[.critHit] = makeChordBuffer(format: format, duration: 0.11, freqs: [880, 1320], volume: 0.34)
        buffers[.explosion] = makeSweepBuffer(format: format, duration: 0.22, fStart: 140, fEnd: 38, volume: 0.45, noise: 0.55)
        buffers[.swordStrike] = makeSweepBuffer(format: format, duration: 0.08, fStart: 980, fEnd: 1550, volume: 0.24, noise: 0.08)
        buffers[.levelUp] = makeArpeggioBuffer(format: format, notes: [523.25, 659.25, 783.99, 1046.5], stepDuration: 0.075, volume: 0.38)
        buffers[.bossAlert] = makeArpeggioBuffer(format: format, notes: [220, 185, 220, 165], stepDuration: 0.11, volume: 0.42)
        buffers[.heal] = makeArpeggioBuffer(format: format, notes: [587.33, 880.0], stepDuration: 0.08, volume: 0.30)
        buffers[.coin] = makeArpeggioBuffer(format: format, notes: [987.77, 1318.5], stepDuration: 0.045, volume: 0.22)
        buffers[.playerHurt] = makeSweepBuffer(format: format, duration: 0.14, fStart: 220, fEnd: 95, volume: 0.42, noise: 0.25)
        buffers[.chestOpen] = makeArpeggioBuffer(format: format, notes: [440, 554.37, 659.25, 880, 1108.73], stepDuration: 0.065, volume: 0.40)
        buffers[.buttonTap] = makeSweepBuffer(format: format, duration: 0.03, fStart: 700, fEnd: 520, volume: 0.18, noise: 0.0)
    }

    func play(_ effect: GameSoundEffect) {
        guard isSoundEnabled else { return }
        audioQueue.async { [weak self] in
            guard let self else { return }
            self.setupAudioIfNeeded()
            guard let engine = self.engine, let buffer = self.buffers[effect], !self.players.isEmpty else { return }

            let now = CACurrentMediaTime()
            let minGap: CFTimeInterval = (effect == .hitEnemy || effect == .coin) ? 0.055 : 0.03
            if let prev = self.lastPlayTime[effect], now - prev < minGap { return }
            self.lastPlayTime[effect] = now

            if !engine.isRunning {
                try? engine.start()
            }

            let player = self.players[self.currentPlayerIndex]
            self.currentPlayerIndex = (self.currentPlayerIndex + 1) % self.players.count
            player.stop()
            player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
            player.play()
        }
    }

    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard isHapticsEnabled else { return }
        DispatchQueue.main.async {
            let gen = UIImpactFeedbackGenerator(style: style)
            gen.impactOccurred()
        }
    }

    private func makeSweepBuffer(
        format: AVAudioFormat,
        duration: Double,
        fStart: Double,
        fEnd: Double,
        volume: Float,
        noise: Float
    ) -> AVAudioPCMBuffer? {
        let count = AVAudioFrameCount(sampleRate * duration)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count),
              let data = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = count
        var phase: Double = 0
        for i in 0..<Int(count) {
            let t = Double(i) / Double(count)
            let freq = fStart + (fEnd - fStart) * t
            phase += 2.0 * Double.pi * freq / sampleRate
            let env = Float(1.0 - t) * Float(min(1.0, Double(i) / 40.0))
            let tone = sinf(Float(phase)) * (1.0 - noise)
            let rnd = Float.random(in: -1...1) * noise
            data[i] = (tone + rnd) * env * volume
        }
        return buf
    }

    private func makeChordBuffer(format: AVAudioFormat, duration: Double, freqs: [Double], volume: Float) -> AVAudioPCMBuffer? {
        let count = AVAudioFrameCount(sampleRate * duration)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count),
              let data = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = count
        let inv = 1.0 / Float(max(1, freqs.count))
        for i in 0..<Int(count) {
            let t = Double(i) / Double(count)
            let env = Float(pow(1.0 - t, 1.5))
            var sample: Float = 0
            for f in freqs {
                sample += sinf(Float(2.0 * Double.pi * f * Double(i) / sampleRate))
            }
            data[i] = sample * inv * env * volume
        }
        return buf
    }

    private func makeArpeggioBuffer(format: AVAudioFormat, notes: [Double], stepDuration: Double, volume: Float) -> AVAudioPCMBuffer? {
        let total = stepDuration * Double(notes.count)
        let count = AVAudioFrameCount(sampleRate * total)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count),
              let data = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = count
        let stepFrames = max(1, Int(sampleRate * stepDuration))
        for i in 0..<Int(count) {
            let idx = min(notes.count - 1, i / stepFrames)
            let localT = Double(i % stepFrames) / Double(stepFrames)
            let freq = notes[idx]
            let env = Float(1.0 - localT * 0.7)
            let s = sinf(Float(2.0 * Double.pi * freq * Double(i) / sampleRate))
            data[i] = s * env * volume
        }
        return buf
    }
}
