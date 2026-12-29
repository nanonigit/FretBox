import Foundation

// MARK: - Wave G (G01–G14): FretBox Original Rhythm Box Engine
// 100% original patterns & synthesis parameters; shares BackingAudioEngine's single audio clock (zero extra timers).

public enum RhythmGenre: String, CaseIterable, Codable, Sendable, Identifiable {
    case eightBeat
    case sixteenBeat
    case rock
    case bluesRnB
    case funk
    case jazz
    case latin
    case shuffle

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .eightBeat: return "8 Beat"
        case .sixteenBeat: return "16 Beat"
        case .rock: return "Rock"
        case .bluesRnB: return "Blues / R&B"
        case .funk: return "Funk"
        case .jazz: return "Jazz"
        case .latin: return "Latin"
        case .shuffle: return "Shuffle"
        }
    }

    public var shortName: String {
        switch self {
        case .eightBeat: return "8Beat"
        case .sixteenBeat: return "16Beat"
        case .rock: return "Rock"
        case .bluesRnB: return "Blues"
        case .funk: return "Funk"
        case .jazz: return "Jazz"
        case .latin: return "Latin"
        case .shuffle: return "Shuffle"
        }
    }
}

public enum RhythmVariation: String, CaseIterable, Codable, Sendable, Identifiable {
    case a = "A"
    case b = "B"
    case c = "C"

    public var id: String { rawValue }
    public var label: String { rawValue }
}

public enum DrumInstrument: String, CaseIterable, Codable, Sendable {
    case kick
    case snare
    case ghostSnare
    case rimClick
    case closedHat
    case openHat
    case ride
    case highTom
    case midTom
    case floorTom
    case crash
}

public struct DrumEvent: Equatable, Codable, Sendable {
    public let positionBeats: Double   // 0.0 ..< 4.0 within a 4/4 bar
    public let instrument: DrumInstrument
    public let velocity: Double        // 0.05 ... 1.0
    public let accent: Bool
    public let durationBeats: Double
    public let microtimingMs: Double   // e.g. +12ms laid-back snare

    public init(
        positionBeats: Double,
        instrument: DrumInstrument,
        velocity: Double,
        accent: Bool = false,
        durationBeats: Double = 0.25,
        microtimingMs: Double = 0.0
    ) {
        self.positionBeats = max(0.0, min(positionBeats, 3.999))
        self.instrument = instrument
        self.velocity = min(max(velocity, 0.05), 1.0)
        self.accent = accent
        self.durationBeats = max(0.05, durationBeats)
        self.microtimingMs = min(max(microtimingMs, -20.0), 25.0)
    }
}

public enum FillKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case fill1
    case fill2

    public var id: String { rawValue }
    public var displayName: String {
        switch self {
        case .fill1: return "Fill 1"
        case .fill2: return "Fill 2"
        }
    }
}

public enum FillState: Equatable, Sendable {
    case idle
    case queued(FillKind)
    case playing(FillKind)
    case completed

    public var isQueued: Bool {
        if case .queued = self { return true }
        return false
    }

    public var isPlaying: Bool {
        if case .playing = self { return true }
        return false
    }
}

public enum AutoFillMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case off
    case every4Bars
    case every8Bars
    case every12Bars
    case every16Bars
    case lastBarOfProgression
    case lastBarOfLoop

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off: return "OFF"
        case .every4Bars: return "4小節ごと"
        case .every8Bars: return "8小節ごと"
        case .every12Bars: return "12小節ごと"
        case .every16Bars: return "16小節ごと"
        case .lastBarOfProgression: return "進行の最終小節"
        case .lastBarOfLoop: return "ループ最終小節"
        }
    }

    /// Evaluates whether an auto-fill should fire on the given bar (suppressed if a manual fill is already active/queued).
    public func shouldTriggerFill(
        barSequenceIndex: Int,
        currentBarIndex: Int,
        totalBars: Int,
        loopBarRange: ClosedRange<Int>?
    ) -> Bool {
        switch self {
        case .off:
            return false
        case .every4Bars:
            return (barSequenceIndex % 4) == 3
        case .every8Bars:
            return (barSequenceIndex % 8) == 7
        case .every12Bars:
            return (barSequenceIndex % 12) == 11
        case .every16Bars:
            return (barSequenceIndex % 16) == 15
        case .lastBarOfProgression:
            return totalBars > 0 && currentBarIndex == (totalBars - 1)
        case .lastBarOfLoop:
            if let r = loopBarRange {
                return currentBarIndex == min(r.upperBound, max(0, totalBars - 1))
            }
            return totalBars > 0 && currentBarIndex == (totalBars - 1)
        }
    }
}

public enum SwingPreset: String, CaseIterable, Codable, Sendable, Identifiable {
    case straight
    case lightSwing
    case shuffle
    case strongSwing

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .straight: return "Straight"
        case .lightSwing: return "Light"
        case .shuffle: return "Shuffle"
        case .strongSwing: return "Strong"
        }
    }

    /// Continuous swing ratio `0.0` (50/50 even) -> `0.67` (67/33 triplet shuffle) -> `0.85` (72/28 strong).
    public var amount: Double {
        switch self {
        case .straight: return 0.0
        case .lightSwing: return 0.33
        case .shuffle: return 0.67
        case .strongSwing: return 0.85
        }
    }

    /// Exact 8th-note offbeat delay within a 1.0-beat unit (preserves exact 1-beat & 4-beat bar length!).
    /// Never double-swings patterns that are already triplet-native (`isTripletNative == true`).
    public static func swungBeatPosition(rawBeat: Double, swingAmount: Double, isTripletNative: Bool) -> Double {
        guard !isTripletNative else { return rawBeat }
        let clampedSwing = min(max(swingAmount, 0.0), 1.0)
        guard clampedSwing > 0.001 else { return rawBeat }

        let beatFloor = floor(rawBeat)
        let frac = rawBeat - beatFloor
        // Map 0.5 (8th offbeat) smoothly from 0.50 -> 0.50 + 0.25 * clampedSwing (at 0.67 -> 0.6675 = triplet 2/3!)
        let maxShift = 0.25 * clampedSwing
        if abs(frac - 0.5) < 0.02 {
            return beatFloor + 0.5 + maxShift
        }
        // Subtle 16th-note swing on 0.25 / 0.75
        if abs(frac - 0.25) < 0.02 {
            return beatFloor + 0.25 + maxShift * 0.35
        }
        if abs(frac - 0.75) < 0.02 {
            return beatFloor + 0.75 + maxShift * 0.55
        }
        return rawBeat
    }
}

public enum AccompanimentMixPreset: String, CaseIterable, Codable, Sendable, Identifiable {
    case drumsOnly
    case drumsAndBass
    case fullBand
    case drumsAndKeyboard
    case metronome
    case custom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .drumsOnly: return "Drums Only"
        case .drumsAndBass: return "Drums + Bass"
        case .fullBand: return "Full Band"
        case .drumsAndKeyboard: return "Drums + Keys"
        case .metronome: return "Metronome"
        case .custom: return "Custom"
        }
    }
}

public enum CountInMode: Int, CaseIterable, Codable, Sendable, Identifiable {
    case off = 0
    case oneBar = 1
    case twoBars = 2

    public var id: Int { rawValue }

    public var displayName: String {
        switch self {
        case .off: return "OFF"
        case .oneBar: return "1小節"
        case .twoBars: return "2小節"
        }
    }
}

public struct PendingPatternChange: Equatable, Codable, Sendable {
    public let genre: RhythmGenre
    public let variation: RhythmVariation
    public let patternID: String

    public init(genre: RhythmGenre, variation: RhythmVariation, patternID: String) {
        self.genre = genre
        self.variation = variation
        self.patternID = patternID
    }
}

public struct RhythmBoxConfig: Equatable, Codable, Sendable {
    public var isEnabled: Bool = false
    public var genre: RhythmGenre = .eightBeat
    public var variation: RhythmVariation = .a
    public var swingAmount: Double = 0.0
    public var autoFillMode: AutoFillMode = .every4Bars
    public var mixPreset: AccompanimentMixPreset = .fullBand
    public var countInMode: CountInMode = .off

    public var activePatternID: String {
        "\(genre.rawValue)-\(variation.rawValue)"
    }

    public init(
        isEnabled: Bool = false,
        genre: RhythmGenre = .eightBeat,
        variation: RhythmVariation = .a,
        swingAmount: Double = 0.0,
        autoFillMode: AutoFillMode = .every4Bars,
        mixPreset: AccompanimentMixPreset = .fullBand,
        countInMode: CountInMode = .off
    ) {
        self.isEnabled = isEnabled
        self.genre = genre
        self.variation = variation
        self.swingAmount = min(max(swingAmount, 0.0), 1.0)
        self.autoFillMode = autoFillMode
        self.mixPreset = mixPreset
        self.countInMode = countInMode
    }
}

public struct RhythmPattern: Identifiable, Equatable, Sendable {
    public let id: String
    public let genre: RhythmGenre
    public let variation: RhythmVariation
    public let name: String
    public let shortDescription: String
    public let isTripletNative: Bool
    public let recommendedSwing: Double
    public let recommendedBPM: Int
    public let events: [DrumEvent]
    public let fill1: [DrumEvent] // Short natural 2-beat phrasing (beats 2.0..<4.0)
    public let fill2: [DrumEvent] // Emphatic 4-beat build-up fill (beats 0.0..<4.0)

    /// Returns beat-adjusted events for a bar (either groove, Fill 1 merged with first half, or Fill 2).
    public func resolvedBarEvents(fill: FillKind?, swingAmount: Double) -> [DrumEvent] {
        let raw: [DrumEvent]
        switch fill {
        case .none:
            raw = events
        case .some(.fill1):
            // Keep beats 0.0..<2.0 of the main groove + Fill 1 on beats 2.0..<4.0 for musical continuity
            let firstHalf = events.filter { $0.positionBeats < 2.0 }
            raw = firstHalf + fill1
        case .some(.fill2):
            raw = fill2
        }
        return raw.map { ev in
            let adj = SwingPreset.swungBeatPosition(
                rawBeat: ev.positionBeats,
                swingAmount: swingAmount,
                isTripletNative: isTripletNative
            )
            return DrumEvent(
                positionBeats: adj,
                instrument: ev.instrument,
                velocity: ev.velocity,
                accent: ev.accent,
                durationBeats: ev.durationBeats,
                microtimingMs: ev.microtimingMs
            )
        }.sorted { $0.positionBeats < $1.positionBeats }
    }
}

// MARK: - G08: Monotonic Tap Tempo Estimator (Outlier Rejection + Auto Reset + 40..300 BPM)

public struct TapTempoEstimator: Equatable, Sendable {
    private var tapTimes: [Double] = []
    public let resetTimeoutSeconds: Double = 2.5
    public let maxHistoryCount: Int = 8

    public init() {}

    public mutating func reset() {
        tapTimes.removeAll()
    }

    /// Registers a monotonic tap timestamp (`ProcessInfo.processInfo.systemUptime`) and returns stabilized BPM (40...300).
    @discardableResult
    public mutating func registerTap(atMonotonicSeconds now: Double = ProcessInfo.processInfo.systemUptime) -> Int? {
        if let last = tapTimes.last, (now - last) > resetTimeoutSeconds || now <= last {
            tapTimes.removeAll()
        }
        tapTimes.append(now)
        if tapTimes.count > maxHistoryCount {
            tapTimes.removeFirst(tapTimes.count - maxHistoryCount)
        }
        guard tapTimes.count >= 2 else { return nil }

        var intervals: [Double] = []
        for i in 1..<tapTimes.count {
            let dt = tapTimes[i] - tapTimes[i - 1]
            if dt >= 0.15 && dt <= 2.0 {
                intervals.append(dt)
            }
        }
        guard !intervals.isEmpty else { return nil }

        // Median-based outlier rejection (> 45% deviation from median discarded)
        let sorted = intervals.sorted()
        let median = sorted[sorted.count / 2]
        let filtered = intervals.filter { abs($0 - median) <= median * 0.45 }
        let usable = filtered.isEmpty ? [median] : filtered
        let avgInterval = usable.reduce(0.0, +) / Double(usable.count)
        let rawBPM = 60.0 / max(avgInterval, 0.001)
        return min(max(Int(rawBPM.rounded()), 40), 300)
    }
}

// MARK: - G03: Original 8-Genre × 3-Variation Pattern Library (24 Patterns + 48 Fills)

public enum RhythmPatternLibrary {
    /// Helper to build 16th-step grid events cleanly (`step` in 0...15 -> `Double(step) * 0.25`).
    private static func s(_ step: Int, _ inst: DrumInstrument, _ vel: Double, accent: Bool = false, ms: Double = 0) -> DrumEvent {
        DrumEvent(positionBeats: Double(step) * 0.25, instrument: inst, velocity: vel, accent: accent, microtimingMs: ms)
    }

    /// Helper to build 12-step triplet grid events cleanly (`step` in 0...11 -> `Double(step) / 3.0`).
    private static func t(_ step: Int, _ inst: DrumInstrument, _ vel: Double, accent: Bool = false, ms: Double = 0) -> DrumEvent {
        DrumEvent(positionBeats: Double(step) / 3.0, instrument: inst, velocity: vel, accent: accent, microtimingMs: ms)
    }

    /// Full 8-genre × 3-variation = 24 original patterns & 48 rhythmically unique fills (zero duplicates).
    public static let allPatterns: [RhythmPattern] = [
        // 1. 8 BEAT (A: Classic Pop, B: Syncopated Kick, C: Ride Drive)
        RhythmPattern(
            id: "eightBeat-A", genre: .eightBeat, variation: .a, name: "8 Beat Standard", shortDescription: "王道8ビート",
            isTripletNative: false, recommendedSwing: 0.0, recommendedBPM: 108,
            events: [
                s(0, .kick, 0.95, accent: true), s(0, .closedHat, 0.62),
                s(2, .closedHat, 0.40),
                s(4, .snare, 0.88, accent: true), s(4, .closedHat, 0.58),
                s(6, .closedHat, 0.40),
                s(8, .kick, 0.88), s(8, .closedHat, 0.60),
                s(10, .closedHat, 0.42),
                s(12, .snare, 0.90, accent: true), s(12, .closedHat, 0.58),
                s(14, .closedHat, 0.42)
            ],
            fill1: [
                s(8, .snare, 0.88, accent: true), s(10, .highTom, 0.80),
                s(12, .midTom, 0.84), s(14, .floorTom, 0.90, accent: true), s(15, .floorTom, 0.80)
            ],
            fill2: [
                s(0, .kick, 0.94, accent: true), s(0, .closedHat, 0.62),
                s(2, .snare, 0.72), s(4, .snare, 0.90, accent: true),
                s(6, .kick, 0.82), s(8, .highTom, 0.84), s(10, .midTom, 0.86),
                s(12, .snare, 0.92, accent: true), s(13, .midTom, 0.82),
                s(14, .floorTom, 0.92), s(15, .kick, 0.94, accent: true)
            ]
        ),
        RhythmPattern(
            id: "eightBeat-B", genre: .eightBeat, variation: .b, name: "8 Beat Syncopated", shortDescription: "シンコペキック",
            isTripletNative: false, recommendedSwing: 0.0, recommendedBPM: 112,
            events: [
                s(0, .kick, 0.95, accent: true), s(0, .closedHat, 0.62),
                s(2, .closedHat, 0.42),
                s(4, .snare, 0.88, accent: true), s(4, .closedHat, 0.58),
                s(6, .kick, 0.78), s(6, .closedHat, 0.42),
                s(8, .closedHat, 0.60),
                s(10, .kick, 0.86), s(10, .closedHat, 0.44),
                s(12, .snare, 0.90, accent: true), s(12, .closedHat, 0.58),
                s(14, .closedHat, 0.42)
            ],
            fill1: [
                s(8, .kick, 0.84), s(9, .snare, 0.80), s(10, .snare, 0.86, accent: true),
                s(12, .highTom, 0.84), s(14, .midTom, 0.86), s(15, .floorTom, 0.92, accent: true)
            ],
            fill2: [
                s(0, .kick, 0.94, accent: true), s(2, .closedHat, 0.48), s(3, .kick, 0.80),
                s(4, .snare, 0.90, accent: true), s(6, .openHat, 0.64), s(8, .snare, 0.84),
                s(9, .highTom, 0.78), s(10, .kick, 0.84), s(11, .midTom, 0.82),
                s(12, .snare, 0.92, accent: true), s(14, .floorTom, 0.90), s(15, .snare, 0.88)
            ]
        ),
        RhythmPattern(
            id: "eightBeat-C", genre: .eightBeat, variation: .c, name: "8 Beat Ride Drive", shortDescription: "ライド推進",
            isTripletNative: false, recommendedSwing: 0.0, recommendedBPM: 116,
            events: [
                s(0, .kick, 0.96, accent: true), s(0, .ride, 0.64),
                s(2, .ride, 0.42),
                s(4, .snare, 0.90, accent: true), s(4, .ride, 0.60),
                s(6, .ride, 0.42),
                s(8, .kick, 0.88), s(8, .ride, 0.62),
                s(10, .kick, 0.80), s(10, .ride, 0.44),
                s(12, .snare, 0.92, accent: true), s(12, .ride, 0.60),
                s(14, .openHat, 0.52)
            ],
            fill1: [
                s(8, .ride, 0.64), s(8, .snare, 0.86), s(10, .snare, 0.82),
                s(12, .highTom, 0.84), s(13, .midTom, 0.82), s(14, .floorTom, 0.92, accent: true)
            ],
            fill2: [
                s(0, .kick, 0.96, accent: true), s(0, .ride, 0.66), s(2, .ride, 0.46),
                s(4, .snare, 0.92, accent: true), s(6, .kick, 0.84), s(7, .snare, 0.78),
                s(8, .highTom, 0.86), s(10, .highTom, 0.80), s(11, .midTom, 0.84),
                s(12, .midTom, 0.86), s(13, .floorTom, 0.88), s(14, .floorTom, 0.92), s(15, .openHat, 0.68)
            ]
        ),

        // 2. 16 BEAT (A: Crisp 16th Hat, B: Ghost-Note Pocket, C: Modern Pop Sync)
        RhythmPattern(
            id: "sixteenBeat-A", genre: .sixteenBeat, variation: .a, name: "16 Beat Straight", shortDescription: "タイト16分",
            isTripletNative: false, recommendedSwing: 0.0, recommendedBPM: 96,
            events: (0..<16).map { s($0, .closedHat, ($0 % 4 == 0) ? 0.58 : (($0 % 2 == 0) ? 0.40 : 0.24)) } + [
                s(0, .kick, 0.94, accent: true), s(4, .snare, 0.88, accent: true),
                s(7, .kick, 0.74), s(10, .kick, 0.84), s(12, .snare, 0.90, accent: true)
            ],
            fill1: [
                s(8, .snare, 0.84), s(9, .ghostSnare, 0.40), s(10, .highTom, 0.80),
                s(12, .midTom, 0.84), s(14, .floorTom, 0.88), s(15, .kick, 0.86)
            ],
            fill2: [
                s(0, .kick, 0.94, accent: true), s(1, .closedHat, 0.30), s(2, .closedHat, 0.42),
                s(4, .snare, 0.88, accent: true), s(5, .ghostSnare, 0.36), s(6, .kick, 0.78), s(7, .snare, 0.74),
                s(8, .highTom, 0.82), s(9, .snare, 0.72), s(10, .midTom, 0.84), s(11, .kick, 0.80),
                s(12, .snare, 0.92, accent: true), s(13, .floorTom, 0.84), s(14, .floorTom, 0.90), s(15, .kick, 0.88)
            ]
        ),
        RhythmPattern(
            id: "sixteenBeat-B", genre: .sixteenBeat, variation: .b, name: "16 Beat Ghost Groove", shortDescription: "ゴースト主体",
            isTripletNative: false, recommendedSwing: 0.15, recommendedBPM: 92,
            events: (0..<16).map { s($0, .closedHat, ($0 % 4 == 0) ? 0.54 : 0.26) } + [
                s(0, .kick, 0.94, accent: true), s(3, .kick, 0.76),
                s(4, .snare, 0.86, accent: true), s(7, .ghostSnare, 0.34),
                s(9, .ghostSnare, 0.32), s(10, .kick, 0.84),
                s(12, .snare, 0.88, accent: true), s(15, .ghostSnare, 0.36)
            ],
            fill1: [
                s(8, .ghostSnare, 0.42), s(9, .ghostSnare, 0.36), s(10, .snare, 0.86, accent: true),
                s(12, .highTom, 0.82), s(13, .midTom, 0.80), s(14, .floorTom, 0.88)
            ],
            fill2: [
                s(0, .kick, 0.92, accent: true), s(2, .ghostSnare, 0.36), s(3, .kick, 0.78),
                s(4, .snare, 0.88, accent: true), s(6, .ghostSnare, 0.38), s(7, .ghostSnare, 0.34),
                s(8, .kick, 0.84), s(9, .highTom, 0.78), s(10, .ghostSnare, 0.40), s(11, .midTom, 0.82),
                s(12, .snare, 0.90, accent: true), s(14, .kick, 0.84), s(15, .floorTom, 0.90)
            ]
        ),
        RhythmPattern(
            id: "sixteenBeat-C", genre: .sixteenBeat, variation: .c, name: "16 Beat Open Accent", shortDescription: "オープンHH跳ね",
            isTripletNative: false, recommendedSwing: 0.0, recommendedBPM: 100,
            events: [
                s(0, .kick, 0.95, accent: true), s(0, .closedHat, 0.58), s(1, .closedHat, 0.26), s(2, .openHat, 0.54),
                s(4, .snare, 0.88, accent: true), s(4, .closedHat, 0.54), s(5, .closedHat, 0.26), s(6, .closedHat, 0.38), s(7, .kick, 0.76),
                s(8, .closedHat, 0.54), s(9, .ghostSnare, 0.34), s(10, .kick, 0.86), s(10, .openHat, 0.54),
                s(12, .snare, 0.90, accent: true), s(12, .closedHat, 0.54), s(14, .kick, 0.76), s(15, .closedHat, 0.28)
            ],
            fill1: [
                s(8, .openHat, 0.62), s(10, .snare, 0.86, accent: true), s(11, .kick, 0.80),
                s(12, .midTom, 0.84), s(13, .highTom, 0.80), s(14, .floorTom, 0.90), s(15, .openHat, 0.64)
            ],
            fill2: [
                s(0, .kick, 0.95, accent: true), s(2, .openHat, 0.58), s(4, .snare, 0.90, accent: true),
                s(6, .openHat, 0.58), s(7, .kick, 0.80), s(8, .snare, 0.82), s(9, .snare, 0.76),
                s(10, .openHat, 0.62), s(11, .highTom, 0.82), s(12, .midTom, 0.86),
                s(13, .floorTom, 0.86), s(14, .kick, 0.88), s(15, .snare, 0.92, accent: true)
            ]
        ),

        // 3. ROCK (A: Driving 8th, B: Heavy Half-Time, C: Arena Tom Beat)
        RhythmPattern(
            id: "rock-A", genre: .rock, variation: .a, name: "Rock Drive", shortDescription: "推進8ビート",
            isTripletNative: false, recommendedSwing: 0.0, recommendedBPM: 124,
            events: [
                s(0, .kick, 1.0, accent: true), s(0, .closedHat, 0.72),
                s(2, .closedHat, 0.52),
                s(4, .snare, 0.96, accent: true), s(4, .closedHat, 0.68),
                s(6, .kick, 0.84), s(6, .closedHat, 0.52),
                s(8, .kick, 0.92), s(8, .closedHat, 0.70),
                s(10, .closedHat, 0.54),
                s(12, .snare, 0.98, accent: true), s(12, .closedHat, 0.68),
                s(14, .openHat, 0.64)
            ],
            fill1: [
                s(8, .snare, 0.94, accent: true), s(9, .snare, 0.76), s(10, .highTom, 0.88),
                s(12, .midTom, 0.90), s(14, .floorTom, 0.96, accent: true)
            ],
            fill2: [
                s(0, .kick, 1.0, accent: true), s(0, .openHat, 0.66), s(2, .snare, 0.84),
                s(4, .snare, 0.96, accent: true), s(5, .kick, 0.86), s(6, .snare, 0.88),
                s(8, .highTom, 0.90), s(9, .highTom, 0.80), s(10, .midTom, 0.92), s(11, .midTom, 0.82),
                s(12, .floorTom, 0.94), s(13, .floorTom, 0.86), s(14, .snare, 0.98, accent: true), s(15, .kick, 0.96)
            ]
        ),
        RhythmPattern(
            id: "rock-B", genre: .rock, variation: .b, name: "Rock Half-Time", shortDescription: "ヘヴィ・ハーフ",
            isTripletNative: false, recommendedSwing: 0.0, recommendedBPM: 132,
            events: [
                s(0, .kick, 1.0, accent: true), s(0, .openHat, 0.66),
                s(4, .closedHat, 0.60), s(6, .kick, 0.86),
                s(8, .snare, 1.0, accent: true), s(8, .openHat, 0.68),
                s(12, .closedHat, 0.60), s(14, .kick, 0.88)
            ],
            fill1: [
                s(8, .snare, 0.98, accent: true), s(10, .kick, 0.90),
                s(11, .kick, 0.84), s(12, .highTom, 0.90), s(14, .floorTom, 0.98, accent: true)
            ],
            fill2: [
                s(0, .kick, 1.0, accent: true), s(3, .kick, 0.86), s(4, .floorTom, 0.88),
                s(6, .kick, 0.90), s(8, .snare, 1.0, accent: true), s(9, .kick, 0.86),
                s(10, .snare, 0.94), s(12, .midTom, 0.92), s(13, .floorTom, 0.92),
                s(14, .kick, 0.94), s(15, .snare, 0.98, accent: true)
            ]
        ),
        RhythmPattern(
            id: "rock-C", genre: .rock, variation: .c, name: "Rock Floor Tom", shortDescription: "フロアタム連打",
            isTripletNative: false, recommendedSwing: 0.0, recommendedBPM: 120,
            events: [
                s(0, .kick, 0.98, accent: true), s(0, .floorTom, 0.72),
                s(2, .floorTom, 0.56),
                s(4, .snare, 0.96, accent: true), s(4, .floorTom, 0.68),
                s(6, .floorTom, 0.56),
                s(8, .kick, 0.92), s(8, .floorTom, 0.70),
                s(10, .kick, 0.84), s(10, .floorTom, 0.58),
                s(12, .snare, 0.98, accent: true), s(12, .floorTom, 0.68),
                s(14, .floorTom, 0.60)
            ],
            fill1: [
                s(8, .floorTom, 0.88), s(9, .midTom, 0.82), s(10, .floorTom, 0.90),
                s(12, .snare, 0.96, accent: true), s(14, .snare, 0.94), s(15, .floorTom, 0.96)
            ],
            fill2: [
                s(0, .kick, 0.98, accent: true), s(0, .floorTom, 0.84), s(2, .floorTom, 0.76),
                s(4, .snare, 0.96, accent: true), s(6, .midTom, 0.84), s(7, .floorTom, 0.82),
                s(8, .snare, 0.94), s(9, .floorTom, 0.84), s(10, .highTom, 0.88),
                s(11, .midTom, 0.86), s(12, .floorTom, 0.92), s(14, .snare, 0.96, accent: true), s(15, .floorTom, 0.96)
            ]
        ),

        // 4. BLUES / R&B (A: Classic Shuffle Blues, B: Laid-Back Neo-Soul R&B, C: Slow 12/8 Blues Feel)
        RhythmPattern(
            id: "bluesRnB-A", genre: .bluesRnB, variation: .a, name: "Blues Shuffle", shortDescription: "定番シャッフル",
            isTripletNative: true, recommendedSwing: 0.67, recommendedBPM: 98,
            events: [
                t(0, .kick, 0.94, accent: true), t(0, .ride, 0.62),
                t(2, .ride, 0.44),
                t(3, .snare, 0.88, accent: true), t(3, .ride, 0.58),
                t(5, .ride, 0.44),
                t(6, .kick, 0.88), t(6, .ride, 0.60),
                t(8, .kick, 0.72), t(8, .ride, 0.44),
                t(9, .snare, 0.90, accent: true), t(9, .ride, 0.58),
                t(11, .ride, 0.46)
            ],
            fill1: [
                t(6, .snare, 0.86, accent: true), t(8, .highTom, 0.80),
                t(9, .midTom, 0.84), t(10, .midTom, 0.74), t(11, .floorTom, 0.90, accent: true)
            ],
            fill2: [
                t(0, .kick, 0.94, accent: true), t(2, .snare, 0.70), t(3, .snare, 0.88, accent: true),
                t(5, .kick, 0.78), t(6, .snare, 0.86), t(7, .highTom, 0.78), t(8, .midTom, 0.84),
                t(9, .snare, 0.92, accent: true), t(10, .floorTom, 0.86), t(11, .kick, 0.90, accent: true)
            ]
        ),
        RhythmPattern(
            id: "bluesRnB-B", genre: .bluesRnB, variation: .b, name: "Neo-Soul Laid-Back", shortDescription: "後ノリR&B",
            isTripletNative: false, recommendedSwing: 0.28, recommendedBPM: 82,
            events: [
                s(0, .kick, 0.92, accent: true), s(0, .closedHat, 0.48),
                s(2, .closedHat, 0.34),
                s(4, .snare, 0.82, accent: true, ms: 12.0), s(4, .closedHat, 0.46),
                s(6, .closedHat, 0.32), s(7, .kick, 0.74),
                s(8, .closedHat, 0.48), s(10, .kick, 0.84), s(10, .closedHat, 0.36),
                s(12, .snare, 0.84, accent: true, ms: 12.0), s(12, .closedHat, 0.46),
                s(14, .openHat, 0.44)
            ],
            fill1: [
                s(8, .ghostSnare, 0.42), s(10, .snare, 0.78, ms: 10),
                s(12, .highTom, 0.74), s(14, .floorTom, 0.82)
            ],
            fill2: [
                s(0, .kick, 0.90, accent: true), s(2, .closedHat, 0.38), s(4, .rimClick, 0.74, ms: 10),
                s(6, .ghostSnare, 0.36), s(7, .kick, 0.76), s(8, .ghostSnare, 0.42),
                s(10, .snare, 0.82, accent: true, ms: 12), s(11, .ghostSnare, 0.38),
                s(12, .midTom, 0.78), s(14, .floorTom, 0.84), s(15, .openHat, 0.52)
            ]
        ),
        RhythmPattern(
            id: "bluesRnB-C", genre: .bluesRnB, variation: .c, name: "Slow Blues 12/8", shortDescription: "スロー12/8",
            isTripletNative: true, recommendedSwing: 0.67, recommendedBPM: 72,
            events: (0..<12).map { t($0, .ride, ($0 % 3 == 0) ? 0.56 : 0.34) } + [
                t(0, .kick, 0.92, accent: true), t(3, .snare, 0.84, accent: true),
                t(6, .kick, 0.84), t(8, .kick, 0.70), t(9, .snare, 0.88, accent: true)
            ],
            fill1: [
                t(6, .snare, 0.78), t(7, .ghostSnare, 0.42), t(8, .snare, 0.84),
                t(9, .highTom, 0.80), t(10, .midTom, 0.82), t(11, .floorTom, 0.88, accent: true)
            ],
            fill2: [
                t(0, .kick, 0.90, accent: true), t(1, .ride, 0.38), t(2, .ride, 0.40),
                t(3, .snare, 0.86, accent: true), t(4, .ghostSnare, 0.36), t(5, .snare, 0.74),
                t(6, .highTom, 0.82), t(7, .highTom, 0.72), t(8, .midTom, 0.84),
                t(9, .midTom, 0.82), t(10, .floorTom, 0.86), t(11, .floorTom, 0.92, accent: true)
            ]
        ),

        // 5. FUNK (A: Pocket 16th, B: Syncopated Slap Groove, C: Breakbeat Ghost)
        RhythmPattern(
            id: "funk-A", genre: .funk, variation: .a, name: "Funk Pocket", shortDescription: "ポケット16分",
            isTripletNative: false, recommendedSwing: 0.12, recommendedBPM: 104,
            events: (0..<16).map { s($0, .closedHat, ($0 % 4 == 0) ? 0.56 : (($0 % 2 == 0) ? 0.38 : 0.24)) } + [
                s(0, .kick, 0.96, accent: true), s(4, .snare, 0.90, accent: true),
                s(7, .ghostSnare, 0.36), s(9, .ghostSnare, 0.34),
                s(10, .kick, 0.88), s(12, .snare, 0.92, accent: true),
                s(14, .openHat, 0.56)
            ],
            fill1: [
                s(8, .ghostSnare, 0.44), s(10, .snare, 0.88), s(11, .kick, 0.82),
                s(12, .highTom, 0.86), s(14, .floorTom, 0.92)
            ],
            fill2: [
                s(0, .kick, 0.96, accent: true), s(2, .openHat, 0.56), s(3, .ghostSnare, 0.38),
                s(4, .snare, 0.92, accent: true), s(6, .kick, 0.82), s(7, .ghostSnare, 0.40),
                s(8, .snare, 0.88), s(10, .kick, 0.86), s(11, .highTom, 0.84),
                s(12, .snare, 0.94, accent: true), s(13, .midTom, 0.84), s(14, .openHat, 0.62), s(15, .kick, 0.90)
            ]
        ),
        RhythmPattern(
            id: "funk-B", genre: .funk, variation: .b, name: "Funk Syncopated", shortDescription: "シンコペ・スラップ",
            isTripletNative: false, recommendedSwing: 0.08, recommendedBPM: 108,
            events: [
                s(0, .kick, 0.96, accent: true), s(0, .closedHat, 0.58),
                s(2, .closedHat, 0.40), s(3, .kick, 0.82),
                s(4, .snare, 0.92, accent: true), s(4, .closedHat, 0.54),
                s(6, .openHat, 0.54), s(7, .ghostSnare, 0.36),
                s(8, .closedHat, 0.54), s(10, .kick, 0.88), s(11, .kick, 0.80),
                s(12, .snare, 0.92, accent: true), s(14, .ghostSnare, 0.42), s(15, .closedHat, 0.34)
            ],
            fill1: [
                s(8, .kick, 0.86), s(9, .ghostSnare, 0.40), s(10, .openHat, 0.60),
                s(11, .snare, 0.86), s(12, .kick, 0.84), s(13, .snare, 0.90, accent: true), s(15, .floorTom, 0.90)
            ],
            fill2: [
                s(0, .kick, 0.96, accent: true), s(3, .kick, 0.84), s(4, .snare, 0.92, accent: true),
                s(6, .snare, 0.80), s(7, .openHat, 0.58), s(9, .kick, 0.84), s(10, .snare, 0.88),
                s(11, .kick, 0.82), s(12, .highTom, 0.86), s(13, .midTom, 0.86),
                s(14, .snare, 0.94, accent: true), s(15, .openHat, 0.64)
            ]
        ),
        RhythmPattern(
            id: "funk-C", genre: .funk, variation: .c, name: "Funk Ghost Break", shortDescription: "ブレイクビート",
            isTripletNative: false, recommendedSwing: 0.16, recommendedBPM: 100,
            events: [
                s(0, .kick, 0.96, accent: true), s(0, .closedHat, 0.56),
                s(2, .kick, 0.82), s(2, .closedHat, 0.40),
                s(4, .snare, 0.92, accent: true), s(6, .closedHat, 0.42),
                s(7, .ghostSnare, 0.38), s(9, .ghostSnare, 0.38),
                s(10, .kick, 0.88), s(12, .snare, 0.90, accent: true),
                s(14, .kick, 0.80), s(15, .ghostSnare, 0.40)
            ],
            fill1: [
                s(8, .snare, 0.86), s(10, .kick, 0.82), s(12, .snare, 0.92),
                s(13, .midTom, 0.84), s(14, .floorTom, 0.92)
            ],
            fill2: [
                s(0, .kick, 0.96, accent: true), s(2, .kick, 0.84), s(4, .snare, 0.92, accent: true),
                s(5, .ghostSnare, 0.38), s(7, .snare, 0.84), s(8, .kick, 0.86), s(9, .ghostSnare, 0.42),
                s(10, .snare, 0.90), s(11, .ghostSnare, 0.42), s(12, .snare, 0.94, accent: true),
                s(13, .kick, 0.86), s(14, .midTom, 0.88), s(15, .floorTom, 0.92)
            ]
        ),

        // 6. JAZZ (A: Classic Ride Swing, B: Comping Snare, C: Up-Tempo Bebop Ride)
        RhythmPattern(
            id: "jazz-A", genre: .jazz, variation: .a, name: "Jazz Swing Ride", shortDescription: "定番ライド",
            isTripletNative: true, recommendedSwing: 0.67, recommendedBPM: 132,
            events: [
                t(0, .ride, 0.68, accent: true), t(0, .kick, 0.42),
                t(3, .ride, 0.64), t(3, .closedHat, 0.54, accent: true),
                t(5, .ride, 0.50),
                t(6, .ride, 0.66),
                t(9, .ride, 0.64), t(9, .closedHat, 0.54, accent: true),
                t(11, .ride, 0.50)
            ],
            fill1: [
                t(6, .ride, 0.60), t(7, .snare, 0.72), t(8, .snare, 0.78),
                t(9, .closedHat, 0.54), t(10, .highTom, 0.76), t(11, .kick, 0.72)
            ],
            fill2: [
                t(0, .ride, 0.68, accent: true), t(2, .snare, 0.68), t(3, .closedHat, 0.56),
                t(4, .snare, 0.74), t(5, .kick, 0.66), t(6, .highTom, 0.78),
                t(8, .snare, 0.82), t(9, .closedHat, 0.56), t(9, .midTom, 0.78),
                t(11, .floorTom, 0.82, accent: true)
            ]
        ),
        RhythmPattern(
            id: "jazz-B", genre: .jazz, variation: .b, name: "Jazz Comping", shortDescription: "スネア対話",
            isTripletNative: true, recommendedSwing: 0.67, recommendedBPM: 124,
            events: [
                t(0, .ride, 0.66, accent: true), t(2, .snare, 0.46),
                t(3, .ride, 0.62), t(3, .closedHat, 0.54, accent: true),
                t(5, .ride, 0.50), t(5, .kick, 0.48),
                t(6, .ride, 0.66), t(8, .snare, 0.52),
                t(9, .ride, 0.62), t(9, .closedHat, 0.54, accent: true),
                t(11, .ride, 0.50)
            ],
            fill1: [
                t(6, .snare, 0.76), t(8, .kick, 0.68), t(9, .closedHat, 0.54),
                t(9, .snare, 0.80, accent: true), t(10, .midTom, 0.76), t(11, .snare, 0.82)
            ],
            fill2: [
                t(0, .ride, 0.66, accent: true), t(2, .rimClick, 0.68), t(3, .closedHat, 0.54),
                t(5, .snare, 0.78), t(6, .kick, 0.70), t(7, .snare, 0.74), t(8, .highTom, 0.78),
                t(9, .closedHat, 0.56), t(10, .snare, 0.82), t(11, .kick, 0.78)
            ]
        ),
        RhythmPattern(
            id: "jazz-C", genre: .jazz, variation: .c, name: "Jazz Bebop Up", shortDescription: "アップビバップ",
            isTripletNative: true, recommendedSwing: 0.60, recommendedBPM: 168,
            events: [
                t(0, .ride, 0.72, accent: true), t(0, .kick, 0.44),
                t(3, .ride, 0.68), t(3, .closedHat, 0.58, accent: true),
                t(5, .ride, 0.54), t(5, .snare, 0.54),
                t(6, .ride, 0.70), t(6, .kick, 0.42),
                t(9, .ride, 0.68), t(9, .closedHat, 0.58, accent: true),
                t(11, .ride, 0.56), t(11, .kick, 0.50)
            ],
            fill1: [
                t(6, .highTom, 0.80), t(7, .snare, 0.74), t(8, .kick, 0.72),
                t(9, .snare, 0.84, accent: true), t(11, .openHat, 0.66)
            ],
            fill2: [
                t(0, .ride, 0.72, accent: true), t(1, .snare, 0.70), t(2, .kick, 0.68),
                t(3, .closedHat, 0.58), t(3, .highTom, 0.80), t(5, .snare, 0.82),
                t(6, .midTom, 0.82), t(8, .kick, 0.76), t(9, .closedHat, 0.58),
                t(9, .floorTom, 0.84), t(10, .snare, 0.82), t(11, .openHat, 0.70)
            ]
        ),

        // 7. LATIN (A: Bossa Clave 3-2, B: Samba Groove, C: Latin Jazz Ride)
        RhythmPattern(
            id: "latin-A", genre: .latin, variation: .a, name: "Bossa Nova 3-2", shortDescription: "ボサ3-2クラーベ",
            isTripletNative: false, recommendedSwing: 0.0, recommendedBPM: 122,
            events: (0..<16).map { s($0, .closedHat, ($0 % 2 == 0) ? 0.34 : 0.22) } + [
                s(0, .kick, 0.86, accent: true), s(0, .rimClick, 0.72),
                s(3, .rimClick, 0.68), s(6, .kick, 0.76), s(6, .rimClick, 0.70),
                s(8, .kick, 0.84), s(10, .rimClick, 0.70), s(14, .kick, 0.76), s(14, .rimClick, 0.66)
            ],
            fill1: [
                s(8, .rimClick, 0.74), s(10, .highTom, 0.74),
                s(12, .midTom, 0.78), s(14, .floorTom, 0.82)
            ],
            fill2: [
                s(0, .kick, 0.86, accent: true), s(0, .rimClick, 0.74), s(3, .rimClick, 0.70),
                s(6, .highTom, 0.76), s(8, .kick, 0.82), s(9, .rimClick, 0.72),
                s(10, .midTom, 0.78), s(12, .highTom, 0.80), s(14, .floorTom, 0.84), s(15, .rimClick, 0.76)
            ]
        ),
        RhythmPattern(
            id: "latin-B", genre: .latin, variation: .b, name: "Samba Pulse", shortDescription: "サンバ・パルス",
            isTripletNative: false, recommendedSwing: 0.0, recommendedBPM: 136,
            events: (0..<16).map { s($0, .closedHat, ($0 % 4 == 2) ? 0.48 : 0.26) } + [
                s(0, .kick, 0.88, accent: true), s(3, .kick, 0.74), s(4, .kick, 0.84),
                s(7, .kick, 0.74), s(8, .kick, 0.88), s(11, .kick, 0.74), s(12, .kick, 0.84),
                s(2, .rimClick, 0.72), s(6, .rimClick, 0.70), s(10, .rimClick, 0.72), s(14, .rimClick, 0.70)
            ],
            fill1: [
                s(8, .highTom, 0.78), s(10, .midTom, 0.80),
                s(12, .snare, 0.84), s(14, .floorTom, 0.88)
            ],
            fill2: [
                s(0, .kick, 0.88, accent: true), s(2, .rimClick, 0.74), s(3, .kick, 0.76),
                s(4, .highTom, 0.80), s(6, .snare, 0.82), s(7, .kick, 0.78),
                s(8, .midTom, 0.82), s(10, .snare, 0.84), s(11, .kick, 0.80),
                s(12, .highTom, 0.84), s(13, .midTom, 0.84), s(14, .floorTom, 0.88), s(15, .kick, 0.86)
            ]
        ),
        RhythmPattern(
            id: "latin-C", genre: .latin, variation: .c, name: "Latin Jazz Ride", shortDescription: "ラテン・ライド",
            isTripletNative: false, recommendedSwing: 0.0, recommendedBPM: 128,
            events: [
                s(0, .ride, 0.62, accent: true), s(0, .kick, 0.82),
                s(2, .ride, 0.44), s(3, .rimClick, 0.70),
                s(4, .ride, 0.56), s(6, .kick, 0.78), s(6, .ride, 0.46),
                s(8, .ride, 0.60), s(10, .rimClick, 0.72), s(10, .ride, 0.46),
                s(12, .ride, 0.56), s(14, .kick, 0.78), s(14, .rimClick, 0.68)
            ],
            fill1: [
                s(8, .ride, 0.62), s(9, .rimClick, 0.74), s(11, .highTom, 0.80),
                s(12, .midTom, 0.82), s(14, .snare, 0.86, accent: true)
            ],
            fill2: [
                s(0, .ride, 0.64, accent: true), s(0, .kick, 0.84), s(3, .rimClick, 0.74),
                s(4, .highTom, 0.78), s(6, .rimClick, 0.72), s(7, .midTom, 0.80),
                s(8, .ride, 0.62), s(10, .highTom, 0.82), s(11, .snare, 0.82),
                s(12, .midTom, 0.84), s(13, .floorTom, 0.86), s(15, .kick, 0.88)
            ]
        ),

        // 8. SHUFFLE (A: Texas Shuffle, B: Half-Time Shuffle, C: Boogie Shuffle)
        RhythmPattern(
            id: "shuffle-A", genre: .shuffle, variation: .a, name: "Texas Shuffle", shortDescription: "テキサス・跳ね",
            isTripletNative: true, recommendedSwing: 0.67, recommendedBPM: 118,
            events: [
                t(0, .kick, 0.96, accent: true), t(0, .closedHat, 0.64),
                t(2, .closedHat, 0.48),
                t(3, .snare, 0.92, accent: true), t(3, .closedHat, 0.62),
                t(5, .closedHat, 0.48),
                t(6, .kick, 0.90), t(6, .closedHat, 0.64),
                t(8, .closedHat, 0.48),
                t(9, .snare, 0.94, accent: true), t(9, .closedHat, 0.62),
                t(11, .closedHat, 0.50)
            ],
            fill1: [
                t(6, .snare, 0.92, accent: true), t(7, .snare, 0.76), t(8, .snare, 0.86),
                t(9, .highTom, 0.86), t(11, .floorTom, 0.94, accent: true)
            ],
            fill2: [
                t(0, .kick, 0.96, accent: true), t(2, .closedHat, 0.52), t(3, .snare, 0.92, accent: true),
                t(5, .snare, 0.80), t(6, .kick, 0.88), t(7, .snare, 0.82), t(8, .highTom, 0.86),
                t(9, .midTom, 0.88), t(10, .floorTom, 0.90), t(11, .snare, 0.94, accent: true)
            ]
        ),
        RhythmPattern(
            id: "shuffle-B", genre: .shuffle, variation: .b, name: "Half-Time Shuffle", shortDescription: "ハーフ・ゴースト",
            isTripletNative: true, recommendedSwing: 0.67, recommendedBPM: 126,
            events: [
                t(0, .kick, 0.96, accent: true), t(0, .closedHat, 0.62),
                t(1, .ghostSnare, 0.34), t(2, .closedHat, 0.48),
                t(3, .closedHat, 0.58), t(4, .ghostSnare, 0.34), t(5, .kick, 0.78),
                t(6, .snare, 0.94, accent: true), t(6, .closedHat, 0.62),
                t(7, .ghostSnare, 0.32), t(8, .closedHat, 0.48),
                t(9, .closedHat, 0.58), t(10, .ghostSnare, 0.34), t(11, .kick, 0.80)
            ],
            fill1: [
                t(6, .snare, 0.94, accent: true), t(7, .ghostSnare, 0.38), t(8, .kick, 0.82),
                t(9, .midTom, 0.86), t(10, .ghostSnare, 0.38), t(11, .floorTom, 0.92, accent: true)
            ],
            fill2: [
                t(0, .kick, 0.96, accent: true), t(1, .ghostSnare, 0.36), t(2, .closedHat, 0.50),
                t(3, .openHat, 0.62), t(4, .ghostSnare, 0.38), t(5, .kick, 0.82),
                t(6, .snare, 0.94, accent: true), t(8, .highTom, 0.84), t(9, .midTom, 0.86),
                t(10, .kick, 0.84), t(11, .floorTom, 0.94, accent: true)
            ]
        ),
        RhythmPattern(
            id: "shuffle-C", genre: .shuffle, variation: .c, name: "Boogie Shuffle", shortDescription: "ブギー・ドライヴ",
            isTripletNative: true, recommendedSwing: 0.67, recommendedBPM: 134,
            events: [
                t(0, .kick, 0.94, accent: true), t(0, .ride, 0.66),
                t(2, .kick, 0.76), t(2, .ride, 0.50),
                t(3, .snare, 0.92, accent: true), t(3, .ride, 0.62),
                t(5, .ride, 0.50),
                t(6, .kick, 0.92), t(6, .ride, 0.66),
                t(8, .kick, 0.78), t(8, .ride, 0.50),
                t(9, .snare, 0.94, accent: true), t(9, .ride, 0.62),
                t(11, .ride, 0.52)
            ],
            fill1: [
                t(6, .kick, 0.90), t(7, .highTom, 0.84), t(8, .kick, 0.84),
                t(9, .snare, 0.94, accent: true), t(10, .floorTom, 0.88), t(11, .kick, 0.90)
            ],
            fill2: [
                t(0, .kick, 0.94, accent: true), t(2, .kick, 0.80), t(3, .snare, 0.92, accent: true),
                t(5, .kick, 0.82), t(6, .highTom, 0.86), t(8, .midTom, 0.88),
                t(9, .floorTom, 0.90), t(10, .kick, 0.86), t(11, .snare, 0.94, accent: true)
            ]
        )
    ]

    public static func pattern(genre: RhythmGenre, variation: RhythmVariation) -> RhythmPattern {
        allPatterns.first { $0.genre == genre && $0.variation == variation } ?? allPatterns[0]
    }

    public static func pattern(id: String) -> RhythmPattern {
        allPatterns.first { $0.id == id } ?? allPatterns[0]
    }

    public static func patterns(for genre: RhythmGenre) -> [RhythmPattern] {
        allPatterns.filter { $0.genre == genre }
    }

    // MARK: - G6-05: Automated Pattern & Fill Duplication Audit

    public struct DuplicationAuditReport: Codable, Equatable, Sendable {
        public let registeredBasePatterns: Int
        public let registeredFill1: Int
        public let registeredFill2: Int
        public let registeredTotalFills: Int
        public let baseExactDuplicateCount: Int
        public let baseVelocityOnlyDuplicateCount: Int
        public let baseUniqueRhythmicStructureCount: Int
        public let fillExactDuplicateCount: Int
        public let fillVelocityOnlyDuplicateCount: Int
        public let fillUniqueRhythmicStructureCount: Int
        public let duplicatePairs: [String]
    }

    private static func structureSignature(of events: [DrumEvent]) -> String {
        events
            .sorted { ($0.positionBeats, $0.instrument.rawValue) < ($1.positionBeats, $1.instrument.rawValue) }
            .map { String(format: "%.3f:%@", $0.positionBeats, $0.instrument.rawValue) }
            .joined(separator: "|")
    }

    private static func exactSignature(of events: [DrumEvent]) -> String {
        events
            .sorted { ($0.positionBeats, $0.instrument.rawValue, $0.velocity) < ($1.positionBeats, $1.instrument.rawValue, $1.velocity) }
            .map { String(format: "%.3f:%@:%.2f:%d:%.1f", $0.positionBeats, $0.instrument.rawValue, $0.velocity, $0.accent ? 1 : 0, $0.microtimingMs) }
            .joined(separator: "|")
    }

    /// Audits all 24 base patterns and 48 fills, separating exact duplicates, velocity-only duplicates, and unique rhythmic structures.
    public static func auditDuplication() -> DuplicationAuditReport {
        var baseExactSeen: [String: String] = [:]
        var baseStructSeen: [String: String] = [:]
        var baseExactDups = 0
        var baseVelOnlyDups = 0
        var duplicatePairs: [String] = []

        for p in allPatterns {
            let exact = exactSignature(of: p.events)
            let structure = structureSignature(of: p.events)
            if let prev = baseExactSeen[exact] {
                baseExactDups += 1
                duplicatePairs.append("base-exact: \(prev) == \(p.id)")
            } else {
                baseExactSeen[exact] = p.id
                if let prev = baseStructSeen[structure] {
                    baseVelOnlyDups += 1
                    duplicatePairs.append("base-velocity-only: \(prev) == \(p.id)")
                } else {
                    baseStructSeen[structure] = p.id
                }
            }
        }

        var fillExactSeen: [String: String] = [:]
        var fillStructSeen: [String: String] = [:]
        var fillExactDups = 0
        var fillVelOnlyDups = 0

        for p in allPatterns {
            for (label, evs) in [("\(p.id)-fill1", p.fill1), ("\(p.id)-fill2", p.fill2)] {
                let exact = exactSignature(of: evs)
                let structure = structureSignature(of: evs)
                if let prev = fillExactSeen[exact] {
                    fillExactDups += 1
                    duplicatePairs.append("fill-exact: \(prev) == \(label)")
                } else {
                    fillExactSeen[exact] = label
                    if let prev = fillStructSeen[structure] {
                        fillVelOnlyDups += 1
                        duplicatePairs.append("fill-velocity-only: \(prev) == \(label)")
                    } else {
                        fillStructSeen[structure] = label
                    }
                }
            }
        }

        return DuplicationAuditReport(
            registeredBasePatterns: allPatterns.count,
            registeredFill1: allPatterns.count,
            registeredFill2: allPatterns.count,
            registeredTotalFills: allPatterns.count * 2,
            baseExactDuplicateCount: baseExactDups,
            baseVelocityOnlyDuplicateCount: baseVelOnlyDups,
            baseUniqueRhythmicStructureCount: baseStructSeen.count,
            fillExactDuplicateCount: fillExactDups,
            fillVelocityOnlyDuplicateCount: fillVelOnlyDups,
            fillUniqueRhythmicStructureCount: fillStructSeen.count,
            duplicatePairs: duplicatePairs
        )
    }
}

// MARK: - G6-05: Lightweight 16-bit Stereo PCM WAV Writer for Audition Samples

public enum PCM16WavWriter {
    public static func encodeStereoWAV(left: [Float], right: [Float], sampleRate: Int = 44100) -> Data {
        let frameCount = min(left.count, right.count)
        let numChannels: UInt16 = 2
        let bitsPerSample: UInt16 = 16
        let byteRate = UInt32(sampleRate) * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let blockAlign = numChannels * (bitsPerSample / 8)
        let dataSize = UInt32(frameCount) * UInt32(blockAlign)
        let chunkSize = 36 + dataSize

        var data = Data(capacity: 44 + Int(dataSize))
        func appendLE<T: FixedWidthInteger>(_ v: T) {
            var le = v.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }

        data.append(contentsOf: "RIFF".utf8)
        appendLE(chunkSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16))
        appendLE(UInt16(1)) // PCM
        appendLE(numChannels)
        appendLE(UInt32(sampleRate))
        appendLE(byteRate)
        appendLE(blockAlign)
        appendLE(bitsPerSample)
        data.append(contentsOf: "data".utf8)
        appendLE(dataSize)

        for i in 0..<frameCount {
            let lClamped = max(-1.0, min(1.0, left[i]))
            let rClamped = max(-1.0, min(1.0, right[i]))
            appendLE(Int16((lClamped * 32767.0).rounded()))
            appendLE(Int16((rClamped * 32767.0).rounded()))
        }
        return data
    }
}
