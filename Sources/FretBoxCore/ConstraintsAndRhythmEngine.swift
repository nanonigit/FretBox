import Foundation

// MARK: - Wave D05: Constrained Improvisation Engine (13 Constraints + Conflict Detection)

public enum ImprovConstraint: String, CaseIterable, Codable, Sendable, Identifiable {
    case oneNoteOnly
    case twoNotesOnly
    case threeNotesOnly
    case noRoot
    case chordTonesOnly
    case guideTonesOnly
    case singleString
    case selectedStrings
    case fretRange
    case sameRhythmDifferentNotes
    case sameNotesDifferentRhythm
    case oneBarPlayOneBarRest
    case targetLanding

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .oneNoteOnly: return "1音限定"
        case .twoNotesOnly: return "2音限定"
        case .threeNotesOnly: return "3音限定"
        case .noRoot: return "ルート禁止"
        case .chordTonesOnly: return "コードトーンのみ"
        case .guideTonesOnly: return "3度・7度のみ"
        case .singleString: return "1弦限定"
        case .selectedStrings: return "指定弦限定"
        case .fretRange: return "指定フレット範囲"
        case .sameRhythmDifferentNotes: return "同リズムで音変更"
        case .sameNotesDifferentRhythm: return "同音でリズム変更"
        case .oneBarPlayOneBarRest: return "1小節演奏・1小節休憩"
        case .targetLanding: return "指定ターゲット着地"
        }
    }
}

public struct ConstraintEvaluationResult: Equatable, Sendable {
    public let allowedPositions: Set<FretPosition>
    public let allowedPitchClasses: Set<PitchClass>
    public let isEmptyConflict: Bool
    public let conflictReason: String?
    public let activeSummary: String
}

public enum ConstraintEvaluator {
    /// Evaluates any combination of `ImprovConstraint`s against the active scale, chord, instrument, and position boxes.
    /// Explicitly reports `isEmptyConflict` and a clear Japanese reason when constraints yield zero playable notes.
    public static func evaluate(
        constraints: Set<ImprovConstraint>,
        allowedStrings: Set<Int>,
        fretRange: ClosedRange<Int>,
        scalePitchClasses: Set<PitchClass>,
        activeBar: ChordBar,
        instrument: Instrument
    ) -> ConstraintEvaluationResult {
        guard !constraints.isEmpty else {
            return ConstraintEvaluationResult(
                allowedPositions: [],
                allowedPitchClasses: scalePitchClasses,
                isEmptyConflict: false,
                conflictReason: nil,
                activeSummary: ""
            )
        }

        let chordTones = activeBar.quality.exactChordTones(root: activeBar.root)
        let chordPCs = Set(chordTones.map(\.pitchClass))
        let guidePCs = Set(chordTones.filter { $0.role == .third || $0.role == .seventh }.map(\.pitchClass))

        // Start from scale + chord tones if chordTonesOnly/guideTonesOnly is active
        var candidatePCs = scalePitchClasses
        if constraints.contains(.chordTonesOnly) {
            candidatePCs = chordPCs
        }
        if constraints.contains(.guideTonesOnly) {
            candidatePCs = candidatePCs.intersection(guidePCs)
        }
        if constraints.contains(.noRoot) {
            candidatePCs.remove(activeBar.root)
        }

        // Note count limits (1 / 2 / 3 notes, ordered deterministically by interval from chord root)
        let orderedPCs = candidatePCs.sorted {
            activeBar.root.interval(to: $0) < activeBar.root.interval(to: $1)
        }
        if constraints.contains(.oneNoteOnly) {
            candidatePCs = Set(orderedPCs.prefix(1))
        } else if constraints.contains(.twoNotesOnly) {
            candidatePCs = Set(orderedPCs.prefix(2))
        } else if constraints.contains(.threeNotesOnly) {
            candidatePCs = Set(orderedPCs.prefix(3))
        }

        // String filter
        var validStrings = Set(0..<instrument.stringCount)
        if constraints.contains(.singleString) {
            let chosen = allowedStrings.sorted().first ?? 0
            validStrings = validStrings.intersection([chosen])
        } else if constraints.contains(.selectedStrings) {
            validStrings = validStrings.intersection(allowedStrings)
        }

        // Fret range filter
        let validFrets: ClosedRange<Int> = constraints.contains(.fretRange) ? fretRange : 0...22

        var positions: Set<FretPosition> = []
        for s in validStrings {
            for f in validFrets where f >= 0 && f <= 22 {
                let pos = FretPosition(stringIndex: s, fret: f, instrument: instrument)
                if candidatePCs.contains(pos.pitchClass) {
                    positions.insert(pos)
                }
            }
        }

        let isConflict = positions.isEmpty
        var reason: String? = nil
        if isConflict {
            if validStrings.isEmpty {
                reason = "有効な弦が選択されていないため候補音が0件です。弦を選択するか「指定弦限定」を解除してください。"
            } else if candidatePCs.isEmpty {
                reason = "音程制約の組合せ（例：3度・7度のみ＋6thの7度不在、またはルート禁止との衝突）により候補音が0件です。制約を1つ解除してください。"
            } else {
                reason = "指定フレット範囲（\(validFrets.lowerBound)〜\(validFrets.upperBound)F）と弦制約の組合せに該当音がありません。範囲を広げるか制約を解除してください。"
            }
        }

        let summary = constraints.map(\.displayName).sorted().joined(separator: " + ")
        return ConstraintEvaluationResult(
            allowedPositions: positions,
            allowedPitchClasses: candidatePCs,
            isEmptyConflict: isConflict,
            conflictReason: reason,
            activeSummary: summary
        )
    }
}

// MARK: - Wave D06 / FIX-04: Event-Based Rhythm Training Library (8 Core Rhythmic Exercises)

public struct ScheduledRhythmEvent: Equatable, Sendable {
    public let onsetBeat: Double
    public let durationBeats: Double
    public let isRest: Bool
    public let midiNotes: [Int]
    public let velocity: Float
    public let accent: Bool

    public init(
        onsetBeat: Double,
        durationBeats: Double,
        isRest: Bool,
        midiNotes: [Int],
        velocity: Float,
        accent: Bool
    ) {
        self.onsetBeat = onsetBeat
        self.durationBeats = durationBeats
        self.isRest = isRest
        self.midiNotes = midiNotes
        self.velocity = velocity
        self.accent = accent
    }
}

public enum RhythmExerciseKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case quarterNotes
    case eighthNotes
    case triplets
    case sixteenthNotes
    case offbeats
    case syncopation
    case withRests
    case swingFeel

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .quarterNotes: return "四分音符"
        case .eighthNotes: return "八分音符"
        case .triplets: return "三連符"
        case .sixteenthNotes: return "十六分音符"
        case .offbeats: return "裏拍"
        case .syncopation: return "シンコペーション"
        case .withRests: return "休符を含む演奏"
        case .swingFeel: return "スウィング"
        }
    }

    public var recommendedGroove: GrooveFeel {
        switch self {
        case .swingFeel, .triplets: return .shuffle
        default: return .straight
        }
    }

    /// 16-slot visual grid for 1 bar of 4/4 (or 12-slot for triplets) — `"●"` = play, `"·"` = rest.
    public var visualGrid: [String] {
        switch self {
        case .quarterNotes:   return ["●", "·", "·", "·", "●", "·", "·", "·", "●", "·", "·", "·", "●", "·", "·", "·"]
        case .eighthNotes:    return ["●", "·", "●", "·", "●", "·", "●", "·", "●", "·", "●", "·", "●", "·", "●", "·"]
        case .triplets:       return ["●", "●", "●", "●", "●", "●", "●", "●", "●", "●", "●", "●"]
        case .sixteenthNotes: return Array(repeating: "●", count: 16)
        case .offbeats:       return ["·", "·", "●", "·", "·", "·", "●", "·", "·", "·", "●", "·", "·", "·", "●", "·"]
        case .syncopation:    return ["●", "·", "·", "●", "·", "·", "●", "·", "·", "●", "·", "·", "●", "·", "●", "·"]
        case .withRests:      return ["●", "·", "●", "·", "●", "·", "·", "·", "·", "·", "●", "·", "●", "·", "·", "·"]
        case .swingFeel:      return ["●", "·", "●", "●", "·", "●", "●", "·", "●", "●", "·", "●"]
        }
    }

    public var hitDurationsBeats: [Double] {
        scheduledEvents(rootMidi: 60).filter { !$0.isRest }.map(\.durationBeats)
    }

    /// FIX-04: Exact event-based rhythm representation with onsetBeat, durationBeats, isRest, midiNotes, velocity, accent.
    /// Every non-rest onset matches `visualGrid` 1-to-1, and leading rests (e.g. offbeats 0.0..0.5) are preserved verbatim.
    public func scheduledEvents(rootMidi: Int) -> [ScheduledRhythmEvent] {
        switch self {
        case .quarterNotes:
            return (0..<4).map { i in
                ScheduledRhythmEvent(
                    onsetBeat: Double(i),
                    durationBeats: 0.85,
                    isRest: false,
                    midiNotes: [rootMidi],
                    velocity: i == 0 ? 0.95 : 0.78,
                    accent: i == 0
                )
            }
        case .eighthNotes:
            return (0..<8).map { i in
                ScheduledRhythmEvent(
                    onsetBeat: Double(i) * 0.5,
                    durationBeats: 0.42,
                    isRest: false,
                    midiNotes: [rootMidi],
                    velocity: i % 2 == 0 ? 0.88 : 0.72,
                    accent: i == 0
                )
            }
        case .triplets:
            return (0..<12).map { i in
                ScheduledRhythmEvent(
                    onsetBeat: Double(i) / 3.0,
                    durationBeats: 0.28,
                    isRest: false,
                    midiNotes: [rootMidi],
                    velocity: i % 3 == 0 ? 0.90 : 0.70,
                    accent: i % 3 == 0
                )
            }
        case .sixteenthNotes:
            return (0..<16).map { i in
                ScheduledRhythmEvent(
                    onsetBeat: Double(i) * 0.25,
                    durationBeats: 0.20,
                    isRest: false,
                    midiNotes: [rootMidi],
                    velocity: i % 4 == 0 ? 0.90 : 0.68,
                    accent: i % 4 == 0
                )
            }
        case .offbeats:
            // Leading rest 0.0..<0.5 (silent downbeat!), hits at exact 0.5, 1.5, 2.5, 3.5 beats
            var evs: [ScheduledRhythmEvent] = []
            for i in 0..<4 {
                evs.append(ScheduledRhythmEvent(onsetBeat: Double(i), durationBeats: 0.5, isRest: true, midiNotes: [], velocity: 0, accent: false))
                evs.append(ScheduledRhythmEvent(onsetBeat: Double(i) + 0.5, durationBeats: 0.42, isRest: false, midiNotes: [rootMidi], velocity: 0.88, accent: true))
            }
            return evs
        case .syncopation:
            // Matches visualGrid slots [0, 3, 6, 9, 12, 14] * 0.25
            let slots: [(Double, Double, Bool)] = [
                (0.0, 0.65, true), (0.75, 0.65, true), (1.5, 0.65, false),
                (2.25, 0.65, true), (3.0, 0.42, false), (3.5, 0.42, true)
            ]
            return slots.map { onset, dur, acc in
                ScheduledRhythmEvent(onsetBeat: onset, durationBeats: dur, isRest: false, midiNotes: [rootMidi], velocity: acc ? 0.90 : 0.74, accent: acc)
            }
        case .withRests:
            // Matches visualGrid slots [0, 2, 4] then explicit rest [1.5..2.5] then [10, 12]
            return [
                ScheduledRhythmEvent(onsetBeat: 0.0, durationBeats: 0.42, isRest: false, midiNotes: [rootMidi], velocity: 0.90, accent: true),
                ScheduledRhythmEvent(onsetBeat: 0.5, durationBeats: 0.42, isRest: false, midiNotes: [rootMidi], velocity: 0.76, accent: false),
                ScheduledRhythmEvent(onsetBeat: 1.0, durationBeats: 0.45, isRest: false, midiNotes: [rootMidi], velocity: 0.84, accent: false),
                ScheduledRhythmEvent(onsetBeat: 1.5, durationBeats: 1.0, isRest: true, midiNotes: [], velocity: 0, accent: false),
                ScheduledRhythmEvent(onsetBeat: 2.5, durationBeats: 0.42, isRest: false, midiNotes: [rootMidi], velocity: 0.86, accent: true),
                ScheduledRhythmEvent(onsetBeat: 3.0, durationBeats: 0.45, isRest: false, midiNotes: [rootMidi], velocity: 0.80, accent: false),
                ScheduledRhythmEvent(onsetBeat: 3.5, durationBeats: 0.5, isRest: true, midiNotes: [], velocity: 0, accent: false)
            ]
        case .swingFeel:
            // Exact 2:1 triplet swing onsets: 0, 2/3, 1, 5/3, 2, 8/3, 3, 11/3
            var evs: [ScheduledRhythmEvent] = []
            for beat in 0..<4 {
                let b = Double(beat)
                evs.append(ScheduledRhythmEvent(onsetBeat: b, durationBeats: 0.58, isRest: false, midiNotes: [rootMidi], velocity: 0.78, accent: false))
                evs.append(ScheduledRhythmEvent(onsetBeat: b + 2.0 / 3.0, durationBeats: 0.28, isRest: false, midiNotes: [rootMidi], velocity: 0.90, accent: true))
            }
            return evs
        }
    }

    public var guideText: String {
        switch self {
        case .quarterNotes: return "各拍の頭に太く安定して音を置き、タイムの芯を作りましょう。"
        case .eighthNotes: return "表拍と裏拍を均等に刻み、粒の揃った8分音符を意識しましょう。"
        case .triplets: return "1拍を3等分（タ・タ・タ）で均等に歌うシャッフル／ブルースの基本です。"
        case .sixteenthNotes: return "1拍4音のタイトな16ビート。手首の力を抜いて均一に弾きましょう。"
        case .offbeats: return "1・2・3・4拍の頭を休んで「＆（裏拍）」だけを狙うタイム感強化です。"
        case .syncopation: return "拍をまたぐ食いのリズムで、ファンク／R&Bらしいうねりを作りましょう。"
        case .withRests: return "2拍目後半〜3拍目頭を意図的に休むことでフレーズに呼吸が生まれます。"
        case .swingFeel: return "2:1のハネ比（チッ・チキ）で裏拍に軽くアクセントを乗せましょう。"
        }
    }
}
