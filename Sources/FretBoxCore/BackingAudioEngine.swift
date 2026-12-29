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

    /// Returns the duration in beats for a 16th-note step (0...3 within each quarter-note beat).
    public func sixteenthStepBeats(stepInBeat: Int) -> Double {
        switch self {
        case .straight:
            return 0.25
        case .shuffle:
            // Swing 8th pairs (steps 0+1 = 2/3 beat, steps 2+3 = 1/3 beat)
            return (stepInBeat < 2) ? (1.0 / 3.0) : (1.0 / 6.0)
        }
    }
}

public enum KeyboardTone: String, CaseIterable, Codable, Sendable, Identifiable {
    case organ
    case electricPiano
    case piano

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .organ: return "オルガン"
        case .electricPiano: return "エレピ"
        case .piano: return "ピアノ"
        }
    }

    /// General MIDI program number in Apple DLS SoundBank (`gs_instruments.dls`).
    public var gmProgramNumber: UInt8 {
        switch self {
        case .organ: return 16          // Drawbar Organ (Hammond B3)
        case .electricPiano: return 4   // Electric Piano 1 (Rhodes)
        case .piano: return 0           // Acoustic Grand Piano
        }
    }
}

public enum BassStepRole: Equatable, Sendable {
    case none
    case root
    case fifth
    case walkingBeat(Int) // 0...3
    case passingNextRoot
}

public struct BackingStepEvent: Equatable, Sendable {
    public var kick: Double = 0
    public var snare: Double = 0
    public var snareDelayMs: Double = 0
    public var rimClick: Double = 0
    public var hiHat: Double = 0
    public var ride: Double = 0
    public var tomPitchHz: Double? = nil
    public var tomPan: Double = 0
    public var crash: Double = 0
    public var keyboardHit: Double = 0
    public var keyboardDecayBeats: Double = 0.75
    public var bassHit: Double = 0
    public var bassRole: BassStepRole = .none
    public var bassDecayBeats: Double = 0.75

    public init() {}
}

public enum BackingStyle: String, CaseIterable, Codable, Sendable, Identifiable {
    case standard
    case jazzSwing
    case bluesShuffle
    case funkNeoSoul
    case bossaNova
    case rockDrive
    case chillRnBLoFi

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standard: return "Standard（基本）"
        case .jazzSwing: return "Jazz Swing"
        case .bluesShuffle: return "Blues Shuffle"
        case .funkNeoSoul: return "Funk / Neo-Soul"
        case .bossaNova: return "Bossa Nova"
        case .rockDrive: return "Rock / Drive"
        case .chillRnBLoFi: return "Chill R&B / Lo-Fi"
        }
    }

    public var shortName: String {
        switch self {
        case .standard: return "基本"
        case .jazzSwing: return "Jazz"
        case .bluesShuffle: return "Blues"
        case .funkNeoSoul: return "Funk/Soul"
        case .bossaNova: return "Bossa"
        case .rockDrive: return "Rock"
        case .chillRnBLoFi: return "Lo-Fi"
        }
    }

    public var recommendedGrooveFeel: GrooveFeel {
        switch self {
        case .jazzSwing, .bluesShuffle:
            return .shuffle
        default:
            return .straight
        }
    }

    public var usesRootlessVoicing: Bool {
        switch self {
        case .jazzSwing, .funkNeoSoul, .bossaNova, .chillRnBLoFi:
            return true
        case .standard, .bluesShuffle, .rockDrive:
            return false
        }
    }

    public var recommendedKeyboardTone: KeyboardTone {
        switch self {
        case .standard, .bluesShuffle, .rockDrive:
            return .organ
        case .funkNeoSoul, .chillRnBLoFi:
            return .electricPiano
        case .jazzSwing, .bossaNova:
            return .piano
        }
    }

    /// Returns true on every 4th bar (bars 4, 8, 12... -> 0-based index 3, 7, 11...).
    public static func isDrumFillBar(barSequenceIndex: Int) -> Bool {
        (barSequenceIndex % 4) == 3
    }

    /// Returns true on beat 1 of the bar immediately following a 4th-bar fill (0-based index 4, 8, 12...).
    public static func isCrashBar(barSequenceIndex: Int) -> Bool {
        barSequenceIndex > 0 && (barSequenceIndex % 4) == 0
    }

    /// Expected microtiming humanize bounds in milliseconds (Lo-Fi snare intentionally laid-back +10..14ms).
    public func microtimingBoundsMs(isSnare: Bool) -> ClosedRange<Double> {
        if self == .chillRnBLoFi && isSnare {
            return 10.0...14.0
        }
        return -5.0...5.0
    }

    /// Generates the 16th-note band event (drums, bass, keyboard comping) for `stepIndex` (0...15) of a 4/4 bar.
    public func stepEvent(
        stepIndex: Int,
        barSequenceIndex: Int,
        drumFillEnabled: Bool
    ) -> BackingStepEvent {
        let s = ((stepIndex % 16) + 16) % 16
        let beat = s / 4
        let isQuarter = (s % 4 == 0)
        var ev = BackingStepEvent()

        switch self {
        case .standard:
            if s % 2 == 0 { ev.hiHat = isQuarter ? 0.55 : 0.30 }
            if s == 0 || s == 8 { ev.kick = (s == 0) ? 1.0 : 0.88 }
            if s == 4 || s == 12 { ev.snare = 0.88 }
            if isQuarter {
                ev.keyboardHit = (beat == 0) ? 0.95 : 0.78
                ev.keyboardDecayBeats = 0.68
                ev.bassHit = (beat == 0) ? 1.0 : 0.85
                ev.bassRole = .walkingBeat(beat)
                ev.bassDecayBeats = 0.80
            }

        case .jazzSwing:
            // Classic spang-a-lang ride cymbal (beats 1, 2, 2&, 3, 4, 4&) + 2 & 4 hi-hat pedal + subtle comping snare
            if [0, 4, 6, 8, 12, 14].contains(s) {
                ev.ride = isQuarter ? 0.72 : 0.46
            }
            if s == 4 || s == 12 { ev.hiHat = 0.50 }
            if s == 0 { ev.kick = 0.38 } // feathered bass drum
            if s == 6 || s == 14 { ev.snare = 0.24 } // subtle snare comping
            // Charleston & upbeat comping with space
            if s == 0 {
                ev.keyboardHit = 0.82; ev.keyboardDecayBeats = 1.25
            } else if s == 6 {
                ev.keyboardHit = 0.64; ev.keyboardDecayBeats = 0.85
            } else if s == 14 && (barSequenceIndex % 2 == 1) {
                ev.keyboardHit = 0.56; ev.keyboardDecayBeats = 0.60
            }
            // Smooth 4-beat walking bass
            if isQuarter {
                ev.bassHit = (beat == 0) ? 0.95 : 0.84
                ev.bassRole = .walkingBeat(beat)
                ev.bassDecayBeats = 0.92
            }

        case .bluesShuffle:
            // Bouncing triplet-feel ride/hi-hat + heavy 2 & 4 backbeat snare
            if s % 2 == 0 {
                ev.ride = isQuarter ? 0.62 : 0.38
                ev.hiHat = isQuarter ? 0.42 : 0.24
            }
            if s == 0 || s == 8 || s == 10 { ev.kick = (s == 10) ? 0.58 : 0.96 }
            if s == 4 || s == 12 { ev.snare = 0.96 }
            // Hammond comping hitting beat 1 & anticipating beat 3-and
            if s == 0 {
                ev.keyboardHit = 0.92; ev.keyboardDecayBeats = 1.4
            } else if s == 6 || s == 10 {
                ev.keyboardHit = 0.72; ev.keyboardDecayBeats = 0.75
            }
            // Shuffle walking bass + bounce skip note
            if isQuarter {
                ev.bassHit = (beat == 0) ? 1.0 : 0.86
                ev.bassRole = .walkingBeat(beat)
                ev.bassDecayBeats = 0.82
            } else if s == 2 || s == 10 {
                ev.bassHit = 0.58
                ev.bassRole = .root
                ev.bassDecayBeats = 0.32
            }

        case .funkNeoSoul:
            // 16th hi-hat + syncopated kick + subtle ghost snares
            ev.hiHat = (s % 4 == 0) ? 0.58 : ((s % 2 == 0) ? 0.36 : 0.20)
            if [0, 3, 10].contains(s) { ev.kick = (s == 0) ? 1.0 : 0.76 }
            if s == 4 || s == 12 {
                ev.snare = 0.92
            } else if s == 7 || s == 9 || s == 15 {
                ev.snare = 0.22 // delicate funk ghost snare
            }
            // Spacious rootless Rhodes comping
            if s == 0 {
                ev.keyboardHit = 0.86; ev.keyboardDecayBeats = 1.15
            } else if s == 7 {
                ev.keyboardHit = 0.58; ev.keyboardDecayBeats = 0.55
            } else if s == 10 {
                ev.keyboardHit = 0.72; ev.keyboardDecayBeats = 1.10
            }
            // Pocket 16th-note syncopated bass with rests
            if s == 0 {
                ev.bassHit = 1.0; ev.bassRole = .root; ev.bassDecayBeats = 0.60
            } else if s == 3 {
                ev.bassHit = 0.74; ev.bassRole = .root; ev.bassDecayBeats = 0.30
            } else if s == 6 {
                ev.bassHit = 0.78; ev.bassRole = .fifth; ev.bassDecayBeats = 0.45
            } else if s == 10 {
                ev.bassHit = 0.88; ev.bassRole = .walkingBeat(1); ev.bassDecayBeats = 0.55
            } else if s == 14 {
                ev.bassHit = 0.76; ev.bassRole = .passingNextRoot; ev.bassDecayBeats = 0.40
            }

        case .bossaNova:
            // 3-2 Bossa Clave rim click across 2-bar cycle + gentle shaker hi-hat + classic bossa kick
            let barInClave = barSequenceIndex % 2
            let claveSteps: Set<Int> = (barInClave == 0) ? [0, 6, 12] : [4, 10]
            if claveSteps.contains(s) { ev.rimClick = 0.78 }
            ev.hiHat = (s % 2 == 0) ? 0.30 : 0.16
            if [0, 6, 8, 14].contains(s) { ev.kick = (s == 0 || s == 8) ? 0.74 : 0.56 }
            // Syncopated gentle piano/EP comping
            if [0, 6, 10].contains(s) {
                ev.keyboardHit = (s == 0) ? 0.76 : 0.60
                ev.keyboardDecayBeats = 1.05
            }
            // Classic dotted-quarter + eighth Bossa bass (Root <-> 5th)
            if s == 0 {
                ev.bassHit = 0.92; ev.bassRole = .root; ev.bassDecayBeats = 1.35
            } else if s == 6 {
                ev.bassHit = 0.76; ev.bassRole = .fifth; ev.bassDecayBeats = 0.48
            } else if s == 8 {
                ev.bassHit = 0.88; ev.bassRole = .fifth; ev.bassDecayBeats = 1.35
            } else if s == 14 {
                ev.bassHit = 0.76; ev.bassRole = .root; ev.bassDecayBeats = 0.48
            }

        case .rockDrive:
            // Tight driving 8th hi-hat + punchy 2 & 4 snare + driving kick
            if s % 2 == 0 { ev.hiHat = isQuarter ? 0.66 : 0.42 }
            if [0, 6, 8, 10].contains(s) { ev.kick = (s == 0 || s == 8) ? 1.0 : 0.80 }
            if s == 4 || s == 12 { ev.snare = 0.98 }
            if s == 0 || s == 8 {
                ev.keyboardHit = 0.86; ev.keyboardDecayBeats = 1.65
            } else if s == 6 || s == 14 {
                ev.keyboardHit = 0.58; ev.keyboardDecayBeats = 0.45
            }
            // Driving 8th-note root bass + passing note at bar end
            if s % 2 == 0 {
                ev.bassHit = isQuarter ? 0.95 : 0.72
                ev.bassRole = (s == 14) ? .passingNextRoot : ((s == 8) ? .fifth : .root)
                ev.bassDecayBeats = 0.46
            }

        case .chillRnBLoFi:
            // Warm laid-back groove: 2 & 4 snare intentionally delayed +12ms!
            if s % 2 == 0 { ev.hiHat = isQuarter ? 0.40 : 0.22 }
            if [0, 7, 10].contains(s) { ev.kick = (s == 0) ? 0.88 : 0.66 }
            if s == 4 || s == 12 {
                ev.snare = 0.80
                ev.snareDelayMs = 12.0
            }
            // Lush Rhodes 9th/11th pad comping
            if s == 0 {
                ev.keyboardHit = 0.78; ev.keyboardDecayBeats = 2.4
            } else if s == 10 {
                ev.keyboardHit = 0.56; ev.keyboardDecayBeats = 1.4
            }
            // Warm minimal R&B bass pocket
            if s == 0 {
                ev.bassHit = 0.92; ev.bassRole = .root; ev.bassDecayBeats = 1.6
            } else if s == 10 {
                ev.bassHit = 0.76; ev.bassRole = .fifth; ev.bassDecayBeats = 0.95
            } else if s == 14 {
                ev.bassHit = 0.66; ev.bassRole = .passingNextRoot; ev.bassDecayBeats = 0.45
            }
        }

        // Section transitions: 4th-bar beat-4 drum fill + next-bar beat-1 crash cymbal
        if drumFillEnabled {
            if Self.isDrumFillBar(barSequenceIndex: barSequenceIndex) && s >= 12 {
                switch self {
                case .jazzSwing, .bossaNova:
                    if s == 12 { ev.snare = 0.68 }
                    if s == 14 { ev.tomPitchHz = 185.0; ev.tomPan = -0.15 }
                    if s == 15 { ev.tomPitchHz = 135.0; ev.tomPan = 0.18 }
                case .chillRnBLoFi:
                    if s == 12 { ev.snare = 0.72; ev.snareDelayMs = 12.0 }
                    if s == 14 { ev.snare = 0.48 }
                    if s == 15 { ev.tomPitchHz = 140.0; ev.tomPan = 0.12 }
                default:
                    // Classic snare + descending tom roll (high -> mid -> floor)
                    if s == 12 { ev.snare = 0.86 }
                    if s == 13 { ev.tomPitchHz = 195.0; ev.tomPan = -0.20 }
                    if s == 14 { ev.tomPitchHz = 148.0; ev.tomPan = 0.0 }
                    if s == 15 { ev.tomPitchHz = 104.0; ev.tomPan = 0.22 }
                }
            }
            if Self.isCrashBar(barSequenceIndex: barSequenceIndex) && s == 0 {
                ev.crash = (self == .bossaNova || self == .chillRnBLoFi) ? 0.45 : 0.78
            }
        }

        return ev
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
    public var backingStyle: BackingStyle
    public var keyboardTone: KeyboardTone
    public var drumFillEnabled: Bool
    public var loopBarRange: ClosedRange<Int>?
    public var rhythmBox: RhythmBoxConfig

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
        grooveFeel: GrooveFeel = .straight,
        backingStyle: BackingStyle = .standard,
        keyboardTone: KeyboardTone = .organ,
        drumFillEnabled: Bool = true,
        loopBarRange: ClosedRange<Int>? = nil,
        rhythmBox: RhythmBoxConfig = RhythmBoxConfig()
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
        self.backingStyle = backingStyle
        self.keyboardTone = keyboardTone
        self.drumFillEnabled = drumFillEnabled
        self.loopBarRange = loopBarRange
        self.rhythmBox = rhythmBox
    }

    /// Computes the next bar index respecting an optional arbitrary bar-range loop (Wave C15 / FIX-08).
    public func nextBarIndex(after barIndex: Int) -> Int {
        guard !bars.isEmpty else { return 0 }
        if let range = loopBarRange {
            let lo = max(0, min(range.lowerBound, bars.count - 1))
            let hi = max(lo, min(range.upperBound, bars.count - 1))
            if barIndex >= hi || barIndex < lo {
                return lo
            }
            return barIndex + 1
        }
        return (barIndex + 1) % bars.count
    }

    /// FIX-08: True ONLY when playback naturally wrapped from the loop end bar to the loop start bar.
    /// Manual bar clicks (`wasManualJump == true`) are never miscounted as loop completions.
    public func didNaturallyWrapLoop(from prevBar: Int, to nextBar: Int, wasManualJump: Bool) -> Bool {
        guard !wasManualJump, !bars.isEmpty else { return false }
        let lo: Int
        let hi: Int
        if let range = loopBarRange {
            lo = max(0, min(range.lowerBound, bars.count - 1))
            hi = max(lo, min(range.upperBound, bars.count - 1))
        } else {
            lo = 0
            hi = bars.count - 1
        }
        return prevBar == hi && nextBar == lo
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

    // Sequencer timing (16th-note subdivisions: 16 steps per 4/4 bar)
    var samplesUntilNextSubdivision: Double = 0
    var currentBarIndex: Int = 0
    var barSequenceIndex: Int = 0
    var currentSubdivision: Int = 0 // 0...15 (multiples of 4 = quarter-note beats 0..3)

    // FIX-02 & FIX-03 & F4-08: Shared audio-clock polyphonic demo bank with targetBarSequenceIndex
    // so `onNextBarBoundary: true` NEVER fires prematurely on beat 0 of the current bar!
    let demoBank = PolyphonicDemoVoiceBank()
    var pendingDemoPayload: (events: [ScheduledDemoEvent], windowBeats: Double, instrument: Instrument, volume: Float, targetBarSequenceIndex: Int)? = nil

    // Wave G (G02–G14 / G6-01..G6-04): Shared-clock Rhythm Box sequencer state (zero extra timers, atomic bar-boundary switch)
    var activeRhythmGenre: RhythmGenre = .eightBeat
    var activeRhythmVariation: RhythmVariation = .a
    var pendingPatternChange: PendingPatternChange? = nil
    var fillState: FillState = .idle
    var pendingManualFill: FillKind? = nil
    var pendingCrashAfterFill: Bool = false
    var countInBarsRemaining: Int = 0
    var isInCountInBar: Bool = false
    var activeCountInBarNumber: Int = 0
    var barSampleCounter: Int = 0
    var compiledBarDrumEvents: [(sampleOffset: Int, event: DrumEvent)] = []
    var nextBarDrumEventIndex: Int = 0
    var drumEventsFiredCount: Int = 0
    var lastPreLimiterPeak: Float = 0
    var onRhythmBoxStateChanged: (@Sendable (RhythmGenre, RhythmVariation, PendingPatternChange?, FillState, Int, Double) -> Void)?
    var onCountInBeatCallback: (@Sendable (Int, Int) -> Void)?

    // Keyboard 4-voice synth (Organ / Rhodes EP / Acoustic Piano) — used automatically when DLS sampler is unavailable
    var useFallbackKeyboardSynth: Bool = true
    var organPhases: [Double] = [0, 0, 0, 0]
    var organFreqs: [Double] = [0, 0, 0, 0]
    var organMidiNotes: [Int] = [60, 64, 67, 71]
    var organVoiceCount: Int = 0
    var organEnv: Double = 0
    var organBellEnv: Double = 0
    var organDecayPerSample: Double = 0.9995
    var organLastCentroid: Double = 65.5
    var tremoloPhase: Double = 0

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

    // Drum synth (Kick, Snare with laid-back microtiming delay, Rim Click, Hi-Hat, Ride, Toms, Crash)
    var kickPhase: Double = 0
    var kickEnv: Double = 0
    var kickPitchEnv: Double = 0

    var snarePhase: Double = 0
    var snareEnv: Double = 0
    var pendingSnareSamples: Int = 0
    var pendingSnareVel: Double = 0

    var rimPhase: Double = 0
    var rimEnv: Double = 0

    var hatEnv: Double = 0

    var ridePhase1: Double = 0
    var ridePhase2: Double = 0
    var rideEnv: Double = 0

    var tomPhase: Double = 0
    var tomFreq: Double = 160
    var tomPitchEnv: Double = 0
    var tomEnv: Double = 0
    var tomPan: Double = 0

    var crashPhase1: Double = 0
    var crashPhase2: Double = 0
    var crashEnv: Double = 0

    var prevNoise: Double = 0
    var rngState: UInt64 = 0x9E3779B97F4A7C15

    var onBeatCallback: (@Sendable (Int, Int) -> Void)?
    var onKeyboardTrigger: (@Sendable ([Int], UInt8, Double) -> Void)?

    init(config: BackingAudioConfig) {
        self.config = config
    }

    func resetTransport(startingBar: Int = 0) {
        currentBarIndex = max(0, min(startingBar, max(0, config.bars.count - 1)))
        barSequenceIndex = 0
        currentSubdivision = 0
        samplesUntilNextSubdivision = 0
        activeRhythmGenre = config.rhythmBox.genre
        activeRhythmVariation = config.rhythmBox.variation
        pendingPatternChange = nil
        fillState = .idle
        pendingManualFill = nil
        pendingCrashAfterFill = false
        countInBarsRemaining = config.rhythmBox.isEnabled ? config.rhythmBox.countInMode.rawValue : 0
        isInCountInBar = false
        activeCountInBarNumber = 0
        barSampleCounter = 0
        compiledBarDrumEvents.removeAll(keepingCapacity: true)
        nextBarDrumEventIndex = 0
        drumEventsFiredCount = 0
        lastPreLimiterPeak = 0
        organEnv = 0
        organBellEnv = 0
        bassEnv = 0
        clickEnv = 0
        kickEnv = 0
        snareEnv = 0
        pendingSnareSamples = 0
        pendingSnareVel = 0
        rimEnv = 0
        hatEnv = 0
        rideEnv = 0
        tomEnv = 0
        crashEnv = 0
    }

    @inline(__always)
    func nextWhiteNoise() -> Double {
        rngState ^= rngState >> 12
        rngState ^= rngState << 25
        rngState ^= rngState >> 27
        let val = rngState &* 0x2545F4914F6CDD1D
        return (Double(val >> 11) / Double(1 << 53)) * 2.0 - 1.0
    }

    /// Returns subtle ±7% velocity humanization multiplier.
    @inline(__always)
    func humanizeVelocity(_ base: Double) -> Double {
        let jitter = nextWhiteNoise() * 0.07
        return min(max(base * (1.0 + jitter), 0.05), 1.0)
    }

    /// Wave G / G6-02 / G6-03 / G6-04: Compiles sample-accurate bar drum events for the active Rhythm Box pattern/fill/swing at beat 0.
    private func prepareRhythmBoxBarEvents() {
        barSampleCounter = 0
        compiledBarDrumEvents.removeAll(keepingCapacity: true)
        nextBarDrumEventIndex = 0

        guard config.rhythmBox.isEnabled else {
            isInCountInBar = false
            activeCountInBarNumber = 0
            return
        }

        // G6-03: Handle Count-In bars before starting main pattern (silences normal drums, bass, keys, progression)
        if countInBarsRemaining > 0 {
            isInCountInBar = true
            activeCountInBarNumber = countInBarsRemaining
            let samplesPerBeat = (60.0 / max(config.bpm, 40.0)) * sampleRate
            for b in 0..<4 {
                let offset = Int(round(Double(b) * samplesPerBeat))
                let ev = DrumEvent(positionBeats: Double(b), instrument: .rimClick, velocity: b == 0 ? 0.95 : 0.72, accent: b == 0)
                compiledBarDrumEvents.append((offset, ev))
            }
            let remaining = countInBarsRemaining
            countInBarsRemaining -= 1
            notifyRhythmBoxState(countInRemaining: remaining, appliedUptime: ProcessInfo.processInfo.systemUptime)
            return
        }

        isInCountInBar = false
        activeCountInBarNumber = 0
        guard config.rhythmEnabled, config.rhythmMode == .drums else { return }

        // Complete previous fill -> schedule single crash on beat 1
        let justFinishedFill = fillState.isPlaying
        if justFinishedFill {
            pendingCrashAfterFill = true
            fillState = .idle
        }

        // G6-02: Fill-before-pattern-change ordering!
        // When BOTH a manual fill and a pattern change are queued:
        //   1. Keep current pattern
        //   2. Play current pattern's fill first
        //   3. After fill ends, apply pendingPatternChange on the NEXT bar boundary!
        let activeFill: FillKind?
        if let manual = pendingManualFill {
            pendingManualFill = nil
            fillState = .playing(manual)
            activeFill = manual
            // pendingPatternChange intentionally preserved for the next bar boundary after this fill!
        } else {
            // No manual fill queued -> apply pending pattern change now if present
            let switchedPattern: Bool
            if let pending = pendingPatternChange {
                activeRhythmGenre = pending.genre
                activeRhythmVariation = pending.variation
                pendingPatternChange = nil
                switchedPattern = true
            } else {
                switchedPattern = false
            }

            if !switchedPattern && !justFinishedFill && config.rhythmBox.autoFillMode.shouldTriggerFill(
                barSequenceIndex: barSequenceIndex,
                currentBarIndex: currentBarIndex,
                totalBars: config.bars.count,
                loopBarRange: config.loopBarRange
            ) {
                fillState = .playing(.fill1)
                activeFill = .fill1
            } else {
                fillState = .idle
                activeFill = nil
            }
        }

        let appliedUptime = ProcessInfo.processInfo.systemUptime
        let pattern = RhythmPatternLibrary.pattern(genre: activeRhythmGenre, variation: activeRhythmVariation)
        let events = pattern.resolvedBarEvents(fill: activeFill, swingAmount: config.rhythmBox.swingAmount)
        let samplesPerBeat = (60.0 / max(config.bpm, 40.0)) * sampleRate
        let barLengthSamples = Int(round(samplesPerBeat * 4.0))

        // Single crash on beat 1 immediately after a fill (G06: zero double-crash!)
        if pendingCrashAfterFill {
            pendingCrashAfterFill = false
            compiledBarDrumEvents.append((0, DrumEvent(positionBeats: 0, instrument: .crash, velocity: 0.78, accent: true)))
        }

        for ev in events {
            let microSamples = (ev.microtimingMs / 1000.0) * sampleRate
            let sampleOffset = max(0, min(barLengthSamples - 1, Int(round(ev.positionBeats * samplesPerBeat + microSamples))))
            compiledBarDrumEvents.append((sampleOffset, ev))
        }
        compiledBarDrumEvents.sort { $0.sampleOffset < $1.sampleOffset }
        notifyRhythmBoxState(countInRemaining: 0, appliedUptime: appliedUptime)
    }

    private func notifyRhythmBoxState(countInRemaining: Int, appliedUptime: Double) {
        if let cb = onRhythmBoxStateChanged {
            let g = activeRhythmGenre
            let v = activeRhythmVariation
            let p = pendingPatternChange
            let f = fillState
            DispatchQueue.main.async {
                cb(g, v, p, f, countInRemaining, appliedUptime)
            }
        }
    }

    @inline(__always)
    private func fireDrumEvent(_ ev: DrumEvent) {
        drumEventsFiredCount += 1
        let vel = humanizeVelocity(ev.velocity * (ev.accent ? 1.06 : 1.0))
        switch ev.instrument {
        case .kick:
            kickEnv = vel; kickPitchEnv = 1.0; kickPhase = 0
        case .snare:
            snareEnv = vel; snarePhase = 0
        case .ghostSnare:
            snareEnv = min(vel * 0.48, 0.42); snarePhase = 0
        case .rimClick:
            rimEnv = vel; rimPhase = 0
        case .closedHat:
            hatEnv = vel
        case .openHat:
            hatEnv = min(vel * 1.15, 1.0)
            rideEnv = max(rideEnv, vel * 0.32)
        case .ride:
            rideEnv = vel; ridePhase1 = 0; ridePhase2 = 0
        case .highTom:
            tomFreq = 195.0; tomPan = -0.22; tomEnv = vel; tomPitchEnv = 1.0; tomPhase = 0
        case .midTom:
            tomFreq = 148.0; tomPan = 0.0; tomEnv = vel; tomPitchEnv = 1.0; tomPhase = 0
        case .floorTom:
            tomFreq = 104.0; tomPan = 0.24; tomEnv = vel; tomPitchEnv = 1.0; tomPhase = 0
        case .crash:
            crashEnv = vel; crashPhase1 = 0; crashPhase2 = 0
        }
    }

    func triggerSubdivision() {
        guard !config.bars.isEmpty else { return }
        if currentBarIndex >= config.bars.count {
            currentBarIndex = 0
        }

        let bar = config.bars[currentBarIndex]
        let isQuarterBeat = (currentSubdivision % 4 == 0)
        let beatIndex = currentSubdivision / 4 // 0...3
        let isBarStart = (currentSubdivision == 0)
        let samplesPerBeat = (60.0 / max(config.bpm, 40.0)) * sampleRate

        if isBarStart && config.rhythmBox.isEnabled {
            prepareRhythmBoxBarEvents()
        } else if isBarStart {
            isInCountInBar = false
            activeCountInBarNumber = 0
        }

        // G6-03: During Count-In bars, silence keyboard/bass/normal drums and NEVER advance chord bar or barSequenceIndex!
        if isInCountInBar {
            organEnv = 0
            bassEnv = 0
            if isQuarterBeat, let cb = onCountInBeatCallback {
                let rem = activeCountInBarNumber
                let b = beatIndex
                DispatchQueue.main.async {
                    cb(rem, b)
                }
            }
            let stepInBeat = currentSubdivision % 4
            let subdivisionBeats = config.grooveFeel.sixteenthStepBeats(stepInBeat: stepInBeat)
            currentSubdivision += 1
            if currentSubdivision >= 16 {
                currentSubdivision = 0
                // Do NOT advance currentBarIndex or barSequenceIndex during Count-In!
            }
            samplesUntilNextSubdivision += samplesPerBeat * subdivisionBeats
            return
        }

        let ev = config.backingStyle.stepEvent(
            stepIndex: currentSubdivision,
            barSequenceIndex: barSequenceIndex,
            drumFillEnabled: config.drumFillEnabled
        )

        // 1. Keyboard comping (Rootless 9th/13th voicing for Jazz/Funk/Bossa/Lo-Fi; Close voicing for Standard/Blues/Rock)
        if config.organEnabled {
            if isBarStart || organVoiceCount == 0 {
                let notes = config.backingStyle.usesRootlessVoicing
                    ? bar.quality.rootlessVoicingMidiNotes(root: bar.root, targetCentroid: organLastCentroid)
                    : bar.quality.closeVoicingOrganMidiNotes(root: bar.root, targetCentroid: organLastCentroid)
                organVoiceCount = min(notes.count, 4)
                if organVoiceCount > 0 {
                    var sum = 0.0
                    for idx in 0..<organVoiceCount {
                        organMidiNotes[idx] = notes[idx]
                        organFreqs[idx] = BackingAudioConfig.midiToFrequency(notes[idx])
                        sum += Double(notes[idx])
                    }
                    organLastCentroid = sum / Double(organVoiceCount)
                }
            }

            let shouldTriggerKey: Bool
            let keyVel: Double
            let keyDurationBeats: Double
            switch config.organStyle {
            case .staccato:
                shouldTriggerKey = ev.keyboardHit > 0
                keyVel = humanizeVelocity(ev.keyboardHit)
                keyDurationBeats = ev.keyboardDecayBeats
            case .sustain:
                shouldTriggerKey = isBarStart || organEnv < 0.05
                keyVel = humanizeVelocity(0.86)
                keyDurationBeats = 3.85
            }

            if shouldTriggerKey {
                let decaySeconds = max((60.0 / config.bpm) * keyDurationBeats, 0.14)
                if useFallbackKeyboardSynth {
                    organEnv = keyVel
                    organBellEnv = keyVel
                    let decayRate: Double = {
                        switch config.keyboardTone {
                        case .organ: return (config.organStyle == .sustain) ? 0.8 : 2.6
                        case .electricPiano: return 2.2
                        case .piano: return 2.8
                        }
                    }()
                    organDecayPerSample = exp(-decayRate / max(decaySeconds * sampleRate, 1.0))
                } else if let kbTrigger = onKeyboardTrigger {
                    let notesToPlay = Array(organMidiNotes.prefix(organVoiceCount))
                    let midiVel = UInt8(min(max(Int((keyVel * Double(config.organVolume) * 112.0).rounded()), 1), 127))
                    let holdSec = min(decaySeconds * 0.92, 2.6)
                    DispatchQueue.main.async {
                        kbTrigger(notesToPlay, midiVel, holdSec)
                    }
                }
            }
        } else {
            organEnv = 0
        }

        // 2. Bass (style-aware pocket + chord-quality-safe walking + beat-4 chromatic approach)
        if config.bassEnabled {
            let nextBar = config.bars[(currentBarIndex + 1) % config.bars.count]
            let rootMidi = bar.quality.bassRootMidi(root: bar.root)
            let fifthInterval = bar.quality.triadIntervals.count > 2 ? bar.quality.triadIntervals[2] : 7

            switch config.bassStyle {
            case .staccato:
                if ev.bassHit > 0 && ev.bassRole != .none {
                    let midiNote: Int
                    switch ev.bassRole {
                    case .none:
                        midiNote = rootMidi
                    case .root:
                        midiNote = rootMidi
                    case .fifth:
                        midiNote = rootMidi + fifthInterval
                    case .walkingBeat(let b):
                        midiNote = BackingAudioConfig.bassWalkingMidi(for: bar, nextBar: nextBar, beatIndex: b)
                    case .passingNextRoot:
                        midiNote = BackingAudioConfig.bassWalkingMidi(for: bar, nextBar: nextBar, beatIndex: 3)
                    }
                    bassFreq = BackingAudioConfig.midiToFrequency(midiNote)
                    bassEnv = humanizeVelocity(ev.bassHit)
                    let decaySeconds = max((60.0 / config.bpm) * ev.bassDecayBeats, 0.14)
                    bassDecayPerSample = exp(-2.5 / max(decaySeconds * sampleRate, 1.0))
                }
            case .sustain:
                if isBarStart || bassEnv < 0.05 {
                    bassFreq = BackingAudioConfig.midiToFrequency(rootMidi)
                    bassEnv = humanizeVelocity(0.92)
                    let barSeconds = (240.0 / config.bpm)
                    bassDecayPerSample = exp(-0.8 / max(barSeconds * sampleRate, 1.0))
                }
            }
        } else {
            bassEnv = 0
        }

        // 3. Rhythm (Click or Stereo Drums with 7 styles, 4th-bar fills, crash & Lo-Fi laid-back snare)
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
                if !config.rhythmBox.isEnabled && config.clickPattern.shouldSoundDrums(barSequenceIndex: barSequenceIndex) {
                    if ev.kick > 0 {
                        kickEnv = humanizeVelocity(ev.kick)
                        kickPitchEnv = 1.0
                        kickPhase = 0
                    }
                    if ev.snare > 0 {
                        let vel = humanizeVelocity(ev.snare)
                        let delayMs = ev.snareDelayMs + nextWhiteNoise() * 2.5
                        if delayMs > 1.0 {
                            pendingSnareSamples = Int((delayMs / 1000.0) * sampleRate)
                            pendingSnareVel = vel
                        } else {
                            snareEnv = vel
                            snarePhase = 0
                        }
                    }
                    if ev.rimClick > 0 {
                        rimEnv = humanizeVelocity(ev.rimClick)
                        rimPhase = 0
                    }
                    if ev.hiHat > 0 {
                        hatEnv = humanizeVelocity(ev.hiHat)
                    }
                    if ev.ride > 0 {
                        rideEnv = humanizeVelocity(ev.ride)
                        ridePhase1 = 0
                        ridePhase2 = 0
                    }
                    if let tomHz = ev.tomPitchHz {
                        tomFreq = tomHz
                        tomPan = ev.tomPan
                        tomEnv = humanizeVelocity(0.84)
                        tomPitchEnv = 1.0
                        tomPhase = 0
                    }
                    if ev.crash > 0 {
                        crashEnv = humanizeVelocity(ev.crash)
                        crashPhase1 = 0
                        crashPhase2 = 0
                    }
                }
            }
        }

        if isQuarterBeat && beatIndex == 0,
           let payload = pendingDemoPayload,
           barSequenceIndex >= payload.targetBarSequenceIndex {
            demoBank.arm(
                events: payload.events,
                bpm: config.bpm,
                windowBeats: payload.windowBeats,
                instrument: payload.instrument,
                volume: payload.volume,
                sampleRate: sampleRate
            )
            pendingDemoPayload = nil
        }

        // Notify UI on quarter-note beats
        if isQuarterBeat, let callback = onBeatCallback {
            let reportedBar = currentBarIndex
            let reportedBeat = beatIndex
            DispatchQueue.main.async {
                callback(reportedBar, reportedBeat)
            }
        }

        // Advance 16th-note subdivision (with swing ratio when shuffle is active) + subtle ±3ms humanize
        let stepInBeat = currentSubdivision % 4
        let subdivisionBeats = config.grooveFeel.sixteenthStepBeats(stepInBeat: stepInBeat)
        currentSubdivision += 1
        if currentSubdivision >= 16 {
            currentSubdivision = 0
            currentBarIndex = config.nextBarIndex(after: currentBarIndex)
            barSequenceIndex += 1
        }
        samplesUntilNextSubdivision += samplesPerBeat * subdivisionBeats
    }

    /// Helper to pan a mono signal (-1.0 = full left, 0.0 = center, +1.0 = full right) into stereo accumulators.
    @inline(__always)
    private func addPanned(_ sample: Double, pan: Double, left: inout Double, right: inout Double) {
        let clamped = min(max(pan, -1.0), 1.0)
        let lGain = (1.0 - clamped) * 0.5 + 0.5 * (1.0 - abs(clamped)) * 0.0
        // Equal-power-like linear stereo spread
        let gL = min(1.0, 1.0 - max(0.0, clamped))
        let gR = min(1.0, 1.0 + min(0.0, clamped))
        _ = lGain
        left += sample * gL
        right += sample * gR
    }

    func renderNextStereoSample() -> (Float, Float) {
        guard isPlaying else { return (0, 0) }

        if samplesUntilNextSubdivision <= 0 {
            triggerSubdivision()
        }
        samplesUntilNextSubdivision -= 1.0

        // Wave G: Fire sample-accurate Rhythm Box drum events (and Count-In rim clicks!) on the exact shared audio clock
        if config.rhythmBox.isEnabled && (isInCountInBar || (config.rhythmEnabled && config.rhythmMode == .drums)) {
            while nextBarDrumEventIndex < compiledBarDrumEvents.count && compiledBarDrumEvents[nextBarDrumEventIndex].sampleOffset <= barSampleCounter {
                fireDrumEvent(compiledBarDrumEvents[nextBarDrumEventIndex].event)
                nextBarDrumEventIndex += 1
            }
            barSampleCounter += 1
        }

        // Fire delayed laid-back snare (Lo-Fi +12ms pocket)
        if pendingSnareSamples > 0 {
            pendingSnareSamples -= 1
            if pendingSnareSamples == 0 {
                snareEnv = pendingSnareVel
                snarePhase = 0
                pendingSnareVel = 0
            }
        }

        let twoPi = Double.pi * 2.0
        var mixL: Double = 0
        var mixR: Double = 0

        // 1. Fallback Keyboard Synth (panned slightly left -0.22; muted automatically when Apple DLS sampler is active)
        if config.organEnabled && useFallbackKeyboardSynth && organEnv > 0.0005 && organVoiceCount > 0 {
            var keySum: Double = 0
            tremoloPhase += twoPi * 4.2 / sampleRate
            if tremoloPhase > twoPi { tremoloPhase -= twoPi }
            let trem = (config.keyboardTone == .electricPiano) ? (1.0 - 0.10 * (0.5 + 0.5 * sin(tremoloPhase))) : 1.0

            for idx in 0..<organVoiceCount {
                let inc = twoPi * organFreqs[idx] / sampleRate
                var p = organPhases[idx] + inc
                if p > twoPi { p -= twoPi }
                organPhases[idx] = p
                switch config.keyboardTone {
                case .organ:
                    // Hammond B3 warm drawbars
                    keySum += sin(p) * 0.48 + sin(p * 2.0) * 0.28 + sin(p * 3.0) * 0.14 + sin(p * 4.0) * 0.10
                case .electricPiano:
                    // Rhodes-style warm fundamental + glassy FM tine bell
                    let tine = sin(p * 7.0) * organBellEnv * 0.22
                    keySum += (sin(p) * 0.68 + sin(p * 2.0) * 0.18 + sin(p * 3.0) * 0.06 + tine) * trem
                case .piano:
                    // Acoustic jazz piano: crisp hammer harmonics rolling off naturally
                    let bright = organBellEnv * 0.28
                    keySum += sin(p) * 0.52 + sin(p * 2.0) * (0.24 + bright * 0.4) + sin(p * 3.0) * (0.12 + bright * 0.35) + sin(p * 4.0) * (0.06 + bright * 0.25)
                }
            }
            let keySample = (keySum / Double(organVoiceCount)) * organEnv * Double(config.organVolume) * 0.72
            addPanned(keySample, pan: -0.22, left: &mixL, right: &mixR)
            organEnv *= organDecayPerSample
            organBellEnv *= exp(-1.0 / (0.055 * sampleRate))
        }

        // 2. Bass synth (dead center 0.0)
        if config.bassEnabled && bassEnv > 0.0005 {
            let inc = twoPi * bassFreq / sampleRate
            bassPhase += inc
            if bassPhase > twoPi { bassPhase -= twoPi }
            let bassWave = sin(bassPhase) * 0.56 + sin(bassPhase * 2.0) * 0.28 + sin(bassPhase * 3.0) * 0.11 + sin(bassPhase * 4.0) * 0.05
            let bassSample = bassWave * bassEnv * Double(config.bassVolume) * 0.68
            mixL += bassSample
            mixR += bassSample
            bassEnv *= bassDecayPerSample
        }

        // 3. Click synth (center)
        if config.rhythmEnabled && clickEnv > 0.0005 {
            clickPhase1 += twoPi * clickFreq1 / sampleRate
            if clickPhase1 > twoPi { clickPhase1 -= twoPi }
            var clickSample = sin(clickPhase1)
            if clickIsWoodblock {
                clickPhase2 += twoPi * clickFreq2 / sampleRate
                if clickPhase2 > twoPi { clickPhase2 -= twoPi }
                clickSample = clickSample * 0.65 + sin(clickPhase2) * 0.35
            }
            let cOut = clickSample * clickEnv * Double(config.rhythmVolume) * 0.42
            mixL += cOut
            mixR += cOut
            clickEnv *= exp(-1.0 / (0.018 * sampleRate))
        }

        // 4. Studio Stereo Drum Kit (also renders Count-In rim clicks even when rhythmMode != .drums)
        if isInCountInBar || (config.rhythmEnabled && config.rhythmMode == .drums) {
            let drumGain = Double(max(config.rhythmVolume, isInCountInBar ? 0.65 : 0.0)) * 0.56

            if kickEnv > 0.0005 {
                let kickFreq = 45.0 + 102.0 * kickPitchEnv
                kickPhase += twoPi * kickFreq / sampleRate
                if kickPhase > twoPi { kickPhase -= twoPi }
                let kOut = sin(kickPhase) * kickEnv * 0.86 * drumGain
                mixL += kOut
                mixR += kOut
                kickEnv *= exp(-1.0 / (0.095 * sampleRate))
                kickPitchEnv *= exp(-1.0 / (0.024 * sampleRate))
            }

            let white = nextWhiteNoise()
            let highPassed = white - prevNoise
            prevNoise = white

            if snareEnv > 0.0005 {
                snarePhase += twoPi * 192.0 / sampleRate
                if snarePhase > twoPi { snarePhase -= twoPi }
                let body = sin(snarePhase) * 0.36
                let rattle = highPassed * 0.54
                let sOut = (body + rattle) * snareEnv * 0.64 * drumGain
                addPanned(sOut, pan: -0.08, left: &mixL, right: &mixR)
                snareEnv *= exp(-1.0 / (0.062 * sampleRate))
            }

            if rimEnv > 0.0005 {
                rimPhase += twoPi * 1680.0 / sampleRate
                if rimPhase > twoPi { rimPhase -= twoPi }
                let rimOut = (sin(rimPhase) * 0.72 + highPassed * 0.28) * rimEnv * 0.48 * drumGain
                addPanned(rimOut, pan: -0.14, left: &mixL, right: &mixR)
                rimEnv *= exp(-1.0 / (0.014 * sampleRate))
            }

            if hatEnv > 0.0005 {
                let hOut = highPassed * hatEnv * 0.26 * drumGain
                addPanned(hOut, pan: 0.25, left: &mixL, right: &mixR)
                hatEnv *= exp(-1.0 / (0.019 * sampleRate))
            }

            if rideEnv > 0.0005 {
                ridePhase1 += twoPi * 528.0 / sampleRate
                ridePhase2 += twoPi * 837.0 / sampleRate
                if ridePhase1 > twoPi { ridePhase1 -= twoPi }
                if ridePhase2 > twoPi { ridePhase2 -= twoPi }
                let ping = (sin(ridePhase1) * 0.35 + sin(ridePhase2) * 0.25 + highPassed * 0.40)
                let rOut = ping * rideEnv * 0.32 * drumGain
                addPanned(rOut, pan: 0.26, left: &mixL, right: &mixR)
                rideEnv *= exp(-1.0 / (0.145 * sampleRate))
            }

            if tomEnv > 0.0005 {
                let tFreq = tomFreq * (1.0 + 0.38 * tomPitchEnv)
                tomPhase += twoPi * tFreq / sampleRate
                if tomPhase > twoPi { tomPhase -= twoPi }
                let tOut = sin(tomPhase) * tomEnv * 0.68 * drumGain
                addPanned(tOut, pan: tomPan, left: &mixL, right: &mixR)
                tomEnv *= exp(-1.0 / (0.115 * sampleRate))
                tomPitchEnv *= exp(-1.0 / (0.030 * sampleRate))
            }

            if crashEnv > 0.0005 {
                crashPhase1 += twoPi * 412.0 / sampleRate
                crashPhase2 += twoPi * 661.0 / sampleRate
                if crashPhase1 > twoPi { crashPhase1 -= twoPi }
                if crashPhase2 > twoPi { crashPhase2 -= twoPi }
                let shimmer = (highPassed * 0.68 + sin(crashPhase1) * 0.18 + sin(crashPhase2) * 0.14)
                let crOut = shimmer * crashEnv * 0.34 * drumGain
                addPanned(crOut, pan: 0.18, left: &mixL, right: &mixR)
                crashEnv *= exp(-1.0 / (0.420 * sampleRate))
            }
        }

        // FIX-02 & FIX-03: Mix shared-clock polyphonic demo bank (zero latency relative to backing bar!)
        if demoBank.running {
            let dOut = Double(demoBank.renderNextSample())
            addPanned(dOut, pan: 0.10, left: &mixL, right: &mixR)
        }

        // G6-01: Record raw pre-limiter peak before soft saturation limiter
        lastPreLimiterPeak = Float(max(abs(mixL), abs(mixR)))

        // Soft saturation limiter (stereo)
        return (Float(tanh(mixL * 0.88)), Float(tanh(mixR * 0.88)))
    }
}

// MARK: - BackingAudioEngine

public final class BackingAudioEngine: @unchecked Sendable {
    private static let dlsSoundBankURL = URL(fileURLWithPath: "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls")

    private let engine = AVAudioEngine()
    private let stateLock: OSAllocatedUnfairLock<SynthRenderState>
    private var sourceNode: AVAudioSourceNode?
    private var keyboardSampler: AVAudioUnitSampler?
    private var subMixerNode: AVAudioMixerNode?
    private var reverbNode: AVAudioUnitReverb?
    private var dlsLoaded: Bool = false
    private var loadedKeyboardProgram: UInt8 = 255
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
            let wasEnabled = state.config.rhythmBox.isEnabled
            state.config = config
            if !state.isPlaying || !wasEnabled {
                state.activeRhythmGenre = config.rhythmBox.genre
                state.activeRhythmVariation = config.rhythmBox.variation
            }
            if state.currentBarIndex >= config.bars.count {
                state.currentBarIndex = 0
            }
        }
        if dlsLoaded {
            loadDLSProgramIfNeeded(config.keyboardTone.gmProgramNumber)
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

        let tone = stateLock.withLock { state -> KeyboardTone in
            state.resetTransport(startingBar: barIndex)
            state.isPlaying = true
            return state.config.keyboardTone
        }
        if dlsLoaded {
            loadDLSProgramIfNeeded(tone.gmProgramNumber)
        }

        if !engine.isRunning {
            try engine.start()
        }
    }

    public func stop() {
        stateLock.withLock { state in
            state.isPlaying = false
            state.pendingDemoPayload = nil
            state.demoBank.silenceImmediately()
            state.resetTransport(startingBar: 0)
        }
        stopAllSamplerNotes()
        if engine.isRunning {
            engine.pause()
        }
    }

    /// FIX-02 & FIX-03: Schedules polyphonic demo events on the shared backing audio clock.
    /// When `onNextBarBoundary` is true, arms on the exact sample of beat 1 of the next bar (<= 1 sample error).
    public func scheduleDemo(
        events: [ScheduledDemoEvent],
        windowBeats: Double,
        instrument: Instrument,
        volume: Float,
        onNextBarBoundary: Bool = false
    ) {
        stateLock.withLock { state in
            if onNextBarBoundary {
                state.pendingDemoPayload = (events, windowBeats, instrument, volume, state.barSequenceIndex + 1)
            } else {
                state.pendingDemoPayload = nil
                state.demoBank.arm(
                    events: events,
                    bpm: state.config.bpm,
                    windowBeats: windowBeats,
                    instrument: instrument,
                    volume: volume,
                    sampleRate: state.sampleRate
                )
            }
        }
    }

    public func silenceDemo() {
        stateLock.withLock { state in
            state.pendingDemoPayload = nil
            state.demoBank.silenceImmediately()
        }
    }

    // MARK: - Wave G (G05/G06 / G6-01..G6-04): Atomic Rhythm Box Controls (Zero Engine Restart)

    public func setOnRhythmBoxStateChanged(
        _ handler: (@Sendable (RhythmGenre, RhythmVariation, PendingPatternChange?, FillState, Int, Double) -> Void)?
    ) {
        stateLock.withLock { $0.onRhythmBoxStateChanged = handler }
    }

    public func setOnCountInBeat(_ handler: (@Sendable (Int, Int) -> Void)?) {
        stateLock.withLock { $0.onCountInBeatCallback = handler }
    }

    /// G05: Immediate when stopped; queues atomically for next bar boundary when playing (last valid selection wins).
    public func selectRhythmPattern(genre: RhythmGenre, variation: RhythmVariation) {
        stateLock.withLock { state in
            state.config.rhythmBox.genre = genre
            state.config.rhythmBox.variation = variation
            if !state.isPlaying {
                state.activeRhythmGenre = genre
                state.activeRhythmVariation = variation
                state.pendingPatternChange = nil
            } else if state.activeRhythmGenre == genre && state.activeRhythmVariation == variation {
                state.pendingPatternChange = nil
            } else {
                let p = RhythmPatternLibrary.pattern(genre: genre, variation: variation)
                state.pendingPatternChange = PendingPatternChange(genre: genre, variation: variation, patternID: p.id)
            }
        }
    }

    public func cancelPendingRhythmPatternChange() {
        stateLock.withLock { $0.pendingPatternChange = nil }
    }

    public func cancelPendingManualFill() {
        stateLock.withLock { state in
            state.pendingManualFill = nil
            if state.fillState.isQueued {
                state.fillState = .idle
            }
        }
    }

    /// G06 / G6-02: Queues Fill 1 or Fill 2 for the next bar boundary (last valid selection wins; allows re-queue during fill without double-firing in current bar).
    public func triggerManualFill(_ kind: FillKind) {
        stateLock.withLock { state in
            guard state.isPlaying else { return }
            state.pendingManualFill = kind
            if !state.fillState.isPlaying {
                state.fillState = .queued(kind)
            }
        }
    }

    public struct RhythmBoxRuntimeStatus: Equatable, Sendable {
        public let activeGenre: RhythmGenre
        public let activeVariation: RhythmVariation
        public let pendingChange: PendingPatternChange?
        public let fillState: FillState
        public let isInCountIn: Bool
    }

    public func currentRhythmBoxStatus() -> RhythmBoxRuntimeStatus {
        stateLock.withLock { state in
            RhythmBoxRuntimeStatus(
                activeGenre: state.activeRhythmGenre,
                activeVariation: state.activeRhythmVariation,
                pendingChange: state.pendingPatternChange,
                fillState: state.fillState,
                isInCountIn: state.isInCountInBar
            )
        }
    }

    /// F4-08: Drives the REAL `SynthRenderState.renderNextStereoSample()` loop offline without hardware audio output,
    /// enabling true product-path integration testing of `BackingAudioEngine` + `SynthRenderState` + `PolyphonicDemoVoiceBank`.
    public func beginOfflineRender(fromBar: Int = 0, sampleRate: Double = 44100.0) {
        stateLock.withLock { state in
            state.sampleRate = sampleRate
            state.resetTransport(startingBar: fromBar)
            state.isPlaying = true
        }
    }

    public func stopOfflineRender() {
        stateLock.withLock { state in
            state.isPlaying = false
            state.pendingDemoPayload = nil
            state.demoBank.silenceImmediately()
        }
    }

    public struct OfflineRenderChunkResult: Equatable, Sendable {
        public let peakAmplitude: Float
        public let preLimiterPeakAmplitude: Float
        public let hasNaNOrInf: Bool
        public let drumEventsFiredCount: Int
        public let demoActiveAtEnd: Bool
        public let pendingDemoQueuedAtEnd: Bool
        public let currentBarIndex: Int
        public let currentBeatIndex: Int
        public let barBoundariesVisited: [Int]
        public let activeGenreAtEnd: RhythmGenre
        public let activeVariationAtEnd: RhythmVariation
        public let fillStateAtEnd: FillState
        public let pendingPatternAtEnd: PendingPatternChange?
        public let isInCountInAtEnd: Bool
    }

    public func renderOfflineStereoFrames(_ frameCount: Int) -> OfflineRenderChunkResult {
        renderOfflineStereoBuffer(frameCount, captureAudio: false).summary
    }

    /// G6-01 / G6-05: Renders frames through the real `SynthRenderState`, optionally capturing stereo PCM samples for WAV export.
    public func renderOfflineStereoBuffer(
        _ frameCount: Int,
        captureAudio: Bool = true
    ) -> (left: [Float], right: [Float], summary: OfflineRenderChunkResult) {
        stateLock.withLock { state in
            var peak: Float = 0
            var preLimiterPeak: Float = 0
            var hasNaNOrInf = false
            var visitedBars: [Int] = []
            var lastBarSeq = -1
            let startEventCount = state.drumEventsFiredCount
            let count = max(frameCount, 0)
            var leftBuf: [Float] = []
            var rightBuf: [Float] = []
            if captureAudio {
                leftBuf.reserveCapacity(count)
                rightBuf.reserveCapacity(count)
            }
            for _ in 0..<count {
                let willStartNewBar = (state.samplesUntilNextSubdivision <= 0 && state.currentSubdivision == 0)
                let barBefore = state.currentBarIndex
                let (l, r) = state.renderNextStereoSample()
                if willStartNewBar && !state.isInCountInBar && state.barSequenceIndex != lastBarSeq {
                    visitedBars.append(barBefore)
                    lastBarSeq = state.barSequenceIndex
                }
                if !l.isFinite || !r.isFinite || !state.lastPreLimiterPeak.isFinite {
                    hasNaNOrInf = true
                }
                let m = max(abs(l), abs(r))
                if m > peak { peak = m }
                if state.lastPreLimiterPeak > preLimiterPeak { preLimiterPeak = state.lastPreLimiterPeak }
                if captureAudio {
                    leftBuf.append(l)
                    rightBuf.append(r)
                }
            }
            let summary = OfflineRenderChunkResult(
                peakAmplitude: peak,
                preLimiterPeakAmplitude: preLimiterPeak,
                hasNaNOrInf: hasNaNOrInf,
                drumEventsFiredCount: state.drumEventsFiredCount - startEventCount,
                demoActiveAtEnd: state.demoBank.running,
                pendingDemoQueuedAtEnd: state.pendingDemoPayload != nil,
                currentBarIndex: state.currentBarIndex,
                currentBeatIndex: state.currentSubdivision / 4,
                barBoundariesVisited: visitedBars,
                activeGenreAtEnd: state.activeRhythmGenre,
                activeVariationAtEnd: state.activeRhythmVariation,
                fillStateAtEnd: state.fillState,
                pendingPatternAtEnd: state.pendingPatternChange,
                isInCountInAtEnd: state.isInCountInBar
            )
            return (leftBuf, rightBuf, summary)
        }
    }

    /// Diagnostic check ensuring both the synth source node and keyboard sampler remain connected to the audio graph.
    public var isAudioGraphConnected: Bool {
        configureEngineIfNeeded()
        guard let node = sourceNode, let sampler = keyboardSampler, let subMixer = subMixerNode else {
            return false
        }
        let nodeConnected = !engine.outputConnectionPoints(for: node, outputBus: 0).isEmpty
        let samplerConnected = !engine.outputConnectionPoints(for: sampler, outputBus: 0).isEmpty
        let subMixerConnected = !engine.outputConnectionPoints(for: subMixer, outputBus: 0).isEmpty
        return nodeConnected && samplerConnected && subMixerConnected
    }

    private func stopAllSamplerNotes() {
        guard let sampler = keyboardSampler, dlsLoaded else { return }
        for note in UInt8(36)...UInt8(96) {
            sampler.stopNote(note, onChannel: 0)
        }
    }

    private func loadDLSProgramIfNeeded(_ program: UInt8) {
        guard let sampler = keyboardSampler, loadedKeyboardProgram != program else { return }
        guard FileManager.default.fileExists(atPath: Self.dlsSoundBankURL.path) else { return }
        do {
            try sampler.loadSoundBankInstrument(
                at: Self.dlsSoundBankURL,
                program: program,
                bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                bankLSB: UInt8(kAUSampler_DefaultBankLSB)
            )
            loadedKeyboardProgram = program
        } catch {
            dlsLoaded = false
            stateLock.withLock { $0.useFallbackKeyboardSynth = true }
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

        // Sub-mixer to combine stereo sourceNode (drums/bass/click) + DLS keyboardSampler before reverb
        // (AVAudioUnitReverb only has a single input bus, so connecting two sources directly would disconnect the first!)
        let subMixer = AVAudioMixerNode()
        self.subMixerNode = subMixer
        engine.attach(subMixer)

        // Studio room reverb bus (.smallRoom, subtle 16% wet mix)
        let reverb = AVAudioUnitReverb()
        reverb.loadFactoryPreset(.smallRoom)
        reverb.wetDryMix = 16.0
        self.reverbNode = reverb
        engine.attach(reverb)

        // Stereo source node (drums, bass, click, and fallback keyboard synth)
        let lock = self.stateLock
        let node = AVAudioSourceNode(format: renderFormat) { _, _, frameCount, audioBufferList -> OSStatus in
            lock.withLockUnchecked { state in
                let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
                let isStereoSeparate = ablPointer.count >= 2
                let leftPtr = ablPointer[0].mData?.assumingMemoryBound(to: Float.self)
                let rightPtr = isStereoSeparate ? ablPointer[1].mData?.assumingMemoryBound(to: Float.self) : nil
                for frame in 0..<Int(frameCount) {
                    let (l, r) = state.renderNextStereoSample()
                    leftPtr?[frame] = l
                    rightPtr?[frame] = r
                }
            }
            return noErr
        }
        self.sourceNode = node
        engine.attach(node)

        // Attempt to load macOS Apple DLS SoundBank into AVAudioUnitSampler for rich Organ / Rhodes / Piano
        let sampler = AVAudioUnitSampler()
        sampler.pan = -0.22
        engine.attach(sampler)
        self.keyboardSampler = sampler

        let initialTone = stateLock.withLock { state -> KeyboardTone in
            state.sampleRate = sampleRate
            return state.config.keyboardTone
        }

        if FileManager.default.fileExists(atPath: Self.dlsSoundBankURL.path) {
            do {
                try sampler.loadSoundBankInstrument(
                    at: Self.dlsSoundBankURL,
                    program: initialTone.gmProgramNumber,
                    bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                    bankLSB: UInt8(kAUSampler_DefaultBankLSB)
                )
                dlsLoaded = true
                loadedKeyboardProgram = initialTone.gmProgramNumber
            } catch {
                dlsLoaded = false
            }
        }

        stateLock.withLock { [weak self] state in
            state.useFallbackKeyboardSynth = !(self?.dlsLoaded ?? false)
            if self?.dlsLoaded == true {
                state.onKeyboardTrigger = { [weak self] notes, velocity, holdSeconds in
                    DispatchQueue.main.async { [weak self] in
                        guard let self, let sampler = self.keyboardSampler, self.dlsLoaded else { return }
                        for midi in notes {
                            let n = UInt8(min(max(midi, 0), 127))
                            sampler.startNote(n, withVelocity: velocity, onChannel: 0)
                            DispatchQueue.main.asyncAfter(deadline: .now() + holdSeconds) { [weak sampler] in
                                sampler?.stopNote(n, onChannel: 0)
                            }
                        }
                    }
                }
            }
        }

        engine.connect(node, to: subMixer, format: renderFormat)
        engine.connect(sampler, to: subMixer, format: renderFormat)
        engine.connect(subMixer, to: reverb, format: renderFormat)
        engine.connect(reverb, to: mainMixer, format: renderFormat)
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

// MARK: - Independent Target Note Audition Player (Wave C11)

private final class TargetPreviewRenderState: @unchecked Sendable {
    var sampleRate: Double = 44100.0
    var queue: [(midi: Int, durationSamples: Int)] = []
    var currentIndex: Int = 0
    var samplesRemainingInNote: Int = 0
    var phase: Double = 0
    var env: Double = 0
    var freq: Double = 440.0
    var volume: Float = 0.75
    var isBass: Bool = false
    var isPlaying: Bool = false
    let polyBank = PolyphonicDemoVoiceBank()
    var usePolyBank: Bool = false

    func start(notes: [(midi: Int, durationSec: Double)], instrument: Instrument, volume: Float) {
        self.usePolyBank = false
        self.polyBank.silenceImmediately()
        self.volume = min(max(volume, 0.0), 1.0)
        self.isBass = (instrument == .bass)
        self.queue = notes.map { ($0.midi, max(Int($0.durationSec * sampleRate), 800)) }
        self.currentIndex = 0
        self.samplesRemainingInNote = 0
        self.isPlaying = !self.queue.isEmpty
    }

    func startScheduled(events: [ScheduledDemoEvent], bpm: Double, windowBeats: Double, instrument: Instrument, volume: Float) {
        self.isPlaying = false
        self.usePolyBank = true
        self.polyBank.arm(
            events: events,
            bpm: bpm,
            windowBeats: windowBeats,
            instrument: instrument,
            volume: volume,
            sampleRate: sampleRate
        )
    }

    func renderNextSample() -> Float {
        if usePolyBank {
            return polyBank.renderNextSample()
        }
        guard isPlaying else { return 0 }
        if samplesRemainingInNote <= 0 {
            if currentIndex >= queue.count {
                isPlaying = false
                return 0
            }
            let item = queue[currentIndex]
            currentIndex += 1
            freq = 440.0 * pow(2.0, Double(item.midi - 69) / 12.0)
            phase = 0
            env = 1.0
            samplesRemainingInNote = item.durationSamples
        }
        samplesRemainingInNote -= 1

        let twoPi = 2.0 * Double.pi
        phase += twoPi * freq / sampleRate
        if phase > twoPi { phase -= twoPi }

        let wave: Double
        if isBass {
            wave = sin(phase) * 0.75 + sin(phase * 2.0) * 0.25 + sin(phase * 3.0) * 0.08
            env *= 0.99972
        } else {
            wave = sin(phase) * 0.62 + sin(phase * 2.0) * 0.26 + sin(phase * 3.0) * 0.12 + sin(phase * 4.0) * 0.05
            env *= 0.99962
        }
        let fadeOut: Double = samplesRemainingInNote < 350 ? Double(samplesRemainingInNote) / 350.0 : 1.0
        return Float(tanh(wave * env * fadeOut * Double(volume) * 0.55))
    }
}

/// Independent audition engine for reference notes, targets, voice-leading transitions, and guide-tone routes.
/// Never interrupts or resets `BackingAudioEngine` transport position.
public final class TargetNotePreviewPlayer: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private let stateLock = OSAllocatedUnfairLock(initialState: TargetPreviewRenderState())
    private var sourceNode: AVAudioSourceNode?
    private var isConfigured = false

    public private(set) var lastPlayedMidiEvents: [Int] = []

    public init() {}

    deinit {
        stop()
    }

    public func play(midiNotes: [(midi: Int, durationSec: Double)], instrument: Instrument, volume: Float) {
        guard !midiNotes.isEmpty else { return }
        configureIfNeeded()
        // Immediately replace queue so rapid clicks never cause overlapping double playback (Wave C16)
        lastPlayedMidiEvents = midiNotes.map(\.midi)
        stateLock.withLock { state in
            state.start(notes: midiNotes, instrument: instrument, volume: volume)
        }
        if !engine.isRunning {
            try? engine.start()
        }
    }

    /// Deterministic offline audio renderer for frequency, order, volume, and stop-decay verification (Wave C16).
    public static func renderOfflineSamples(
        midiNotes: [(midi: Int, durationSec: Double)],
        instrument: Instrument,
        volume: Float,
        sampleRate: Double = 44100.0
    ) -> [Float] {
        let state = TargetPreviewRenderState()
        state.sampleRate = sampleRate
        state.start(notes: midiNotes, instrument: instrument, volume: volume)
        let totalSamples = midiNotes.reduce(0) { $0 + max(Int($1.durationSec * sampleRate), 800) }
        var out: [Float] = []
        out.reserveCapacity(totalSamples)
        for _ in 0..<totalSamples {
            out.append(state.renderNextSample())
        }
        return out
    }

    /// FIX-01 & FIX-04: Plays event-based rhythm/polyphonic sequences with exact onset beats and leading rests.
    public func playScheduled(
        events: [ScheduledDemoEvent],
        bpm: Double,
        windowBeats: Double,
        instrument: Instrument,
        volume: Float
    ) {
        guard !events.isEmpty else { return }
        configureIfNeeded()
        lastPlayedMidiEvents = events.flatMap(\.midiNotes)
        stateLock.withLock { state in
            state.startScheduled(events: events, bpm: bpm, windowBeats: windowBeats, instrument: instrument, volume: volume)
        }
        if !engine.isRunning {
            try? engine.start()
        }
    }

    public func setVolume(_ volume: Float) {
        stateLock.withLock { state in
            state.volume = min(max(volume, 0.0), 1.0)
        }
    }

    public func stop() {
        stateLock.withLock {
            $0.isPlaying = false
            $0.usePolyBank = false
            $0.polyBank.silenceImmediately()
        }
        if engine.isRunning {
            engine.pause()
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

        stateLock.withLock { $0.sampleRate = sampleRate }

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
