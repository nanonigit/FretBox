@preconcurrency import AVFoundation
import Foundation
import os

// MARK: - Audio Configuration Types

public enum PlayStyle: String, CaseIterable, Codable, Sendable, Identifiable {
    case staccato
    case sustain

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .staccato: return "きざむ"
        case .sustain: return "のばす"
        }
    }
}

public enum RhythmMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case click
    case drums

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .click: return "クリック"
        case .drums: return "ドラム"
        }
    }
}

public enum ClickSound: String, CaseIterable, Codable, Sendable, Identifiable {
    case electronic
    case woodblock

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .electronic: return "電子音"
        case .woodblock: return "ウッドブロック"
        }
    }
}

public struct BackingAudioConfig: Equatable, Sendable {
    public var bpm: Double
    public var bars: [ChordBar]
    public var organEnabled: Bool
    public var organStyle: PlayStyle
    public var organVolume: Float
    public var bassEnabled: Bool
    public var bassStyle: PlayStyle
    public var bassVolume: Float
    public var rhythmEnabled: Bool
    public var rhythmMode: RhythmMode
    public var rhythmVolume: Float
    public var clickSound: ClickSound
    public var accentBeatOne: Bool

    public init(
        bpm: Double = 108,
        bars: [ChordBar] = [ChordBar(id: 0, root: .a, quality: .m7)],
        organEnabled: Bool = false,
        organStyle: PlayStyle = .staccato,
        organVolume: Float = 0.6,
        bassEnabled: Bool = true,
        bassStyle: PlayStyle = .staccato,
        bassVolume: Float = 0.8,
        rhythmEnabled: Bool = true,
        rhythmMode: RhythmMode = .click,
        rhythmVolume: Float = 0.8,
        clickSound: ClickSound = .electronic,
        accentBeatOne: Bool = true
    ) {
        self.bpm = min(max(bpm, 40), 300)
        self.bars = bars.isEmpty ? [ChordBar(id: 0, root: .a, quality: .m7)] : bars
        self.organEnabled = organEnabled
        self.organStyle = organStyle
        self.organVolume = min(max(organVolume, 0), 1)
        self.bassEnabled = bassEnabled
        self.bassStyle = bassStyle
        self.bassVolume = min(max(bassVolume, 0), 1)
        self.rhythmEnabled = rhythmEnabled
        self.rhythmMode = rhythmMode
        self.rhythmVolume = min(max(rhythmVolume, 0), 1)
        self.clickSound = clickSound
        self.accentBeatOne = accentBeatOne
    }

    public static func midiToFrequency(_ midi: Int) -> Double {
        440.0 * pow(2.0, Double(midi - 69) / 12.0)
    }
}

// MARK: - Real-time Audio Render State

private final class SynthRenderState: @unchecked Sendable {
    var config: BackingAudioConfig
    var isPlaying: Bool = false
    var sampleRate: Double = 44100.0

    // Sequencer timing (8th-note subdivisions: 8 steps per 4/4 bar)
    var samplesUntilNextSubdivision: Double = 0
    var currentBarIndex: Int = 0
    var currentSubdivision: Int = 0 // 0...7 (even = quarter-note beats 0..3)

    // Organ 4-voice additive synth
    var organPhases: [Double] = [0, 0, 0, 0]
    var organFreqs: [Double] = [0, 0, 0, 0]
    var organVoiceCount: Int = 0
    var organEnv: Double = 0
    var organDecayPerSample: Double = 0.9995

    // Bass synth
    var bassPhase: Double = 0
    var bassFreq: Double = 110
    var bassEnv: Double = 0
    var bassDecayPerSample: Double = 0.9996

    // Click synth
    var clickPhase1: Double = 0
    var clickPhase2: Double = 0
    var clickFreq1: Double = 880
    var clickFreq2: Double = 1320
    var clickEnv: Double = 0
    var clickIsWoodblock: Bool = false

    // Drum synth
    var kickPhase: Double = 0
    var kickEnv: Double = 0
    var kickPitchEnv: Double = 0

    var snarePhase: Double = 0
    var snareEnv: Double = 0

    var hatEnv: Double = 0
    var prevNoise: Double = 0
    var rngState: UInt64 = 0x9E3779B97F4A7C15

    var onBeatCallback: (@Sendable (Int, Int) -> Void)?

    init(config: BackingAudioConfig) {
        self.config = config
    }

    func resetTransport(startingBar: Int = 0) {
        currentBarIndex = max(0, min(startingBar, max(0, config.bars.count - 1)))
        currentSubdivision = 0
        samplesUntilNextSubdivision = 0
        organEnv = 0
        bassEnv = 0
        clickEnv = 0
        kickEnv = 0
        snareEnv = 0
        hatEnv = 0
    }

    @inline(__always)
    func nextWhiteNoise() -> Double {
        rngState ^= rngState >> 12
        rngState ^= rngState << 25
        rngState ^= rngState >> 27
        let val = rngState &* 0x2545F4914F6CDD1D
        return (Double(val >> 11) / Double(1 << 53)) * 2.0 - 1.0
    }

    func triggerSubdivision() {
        guard !config.bars.isEmpty else { return }
        if currentBarIndex >= config.bars.count {
            currentBarIndex = 0
        }

        let bar = config.bars[currentBarIndex]
        let isQuarterBeat = (currentSubdivision % 2 == 0)
        let beatIndex = currentSubdivision / 2 // 0...3
        let isBarStart = (currentSubdivision == 0)

        let samplesPerBeat = (60.0 / max(config.bpm, 40.0)) * sampleRate

        // 1. Organ
        if config.organEnabled {
            let notes = bar.quality.organMidiNotes(root: bar.root)
            organVoiceCount = min(notes.count, 4)
            for idx in 0..<organVoiceCount {
                organFreqs[idx] = BackingAudioConfig.midiToFrequency(notes[idx])
            }
            switch config.organStyle {
            case .staccato:
                if isQuarterBeat {
                    organEnv = (beatIndex == 0) ? 1.0 : 0.80
                    let decaySeconds = min(0.38, (60.0 / config.bpm) * 0.68)
                    organDecayPerSample = exp(-2.8 / max(decaySeconds * sampleRate, 1.0))
                }
            case .sustain:
                if isBarStart || organEnv < 0.05 {
                    organEnv = 0.92
                    let barSeconds = (240.0 / config.bpm)
                    organDecayPerSample = exp(-0.8 / max(barSeconds * sampleRate, 1.0))
                }
            }
        } else {
            organEnv = 0
        }

        // 2. Bass
        if config.bassEnabled {
            let rootMidi = bar.quality.bassRootMidi(root: bar.root)
            switch config.bassStyle {
            case .staccato:
                if isQuarterBeat {
                    let offset: Int
                    switch beatIndex {
                    case 0: offset = 0
                    case 1: offset = 0
                    case 2: offset = 7 // 5th
                    default: offset = 0
                    }
                    bassFreq = BackingAudioConfig.midiToFrequency(rootMidi + offset)
                    bassEnv = (beatIndex == 0) ? 1.0 : 0.85
                    let decaySeconds = min(0.42, (60.0 / config.bpm) * 0.80)
                    bassDecayPerSample = exp(-2.6 / max(decaySeconds * sampleRate, 1.0))
                }
            case .sustain:
                if isBarStart || bassEnv < 0.05 {
                    bassFreq = BackingAudioConfig.midiToFrequency(rootMidi)
                    bassEnv = 0.95
                    let barSeconds = (240.0 / config.bpm)
                    bassDecayPerSample = exp(-0.8 / max(barSeconds * sampleRate, 1.0))
                }
            }
        } else {
            bassEnv = 0
        }

        // 3. Rhythm (Click or Drums)
        if config.rhythmEnabled {
            switch config.rhythmMode {
            case .click:
                if isQuarterBeat {
                    let accent = (beatIndex == 0 && config.accentBeatOne)
                    clickIsWoodblock = (config.clickSound == .woodblock)
                    if clickIsWoodblock {
                        clickFreq1 = accent ? 1040.0 : 780.0
                        clickFreq2 = accent ? 1660.0 : 1240.0
                    } else {
                        clickFreq1 = accent ? 1320.0 : 880.0
                        clickFreq2 = 0
                    }
                    clickPhase1 = 0
                    clickPhase2 = 0
                    clickEnv = accent ? 1.0 : 0.75
                }

            case .drums:
                // Hi-hat on every 8th note
                hatEnv = isQuarterBeat ? 0.55 : 0.30
                // Kick on beats 1 and 3
                if isQuarterBeat && (beatIndex == 0 || beatIndex == 2) {
                    kickEnv = (beatIndex == 0) ? 1.0 : 0.88
                    kickPitchEnv = 1.0
                    kickPhase = 0
                }
                // Snare on beats 2 and 4
                if isQuarterBeat && (beatIndex == 1 || beatIndex == 3) {
                    snareEnv = 0.90
                    snarePhase = 0
                }
            }
        }

        // Notify UI on quarter-note beats
        if isQuarterBeat, let callback = onBeatCallback {
            let reportedBar = currentBarIndex
            let reportedBeat = beatIndex
            DispatchQueue.main.async {
                callback(reportedBar, reportedBeat)
            }
        }

        // Advance subdivision & schedule next
        currentSubdivision += 1
        if currentSubdivision >= 8 {
            currentSubdivision = 0
            currentBarIndex = (currentBarIndex + 1) % config.bars.count
        }
        samplesUntilNextSubdivision += samplesPerBeat * 0.5
    }

    func renderNextSample() -> Float {
        guard isPlaying else { return 0 }

        if samplesUntilNextSubdivision <= 0 {
            triggerSubdivision()
        }
        samplesUntilNextSubdivision -= 1.0

        let twoPi = Double.pi * 2.0
        var mix: Double = 0

        // Organ synthesis (warm tonewheel drawbar harmonics)
        if config.organEnabled && organEnv > 0.0005 && organVoiceCount > 0 {
            var organSum: Double = 0
            for idx in 0..<organVoiceCount {
                let inc = twoPi * organFreqs[idx] / sampleRate
                var p = organPhases[idx] + inc
                if p > twoPi { p -= twoPi }
                organPhases[idx] = p
                organSum += sin(p) * 0.48 + sin(p * 2.0) * 0.28 + sin(p * 3.0) * 0.14 + sin(p * 4.0) * 0.10
            }
            mix += (organSum / Double(organVoiceCount)) * organEnv * Double(config.organVolume) * 0.72
            organEnv *= organDecayPerSample
        }

        // Bass synthesis (punchy electric bass harmonics audible on all speakers)
        if config.bassEnabled && bassEnv > 0.0005 {
            let inc = twoPi * bassFreq / sampleRate
            bassPhase += inc
            if bassPhase > twoPi { bassPhase -= twoPi }
            let bassWave = sin(bassPhase) * 0.52 + sin(bassPhase * 2.0) * 0.30 + sin(bassPhase * 3.0) * 0.12 + sin(bassPhase * 4.0) * 0.06
            mix += bassWave * bassEnv * Double(config.bassVolume) * 0.68
            bassEnv *= bassDecayPerSample
        }

        // Click synthesis
        if config.rhythmEnabled && clickEnv > 0.0005 {
            clickPhase1 += twoPi * clickFreq1 / sampleRate
            if clickPhase1 > twoPi { clickPhase1 -= twoPi }
            var clickSample = sin(clickPhase1)
            if clickIsWoodblock {
                clickPhase2 += twoPi * clickFreq2 / sampleRate
                if clickPhase2 > twoPi { clickPhase2 -= twoPi }
                clickSample = clickSample * 0.65 + sin(clickPhase2) * 0.35
            }
            mix += clickSample * clickEnv * Double(config.rhythmVolume) * 0.42
            clickEnv *= exp(-1.0 / (0.018 * sampleRate))
        }

        // Drums synthesis
        if config.rhythmEnabled && config.rhythmMode == .drums {
            var drumSum: Double = 0
            if kickEnv > 0.0005 {
                let kickFreq = 46.0 + 105.0 * kickPitchEnv
                kickPhase += twoPi * kickFreq / sampleRate
                if kickPhase > twoPi { kickPhase -= twoPi }
                drumSum += sin(kickPhase) * kickEnv * 0.85
                kickEnv *= exp(-1.0 / (0.095 * sampleRate))
                kickPitchEnv *= exp(-1.0 / (0.025 * sampleRate))
            }

            let white = nextWhiteNoise()
            let highPassed = white - prevNoise
            prevNoise = white

            if snareEnv > 0.0005 {
                snarePhase += twoPi * 195.0 / sampleRate
                if snarePhase > twoPi { snarePhase -= twoPi }
                let body = sin(snarePhase) * 0.35
                let rattle = highPassed * 0.55
                drumSum += (body + rattle) * snareEnv * 0.65
                snareEnv *= exp(-1.0 / (0.065 * sampleRate))
            }

            if hatEnv > 0.0005 {
                drumSum += highPassed * hatEnv * 0.28
                hatEnv *= exp(-1.0 / (0.018 * sampleRate))
            }

            mix += drumSum * Double(config.rhythmVolume) * 0.55
        }

        // Soft saturation limiter
        return Float(tanh(mix * 0.9))
    }
}

// MARK: - BackingAudioEngine

public final class BackingAudioEngine: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private let stateLock: OSAllocatedUnfairLock<SynthRenderState>
    private var sourceNode: AVAudioSourceNode?
    private var isEngineConfigured = false

    public init(initialConfig: BackingAudioConfig = BackingAudioConfig()) {
        self.stateLock = OSAllocatedUnfairLock(initialState: SynthRenderState(config: initialConfig))
    }

    deinit {
        stop()
    }

    public func setOnBeat(_ handler: (@Sendable (Int, Int) -> Void)?) {
        stateLock.withLock { state in
            state.onBeatCallback = handler
        }
    }

    public func updateConfig(_ config: BackingAudioConfig) {
        stateLock.withLock { state in
            state.config = config
            if state.currentBarIndex >= config.bars.count {
                state.currentBarIndex = 0
            }
        }
    }

    public func jumpToBar(_ barIndex: Int) {
        stateLock.withLock { state in
            guard !state.config.bars.isEmpty else { return }
            state.currentBarIndex = max(0, min(barIndex, state.config.bars.count - 1))
            state.currentSubdivision = 0
            state.samplesUntilNextSubdivision = 0
        }
    }

    public func start(fromBar barIndex: Int = 0) throws {
        configureEngineIfNeeded()

        stateLock.withLock { state in
            state.resetTransport(startingBar: barIndex)
            state.isPlaying = true
        }

        if !engine.isRunning {
            try engine.start()
        }
    }

    public func stop() {
        stateLock.withLock { state in
            state.isPlaying = false
            state.resetTransport(startingBar: 0)
        }
        if engine.isRunning {
            engine.pause()
        }
    }

    private func configureEngineIfNeeded() {
        guard !isEngineConfigured else { return }
        isEngineConfigured = true

        let mainMixer = engine.mainMixerNode
        let outputNode = engine.outputNode
        let outputFormat = outputNode.outputFormat(forBus: 0)
        let sampleRate = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : 44100.0
        guard let renderFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else {
            return
        }

        stateLock.withLock { state in
            state.sampleRate = sampleRate
        }

        let lock = self.stateLock
        let node = AVAudioSourceNode(format: renderFormat) { _, _, frameCount, audioBufferList -> OSStatus in
            lock.withLockUnchecked { state in
                let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
                for frame in 0..<Int(frameCount) {
                    let sample = state.renderNextSample()
                    for buffer in ablPointer {
                        let ptr = buffer.mData?.assumingMemoryBound(to: Float.self)
                        ptr?[frame] = sample
                    }
                }
            }
            return noErr
        }

        self.sourceNode = node
        engine.attach(node)
        engine.connect(node, to: mainMixer, format: renderFormat)
        engine.connect(mainMixer, to: outputNode, format: nil)
        engine.prepare()
    }
}
