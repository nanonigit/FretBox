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

public enum ClickPattern: String, CaseIterable, Codable, Sendable, Identifiable {
    case allBeats
    case backbeat24
    case gapBar4

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .allBeats: return "全拍"
        case .backbeat24: return "2・4拍"
        case .gapBar4: return "ギャップ(3鳴1休)"
        }
    }

    /// Returns whether the click should sound on `beatIndex` (0...3) of `barSequenceIndex` (0-based running bar count).
    public func shouldSoundClick(beatIndex: Int, barSequenceIndex: Int) -> Bool {
        switch self {
        case .allBeats:
            return true
        case .backbeat24:
            return beatIndex == 1 || beatIndex == 3
        case .gapBar4:
            return (barSequenceIndex % 4) != 3
        }
    }

    /// Returns whether drums should sound on `barSequenceIndex` (supports 4th-bar silent break in gap mode).
    public func shouldSoundDrums(barSequenceIndex: Int) -> Bool {
        switch self {
        case .gapBar4:
            return (barSequenceIndex % 4) != 3
        case .allBeats, .backbeat24:
            return true
        }
    }
}

public enum GrooveFeel: String, CaseIterable, Codable, Sendable, Identifiable {
    case straight
    case shuffle

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .straight: return "イーブン"
        case .shuffle: return "シャッフル"
        }
    }

    /// Returns the duration in beats for an 8th-note subdivision (even = downbeat, odd = offbeat).
    public func eighthSubdivisionBeats(isDownbeat: Bool) -> Double {
        switch self {
        case .straight:
            return 0.5
        case .shuffle:
            return isDownbeat ? (2.0 / 3.0) : (1.0 / 3.0)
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
    public var clickPattern: ClickPattern
    public var accentBeatOne: Bool
    public var grooveFeel: GrooveFeel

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
        clickPattern: ClickPattern = .allBeats,
        accentBeatOne: Bool = true,
        grooveFeel: GrooveFeel = .straight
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
        self.clickPattern = clickPattern
        self.accentBeatOne = accentBeatOne
        self.grooveFeel = grooveFeel
    }

    public static func midiToFrequency(_ midi: Int) -> Double {
        440.0 * pow(2.0, Double(midi - 69) / 12.0)
    }

    /// Computes a chord-quality-safe bass walking MIDI note for beat 0...3 with a beat-4 chromatic approach.
    public static func bassWalkingMidi(for bar: ChordBar, nextBar: ChordBar, beatIndex: Int) -> Int {
        let rootMidi = bar.quality.bassRootMidi(root: bar.root)
        let thirdInterval = bar.quality.triadIntervals.count > 1 ? bar.quality.triadIntervals[1] : 4
        let fifthInterval = bar.quality.triadIntervals.count > 2 ? bar.quality.triadIntervals[2] : 7
        let seventhInterval = bar.quality.seventhIntervals.count > 3 ? bar.quality.seventhIntervals[3] : 10

        switch beatIndex {
        case 0:
            return rootMidi
        case 1:
            return rootMidi + thirdInterval
        case 2:
            return rootMidi + fifthInterval
        default:
            if nextBar.root != bar.root {
                let nextRootMidi = nextBar.quality.bassRootMidi(root: nextBar.root)
                let currentFifth = rootMidi + fifthInterval
                return (nextRootMidi >= currentFifth) ? (nextRootMidi - 1) : (nextRootMidi + 1)
            } else {
                return rootMidi + seventhInterval
            }
        }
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
    var barSequenceIndex: Int = 0
    var currentSubdivision: Int = 0 // 0...7 (even = quarter-note beats 0..3)

    // Organ 4-voice additive synth with smooth close-voicing voice leading
    var organPhases: [Double] = [0, 0, 0, 0]
    var organFreqs: [Double] = [0, 0, 0, 0]
    var organVoiceCount: Int = 0
    var organEnv: Double = 0
    var organDecayPerSample: Double = 0.9995
    var organLastCentroid: Double = 65.0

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
        barSequenceIndex = 0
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

        // 1. Organ (close-voicing voice leading across chord changes)
        if config.organEnabled {
            if isBarStart || organVoiceCount == 0 {
                let notes = bar.quality.closeVoicingOrganMidiNotes(root: bar.root, targetCentroid: organLastCentroid)
                organVoiceCount = min(notes.count, 4)
                if organVoiceCount > 0 {
                    var sum = 0.0
                    for idx in 0..<organVoiceCount {
                        organFreqs[idx] = BackingAudioConfig.midiToFrequency(notes[idx])
                        sum += Double(notes[idx])
                    }
                    organLastCentroid = sum / Double(organVoiceCount)
                }
            }
            switch config.organStyle {
            case .staccato:
                if isQuarterBeat {
                    organEnv = (beatIndex == 0) ? 1.0 : 0.80
                    let decaySeconds = min(0.38, (60.0 / config.bpm) * 0.68)
                    organDecayPerSample = exp(-2.8 / max(decaySeconds * sampleRate, 1.0))
                } else if config.grooveFeel == .shuffle && (currentSubdivision == 3 || currentSubdivision == 7) {
                    // Swung upbeat comping on the "and" of beats 2 and 4
                    organEnv = 0.58
                    let decaySeconds = min(0.18, (60.0 / config.bpm) * 0.30)
                    organDecayPerSample = exp(-3.4 / max(decaySeconds * sampleRate, 1.0))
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

        // 2. Bass (chord-quality-safe walking + beat-4 chromatic approach)
        if config.bassEnabled {
            let nextBar = config.bars[(currentBarIndex + 1) % config.bars.count]
            let rootMidi = bar.quality.bassRootMidi(root: bar.root)
            switch config.bassStyle {
            case .staccato:
                if isQuarterBeat {
                    let midiNote = BackingAudioConfig.bassWalkingMidi(for: bar, nextBar: nextBar, beatIndex: beatIndex)
                    bassFreq = BackingAudioConfig.midiToFrequency(midiNote)
                    bassEnv = (beatIndex == 0) ? 1.0 : 0.85
                    let decaySeconds = min(0.42, (60.0 / config.bpm) * 0.80)
                    bassDecayPerSample = exp(-2.6 / max(decaySeconds * sampleRate, 1.0))
                } else if config.grooveFeel == .shuffle && (currentSubdivision == 1 || currentSubdivision == 5) {
                    // Classic blues/jazz shuffle bounce skip note on chord root
                    bassFreq = BackingAudioConfig.midiToFrequency(rootMidi)
                    bassEnv = 0.62
                    let decaySeconds = min(0.16, (60.0 / config.bpm) * 0.28)
                    bassDecayPerSample = exp(-3.4 / max(decaySeconds * sampleRate, 1.0))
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

        // 3. Rhythm (Click or Drums) with ClickPattern support (all beats / 2&4 backbeat / 3-on 1-gap)
        if config.rhythmEnabled {
            switch config.rhythmMode {
            case .click:
                if isQuarterBeat && config.clickPattern.shouldSoundClick(beatIndex: beatIndex, barSequenceIndex: barSequenceIndex) {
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
                if config.clickPattern.shouldSoundDrums(barSequenceIndex: barSequenceIndex) {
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
        }

        // Notify UI on quarter-note beats
        if isQuarterBeat, let callback = onBeatCallback {
            let reportedBar = currentBarIndex
            let reportedBeat = beatIndex
            DispatchQueue.main.async {
                callback(reportedBar, reportedBeat)
            }
        }

        // Advance subdivision & schedule next (with swing ratio when shuffle is active)
        let subdivisionBeats = config.grooveFeel.eighthSubdivisionBeats(isDownbeat: isQuarterBeat)
        currentSubdivision += 1
        if currentSubdivision >= 8 {
            currentSubdivision = 0
            currentBarIndex = (currentBarIndex + 1) % config.bars.count
            barSequenceIndex += 1
        }
        samplesUntilNextSubdivision += samplesPerBeat * subdivisionBeats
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

// MARK: - Lick Preview Audio Player

private final class LickPreviewState: @unchecked Sendable {
    struct Voice {
        var freq: Double = 440
        var targetFreq: Double = 440
        var glideRate: Double = 12.0
        var phase: Double = 0
        var env: Double = 0
        var attackEnv: Double = 1.0
        var attackStep: Double = 1.0
        var decay: Double = 0.9994
        var vibratoDepth: Double = 0
        var vibratoPhase: Double = 0
        var isGhost: Bool = false
        var isSlap: Bool = false
        var isThumbUp: Bool = false
    }

    var sampleRate: Double = 44100.0
    var steps: [ResolvedLickStep] = []
    var baseBPM: Double = 108.0
    var bpm: Double = 108.0
    var grooveFeel: GrooveFeel = .straight
    var instrument: Instrument = .guitar
    var loop: Bool = false
    var autoTempoUp: Bool = false
    var autoTempoUpStep: Int = 5
    var loopsPerRamp: Int = 2
    var maxBpm: Double = 200.0
    var completedLoops: Int = 0
    var countInBeatsRemaining: Int = 0
    var countInClickPhase: Double = 0
    var countInClickFreq: Double = 1040.0
    var countInClickEnv: Double = 0
    var currentStepIndex: Int = 0
    var samplesUntilNextStep: Double = 0
    var isPlaying: Bool = false
    var voices: [Voice] = [Voice(), Voice()]
    var activeVoiceCount: Int = 0
    var rngState: UInt64 = 0x517CC1B727220A95
    var prevNoise: Double = 0
    var onStepChanged: (@Sendable (Int?) -> Void)?
    var onBPMChanged: (@Sendable (Double) -> Void)?
    var onFinished: (@Sendable () -> Void)?

    func load(
        steps: [ResolvedLickStep],
        bpm: Double,
        grooveFeel: GrooveFeel,
        instrument: Instrument,
        loop: Bool,
        autoTempoUp: Bool,
        autoTempoUpStep: Int,
        loopsPerRamp: Int,
        maxBpm: Double,
        countIn: Bool
    ) {
        self.steps = steps
        self.baseBPM = min(max(bpm, 40), 300)
        self.bpm = self.baseBPM
        self.grooveFeel = grooveFeel
        self.instrument = instrument
        self.loop = loop
        self.autoTempoUp = autoTempoUp
        self.autoTempoUpStep = max(1, autoTempoUpStep)
        self.loopsPerRamp = max(1, loopsPerRamp)
        self.maxBpm = max(self.baseBPM, min(maxBpm, 300))
        self.completedLoops = 0
        self.countInBeatsRemaining = countIn ? 4 : 0
        self.countInClickEnv = 0
        self.currentStepIndex = 0
        self.samplesUntilNextStep = 0
        self.activeVoiceCount = 0
        self.isPlaying = !steps.isEmpty
    }

    @inline(__always)
    func nextNoise() -> Double {
        rngState ^= rngState >> 12
        rngState ^= rngState << 25
        rngState ^= rngState >> 27
        let val = rngState &* 0x2545F4914F6CDD1D
        return (Double(val >> 11) / Double(1 << 53)) * 2.0 - 1.0
    }

    func renderNextSample() -> Float {
        guard isPlaying else { return 0 }

        if samplesUntilNextStep <= 0 {
            if countInBeatsRemaining > 0 {
                // 4-beat count-in click before first loop
                let isAccent = (countInBeatsRemaining == 4)
                countInClickFreq = isAccent ? 1320.0 : 880.0
                countInClickPhase = 0
                countInClickEnv = isAccent ? 0.95 : 0.72
                countInBeatsRemaining -= 1
                samplesUntilNextStep = (60.0 / bpm) * sampleRate
                if let stepCb = onStepChanged {
                    DispatchQueue.main.async { stepCb(nil) }
                }
            } else {
                if currentStepIndex >= steps.count {
                    if loop && !steps.isEmpty {
                        completedLoops += 1
                        let nextBPM = LickPreviewPlayer.effectivePreviewBPM(
                            baseBPM: baseBPM,
                            completedLoops: completedLoops,
                            autoTempoUp: autoTempoUp,
                            stepBPM: autoTempoUpStep,
                            loopsPerRamp: loopsPerRamp,
                            maxBPM: maxBpm
                        )
                        if abs(nextBPM - bpm) > 0.01 {
                            bpm = nextBPM
                            if let bpmCb = onBPMChanged {
                                let reported = nextBPM
                                DispatchQueue.main.async { bpmCb(reported) }
                            }
                        }
                        currentStepIndex = 0
                    } else {
                        let anyRinging = (0..<activeVoiceCount).contains(where: { voices[$0].env >= 0.008 })
                        if !anyRinging {
                            isPlaying = false
                            if let stepCb = onStepChanged {
                                DispatchQueue.main.async { stepCb(nil) }
                            }
                            if let cb = onFinished {
                                DispatchQueue.main.async { cb() }
                            }
                            return 0
                        }
                    }
                }
                if currentStepIndex < steps.count {
                    let triggeredIndex = currentStepIndex
                    if let stepCb = onStepChanged {
                        DispatchQueue.main.async { stepCb(triggeredIndex) }
                    }
                    let step = steps[currentStepIndex]
                    let stepBeats: Double
                    if grooveFeel == .shuffle && step.rhythm == .eighth {
                        let frac = step.beatPosition - floor(step.beatPosition)
                        let isDownbeat = frac < 0.25
                        stepBeats = grooveFeel.eighthSubdivisionBeats(isDownbeat: isDownbeat)
                    } else {
                        stepBeats = step.rhythm.beats
                    }
                    let durationSec = max(stepBeats * (60.0 / bpm), 0.10)

                if step.notes.isEmpty {
                    // Rest: smoothly damp any ringing notes for crisp silence/pocket
                    let dampDecay = exp(-1.0 / (0.015 * sampleRate))
                    for i in 0..<activeVoiceCount {
                        voices[i].decay = dampDecay
                    }
                } else {
                    activeVoiceCount = min(step.notes.count, 2)
                    for i in 0..<activeVoiceCount {
                        let note = step.notes[i]
                        let baseFreq = BackingAudioConfig.midiToFrequency(note.midiNote)
                        let suf = note.suffix
                        let isGhost = suf.contains("x")
                        let isLegato = suf.contains("h") || suf.contains("p")
                        let isSlide = suf.contains("/")
                        let isSlap = suf.contains("T") || suf.contains("P")
                        let isThumbUp = suf.contains("Tu")

                        voices[i].isGhost = isGhost
                        voices[i].isSlap = isSlap
                        voices[i].isThumbUp = isThumbUp

                        if isGhost {
                            voices[i].freq = (instrument == .bass) ? 95.0 : 210.0
                            voices[i].targetFreq = voices[i].freq
                            voices[i].glideRate = 0
                            voices[i].phase = 0
                            voices[i].env = 0.85
                            voices[i].attackEnv = 1.0
                            voices[i].attackStep = 1.0
                            voices[i].decay = exp(-1.0 / (0.018 * sampleRate))
                            voices[i].vibratoDepth = 0
                        } else {
                            if isSlide {
                                // Slide up from 2 semitones below into target pitch
                                voices[i].freq = BackingAudioConfig.midiToFrequency(max(24, note.midiNote - 2))
                                voices[i].targetFreq = baseFreq
                                voices[i].glideRate = 24.0
                            } else if suf.contains("½b") {
                                voices[i].freq = baseFreq
                                voices[i].targetFreq = BackingAudioConfig.midiToFrequency(note.midiNote + 1)
                                voices[i].glideRate = 14.0
                            } else if suf.contains("b") {
                                voices[i].freq = baseFreq
                                voices[i].targetFreq = BackingAudioConfig.midiToFrequency(note.midiNote + 2)
                                voices[i].glideRate = 12.0
                            } else if suf.contains("¼") {
                                voices[i].freq = baseFreq
                                voices[i].targetFreq = baseFreq * pow(2.0, 0.5 / 12.0)
                                voices[i].glideRate = 16.0
                            } else {
                                voices[i].freq = baseFreq
                                voices[i].targetFreq = baseFreq
                                voices[i].glideRate = 0
                            }

                            voices[i].phase = 0
                            voices[i].env = isLegato ? 0.72 : (isSlap ? 1.0 : 0.95)
                            voices[i].attackEnv = isLegato ? 0.15 : 0.65
                            voices[i].attackStep = isLegato ? (1.0 / (0.014 * sampleRate)) : (1.0 / (0.003 * sampleRate))
                            let decayTime = suf.contains("~") ? max(durationSec * 1.4, 0.55) : max(durationSec * 1.05, 0.20)
                            voices[i].decay = exp(-3.0 / max(decayTime * sampleRate, 1.0))
                            voices[i].vibratoDepth = suf.contains("~") ? 0.008 : 0.0
                            voices[i].vibratoPhase = 0
                        }
                    }
                }
                    samplesUntilNextStep = durationSec * sampleRate
                    currentStepIndex += 1
                }
            }
        }
        samplesUntilNextStep -= 1.0

        let twoPi = Double.pi * 2.0
        var mix: Double = 0

        if countInClickEnv > 0.0005 {
            countInClickPhase += twoPi * countInClickFreq / sampleRate
            if countInClickPhase > twoPi { countInClickPhase -= twoPi }
            mix += sin(countInClickPhase) * countInClickEnv * 0.45
            countInClickEnv *= exp(-1.0 / (0.016 * sampleRate))
        }
        for i in 0..<activeVoiceCount where voices[i].env > 0.0005 {
            if voices[i].attackEnv < 1.0 {
                voices[i].attackEnv = min(1.0, voices[i].attackEnv + voices[i].attackStep)
            }

            if voices[i].isGhost {
                let white = nextNoise()
                let hp = white - prevNoise
                prevNoise = white
                voices[i].phase += twoPi * voices[i].freq / sampleRate
                if voices[i].phase > twoPi { voices[i].phase -= twoPi }
                let thump = sin(voices[i].phase) * 0.45 + hp * 0.55
                mix += thump * voices[i].env * 0.42
                voices[i].env *= voices[i].decay
                continue
            }

            if voices[i].glideRate > 0 {
                voices[i].freq += (voices[i].targetFreq - voices[i].freq) * (voices[i].glideRate / sampleRate)
            }
            var instantaneousFreq = voices[i].freq
            if voices[i].vibratoDepth > 0 {
                voices[i].vibratoPhase += twoPi * 5.5 / sampleRate
                instantaneousFreq *= (1.0 + sin(voices[i].vibratoPhase) * voices[i].vibratoDepth)
            }
            voices[i].phase += twoPi * instantaneousFreq / sampleRate
            if voices[i].phase > twoPi { voices[i].phase -= twoPi }
            let p = voices[i].phase

            let timbre: Double
            if instrument == .bass {
                if voices[i].isThumbUp {
                    // Crisp double-thumb upstroke (Tu): bright upper overtones
                    timbre = sin(p) * 0.42 + sin(p * 2.0) * 0.28 + sin(p * 3.0) * 0.16 + sin(p * 5.0) * 0.14
                } else if voices[i].isSlap {
                    // Punchy slap bass (T / Td / P): deep fundamental + metallic upper harmonics
                    timbre = sin(p) * 0.48 + sin(p * 2.0) * 0.26 + sin(p * 3.0) * 0.14 + sin(p * 5.0) * 0.12
                } else {
                    // Warm electric finger bass
                    timbre = sin(p) * 0.62 + sin(p * 2.0) * 0.24 + sin(p * 3.0) * 0.09 + sin(p * 4.0) * 0.05
                }
            } else {
                // Bright electric guitar
                timbre = sin(p) * 0.48 + sin(p * 2.0) * 0.28 + sin(p * 3.0) * 0.15 + sin(p * 4.0) * 0.09
            }

            let gain = (instrument == .bass) ? 0.70 : 0.56
            mix += timbre * voices[i].env * voices[i].attackEnv * gain
            voices[i].env *= voices[i].decay
        }

        return Float(tanh(mix * 0.95))
    }
}

public final class LickPreviewPlayer: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private let stateLock = OSAllocatedUnfairLock(initialState: LickPreviewState())
    private var sourceNode: AVAudioSourceNode?
    private var isConfigured = false

    public init() {}

    deinit {
        stop()
    }

    public static func effectivePreviewBPM(
        baseBPM: Double,
        completedLoops: Int,
        autoTempoUp: Bool,
        stepBPM: Int = 5,
        loopsPerRamp: Int = 2,
        maxBPM: Double = 200.0
    ) -> Double {
        let clampedBase = min(max(baseBPM, 40.0), 300.0)
        guard autoTempoUp, completedLoops > 0 else { return clampedBase }
        let safeLoopsPerRamp = max(1, loopsPerRamp)
        let rampSteps = completedLoops / safeLoopsPerRamp
        let cap = max(clampedBase, min(maxBPM, 300.0))
        return min(cap, clampedBase + Double(rampSteps * max(1, stepBPM)))
    }

    public func play(
        steps: [ResolvedLickStep],
        bpm: Double,
        grooveFeel: GrooveFeel = .straight,
        instrument: Instrument = .guitar,
        loop: Bool = false,
        autoTempoUp: Bool = false,
        autoTempoUpStep: Int = 5,
        loopsPerRamp: Int = 2,
        maxBpm: Double = 200.0,
        countIn: Bool = false,
        onStepChanged: (@Sendable (Int?) -> Void)? = nil,
        onBPMChanged: (@Sendable (Double) -> Void)? = nil,
        onFinished: (@Sendable () -> Void)? = nil
    ) throws {
        configureIfNeeded()
        stateLock.withLock { state in
            state.onStepChanged = onStepChanged
            state.onBPMChanged = onBPMChanged
            state.onFinished = onFinished
            state.load(
                steps: steps,
                bpm: bpm,
                grooveFeel: grooveFeel,
                instrument: instrument,
                loop: loop,
                autoTempoUp: autoTempoUp,
                autoTempoUpStep: autoTempoUpStep,
                loopsPerRamp: loopsPerRamp,
                maxBpm: maxBpm,
                countIn: countIn
            )
        }
        if !engine.isRunning {
            try engine.start()
        }
    }

    public func setLoop(_ enabled: Bool) {
        stateLock.withLock { state in
            state.loop = enabled
        }
    }

    public func setAutoTempoUp(_ enabled: Bool) {
        stateLock.withLock { state in
            state.autoTempoUp = enabled
        }
    }

    public func stop() {
        let stepCb: (@Sendable (Int?) -> Void)? = stateLock.withLock { state in
            state.isPlaying = false
            state.countInBeatsRemaining = 0
            return state.onStepChanged
        }
        if engine.isRunning {
            engine.pause()
        }
        if let stepCb {
            DispatchQueue.main.async { stepCb(nil) }
        }
    }

    private func configureIfNeeded() {
        guard !isConfigured else { return }
        isConfigured = true

        let mainMixer = engine.mainMixerNode
        let outputNode = engine.outputNode
        let outputFormat = outputNode.outputFormat(forBus: 0)
        let sampleRate = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : 44100.0
        guard let renderFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else { return }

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
