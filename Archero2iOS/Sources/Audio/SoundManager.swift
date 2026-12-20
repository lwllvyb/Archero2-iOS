import AVFoundation
import UIKit

enum GameSoundEffect: CaseIterable {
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

    var isUICategory: Bool {
        self == .buttonTap || self == .chestOpen
    }
}

final class SoundManager {
    static let shared = SoundManager()

    var isSoundEnabled: Bool = true {
        didSet { updateMixerGains() }
    }
    var sfxVolume: Double = 0.85 {
        didSet { updateMixerGains() }
    }
    var isHapticsEnabled: Bool = true

    private let audioQueue = DispatchQueue(label: "com.custom.archero2.audio", qos: .userInitiated)
    private var engine: AVAudioEngine?
    private var sfxMixer: AVAudioMixerNode?
    private var uiMixer: AVAudioMixerNode?
    private var sfxPlayers: [AVAudioPlayerNode] = []
    private var uiPlayers: [AVAudioPlayerNode] = []
    private var currentSfxIndex = 0
    private var currentUiIndex = 0
    private var takePools: [GameSoundEffect: [AVAudioPCMBuffer]] = [:]
    private var lastTakeIndex: [GameSoundEffect: Int] = [:]
    private let sampleRate: Double = 22050
    private var lastPlayTime: [GameSoundEffect: CFTimeInterval] = [:]
    private var didAttemptSetup = false

    // Reusable haptic generators (avoid per-hit allocations)
    private var lightHaptic: UIImpactFeedbackGenerator?
    private var mediumHaptic: UIImpactFeedbackGenerator?
    private var heavyHaptic: UIImpactFeedbackGenerator?
    private var lastHapticTime: CFTimeInterval = 0

    private init() {
        // Intentionally lightweight: never block main thread during cold app launch
    }

    /// Maps a 0..1 perceptual slider to linear bus gain using squared curve (true mute at 0, -1 dB headroom cap).
    private func perceptualGain(from slider: Double, headroom: Float = 0.55) -> Float {
        guard isSoundEnabled else { return 0 }
        let clamped = min(1.0, max(0.0, slider))
        if clamped <= 0.001 { return 0 }
        return Float(clamped * clamped) * headroom
    }

    private func updateMixerGains() {
        let sfxGain = perceptualGain(from: sfxVolume, headroom: 0.55)
        let uiGain = perceptualGain(from: sfxVolume, headroom: 0.45)
        audioQueue.async { [weak self] in
            self?.sfxMixer?.outputVolume = sfxGain
            self?.uiMixer?.outputVolume = uiGain
        }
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

        let sfxBus = AVAudioMixerNode()
        let uiBus = AVAudioMixerNode()
        engine.attach(sfxBus)
        engine.attach(uiBus)
        engine.connect(sfxBus, to: engine.mainMixerNode, format: format)
        engine.connect(uiBus, to: engine.mainMixerNode, format: format)

        for _ in 0..<8 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: sfxBus, format: format)
            sfxPlayers.append(player)
        }
        for _ in 0..<2 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: uiBus, format: format)
            uiPlayers.append(player)
        }

        // Preserve ~ -1 dBTP master headroom to prevent clipping on dense combat bursts
        engine.mainMixerNode.outputVolume = 0.88
        sfxBus.outputVolume = perceptualGain(from: sfxVolume, headroom: 0.55)
        uiBus.outputVolume = perceptualGain(from: sfxVolume, headroom: 0.45)

        do {
            try engine.start()
            self.engine = engine
            self.sfxMixer = sfxBus
            self.uiMixer = uiBus
            prebakeTakePools(format: format)
        } catch {
            self.engine = nil
            self.sfxMixer = nil
            self.uiMixer = nil
            self.sfxPlayers.removeAll()
            self.uiPlayers.removeAll()
        }
        #endif
    }

    private func prebakeTakePools(format: AVAudioFormat) {
        // 3 pitch/volume-varied takes (±1 semitone, ±1.5 dB) kill the "machine-gun" repeat on rapid SFX
        let pitchVariants: [Double] = [0.945, 1.0, 1.058]
        let volVariants: [Float] = [0.90, 1.0, 1.08]

        func sweepPool(duration: Double, fStart: Double, fEnd: Double, volume: Float, noise: Float) -> [AVAudioPCMBuffer] {
            zip(pitchVariants, volVariants).compactMap { p, v in
                makeSweepBuffer(format: format, duration: duration, fStart: fStart * p, fEnd: fEnd * p, volume: volume * v, noise: noise)
            }
        }

        takePools[.shootArrow] = sweepPool(duration: 0.065, fStart: 620, fEnd: 260, volume: 0.28, noise: 0.12)
        takePools[.shootBeam] = sweepPool(duration: 0.095, fStart: 1200, fEnd: 480, volume: 0.26, noise: 0.04)
        takePools[.shootClaw] = sweepPool(duration: 0.055, fStart: 420, fEnd: 170, volume: 0.32, noise: 0.22)
        takePools[.hitEnemy] = sweepPool(duration: 0.042, fStart: 310, fEnd: 150, volume: 0.22, noise: 0.16)
        takePools[.swordStrike] = sweepPool(duration: 0.08, fStart: 980, fEnd: 1550, volume: 0.23, noise: 0.08)
        takePools[.explosion] = sweepPool(duration: 0.22, fStart: 145, fEnd: 38, volume: 0.42, noise: 0.55)
        takePools[.playerHurt] = sweepPool(duration: 0.14, fStart: 220, fEnd: 95, volume: 0.40, noise: 0.24)
        takePools[.buttonTap] = sweepPool(duration: 0.03, fStart: 700, fEnd: 520, volume: 0.18, noise: 0.0)

        takePools[.critHit] = pitchVariants.compactMap { p in
            makeChordBuffer(format: format, duration: 0.11, freqs: [880 * p, 1320 * p], volume: 0.32)
        }
        takePools[.coin] = pitchVariants.compactMap { p in
            makeArpeggioBuffer(format: format, notes: [987.77 * p, 1318.5 * p], stepDuration: 0.045, volume: 0.22)
        }
        takePools[.levelUp] = [makeArpeggioBuffer(format: format, notes: [523.25, 659.25, 783.99, 1046.5], stepDuration: 0.075, volume: 0.36)].compactMap { $0 }
        takePools[.bossAlert] = [makeArpeggioBuffer(format: format, notes: [220, 185, 220, 165], stepDuration: 0.11, volume: 0.40)].compactMap { $0 }
        takePools[.heal] = [makeArpeggioBuffer(format: format, notes: [587.33, 880.0], stepDuration: 0.08, volume: 0.28)].compactMap { $0 }
        takePools[.chestOpen] = [makeArpeggioBuffer(format: format, notes: [440, 554.37, 659.25, 880, 1108.73], stepDuration: 0.065, volume: 0.38)].compactMap { $0 }
    }

    func play(_ effect: GameSoundEffect) {
        guard isSoundEnabled, sfxVolume > 0.001 else { return }
        audioQueue.async { [weak self] in
            guard let self else { return }
            self.setupAudioIfNeeded()
            guard let engine = self.engine,
                  let pool = self.takePools[effect],
                  !pool.isEmpty else { return }

            let now = CACurrentMediaTime()
            let minGap: CFTimeInterval = (effect == .hitEnemy || effect == .coin) ? 0.055 : 0.03
            if let prev = self.lastPlayTime[effect], now - prev < minGap { return }
            self.lastPlayTime[effect] = now

            if !engine.isRunning {
                try? engine.start()
            }

            // Pick a take different from the previous play to eliminate repetitive timbre
            let nextIdx: Int
            if pool.count > 1 {
                let prevIdx = self.lastTakeIndex[effect] ?? -1
                var candidate = Int.random(in: 0..<pool.count)
                if candidate == prevIdx {
                    candidate = (candidate + 1) % pool.count
                }
                nextIdx = candidate
            } else {
                nextIdx = 0
            }
            self.lastTakeIndex[effect] = nextIdx
            let buffer = pool[nextIdx]

            let player: AVAudioPlayerNode
            if effect.isUICategory, !self.uiPlayers.isEmpty {
                player = self.uiPlayers[self.currentUiIndex]
                self.currentUiIndex = (self.currentUiIndex + 1) % self.uiPlayers.count
            } else if !self.sfxPlayers.isEmpty {
                player = self.sfxPlayers[self.currentSfxIndex]
                self.currentSfxIndex = (self.currentSfxIndex + 1) % self.sfxPlayers.count
            } else {
                return
            }

            player.stop()
            player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
            player.play()
        }
    }

    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard isHapticsEnabled else { return }
        let now = CACurrentMediaTime()
        if now - lastHapticTime < 0.045 { return }
        lastHapticTime = now

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let gen: UIImpactFeedbackGenerator
            switch style {
            case .heavy, .rigid:
                if self.heavyHaptic == nil { self.heavyHaptic = UIImpactFeedbackGenerator(style: .heavy) }
                gen = self.heavyHaptic!
            case .medium:
                if self.mediumHaptic == nil { self.mediumHaptic = UIImpactFeedbackGenerator(style: .medium) }
                gen = self.mediumHaptic!
            default:
                if self.lightHaptic == nil { self.lightHaptic = UIImpactFeedbackGenerator(style: .light) }
                gen = self.lightHaptic!
            }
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
            data[i] = max(-0.95, min(0.95, (tone + rnd) * env * volume))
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
            data[i] = max(-0.95, min(0.95, sample * inv * env * volume))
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
            data[i] = max(-0.95, min(0.95, s * env * volume))
        }
        return buf
    }
}
