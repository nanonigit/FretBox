import Foundation

// MARK: - Target Timing & Display Modes (Wave C02 / C07)

public enum TargetTimingMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case always
    case twoBeatsBefore
    case oneBeatBefore
    case hidden

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .always: return "常時"
        case .twoBeatsBefore: return "2拍前"
        case .oneBeatBefore: return "1拍前"
        case .hidden: return "非表示"
        }
    }

    /// Driven strictly by BackingAudioEngine's currentBeatIndex (0...3), never a UI timer.
    public func isVisible(beatIndex: Int, isPlaying: Bool) -> Bool {
        switch self {
        case .always: return true
        case .hidden: return false
        case .twoBeatsBefore:
            guard isPlaying, beatIndex >= 0 else { return true }
            return beatIndex >= 2
        case .oneBeatBefore:
            guard isPlaying, beatIndex >= 0 else { return true }
            return beatIndex >= 3
        }
    }
}

public enum PathDisplayMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case targetOnly
    case recommendedPath
    case multipleCandidates
    case hidden

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .targetOnly: return "ターゲットのみ"
        case .recommendedPath: return "推奨経路"
        case .multipleCandidates: return "複数候補"
        case .hidden: return "非表示"
        }
    }
}

// MARK: - Target Selection Rules (Wave C03 — 8 modes)

public enum TargetSelectionRule: String, CaseIterable, Codable, Sendable, Identifiable {
    case root
    case third
    case fifth
    case seventh
    case guideTones
    case commonTone
    case nearestChordTone
    case voiceLeading

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .root: return "Root"
        case .third: return "3rd"
        case .fifth: return "5th"
        case .seventh: return "7th"
        case .guideTones: return "3rd + 7th"
        case .commonTone: return "共通音"
        case .nearestChordTone: return "最近接コードトーン"
        case .voiceLeading: return "Voice Leading"
        }
    }
}

// MARK: - Exact Chord Degree Resolution (No Fabricated Degrees)

public struct ChordToneInfo: Equatable, Hashable, Sendable {
    public let pitchClass: PitchClass
    public let interval: Int        // 0...11 from chord root
    public let degreeLabel: String  // "R", "♭3", "3", "♭5", "5", "6", "𝄫7", "♭7", "7"
    public let role: DegreeRole

    public enum DegreeRole: String, Equatable, Hashable, Sendable {
        case root, third, fifth, sixth, seventh
    }

    public init(pitchClass: PitchClass, interval: Int, degreeLabel: String, role: DegreeRole) {
        self.pitchClass = pitchClass
        self.interval = interval
        self.degreeLabel = degreeLabel
        self.role = role
    }
}

public extension ChordQuality {
    /// Returns exact chord tones with musically accurate degree labels.
    /// Notably: `sixth` has `.sixth` (6th) and NO `.seventh`; `dim7` has `𝄫7` (interval 9, `.seventh`);
    /// `m7b5` has `♭5` (interval 6, `.fifth`).
    func exactChordTones(root: PitchClass) -> [ChordToneInfo] {
        switch self {
        case .maj7:
            return [
                ChordToneInfo(pitchClass: root, interval: 0, degreeLabel: "R", role: .root),
                ChordToneInfo(pitchClass: root.transposed(by: 4), interval: 4, degreeLabel: "3", role: .third),
                ChordToneInfo(pitchClass: root.transposed(by: 7), interval: 7, degreeLabel: "5", role: .fifth),
                ChordToneInfo(pitchClass: root.transposed(by: 11), interval: 11, degreeLabel: "7", role: .seventh)
            ]
        case .dom7:
            return [
                ChordToneInfo(pitchClass: root, interval: 0, degreeLabel: "R", role: .root),
                ChordToneInfo(pitchClass: root.transposed(by: 4), interval: 4, degreeLabel: "3", role: .third),
                ChordToneInfo(pitchClass: root.transposed(by: 7), interval: 7, degreeLabel: "5", role: .fifth),
                ChordToneInfo(pitchClass: root.transposed(by: 10), interval: 10, degreeLabel: "♭7", role: .seventh)
            ]
        case .m7:
            return [
                ChordToneInfo(pitchClass: root, interval: 0, degreeLabel: "R", role: .root),
                ChordToneInfo(pitchClass: root.transposed(by: 3), interval: 3, degreeLabel: "♭3", role: .third),
                ChordToneInfo(pitchClass: root.transposed(by: 7), interval: 7, degreeLabel: "5", role: .fifth),
                ChordToneInfo(pitchClass: root.transposed(by: 10), interval: 10, degreeLabel: "♭7", role: .seventh)
            ]
        case .m7b5:
            return [
                ChordToneInfo(pitchClass: root, interval: 0, degreeLabel: "R", role: .root),
                ChordToneInfo(pitchClass: root.transposed(by: 3), interval: 3, degreeLabel: "♭3", role: .third),
                ChordToneInfo(pitchClass: root.transposed(by: 6), interval: 6, degreeLabel: "♭5", role: .fifth),
                ChordToneInfo(pitchClass: root.transposed(by: 10), interval: 10, degreeLabel: "♭7", role: .seventh)
            ]
        case .dim7:
            return [
                ChordToneInfo(pitchClass: root, interval: 0, degreeLabel: "R", role: .root),
                ChordToneInfo(pitchClass: root.transposed(by: 3), interval: 3, degreeLabel: "♭3", role: .third),
                ChordToneInfo(pitchClass: root.transposed(by: 6), interval: 6, degreeLabel: "♭5", role: .fifth),
                ChordToneInfo(pitchClass: root.transposed(by: 9), interval: 9, degreeLabel: "𝄫7", role: .seventh)
            ]
        case .mMaj7:
            return [
                ChordToneInfo(pitchClass: root, interval: 0, degreeLabel: "R", role: .root),
                ChordToneInfo(pitchClass: root.transposed(by: 3), interval: 3, degreeLabel: "♭3", role: .third),
                ChordToneInfo(pitchClass: root.transposed(by: 7), interval: 7, degreeLabel: "5", role: .fifth),
                ChordToneInfo(pitchClass: root.transposed(by: 11), interval: 11, degreeLabel: "7", role: .seventh)
            ]
        case .sixth:
            // 6th chord deliberately has NO 7th!
            return [
                ChordToneInfo(pitchClass: root, interval: 0, degreeLabel: "R", role: .root),
                ChordToneInfo(pitchClass: root.transposed(by: 4), interval: 4, degreeLabel: "3", role: .third),
                ChordToneInfo(pitchClass: root.transposed(by: 7), interval: 7, degreeLabel: "5", role: .fifth),
                ChordToneInfo(pitchClass: root.transposed(by: 9), interval: 9, degreeLabel: "6", role: .sixth)
            ]
        }
    }
}

// MARK: - Fret Position & Voice Motion (Wave C05)

public struct FretPosition: Equatable, Hashable, Sendable {
    public let stringIndex: Int // 0 = highest string (1弦)
    public let fret: Int        // 0...22
    public let midiNote: Int
    public let pitchClass: PitchClass

    public init(stringIndex: Int, fret: Int, instrument: Instrument) {
        self.stringIndex = stringIndex
        self.fret = fret
        let openMidi = instrument.openStringMidiNotes.indices.contains(stringIndex)
            ? instrument.openStringMidiNotes[stringIndex]
            : 40
        self.midiNote = openMidi + fret
        self.pitchClass = PitchClass(rawValue: ((self.midiNote % 12) + 12) % 12) ?? .c
    }

    public var label: String {
        "\(stringIndex + 1)弦\(fret)F"
    }
}

public enum VoiceMotionKind: String, Equatable, Sendable {
    case commonTone
    case halfStepDown
    case halfStepUp
    case wholeStepDown
    case wholeStepUp
    case leapUp
    case leapDown

    public var displayName: String {
        switch self {
        case .commonTone: return "共通音"
        case .halfStepDown: return "半音下降"
        case .halfStepUp: return "半音上昇"
        case .wholeStepDown: return "全音下降"
        case .wholeStepUp: return "全音上昇"
        case .leapUp: return "跳躍上昇"
        case .leapDown: return "跳躍下降"
        }
    }

    public static func classify(semitoneDelta: Int) -> VoiceMotionKind {
        switch semitoneDelta {
        case 0: return .commonTone
        case -1: return .halfStepDown
        case 1: return .halfStepUp
        case -2: return .wholeStepDown
        case 2: return .wholeStepUp
        case let d where d > 2: return .leapUp
        default: return .leapDown
        }
    }
}

/// Evaluates musical motion and physical fingering cost as strictly separate metrics (Wave C05).
public struct VoiceLeadingCandidate: Equatable, Sendable, Identifiable {
    public var id: String { "\(targetPosition.stringIndex)-\(targetPosition.fret)-\(targetTone.degreeLabel)" }
    public let referencePosition: FretPosition
    public let targetPosition: FretPosition
    public let targetTone: ChordToneInfo
    public let semitoneDelta: Int       // Signed real MIDI pitch difference (target.midi - ref.midi)
    public let motionKind: VoiceMotionKind
    public let musicalScore: Double     // Lower is smoother musically
    public let stringDelta: Int         // |s2 - s1|
    public let fretDelta: Int           // |f2 - f1|
    public let physicalScore: Double    // Lower is easier physically
    public let isInsideSelectedBox: Bool

    public var totalScore: Double {
        musicalScore + physicalScore * 0.45 + (isInsideSelectedBox ? 0.0 : 12.0)
    }
}

public struct TargetResolutionResult: Equatable, Sendable {
    public let rule: TargetSelectionRule
    public let currentBar: ChordBar
    public let nextBar: ChordBar
    public let referencePosition: FretPosition
    public let referenceSourceLabel: String // Explicitly declares how reference was chosen (never claims mic pitch)
    public let targetTones: [ChordToneInfo]
    public let candidates: [VoiceLeadingCandidate]
    public let hasInBoxCandidate: Bool
    public let explanation: String

    public var primaryCandidate: VoiceLeadingCandidate? { candidates.first }
}

// MARK: - Target Note & Voice Leading Engine (Wave C02 / C03 / C05 / C09)

public enum TargetNoteEngine {
    /// Resolves valid target chord tones for `nextBar` under `rule`.
    /// Never fabricates nonexistent degrees (e.g., `.seventh` on `.sixth` returns `[]`).
    public static func targetTones(
        rule: TargetSelectionRule,
        currentBar: ChordBar,
        nextBar: ChordBar
    ) -> [ChordToneInfo] {
        let nextTones = nextBar.quality.exactChordTones(root: nextBar.root)
        let currPCs = Set(currentBar.quality.exactChordTones(root: currentBar.root).map(\.pitchClass))

        switch rule {
        case .root:
            return nextTones.filter { $0.role == .root }
        case .third:
            return nextTones.filter { $0.role == .third }
        case .fifth:
            return nextTones.filter { $0.role == .fifth }
        case .seventh:
            return nextTones.filter { $0.role == .seventh }
        case .guideTones:
            return nextTones.filter { $0.role == .third || $0.role == .seventh }
        case .commonTone:
            return nextTones.filter { currPCs.contains($0.pitchClass) }
        case .nearestChordTone, .voiceLeading:
            return nextTones
        }
    }

    /// Picks a sensible default reference position on the fretboard when the user has not clicked one yet.
    public static func defaultReferencePosition(
        currentBar: ChordBar,
        instrument: Instrument,
        selectedBoxes: [PositionBox]
    ) -> FretPosition {
        let tones = currentBar.quality.exactChordTones(root: currentBar.root)
        // Prefer 3rd or 7th of current chord inside selected box (or frets 4...9)
        let preferredPCs = tones.filter { $0.role == .third || $0.role == .seventh }.map(\.pitchClass)
        let searchRange: ClosedRange<Int> = selectedBoxes.first.map { $0.startFret...$0.endFret } ?? 4...9
        let midString = instrument == .guitar ? 2 : 1

        var best: FretPosition?
        var bestDist = Int.max
        for s in 0..<instrument.stringCount {
            for f in searchRange {
                let pos = FretPosition(stringIndex: s, fret: f, instrument: instrument)
                if preferredPCs.contains(pos.pitchClass) {
                    let d = abs(s - midString) * 3 + abs(f - (searchRange.lowerBound + searchRange.upperBound) / 2)
                    if d < bestDist {
                        bestDist = d
                        best = pos
                    }
                }
            }
        }
        if let best { return best }
        // Fallback: root in mid-neck
        for s in 0..<instrument.stringCount {
            for f in 0...12 {
                let pos = FretPosition(stringIndex: s, fret: f, instrument: instrument)
                if pos.pitchClass == currentBar.root {
                    return pos
                }
            }
        }
        return FretPosition(stringIndex: midString, fret: 5, instrument: instrument)
    }

    /// Evaluates and ranks voice-leading candidates from `referencePosition` into `nextBar`.
    public static func resolve(
        rule: TargetSelectionRule,
        currentBar: ChordBar,
        nextBar: ChordBar,
        instrument: Instrument,
        selectedBoxes: [PositionBox],
        userReferencePosition: FretPosition?,
        preferFlat: Bool
    ) -> TargetResolutionResult {
        let refPos: FretPosition
        let refSource: String
        if let userRef = userReferencePosition {
            refPos = userRef
            refSource = "選択基準音（\(userRef.label)）"
        } else {
            refPos = defaultReferencePosition(currentBar: currentBar, instrument: instrument, selectedBoxes: selectedBoxes)
            refSource = "推定ガイド基準音（\(refPos.label)）"
        }

        let tones = targetTones(rule: rule, currentBar: currentBar, nextBar: nextBar)
        let hasBoxes = !selectedBoxes.isEmpty
        var candidates: [VoiceLeadingCandidate] = []

        for tone in tones {
            for s in 0..<instrument.stringCount {
                for f in 0...22 {
                    let pos = FretPosition(stringIndex: s, fret: f, instrument: instrument)
                    guard pos.pitchClass == tone.pitchClass else { continue }

                    let semitoneDelta = pos.midiNote - refPos.midiNote
                    let absSemi = abs(semitoneDelta)
                    // Keep realistic single-step melodic transitions (within 1 octave)
                    guard absSemi <= 12 else { continue }

                    let motion = VoiceMotionKind.classify(semitoneDelta: semitoneDelta)
                    let isGuide = (tone.role == .third || tone.role == .seventh)

                    // Musical distance cost (strictly separate from physical cost)
                    var musicalCost: Double
                    switch absSemi {
                    case 0:
                        musicalCost = (rule == .voiceLeading && currentBar.root != nextBar.root) ? 0.5 : 0.0
                    case 1:
                        musicalCost = 0.2 // Half-step voice leading is gold standard
                    case 2:
                        musicalCost = 1.4
                    default:
                        musicalCost = Double(absSemi) * 1.2
                    }
                    if rule == .voiceLeading && isGuide {
                        musicalCost -= 0.45
                    }

                    // Physical fingering cost
                    let sDelta = abs(pos.stringIndex - refPos.stringIndex)
                    let fDelta = abs(pos.fret - refPos.fret)
                    let physicalCost = Double(fDelta) * 0.65 + Double(sDelta) * 1.15
                    let insideBox = !hasBoxes || selectedBoxes.contains(where: { $0.contains(fret: f) })

                    candidates.append(VoiceLeadingCandidate(
                        referencePosition: refPos,
                        targetPosition: pos,
                        targetTone: tone,
                        semitoneDelta: semitoneDelta,
                        motionKind: motion,
                        musicalScore: musicalCost,
                        stringDelta: sDelta,
                        fretDelta: fDelta,
                        physicalScore: physicalCost,
                        isInsideSelectedBox: insideBox
                    ))
                }
            }
        }

        candidates.sort { lhs, rhs in
            if abs(lhs.totalScore - rhs.totalScore) > 0.001 {
                return lhs.totalScore < rhs.totalScore
            }
            if lhs.fretDelta != rhs.fretDelta {
                return lhs.fretDelta < rhs.fretDelta
            }
            return lhs.targetPosition.fret < rhs.targetPosition.fret
        }

        let hasInBox = candidates.contains(where: \.isInsideSelectedBox)
        let explanation = ChordChangeExplanationEngine.explain(
            rule: rule,
            currentBar: currentBar,
            nextBar: nextBar,
            primary: candidates.first,
            hasInBoxCandidate: hasInBox,
            preferFlat: preferFlat
        )

        return TargetResolutionResult(
            rule: rule,
            currentBar: currentBar,
            nextBar: nextBar,
            referencePosition: refPos,
            referenceSourceLabel: refSource,
            targetTones: tones,
            candidates: Array(candidates.prefix(8)),
            hasInBoxCandidate: hasInBox,
            explanation: explanation
        )
    }
}

// MARK: - Guide Tone Route Engine (Wave C06)

public struct GuideToneStep: Equatable, Sendable, Identifiable {
    public var id: Int { barIndex }
    public let barIndex: Int
    public let chordName: String
    public let tone: ChordToneInfo
    public let position: FretPosition
    public let motionFromPrevious: VoiceMotionKind?
    public let semitoneDeltaFromPrevious: Int?
}

public struct GuideToneRoute: Equatable, Sendable, Identifiable {
    public let id: String
    public let name: String // "Route A (3度起点)" / "Route B (7度起点)"
    public let steps: [GuideToneStep]
}

public enum GuideToneRouteEngine {
    /// Generates smooth 3rd/7th guide-tone routes (Route A starting on 3rd, Route B starting on 7th/6th)
    /// across the entire chord progression in any key.
    public static func routes(
        bars: [ChordBar],
        instrument: Instrument,
        selectedBoxes: [PositionBox],
        preferFlat: Bool
    ) -> [GuideToneRoute] {
        guard !bars.isEmpty else { return [] }
        let routeA = buildRoute(
            id: "route-a",
            name: "Route A（3度起点）",
            startRole: .third,
            bars: bars,
            instrument: instrument,
            selectedBoxes: selectedBoxes,
            preferFlat: preferFlat
        )
        let routeB = buildRoute(
            id: "route-b",
            name: "Route B（7度起点）",
            startRole: .seventh,
            bars: bars,
            instrument: instrument,
            selectedBoxes: selectedBoxes,
            preferFlat: preferFlat
        )
        return [routeA, routeB].filter { !$0.steps.isEmpty }
    }

    private static func buildRoute(
        id: String,
        name: String,
        startRole: ChordToneInfo.DegreeRole,
        bars: [ChordBar],
        instrument: Instrument,
        selectedBoxes: [PositionBox],
        preferFlat: Bool
    ) -> GuideToneRoute {
        let searchRange: ClosedRange<Int> = selectedBoxes.first.map { $0.startFret...$0.endFret } ?? 4...10
        let midString = instrument == .guitar ? 2 : 1
        var steps: [GuideToneStep] = []
        var prevPos: FretPosition?

        for (idx, bar) in bars.enumerated() {
            let tones = bar.quality.exactChordTones(root: bar.root)
            let guides = tones.filter { $0.role == .third || $0.role == .seventh || $0.role == .sixth }
            guard !guides.isEmpty else { continue }

            let chosenTone: ChordToneInfo
            let chosenPos: FretPosition

            if idx == 0 {
                chosenTone = guides.first(where: { $0.role == startRole }) ?? guides[0]
                chosenPos = bestPosition(for: chosenTone.pitchClass, instrument: instrument, nearString: midString, nearFret: (searchRange.lowerBound + searchRange.upperBound) / 2, preferRange: searchRange)
            } else if let prev = prevPos {
                // Pick the guide tone + position with smallest real MIDI semitone motion (preferring 0, ±1, ±2)
                var bestPair: (ChordToneInfo, FretPosition, Double)?
                for g in guides {
                    for s in 0..<instrument.stringCount {
                        for f in 0...22 {
                            let p = FretPosition(stringIndex: s, fret: f, instrument: instrument)
                            guard p.pitchClass == g.pitchClass else { continue }
                            let semi = abs(p.midiNote - prev.midiNote)
                            guard semi <= 7 else { continue }
                            let inRangePenalty = searchRange.contains(f) ? 0.0 : 4.0
                            let score = Double(semi) * 2.0 + Double(abs(f - prev.fret)) * 0.4 + Double(abs(s - prev.stringIndex)) * 0.7 + inRangePenalty
                            if bestPair == nil || score < bestPair!.2 {
                                bestPair = (g, p, score)
                            }
                        }
                    }
                }
                if let bp = bestPair {
                    chosenTone = bp.0
                    chosenPos = bp.1
                } else {
                    chosenTone = guides[0]
                    chosenPos = bestPosition(for: chosenTone.pitchClass, instrument: instrument, nearString: prev.stringIndex, nearFret: prev.fret, preferRange: searchRange)
                }
            } else {
                chosenTone = guides[0]
                chosenPos = bestPosition(for: chosenTone.pitchClass, instrument: instrument, nearString: midString, nearFret: 5, preferRange: searchRange)
            }

            let delta = prevPos.map { chosenPos.midiNote - $0.midiNote }
            let motion = delta.map { VoiceMotionKind.classify(semitoneDelta: $0) }
            steps.append(GuideToneStep(
                barIndex: idx,
                chordName: bar.symbol(preferFlat: preferFlat),
                tone: chosenTone,
                position: chosenPos,
                motionFromPrevious: motion,
                semitoneDeltaFromPrevious: delta
            ))
            prevPos = chosenPos
        }

        return GuideToneRoute(id: id, name: name, steps: steps)
    }

    private static func bestPosition(
        for pc: PitchClass,
        instrument: Instrument,
        nearString: Int,
        nearFret: Int,
        preferRange: ClosedRange<Int>
    ) -> FretPosition {
        var best = FretPosition(stringIndex: nearString, fret: nearFret, instrument: instrument)
        var bestScore = Double.infinity
        for s in 0..<instrument.stringCount {
            for f in 0...22 {
                let p = FretPosition(stringIndex: s, fret: f, instrument: instrument)
                guard p.pitchClass == pc else { continue }
                let rangePen = preferRange.contains(f) ? 0.0 : 8.0
                let score = Double(abs(f - nearFret)) + Double(abs(s - nearString)) * 2.0 + rangePen
                if score < bestScore {
                    bestScore = score
                    best = p
                }
            }
        }
        return best
    }
}

// MARK: - Approach Note Engine (Wave C08)

public enum ApproachPattern: String, CaseIterable, Codable, Sendable, Identifiable {
    case halfStepBelow
    case halfStepAbove
    case diatonicBelow
    case diatonicAbove
    case chromaticEnclosure

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .halfStepBelow: return "半音下から"
        case .halfStepAbove: return "半音上から"
        case .diatonicBelow: return "スケール下方音"
        case .diatonicAbove: return "スケール上方音"
        case .chromaticEnclosure: return "エンクロージャー"
        }
    }
}

public struct ApproachNoteStep: Equatable, Sendable, Identifiable {
    public var id: String { "\(position.stringIndex)-\(position.fret)-\(isTarget)" }
    public let position: FretPosition
    public let noteName: String
    public let isTarget: Bool
    public let isOutsideScale: Bool
    public let roleLabel: String
}

public enum ApproachNoteEngine {
    public static func sequence(
        pattern: ApproachPattern,
        target: FretPosition,
        scalePitchClasses: Set<PitchClass>,
        instrument: Instrument,
        preferFlat: Bool
    ) -> [ApproachNoteStep] {
        func step(forMidi midi: Int, isTarget: Bool, role: String) -> ApproachNoteStep? {
            let pos = nearestFret(forMidi: midi, near: target, instrument: instrument)
            guard let pos else { return nil }
            let outside = !scalePitchClasses.contains(pos.pitchClass)
            return ApproachNoteStep(
                position: pos,
                noteName: pos.pitchClass.displayName(preferFlat: preferFlat),
                isTarget: isTarget,
                isOutsideScale: outside,
                roleLabel: isTarget ? "ターゲット着地" : (outside ? "\(role)（スケール外・意図的アプローチ）" : "\(role)（スケール内）")
            )
        }

        let targetStep = ApproachNoteStep(
            position: target,
            noteName: target.pitchClass.displayName(preferFlat: preferFlat),
            isTarget: true,
            isOutsideScale: !scalePitchClasses.contains(target.pitchClass),
            roleLabel: "ターゲット着地"
        )

        var result: [ApproachNoteStep] = []
        switch pattern {
        case .halfStepBelow:
            if let a = step(forMidi: target.midiNote - 1, isTarget: false, role: "半音下アプローチ") { result.append(a) }
        case .halfStepAbove:
            if let a = step(forMidi: target.midiNote + 1, isTarget: false, role: "半音上アプローチ") { result.append(a) }
        case .diatonicBelow:
            let m = nearestScaleMidi(from: target.midiNote, direction: -1, scalePCs: scalePitchClasses)
            if let a = step(forMidi: m, isTarget: false, role: "スケール下方音") { result.append(a) }
        case .diatonicAbove:
            let m = nearestScaleMidi(from: target.midiNote, direction: 1, scalePCs: scalePitchClasses)
            if let a = step(forMidi: m, isTarget: false, role: "スケール上方音") { result.append(a) }
        case .chromaticEnclosure:
            if let above = step(forMidi: target.midiNote + 1, isTarget: false, role: "半音上囲い込み") { result.append(above) }
            if let below = step(forMidi: target.midiNote - 1, isTarget: false, role: "半音下囲い込み") { result.append(below) }
        }
        result.append(targetStep)
        return result
    }

    private static func nearestScaleMidi(from midi: Int, direction: Int, scalePCs: Set<PitchClass>) -> Int {
        for offset in 1...4 {
            let candidate = midi + direction * offset
            let pc = PitchClass(rawValue: ((candidate % 12) + 12) % 12) ?? .c
            if scalePCs.contains(pc) {
                return candidate
            }
        }
        return midi + direction * 2
    }

    private static func nearestFret(forMidi midi: Int, near ref: FretPosition, instrument: Instrument) -> FretPosition? {
        var best: FretPosition?
        var bestScore = Int.max
        for (sIdx, openMidi) in instrument.openStringMidiNotes.enumerated() {
            let f = midi - openMidi
            guard f >= 0 && f <= 22 else { continue }
            let score = abs(sIdx - ref.stringIndex) * 4 + abs(f - ref.fret)
            if score < bestScore {
                bestScore = score
                best = FretPosition(stringIndex: sIdx, fret: f, instrument: instrument)
            }
        }
        return best
    }
}

// MARK: - Chord Comparison Engine (Wave C10)

public struct ChordComparisonResult: Equatable, Sendable {
    public let currentChordName: String
    public let nextChordName: String
    public let currentTones: [ChordToneInfo]
    public let nextTones: [ChordToneInfo]
    public let commonTones: [ChordToneInfo]      // Present in both current & next
    public let newTones: [ChordToneInfo]         // Added in next chord
    public let currentOnlyTones: [ChordToneInfo] // Unique to current chord
}

public enum ChordComparisonEngine {
    public static func compare(currentBar: ChordBar, nextBar: ChordBar, preferFlat: Bool) -> ChordComparisonResult {
        let curr = currentBar.quality.exactChordTones(root: currentBar.root)
        let next = nextBar.quality.exactChordTones(root: nextBar.root)
        let currPCs = Set(curr.map(\.pitchClass))
        let nextPCs = Set(next.map(\.pitchClass))

        return ChordComparisonResult(
            currentChordName: currentBar.symbol(preferFlat: preferFlat),
            nextChordName: nextBar.symbol(preferFlat: preferFlat),
            currentTones: curr,
            nextTones: next,
            commonTones: next.filter { currPCs.contains($0.pitchClass) },
            newTones: next.filter { !currPCs.contains($0.pitchClass) },
            currentOnlyTones: curr.filter { !nextPCs.contains($0.pitchClass) }
        )
    }
}

// MARK: - Dynamic Theory Explanation Engine (Wave C09)

public enum ChordChangeExplanationEngine {
    public static func explain(
        rule: TargetSelectionRule,
        currentBar: ChordBar,
        nextBar: ChordBar,
        primary: VoiceLeadingCandidate?,
        hasInBoxCandidate: Bool,
        preferFlat: Bool
    ) -> String {
        let currName = currentBar.symbol(preferFlat: preferFlat)
        let nextName = nextBar.symbol(preferFlat: preferFlat)

        if rule == .seventh && nextBar.quality == .sixth {
            return "\(nextName) は6thコードのため7度が存在しません。他のターゲット（3rd や共通音など）を選択してください。"
        }

        if rule == .commonTone && primary == nil {
            return "\(currName) と \(nextName) の間に共通コードトーンがありません。半音・全音でつながる Voice Leading が有効です。"
        }

        if currentBar.root == nextBar.root && currentBar.quality == nextBar.quality {
            return "同じコード（\(currName)）が続く小節です。同じコードトーンを保ちつつリズムや音域を変えてみましょう。"
        }

        guard let cand = primary else {
            return "\(currName) → \(nextName) の次コード構成音を確認して着地しましょう。"
        }

        let refName = cand.referencePosition.pitchClass.displayName(preferFlat: preferFlat)
        let tgtName = cand.targetTone.pitchClass.displayName(preferFlat: preferFlat)
        let deg = cand.targetTone.degreeLabel
        let boxNote = hasInBoxCandidate ? "" : "（※選択ポジション外のため近傍フレットを案内中）"

        switch cand.motionKind {
        case .commonTone:
            return "\(nextName) の \(deg) である \(tgtName) は直前の \(currName) との共通音です。音を変えずに伸ばすだけで滑らかにつながります。\(boxNote)"
        case .halfStepDown:
            return "\(nextName) の \(deg) は \(tgtName) です。基準音 \(refName) から半音下げると最も自然につながります。\(boxNote)"
        case .halfStepUp:
            return "\(nextName) の \(deg) は \(tgtName) です。基準音 \(refName) から半音上げると緊張感を持って解決できます。\(boxNote)"
        case .wholeStepDown:
            return "\(nextName) の \(deg) は \(tgtName) です。基準音 \(refName) から全音下降してスムーズに着地できます。\(boxNote)"
        case .wholeStepUp:
            return "\(nextName) の \(deg) は \(tgtName) です。基準音 \(refName) から全音上昇して自然に進行できます。\(boxNote)"
        case .leapUp, .leapDown:
            return "\(nextName) の \(deg) である \(tgtName)（\(cand.targetPosition.label)）を狙ってコード変化を明瞭に出しましょう。\(boxNote)"
        }
    }
}
