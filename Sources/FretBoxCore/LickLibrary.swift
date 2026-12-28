import Foundation

public struct LickNote: Equatable, Sendable {
    /// Guitar string number: 1 (high E) ... 6 (low E)
    public let string: Int
    /// Fret offset relative to the root anchor fret on the 6th string
    public let offset: Int
    /// Technique suffix: "", "b", "¼", "h", "p", "/", "~"
    public let suffix: String

    public init(_ string: Int, _ offset: Int, _ suffix: String = "") {
        self.string = string
        self.offset = offset
        self.suffix = suffix
    }
}

public enum LickRhythm: Equatable, Sendable {
    case quarter
    case eighth
    case triplet
    case sixteenth
    case half

    public var beats: Double {
        switch self {
        case .quarter: return 1.0
        case .eighth: return 0.5
        case .triplet: return 1.0 / 3.0
        case .sixteenth: return 0.25
        case .half: return 2.0
        }
    }

    public var beamCount: Int {
        switch self {
        case .quarter, .half: return 0
        case .eighth, .triplet: return 1
        case .sixteenth: return 2
        }
    }
}

public enum LickUpperTechnique: String, Equatable, Sendable {
    case thumbDown
    case thumbUp
    case thumb
    case pop

    public var badgeText: String {
        switch self {
        case .thumbDown: return "T↓"
        case .thumbUp: return "T↑"
        case .thumb: return "T"
        case .pop: return "P"
        }
    }
}

public enum LickArticulation: String, Equatable, Sendable {
    case hammerOn
    case pullOff
    case slide

    public var slurLabel: String? {
        switch self {
        case .hammerOn: return "H"
        case .pullOff: return "P"
        case .slide: return nil
        }
    }
}

public enum LickBendKind: String, Equatable, Sendable {
    case quarter
    case half
    case full

    public var label: String {
        switch self {
        case .quarter: return "¼"
        case .half: return "½"
        case .full: return "full"
        }
    }
}

public struct ResolvedLickNote: Equatable, Sendable {
    public let stringIndex: Int // 0 = highest string
    public let fret: Int
    public let suffix: String
    public let midiNote: Int

    public var isGhost: Bool { suffix.contains("x") }

    /// Pure fret token displayed directly on the TAB string line (only fret number or "x", never technique text).
    public var pureFretText: String {
        isGhost ? "x" : "\(fret)"
    }

    /// Upper-lane percussive / tapping technique rendered cleanly above the staff (T / P / T↓ / T↑).
    public var upperTechnique: LickUpperTechnique? {
        if suffix.contains("Td") { return .thumbDown }
        if suffix.contains("Tu") { return .thumbUp }
        if suffix.contains("T") { return .thumb }
        if suffix.contains("P") { return .pop }
        return nil
    }

    /// Connecting articulation drawn as a vector slur (H/P) or diagonal slide line (/).
    public var articulation: LickArticulation? {
        if suffix.contains("h") { return .hammerOn }
        if suffix.contains("p") { return .pullOff }
        if suffix.contains("/") { return .slide }
        return nil
    }

    /// Bend arrow kind drawn beside the fret number.
    public var bendKind: LickBendKind? {
        if suffix.contains("½b") { return .half }
        if suffix.contains("¼") { return .quarter }
        if suffix.contains("b") { return .full }
        return nil
    }

    /// Whether to draw a wavy vibrato symbol above the staff.
    public var hasVibrato: Bool {
        suffix.contains("~")
    }

    /// Legacy combined token kept for compatibility and accessibility labels.
    public var displayToken: String {
        if isGhost {
            if suffix.contains("Td") { return "xTd" }
            if suffix.contains("Tu") { return "xTu" }
            if suffix.contains("T") { return "xT" }
            if suffix.contains("P") { return "xP" }
            return "x"
        }
        return "\(fret)\(suffix)"
    }

    public init(stringIndex: Int, fret: Int, suffix: String, midiNote: Int) {
        self.stringIndex = stringIndex
        self.fret = fret
        self.suffix = suffix
        self.midiNote = midiNote
    }
}

public struct ResolvedLickStep: Equatable, Sendable, Identifiable {
    public let id: Int
    public let notes: [ResolvedLickNote]
    public let rhythm: LickRhythm
    public let beatPosition: Double

    public var isRest: Bool { notes.isEmpty }

    public init(id: Int, notes: [ResolvedLickNote], rhythm: LickRhythm, beatPosition: Double) {
        self.id = id
        self.notes = notes
        self.rhythm = rhythm
        self.beatPosition = beatPosition
    }
}

public struct LickStep: Equatable, Sendable {
    public let notes: [LickNote]
    public let rhythm: LickRhythm?

    public init(_ string: Int, _ offset: Int, _ suffix: String = "", rhythm: LickRhythm? = nil) {
        self.notes = [LickNote(string, offset, suffix)]
        self.rhythm = rhythm
    }

    public init(notes: [LickNote], rhythm: LickRhythm? = nil) {
        self.notes = notes
        self.rhythm = rhythm
    }

    public static func doubleStop(
        _ s1: Int, _ o1: Int, _ suf1: String = "",
        _ s2: Int, _ o2: Int, _ suf2: String = "",
        rhythm: LickRhythm? = nil
    ) -> LickStep {
        LickStep(notes: [LickNote(s1, o1, suf1), LickNote(s2, o2, suf2)], rhythm: rhythm)
    }
}

public struct ScaleTipItem: Equatable, Sendable, Identifiable {
    public let id: String
    public let styleName: String
    public let text: String
    public let lickTitle: String
    public let steps: [LickStep]
    public let genre: PhraseGenre?
    public let difficulty: Int
    public let sourceTag: String?
    public let explicitGroove: LickRhythm?
    public let isOverlay: Bool
    public let barCount: Int
    public let chordProgression: [RelativeChordBarDTO]?

    public init(
        id: String? = nil,
        styleName: String,
        text: String,
        lickTitle: String,
        steps: [LickStep],
        genre: PhraseGenre? = nil,
        difficulty: Int = 2,
        sourceTag: String? = nil,
        explicitGroove: LickRhythm? = nil,
        isOverlay: Bool = false,
        barCount: Int? = nil,
        chordProgression: [RelativeChordBarDTO]? = nil
    ) {
        self.id = id ?? "\(styleName)-\(lickTitle)"
        self.styleName = styleName
        self.text = text
        self.lickTitle = lickTitle
        self.steps = steps
        self.genre = genre
        self.difficulty = min(max(difficulty, 1), 3)
        self.sourceTag = sourceTag
        self.explicitGroove = explicitGroove
        self.isOverlay = isOverlay
        self.chordProgression = chordProgression
        if let barCount, barCount >= 1 {
            self.barCount = barCount
        } else {
            let defaultBeats = explicitGroove?.beats ?? 0.5
            var cursor = 0.0
            var lastStart = 0.0
            for step in steps {
                lastStart = cursor
                cursor += (step.rhythm?.beats ?? defaultBeats)
            }
            self.barCount = max(1, Int(floor((lastStart + 0.001) / 4.0)) + 1)
        }
    }

    /// Returns true if every pitched (non-ghost) note in the phrase belongs to `allowedPitchClasses`.
    public func fitsWithinScale(
        root: PitchClass,
        instrument: Instrument,
        allowedPitchClasses: Set<PitchClass>
    ) -> Bool {
        let resolved = resolvedSteps(root: root, instrument: instrument)
        for step in resolved {
            for note in step.notes where !note.isGhost {
                let pc = PitchClass(rawValue: ((note.midiNote % 12) + 12) % 12) ?? .c
                if !allowedPitchClasses.contains(pc) {
                    return false
                }
            }
        }
        return true
    }

    /// Resolves the phrase's optional chord progression into key-transposed `ChordBar`s.
    public func resolvedChordBars(for key: PitchClass) -> [ChordBar]? {
        guard let chordProgression, !chordProgression.isEmpty else { return nil }
        return chordProgression.enumerated().map { idx, dto in
            dto.toChordBar(id: idx, key: key)
        }
    }

    public var difficultyStars: String {
        String(repeating: "★", count: difficulty) + String(repeating: "☆", count: 3 - difficulty)
    }

    /// Infers musical rhythm feel for the lick when individual step rhythms are not explicitly overridden.
    public var defaultGrooveRhythm: LickRhythm {
        if let explicitGroove { return explicitGroove }
        let combined = "\(styleName) \(lickTitle) \(text)"
        if combined.contains("3連") || combined.contains("トリプル") || combined.contains("ジプシー") {
            return .triplet
        }
        if combined.contains("16ビート") || combined.contains("高速") || combined.contains("速弾き") || combined.contains("オルタネイト") {
            return .sixteenth
        }
        if combined.contains("ターンアラウンド") || combined.contains("オクターブ") || combined.contains("6度ダブルストップ") {
            return .quarter
        }
        return .eighth
    }

    /// Resolves key-transposed notes with beat positions and rhythms for vector TAB rendering and audio preview.
    public func resolvedSteps(root: PitchClass, instrument: Instrument) -> [ResolvedLickStep] {
        let baseAnchor = (root.rawValue - 4 + 12) % 12
        let allOffsets = steps.flatMap(\.notes).map(\.offset)
        let minOffset = allOffsets.min() ?? 0
        let maxOffset = allOffsets.max() ?? 0
        var anchor = (baseAnchor + minOffset < 0) ? (baseAnchor + 12) : baseAnchor
        if anchor + maxOffset > 22 && (anchor - 12 + minOffset) >= 0 {
            anchor -= 12
        }
        let groove = defaultGrooveRhythm

        var result: [ResolvedLickStep] = []
        var cursorBeat = 0.0

        for (idx, step) in steps.enumerated() {
            let isLast = (idx == steps.count - 1)
            let hasSustain = step.notes.contains(where: { $0.suffix.contains("~") })
            let stepRhythm: LickRhythm
            if let explicit = step.rhythm {
                stepRhythm = explicit
            } else if isLast && hasSustain {
                stepRhythm = (groove == .quarter) ? .half : .quarter
            } else if groove == .triplet && idx >= steps.count - 2 && steps.count % 3 != 0 {
                // e.g. 8-note triplet lick: 3 + 3 + eighth + quarter
                stepRhythm = isLast ? .quarter : .eighth
            } else {
                stepRhythm = groove
            }

            let resolvedNotes: [ResolvedLickNote] = step.notes.map { note in
                let gString = max(0, min(note.string - 1, 5))
                let gFret = min(max(0, anchor + note.offset), 22)
                let gMidi = Instrument.guitar.openStringMidiNotes[gString] + gFret

                switch instrument {
                case .guitar:
                    return ResolvedLickNote(stringIndex: gString, fret: gFret, suffix: note.suffix, midiNote: gMidi)
                case .bass:
                    let targetMidi = gMidi - 12
                    var bestString = 0
                    var bestFret = min(gFret, 22)
                    var bestDist = Int.max
                    for (bIdx, openMidi) in Instrument.bass.openStringMidiNotes.enumerated() {
                        let f = targetMidi - openMidi
                        if f >= 0 && f <= 22 {
                            let dist = abs(f - anchor)
                            if dist < bestDist {
                                bestDist = dist
                                bestString = bIdx
                                bestFret = f
                            }
                        }
                    }
                    let bMidi = Instrument.bass.openStringMidiNotes[bestString] + bestFret
                    return ResolvedLickNote(stringIndex: bestString, fret: bestFret, suffix: note.suffix, midiNote: bMidi)
                }
            }

            result.append(ResolvedLickStep(id: idx, notes: resolvedNotes, rhythm: stepRhythm, beatPosition: cursorBeat))
            cursorBeat += stepRhythm.beats
        }

        return result
    }

    /// Resolves key-transposed steps and optionally re-fingers every note to stay strictly inside `constrainedBox`.
    public func resolvedSteps(
        root: PitchClass,
        instrument: Instrument,
        constrainedBox box: PositionBox?
    ) -> [ResolvedLickStep]? {
        guard let box else { return resolvedSteps(root: root, instrument: instrument) }
        return resolvedSteps(root: root, instrument: instrument, constrainedBoxes: [box])
    }

    /// Resolves key-transposed steps and optionally re-fingers every note so each note lands inside at least one box
    /// in `constrainedBoxes` (union of all active blue boxes). Tries octave shifts `[0, +12, -12]` and uses dynamic
    /// programming to minimize left-hand movement while preventing double-stop string collisions.
    /// Returns `nil` if the phrase cannot physically fit inside the union of `constrainedBoxes`.
    public func resolvedSteps(
        root: PitchClass,
        instrument: Instrument,
        constrainedBoxes boxes: [PositionBox]
    ) -> [ResolvedLickStep]? {
        let baseSteps = resolvedSteps(root: root, instrument: instrument)
        guard !boxes.isEmpty else { return baseSteps }

        let openMidis = instrument.openStringMidiNotes
        let minFretAll = boxes.map(\.startFret).min() ?? 0
        let maxFretAll = boxes.map(\.endFret).max() ?? 22
        let boxCenter = Double(minFretAll + maxFretAll) * 0.5

        func fretAllowed(_ f: Int) -> Bool {
            boxes.contains(where: { $0.contains(fret: f) })
        }

        func nearestAllowedFret(to target: Int) -> Int {
            var best = boxes[0].startFret
            var bestDist = Int.max
            for b in boxes {
                let clamped = min(max(target, b.startFret), b.endFret)
                let dist = abs(clamped - target)
                if dist < bestDist {
                    bestDist = dist
                    best = clamped
                }
            }
            return best
        }

        var bestResult: [ResolvedLickStep]? = nil
        var bestTotalCost = Double.infinity

        for octShift in [0, 12, -12] {
            var stepOptions: [[[ResolvedLickNote]]] = []
            var feasible = true

            for step in baseSteps {
                if step.isRest {
                    stepOptions.append([[]])
                    continue
                }

                // Gather valid (stringIndex, fret) candidates per note in this step
                var perNoteCandidates: [[ResolvedLickNote]] = []
                for note in step.notes {
                    var cands: [ResolvedLickNote] = []
                    if note.isGhost {
                        // Ghost notes have percussive mute pitch: keep on valid string inside union of boxes
                        let clampedFret = nearestAllowedFret(to: note.fret)
                        let sIdx = min(max(note.stringIndex, 0), openMidis.count - 1)
                        cands.append(ResolvedLickNote(
                            stringIndex: sIdx,
                            fret: clampedFret,
                            suffix: note.suffix,
                            midiNote: openMidis[sIdx] + clampedFret
                        ))
                        for altS in 0..<openMidis.count where altS != sIdx {
                            cands.append(ResolvedLickNote(
                                stringIndex: altS,
                                fret: clampedFret,
                                suffix: note.suffix,
                                midiNote: openMidis[altS] + clampedFret
                            ))
                        }
                    } else {
                        let targetMidi = note.midiNote + octShift
                        for (sIdx, openMidi) in openMidis.enumerated() {
                            let f = targetMidi - openMidi
                            if f >= 0 && f <= 22 && fretAllowed(f) {
                                cands.append(ResolvedLickNote(
                                    stringIndex: sIdx,
                                    fret: f,
                                    suffix: note.suffix,
                                    midiNote: targetMidi
                                ))
                            }
                        }
                    }

                    if cands.isEmpty {
                        feasible = false
                        break
                    }
                    perNoteCandidates.append(cands)
                }

                if !feasible { break }

                // Build valid simultaneous combinations with distinct strings (no double-stop collision)
                let combos = Self.distinctStringCombinations(from: perNoteCandidates)
                if combos.isEmpty {
                    feasible = false
                    break
                }
                stepOptions.append(combos)
            }

            guard feasible, !stepOptions.isEmpty else { continue }

            // Dynamic programming (Viterbi) across steps to minimize hand movement cost
            let stepCount = stepOptions.count
            var dpCost: [[Double]] = stepOptions.map { Array(repeating: Double.infinity, count: $0.count) }
            var dpParent: [[Int]] = stepOptions.map { Array(repeating: -1, count: $0.count) }

            // Initialize step 0
            for cIdx in 0..<stepOptions[0].count {
                let combo = stepOptions[0][cIdx]
                let centerPenalty = combo.reduce(0.0) { $0 + abs(Double($1.fret) - boxCenter) * 0.25 }
                dpCost[0][cIdx] = centerPenalty + (octShift == 0 ? 0.0 : 1.5)
            }

            var lastNonRestStep = stepOptions[0].first?.isEmpty == true ? -1 : 0

            for t in 1..<stepCount {
                let currList = stepOptions[t]
                let prevList = stepOptions[t - 1]

                if currList.count == 1 && currList[0].isEmpty {
                    // Rest step: carry forward minimum cost from previous step
                    var bestPrevIdx = 0
                    var bestPrevVal = Double.infinity
                    for pIdx in 0..<prevList.count {
                        if dpCost[t - 1][pIdx] < bestPrevVal {
                            bestPrevVal = dpCost[t - 1][pIdx]
                            bestPrevIdx = pIdx
                        }
                    }
                    dpCost[t][0] = bestPrevVal
                    dpParent[t][0] = bestPrevIdx
                    continue
                }

                // Reference previous pitched step if t-1 was a rest
                let refStep = (lastNonRestStep >= 0) ? lastNonRestStep : (t - 1)
                let refList = stepOptions[refStep]

                for cIdx in 0..<currList.count {
                    let currCombo = currList[cIdx]
                    let centerPenalty = currCombo.reduce(0.0) { $0 + abs(Double($1.fret) - boxCenter) * 0.15 }

                    var bestVal = Double.infinity
                    var bestP = 0
                    for pIdx in 0..<prevList.count {
                        let baseCost = dpCost[t - 1][pIdx]
                        guard baseCost.isFinite else { continue }
                        let refCombo: [ResolvedLickNote]
                        if refStep == t - 1 {
                            refCombo = prevList[pIdx]
                        } else {
                            // Backtrack through any intervening rest steps
                            var backT = t - 1
                            var backIdx = pIdx
                            while backT > refStep && backIdx >= 0 {
                                backIdx = dpParent[backT][backIdx]
                                backT -= 1
                            }
                            refCombo = (backIdx >= 0 && backIdx < refList.count) ? refList[backIdx] : []
                        }
                        let moveCost = Self.transitionCost(from: refCombo, to: currCombo)
                        let total = baseCost + moveCost + centerPenalty
                        if total < bestVal {
                            bestVal = total
                            bestP = pIdx
                        }
                    }
                    dpCost[t][cIdx] = bestVal
                    dpParent[t][cIdx] = bestP
                }
                lastNonRestStep = t
            }

            // Backtrack optimal path
            var endIdx = 0
            var endCost = Double.infinity
            for cIdx in 0..<stepOptions[stepCount - 1].count {
                if dpCost[stepCount - 1][cIdx] < endCost {
                    endCost = dpCost[stepCount - 1][cIdx]
                    endIdx = cIdx
                }
            }

            if endCost < bestTotalCost {
                bestTotalCost = endCost
                var chosen = Array(repeating: [ResolvedLickNote](), count: stepCount)
                var currIdx = endIdx
                for t in stride(from: stepCount - 1, through: 0, by: -1) {
                    chosen[t] = stepOptions[t][currIdx]
                    currIdx = dpParent[t][currIdx]
                    if currIdx < 0 && t > 0 { currIdx = 0 }
                }
                bestResult = baseSteps.enumerated().map { idx, orig in
                    ResolvedLickStep(
                        id: orig.id,
                        notes: chosen[idx],
                        rhythm: orig.rhythm,
                        beatPosition: orig.beatPosition
                    )
                }
            }
        }

        return bestResult
    }

    private static func distinctStringCombinations(from perNote: [[ResolvedLickNote]]) -> [[ResolvedLickNote]] {
        var results: [[ResolvedLickNote]] = []
        var current: [ResolvedLickNote] = []
        var usedStrings = Set<Int>()

        func backtrack(_ noteIdx: Int) {
            if noteIdx == perNote.count {
                results.append(current)
                return
            }
            for cand in perNote[noteIdx] {
                if usedStrings.contains(cand.stringIndex) { continue }
                usedStrings.insert(cand.stringIndex)
                current.append(cand)
                backtrack(noteIdx + 1)
                current.removeLast()
                usedStrings.remove(cand.stringIndex)
            }
        }

        backtrack(0)
        return results
    }

    private static func transitionCost(from prev: [ResolvedLickNote], to curr: [ResolvedLickNote]) -> Double {
        guard !prev.isEmpty, !curr.isEmpty else { return 0.0 }
        let prevAvgFret = Double(prev.reduce(0) { $0 + $1.fret }) / Double(prev.count)
        let currAvgFret = Double(curr.reduce(0) { $0 + $1.fret }) / Double(curr.count)
        let prevAvgStr = Double(prev.reduce(0) { $0 + $1.stringIndex }) / Double(prev.count)
        let currAvgStr = Double(curr.reduce(0) { $0 + $1.stringIndex }) / Double(curr.count)
        return abs(currAvgFret - prevAvgFret) * 2.0 + abs(currAvgStr - prevAvgStr) * 3.0
    }

    /// Renders a key-transposed monospaced TAB string for guitar (6 strings) or bass (4 strings).
    public func renderTabLines(root: PitchClass, instrument: Instrument) -> [String] {
        let baseAnchor = (root.rawValue - 4 + 12) % 12
        let minOffset = steps.flatMap(\.notes).map(\.offset).min() ?? 0
        let anchor = (baseAnchor + minOffset < 0) ? (baseAnchor + 12) : baseAnchor

        switch instrument {
        case .guitar:
            let names = ["e", "B", "G", "D", "A", "E"]
            var lines = names.map { "\($0)|-" }
            for step in steps {
                var tokensByString: [Int: String] = [:]
                var maxTokenLen = 2
                for note in step.notes {
                    let sIdx = max(0, min(note.string - 1, 5))
                    let fret = max(0, anchor + note.offset)
                    let token = "\(fret)\(note.suffix)"
                    tokensByString[sIdx] = token
                    maxTokenLen = max(maxTokenLen, token.count)
                }
                let colWidth = max(maxTokenLen + 1, 3)
                for sIdx in 0..<6 {
                    if let token = tokensByString[sIdx] {
                        lines[sIdx] += token + String(repeating: "-", count: max(1, colWidth - token.count))
                    } else {
                        lines[sIdx] += String(repeating: "-", count: colWidth)
                    }
                }
            }
            return lines.map { $0 + "|" }

        case .bass:
            // Map guitar notes into 4-string bass (G=0, D=1, A=2, E=3) preserving pitch classes cleanly
            let names = ["G", "D", "A", "E"]
            var lines = names.map { "\($0)|-" }
            for step in steps {
                var tokensByString: [Int: String] = [:]
                var maxTokenLen = 2
                for note in step.notes {
                    let guitarMidi = Instrument.guitar.openStringMidiNotes[max(0, min(note.string - 1, 5))] + anchor + note.offset
                    let targetMidi = guitarMidi - 12
                    var bestString = 0
                    var bestFret = max(0, anchor + note.offset)
                    var bestDist = Int.max
                    for (bIdx, openMidi) in Instrument.bass.openStringMidiNotes.enumerated() {
                        let f = targetMidi - openMidi
                        if f >= 0 && f <= 20 {
                            let dist = abs(f - anchor)
                            if dist < bestDist {
                                bestDist = dist
                                bestString = bIdx
                                bestFret = f
                            }
                        }
                    }
                    let token = "\(bestFret)\(note.suffix)"
                    tokensByString[bestString] = token
                    maxTokenLen = max(maxTokenLen, token.count)
                }
                let colWidth = max(maxTokenLen + 1, 3)
                for bIdx in 0..<4 {
                    if let token = tokensByString[bIdx] {
                        lines[bIdx] += token + String(repeating: "-", count: max(1, colWidth - token.count))
                    } else {
                        lines[bIdx] += String(repeating: "-", count: colWidth)
                    }
                }
            }
            return lines.map { $0 + "|" }
        }
    }
}

public enum LickLibrary {
    public static func tips(
        for scale: ScaleType,
        root: PitchClass,
        preferFlat: Bool,
        labelMode: MarkerLabelMode
    ) -> [ScaleTipItem] {
        func tok(_ semitones: Int, fallbackDegree: String? = nil) -> String {
            switch labelMode {
            case .degree:
                return fallbackDegree ?? scale.degreeLabel(forInterval: semitones)
            case .noteName:
                let deg = fallbackDegree ?? scale.degreeLabel(forInterval: semitones)
                let noteName = root.transposed(by: semitones).displayName(preferFlat: preferFlat)
                return "\(deg)（\(noteName)）"
            }
        }

        switch scale {
        case .minorPentatonic:
            return [
                ScaleTipItem(
                    styleName: "B.B. King 風",
                    text: "\(tok(3))をわずかにクォーターチョーキングしたり、\(tok(7))から\(tok(0))へ解決させるとブルージーに決まります。",
                    lickTitle: "クォーターベンド＆ルート解決",
                    steps: [LickStep(3, 0, "¼"), LickStep(4, 2), LickStep(3, 0, "¼"), LickStep(2, 0), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Stevie Ray Vaughan 風",
                    text: "\(tok(5))を全音チョーキングして\(tok(7))へ持ち上げると、ロック・ブルースの定番クライマックスが作れます。",
                    lickTitle: "3弦ベンド〜1・2弦ユニゾン風",
                    steps: [LickStep(3, 2, "b"), LickStep(2, 0), LickStep(1, 0), LickStep(2, 3, "p"), LickStep(2, 0), LickStep(3, 2, "b"), LickStep(4, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Jimmy Page 風",
                    text: "3連符のプリングオフを反復させて勢いをつけ、最後に\(tok(0))へ強く着地するとハードブルースの王道になります。",
                    lickTitle: "ハードブルース・3連プリング反復",
                    steps: [LickStep(2, 3, "p"), LickStep(2, 0), LickStep(3, 2), LickStep(2, 3, "p"), LickStep(2, 0), LickStep(3, 2), LickStep(3, 0), LickStep(4, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Jimi Hendrix 風（R&B 4度）",
                    text: "2本同時（4度ダブルストップ）にハンマリングを混ぜると、バッキングとソロが一体化したR&B／ソウル感が出ます。",
                    lickTitle: "4度ダブルストップ・ハンマリングフィル",
                    steps: [
                        LickStep.doubleStop(3, 0, "h", 4, 0, "h"),
                        LickStep.doubleStop(3, 2, "", 4, 2, ""),
                        LickStep.doubleStop(2, 0, "", 3, 0, ""),
                        LickStep.doubleStop(3, 0, "h", 4, 0, "h"),
                        LickStep(4, 2, "~")
                    ]
                ),
                ScaleTipItem(
                    styleName: "次世代ペンタ（音飛ばし）",
                    text: "隣り合う音ばかり弾かず1弦飛ばし（ワイドインターバル）にすると、同じペンタでも一気にモダンでトリッキーに聴こえます。",
                    lickTitle: "ストリングスキッピング・ペンタ",
                    steps: [LickStep(5, 0), LickStep(3, 0), LickStep(4, 2), LickStep(2, 0), LickStep(3, 2), LickStep(1, 0), LickStep(2, 3), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "ポジション拡張スライド",
                    text: "1つの囲みに閉じこもらず、\(tok(5)) → \(tok(7))や\(tok(10)) → \(tok(0))をスライドで隣のポジションへ繋ぐと持ちネタが3倍になります。",
                    lickTitle: "横移動スライド連結ライン",
                    steps: [LickStep(5, 0, "/"), LickStep(5, 2), LickStep(4, 0), LickStep(4, 2), LickStep(3, 0), LickStep(3, 2, "/"), LickStep(3, 4), LickStep(2, 3, "~")]
                ),
                ScaleTipItem(
                    styleName: "Wes Montgomery 風（オクターブ）",
                    text: "1オクターブ離れた2音を同時に弾くオクターブ奏法なら、シンプルなペンタでも太く歌うジャズ／ソウル表現になります。",
                    lickTitle: "オクターブ奏法・マイナーペンタ",
                    steps: [
                        LickStep.doubleStop(5, 2, "", 3, 4, ""),
                        LickStep.doubleStop(5, 0, "", 3, 2, ""),
                        LickStep.doubleStop(6, 3, "", 4, 5, ""),
                        LickStep.doubleStop(6, 0, "~", 4, 2, "~")
                    ]
                ),
                ScaleTipItem(
                    styleName: "Eric Clapton 風",
                    text: "5音すべてを均等に弾かず、まずは3音（\(tok(0))・\(tok(3))・\(tok(5))）に絞ってリズムと間（休符）で歌わせるのがコツです。",
                    lickTitle: "ウーマントーン歌心フレーズ",
                    steps: [LickStep(4, 0, "h"), LickStep(4, 2), LickStep(3, 0), LickStep(3, 2, "b"), LickStep(3, 0), LickStep(4, 2, "~")]
                )
            ]

        case .majorPentatonic:
            return [
                ScaleTipItem(
                    styleName: "Cornell Dupree 風（R&B 6度）",
                    text: "6度音程のダブルストップで上下にスライドすると、R&Bやソウルの極上フィル・インが簡単に作れます。",
                    lickTitle: "R&B 6度音程ダブルストップ・フィル",
                    steps: [
                        LickStep.doubleStop(3, 1, "/", 1, 0, "/"),
                        LickStep.doubleStop(3, 2, "", 1, 2, ""),
                        LickStep.doubleStop(3, 4, "", 1, 4, ""),
                        LickStep.doubleStop(3, 1, "~", 1, 0, "~")
                    ]
                ),
                ScaleTipItem(
                    styleName: "Allman Brothers 風",
                    text: "\(tok(2))から\(tok(4))へのハンマリングやスライドを多用すると、明るく歌うようなサザンロック風フレーズになります。",
                    lickTitle: "サザンロック・スライドフレーズ",
                    steps: [LickStep(4, 2), LickStep(3, -1, "/"), LickStep(3, 1), LickStep(2, 0), LickStep(2, 2), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "John Mayer 風（ネオソウル）",
                    text: "\(tok(9))から\(tok(0))へ解決させ、ハンマリングで「こぶし」を効かせるとネオソウル／R&Bらしいメロウな響きになります。",
                    lickTitle: "ネオソウル・ハンマリングライン",
                    steps: [LickStep(5, 2, "h"), LickStep(5, 4), LickStep(4, 2), LickStep(3, -1, "h"), LickStep(3, 1), LickStep(4, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Derek Trucks 風",
                    text: "\(tok(2))を全音チョーキングして\(tok(4))に届かせると、感情のこもったメロディックなリードになります。",
                    lickTitle: "2度→長3度 泣きのベンド",
                    steps: [LickStep(3, -1, "b"), LickStep(2, 0), LickStep(2, 2, "b"), LickStep(1, 0), LickStep(2, 2), LickStep(2, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "B.B. King（Sweet）風",
                    text: "マイナーペンタと融合させて、明るい場面で\(tok(4))や\(tok(9))を混ぜると一気にプロっぽい表現力が出ます。",
                    lickTitle: "♭3→3 ミックス・スイートリック",
                    steps: [LickStep(3, 0, "h"), LickStep(3, 1), LickStep(2, 0), LickStep(2, 2), LickStep(1, 0), LickStep(2, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Jeff Beck 風",
                    text: "スライドと微妙なベンドで音程を滑らかに繋ぐと、ボーカルのように表情豊かなメジャーペンタになります。",
                    lickTitle: "ボーカル風スライド＆ベンド",
                    steps: [LickStep(2, 0, "/"), LickStep(2, 2), LickStep(1, 0, "b"), LickStep(1, 0), LickStep(2, 2), LickStep(2, 0, "~")]
                )
            ]

        case .blues:
            return [
                ScaleTipItem(
                    styleName: "ブルース常套句（ターンアラウンド）",
                    text: "ブルース進行の最終小節（V7）では、6度音程を半音ずつ下降させるターンアラウンドを入れると一気に本場感が出ます。",
                    lickTitle: "6度半音下降ターンアラウンド",
                    steps: [
                        LickStep.doubleStop(3, 4, "", 1, 3, ""),
                        LickStep.doubleStop(3, 3, "", 1, 2, ""),
                        LickStep.doubleStop(3, 2, "", 1, 1, ""),
                        LickStep.doubleStop(3, 1, "", 1, 0, ""),
                        LickStep(5, 2, "~")
                    ]
                ),
                ScaleTipItem(
                    styleName: "Gary Moore 風（山椒スパイス）",
                    text: "ブルーノート\(tok(6))は料理の山椒のようなスパイス。伸ばしすぎず\(tok(5)) ↔ \(tok(7))の経過音で効かせると自然です。",
                    lickTitle: "ブルーノート経過リック",
                    steps: [LickStep(3, 2), LickStep(3, 3), LickStep(3, 2), LickStep(3, 0), LickStep(4, 2), LickStep(4, 0), LickStep(4, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Albert King 風",
                    text: "\(tok(5))から半音チョーキングで\(tok(6))に触れてすぐ戻すと、鋭い泣きのブルースニュアンスが出ます。",
                    lickTitle: "半音ベンド＆鋭いビブラート",
                    steps: [LickStep(2, 3, "b"), LickStep(1, 0), LickStep(2, 3), LickStep(2, 0), LickStep(3, 3, "p"), LickStep(3, 2), LickStep(3, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Joe Bonamassa 風",
                    text: "下降フレーズで\(tok(7)) → \(tok(6)) → \(tok(5)) → \(tok(3)) → \(tok(0))と一気に駆け降りると王道のキメになります。",
                    lickTitle: "ブルーノート高速下降ラン",
                    steps: [LickStep(2, 0), LickStep(3, 3, "p"), LickStep(3, 2, "p"), LickStep(3, 0), LickStep(4, 2), LickStep(4, 0), LickStep(5, 2), LickStep(5, 1), LickStep(5, 0), LickStep(6, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Eric Gales 風",
                    text: "\(tok(6))を拍の表ではなく裏拍（弱拍）に置くと、濁らずにカッコいいモダンブルースのうねりが生まれます。",
                    lickTitle: "モダンブルース・シンコペーション",
                    steps: [LickStep(5, 0, "h"), LickStep(5, 1), LickStep(5, 2), LickStep(4, 0), LickStep(4, 2), LickStep(3, 0), LickStep(3, 3), LickStep(3, 2), LickStep(4, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "コード感チョーキング（I7→IV7）",
                    text: "I7では長3度方向へ、IV7では\(tok(10))（IV7の3度）を狙って着地すると、同じブルーススケールでもコード進行が聴こえます。",
                    lickTitle: "コード着地ブルーノート・アプローチ",
                    steps: [LickStep(3, 0, "h"), LickStep(3, 1), LickStep(2, 0), LickStep(3, 3, "p"), LickStep(3, 2), LickStep(2, 3, "~")]
                )
            ]

        case .major:
            return [
                ScaleTipItem(
                    styleName: "Steve Lukather 風",
                    text: "\(tok(5))はアボイドになりやすいため経過音で使い、\(tok(4))や\(tok(11))に着地すると安定します。",
                    lickTitle: "AOR・長3度＆長7度着地",
                    steps: [LickStep(4, 1, "h"), LickStep(4, 2), LickStep(3, -1), LickStep(3, 1), LickStep(3, 2), LickStep(3, 1, "~")]
                ),
                ScaleTipItem(
                    styleName: "Eric Johnson 風",
                    text: "1音飛ばしの3度インターバルで弾くと、単調なスケール練習から脱却して美しいメロディラインになります。",
                    lickTitle: "3度インターバル・カスケード",
                    steps: [LickStep(4, 2), LickStep(3, 1), LickStep(3, -1), LickStep(3, 2), LickStep(3, 1), LickStep(2, 0), LickStep(2, 2), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "John Petrucci 風",
                    text: "\(tok(11))をロングトーンで響かせてから\(tok(0))へ半音上げると、爽やかで壮大なメロディになります。",
                    lickTitle: "長7度→ルート半音解決",
                    steps: [LickStep(3, 1), LickStep(2, 0), LickStep(2, 2), LickStep(2, 4, "~"), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Tom Quayle 風",
                    text: "\(tok(2))や\(tok(9))をフレーズの終わり（着地点）に使うと、フュージョン風の洒落た響きになります。",
                    lickTitle: "モダンフュージョン・9th着地",
                    steps: [LickStep(4, 2), LickStep(3, 1), LickStep(2, 0), LickStep(2, 2), LickStep(1, 0), LickStep(1, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Wes Montgomery（Maj7）風",
                    text: "3度上（IIIm7）のアルペジオを重ねる意識で\(tok(4))・\(tok(7))・\(tok(11))・\(tok(2))を弾くと極上のmaj9サウンドになります。",
                    lickTitle: "3度上アルペジオ・maj9ライン",
                    steps: [LickStep(3, 1), LickStep(2, 0), LickStep(2, 4), LickStep(1, 2), LickStep(1, 0), LickStep(2, 4, "~")]
                )
            ]

        case .naturalMinor:
            return [
                ScaleTipItem(
                    styleName: "David Gilmour 風",
                    text: "\(tok(8))を\(tok(7))へ半音下げて解決させると、マイナーらしい切ない表情が出ます。",
                    lickTitle: "♭6→5 切ない泣きの解決",
                    steps: [LickStep(3, 2), LickStep(2, 0), LickStep(2, 1, "~"), LickStep(2, 0, "~"), LickStep(3, 0), LickStep(4, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Gary Moore（バラード）風",
                    text: "\(tok(2))を強調して伸ばすと、マイナーペンタにはない哀愁のあるメロウな響きになります。",
                    lickTitle: "9thロングトーン・マイナーバラード",
                    steps: [LickStep(4, 2), LickStep(3, 0), LickStep(3, 2), LickStep(2, 0), LickStep(1, 0), LickStep(1, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Slash 風",
                    text: "\(tok(3))と\(tok(7))を軸にしつつ、アクセントとして\(tok(8))を1回だけ混ぜるとドラマチックに映えます。",
                    lickTitle: "ロックバラード・♭6アクセント",
                    steps: [LickStep(2, 0, "h"), LickStep(2, 1, "p"), LickStep(2, 0), LickStep(3, 2), LickStep(3, 0), LickStep(4, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Santana（マイナー）風",
                    text: "\(tok(10)) → \(tok(0))の柔らかい解決を使うと、歌うようなマイナーフレーズになります。",
                    lickTitle: "ラテンロック・サステインライン",
                    steps: [LickStep(2, 3), LickStep(2, 1), LickStep(2, 0), LickStep(3, 2), LickStep(2, 0), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "次世代ペンタ（+9th/+♭6）",
                    text: "マイナーペンタの合間に\(tok(2))と\(tok(8))を1音ずつ足すだけで、スケール臭くならずに表現幅がぐっと広がります。",
                    lickTitle: "ペンタ＋2音 ドラマチック拡張",
                    steps: [LickStep(3, -1, "h"), LickStep(3, 0), LickStep(3, 2), LickStep(2, 1, "p"), LickStep(2, 0), LickStep(3, 0), LickStep(4, 2, "~")]
                )
            ]

        case .dorian:
            return [
                ScaleTipItem(
                    styleName: "Carlos Santana 風",
                    text: "特性音の\(tok(9))を強調すると、マイナーペンタにはない都会的でおしゃれな響きになります。",
                    lickTitle: "Oye Como Va 風 ドリアン6度リック",
                    steps: [LickStep(3, 0), LickStep(3, 2), LickStep(2, 0), LickStep(2, 2, "~"), LickStep(2, 0), LickStep(3, 2), LickStep(4, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Robben Ford 風",
                    text: "\(tok(3))と\(tok(9))のトライトーンを意識して絡めると、ファンキー＆ジャジーなドリアン感が際立ちます。",
                    lickTitle: "♭3と6度のトライトーン・ライン",
                    steps: [LickStep(3, 0), LickStep(2, 2), LickStep(2, 0), LickStep(3, 2), LickStep(3, 0), LickStep(4, -1), LickStep(4, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Larry Carlton 風",
                    text: "フレーズの着地点に\(tok(2))（9th）や\(tok(9))（13th）を選ぶと、一発モノのグルーヴが洗練されます。",
                    lickTitle: "Mr.335 都会的9th/13th着地",
                    steps: [LickStep(4, 0, "h"), LickStep(4, 2), LickStep(3, 0), LickStep(2, 0), LickStep(2, 2), LickStep(1, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Cory Wong 風（R&Bファンク）",
                    text: "単音カッティングでは\(tok(10))を鉄板の軸にしつつ、要所で\(tok(3))と\(tok(9))を跳ねさせると極上ファンクになります。",
                    lickTitle: "ファンク・16ビート単音カッティング",
                    steps: [LickStep(4, 2), LickStep(3, 0), LickStep(2, 0), LickStep(2, 2, "p"), LickStep(2, 0), LickStep(2, 3), LickStep(1, 0)]
                ),
                ScaleTipItem(
                    styleName: "R&B 6度ダブルストップ（Dorian）",
                    text: "ドリアン上で6度音程の2音和音を滑らせると、マイナー一発のR&B／シティポップでおしゃれなフィルが作れます。",
                    lickTitle: "ドリアン6度ダブルストップ",
                    steps: [
                        LickStep.doubleStop(3, 0, "", 1, 0, ""),
                        LickStep.doubleStop(3, 2, "", 1, 2, ""),
                        LickStep.doubleStop(3, 4, "", 1, 3, ""),
                        LickStep.doubleStop(3, 2, "~", 1, 2, "~")
                    ]
                )
            ]

        case .phrygian:
            return [
                ScaleTipItem(
                    styleName: "Paco de Lucía 風",
                    text: "特性音の\(tok(1))から\(tok(0))へ半音降りる動きを入れると、スパニッシュ／エキゾチックな雰囲気が出ます。",
                    lickTitle: "フラメンコ・♭2→R トリル解決",
                    steps: [LickStep(1, 1, "p"), LickStep(1, 0), LickStep(2, 3), LickStep(2, 1), LickStep(2, 0), LickStep(1, 1, "p"), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Marty Friedman 風",
                    text: "\(tok(0))と\(tok(1))を交互に絡めると、エキゾチックでスリリングなメタルリードになります。",
                    lickTitle: "エキゾチック・半音アプローチ",
                    steps: [LickStep(4, 2), LickStep(4, 3), LickStep(3, 0), LickStep(3, 2), LickStep(2, 0), LickStep(2, 1), LickStep(1, 1), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Kirk Hammett 風",
                    text: "\(tok(8)) → \(tok(7))と\(tok(1)) → \(tok(0))の2箇所の半音下降を組み合わせると強烈な個性が出ます。",
                    lickTitle: "スラッシュメタル・フリジアンリフ",
                    steps: [LickStep(6, 0), LickStep(6, 1), LickStep(6, 0), LickStep(5, 3), LickStep(5, 2), LickStep(5, 0), LickStep(6, 1), LickStep(6, 0)]
                ),
                ScaleTipItem(
                    styleName: "Al Di Meola 風",
                    text: "低音で\(tok(0))を刻みながら上声で\(tok(1))・\(tok(3))・\(tok(5))を動かすとスパニッシュフュージョン感が出ます。",
                    lickTitle: "スパニッシュ・オルタネイトラン",
                    steps: [LickStep(4, 2), LickStep(4, 3), LickStep(3, 0), LickStep(4, 3), LickStep(4, 2), LickStep(4, 0), LickStep(5, 3), LickStep(5, 2, "~")]
                )
            ]

        case .lydian:
            return [
                ScaleTipItem(
                    styleName: "Steve Vai 風",
                    text: "特性音の\(tok(6, fallbackDegree: "♯4"))をロングトーンやアルペジオの頂点に置くと、浮遊感のある広がりが生まれます。",
                    lickTitle: "浮遊感♯4トップノート・リック",
                    steps: [LickStep(4, 2), LickStep(3, 1), LickStep(2, 0), LickStep(1, 0), LickStep(1, 2), LickStep(3, 3, "~")]
                ),
                ScaleTipItem(
                    styleName: "Joe Satriani 風",
                    text: "\(tok(6, fallbackDegree: "♯4"))から\(tok(7))へ半音解決させると、映画音楽のような幻想的な響きになります。",
                    lickTitle: "♯4→5 幻想的レガートライン",
                    steps: [LickStep(3, 1, "h"), LickStep(3, 3), LickStep(2, 0), LickStep(2, 2), LickStep(2, 4), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Eric Johnson（Lydian）風",
                    text: "メジャートライアドに全音上のトライアドを重ねると、リディアン特有の明るい浮遊フレーズが作れます。",
                    lickTitle: "アッパー・トライアド分散和音",
                    steps: [LickStep(4, 2), LickStep(3, 1), LickStep(2, 0), LickStep(4, 4), LickStep(3, 3), LickStep(2, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Plini 風",
                    text: "\(tok(11))と\(tok(6, fallbackDegree: "♯4"))を響かせると、モダンプログレ／ネオソウル風の洗練されたサウンドになります。",
                    lickTitle: "モダンプログレ・ワイドインターバル",
                    steps: [LickStep(4, 2), LickStep(2, 0), LickStep(3, 3), LickStep(2, 4), LickStep(1, 2), LickStep(1, 0, "~")]
                )
            ]

        case .mixolydian:
            return [
                ScaleTipItem(
                    styleName: "R&B 7th（全音下トライアド）",
                    text: "ドミナント7th上で全音下のメジャートライアド（\(tok(10))・\(tok(2))・\(tok(5))）を弾くと、極上の9th/11th R&Bサウンドになります。",
                    lickTitle: "全音下トライアド（♭VII）フィル",
                    steps: [LickStep(4, 0), LickStep(3, -1), LickStep(3, 2), LickStep(2, 3), LickStep(2, 2), LickStep(2, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Jerry Garcia 風",
                    text: "\(tok(4))と\(tok(10))のトライトーンを意識すると、ブルースやファンクのドミナント感が際立ちます。",
                    lickTitle: "ジャムバンド・トライトーンライン",
                    steps: [LickStep(4, 0), LickStep(3, 1), LickStep(2, 0), LickStep(2, 2), LickStep(2, 3), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Robben Ford（7th）風",
                    text: "\(tok(3))から\(tok(4))への半音ハンマリングを混ぜると、ブルースとミクソリディアンが自然に融合します。",
                    lickTitle: "♭3→3 ブルース・ミクソリディアン融合",
                    steps: [LickStep(3, 0, "h"), LickStep(3, 1), LickStep(2, 0), LickStep(2, 3), LickStep(2, 2), LickStep(2, 0), LickStep(3, 1, "~")]
                ),
                ScaleTipItem(
                    styleName: "Cory Wong（Mixolydian）風",
                    text: "\(tok(9))（13th）をカッティングや単音フレーズのアクセントにすると、ファンキーな躍動感が出ます。",
                    lickTitle: "ファンキー13thアクセント",
                    steps: [LickStep(4, 2), LickStep(4, 0), LickStep(3, 1), LickStep(2, 0), LickStep(2, 2), LickStep(2, 3), LickStep(1, 0)]
                ),
                ScaleTipItem(
                    styleName: "Larry Carlton（7th）風",
                    text: "\(tok(10)) → \(tok(9)) → \(tok(7))の下降ラインは、ロック〜ジャズまで幅広く使える万能フレーズです。",
                    lickTitle: "♭7→6→5 王道ドミナント下降",
                    steps: [LickStep(2, 3), LickStep(2, 2), LickStep(2, 0), LickStep(3, 2), LickStep(3, 1), LickStep(4, 2, "~")]
                )
            ]

        case .locrian:
            return [
                ScaleTipItem(
                    styleName: "Joe Pass 風",
                    text: "m7♭5のコードトーン（\(tok(0))・\(tok(3))・\(tok(6))・\(tok(10))）を軸に、\(tok(5))を加えると綺麗にまとまります。",
                    lickTitle: "ジャズ・m7♭5アルペジオライン",
                    steps: [LickStep(4, 2), LickStep(3, 0), LickStep(3, 3), LickStep(2, 3), LickStep(3, 2), LickStep(3, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Kurt Rosenwinkel 風",
                    text: "\(tok(6))と\(tok(1))が不安定さを生むため、m7♭5上で次の V7 への橋渡しとして使うと効果的です。",
                    lickTitle: "モダンジャズ・♭5強調フレーズ",
                    steps: [LickStep(3, 3), LickStep(3, 2), LickStep(3, 0), LickStep(4, 3), LickStep(4, 2), LickStep(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Allan Holdsworth 風",
                    text: "\(tok(1))は強く伸ばさず経過音として扱い、\(tok(3))や\(tok(6))に着地させるとコード感が保てます。",
                    lickTitle: "レガート・ハーフディミニッシュ",
                    steps: [LickStep(4, 0, "h"), LickStep(4, 2), LickStep(4, 3), LickStep(3, 0, "h"), LickStep(3, 2), LickStep(3, 3, "~")]
                ),
                ScaleTipItem(
                    styleName: "Marty Friedman（Locrian）風",
                    text: "マイナー2-5-1の II 小節で\(tok(6))を印象的に鳴らすと、続く V7 への緊張感がスムーズに繋がります。",
                    lickTitle: "ダーク・♭5アプローチ",
                    steps: [LickStep(5, 0), LickStep(5, 1), LickStep(4, 0), LickStep(4, 2), LickStep(3, 0), LickStep(3, 3, "~")]
                )
            ]

        case .harmonicMinor:
            return [
                ScaleTipItem(
                    styleName: "Yngwie Malmsteen 風",
                    text: "\(tok(8)) → \(tok(11))の増2度インターバルを活かすと、クラシカルでドラマチックなフレーズになります。",
                    lickTitle: "ネオクラシカル・増2度シーケンス",
                    steps: [LickStep(2, 1), LickStep(2, 4), LickStep(1, 0), LickStep(2, 4), LickStep(2, 1), LickStep(2, 0), LickStep(3, 2), LickStep(3, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Ritchie Blackmore 風",
                    text: "\(tok(11))から\(tok(0))へ半音上がる強い導音の動きを意識すると、メロディに明確な終止感が出ます。",
                    lickTitle: "様式美ハードロック・導音解決",
                    steps: [LickStep(4, 1, "h"), LickStep(4, 2), LickStep(3, 0), LickStep(3, 2), LickStep(2, 0), LickStep(2, 1), LickStep(2, 4), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Jason Becker 風",
                    text: "ディミニッシュアルペジオ（\(tok(11))・\(tok(2))・\(tok(5))・\(tok(8))）を絡めると華麗に決まります。",
                    lickTitle: "ディミニッシュ分散アルペジオ",
                    steps: [LickStep(4, 1), LickStep(3, -1), LickStep(3, 2), LickStep(2, 1), LickStep(2, 4), LickStep(1, 2), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Django Reinhardt 風",
                    text: "\(tok(8))を強調してから\(tok(7))へ落とす動きは、ジプシージャズの情熱的なマイナーに相性抜群です。",
                    lickTitle: "ジプシースウィング・マイナー解決",
                    steps: [LickStep(2, 4), LickStep(1, 0), LickStep(2, 1), LickStep(2, 0), LickStep(3, 2), LickStep(3, 0), LickStep(4, 2, "~")]
                )
            ]

        case .melodicMinor:
            return [
                ScaleTipItem(
                    styleName: "Pat Metheny 風",
                    text: "\(tok(3))と\(tok(11))の対比が魅力。\(tok(9))や\(tok(2))を絡めるとジャズらしい洗練感が出ます。",
                    lickTitle: "リリカル・ジャズマイナー9th",
                    steps: [LickStep(4, 2), LickStep(3, 0), LickStep(2, 0), LickStep(2, 2), LickStep(2, 4), LickStep(1, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "John Scofield 風",
                    text: "mM7コード上で\(tok(11))をトップノートに置くと、ミステリアスで大人っぽい響きになります。",
                    lickTitle: "ジャズファンク・mM7アウト感",
                    steps: [LickStep(3, 0), LickStep(3, 2), LickStep(2, 0), LickStep(2, 2), LickStep(2, 4, "~"), LickStep(1, 0)]
                ),
                ScaleTipItem(
                    styleName: "Mike Stern 風",
                    text: "3度上（\(tok(3))）から始まるオーギュメントトライアドを意識すると、モダンジャズ風のラインが作れます。",
                    lickTitle: "ビバップ・オーギュメント展開",
                    steps: [LickStep(3, 0), LickStep(2, 0), LickStep(2, 4), LickStep(1, 0), LickStep(2, 2), LickStep(2, 0), LickStep(3, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Scott Henderson 風",
                    text: "\(tok(0))・\(tok(2))・\(tok(3))・\(tok(7))・\(tok(9))の5音に絞ると、扱いやすいジャズマイナーペンタとして使えます。",
                    lickTitle: "ジャズマイナーペンタ・5音グルーヴ",
                    steps: [LickStep(4, 2), LickStep(3, -1), LickStep(3, 0), LickStep(2, 0), LickStep(2, 2), LickStep(1, 0, "~")]
                )
            ]

        case .altered:
            return [
                ScaleTipItem(
                    styleName: "John Scofield（Altered）風",
                    text: "\(tok(1, fallbackDegree: "♭9"))・\(tok(3, fallbackDegree: "♯9"))・\(tok(6, fallbackDegree: "♭5"))・\(tok(8, fallbackDegree: "♯5"))の緊張音を、次の I コードへ半音解決させると決まります。",
                    lickTitle: "オルタードテンション緊張→解決",
                    steps: [LickStep(3, 1), LickStep(3, 3), LickStep(2, 1), LickStep(2, 3), LickStep(1, 1), LickStep(1, 3), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Pat Martino 風",
                    text: "半音上のメロディックマイナーと同じ指板配置なので、慣れた運指を1フレット上げる感覚で弾けます。",
                    lickTitle: "半音上マイナー思考ビバップ",
                    steps: [LickStep(4, 3), LickStep(3, 1), LickStep(3, 3), LickStep(2, 1), LickStep(2, 3), LickStep(1, 1, "~")]
                ),
                ScaleTipItem(
                    styleName: "Mike Stern（V7）風",
                    text: "\(tok(4))と\(tok(10))のガイドトーンを押さえつつオルタードテンションを散らすと説得力が出ます。",
                    lickTitle: "ガイドトーン軸オルタードライン",
                    steps: [LickStep(4, 0), LickStep(3, 1), LickStep(3, 3), LickStep(2, 1), LickStep(3, 3), LickStep(3, 1), LickStep(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Kurt Rosenwinkel（V7）風",
                    text: "V7小節の後半2拍だけオルタードを入れると、解決時のカタルシスが最大限に引き立ちます。",
                    lickTitle: "後半2拍オルタード・アプローチ",
                    steps: [LickStep(2, 3), LickStep(2, 1), LickStep(3, 3), LickStep(3, 1), LickStep(3, 0), LickStep(4, 3), LickStep(4, 2, "~")]
                )
            ]

        case .halfDiminished:
            return [
                ScaleTipItem(
                    styleName: "Pat Martino（m7♭5）風",
                    text: "ナチュラル\(tok(2))が入ることでロクリアンより滑らか。m7♭5上で\(tok(6))と\(tok(2))を絡めるとモダンに響きます。",
                    lickTitle: "ロクリアン♮2 スムースライン",
                    steps: [LickStep(4, 2), LickStep(3, -1), LickStep(3, 0), LickStep(3, 3), LickStep(2, 1), LickStep(2, 3, "~")]
                ),
                ScaleTipItem(
                    styleName: "Julian Lage 風",
                    text: "短3度上のメロディックマイナーと同じ配置なので、3フレット上の運指イメージで素早く展開できます。",
                    lickTitle: "歌うハーフディミニッシュ9th",
                    steps: [LickStep(3, 0), LickStep(3, 2), LickStep(3, 3), LickStep(2, 1), LickStep(3, 3), LickStep(3, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Jonathan Kreisberg 風",
                    text: "\(tok(2))（9th）から\(tok(3))へ繋ぐ動きを入れると、ジャズのマイナー2-5-1が一気に垢抜けます。",
                    lickTitle: "9th→♭3 モダン2-5-1アプローチ",
                    steps: [LickStep(3, -1, "h"), LickStep(3, 0), LickStep(3, 3), LickStep(2, 3), LickStep(2, 1), LickStep(3, 3, "~")]
                ),
                ScaleTipItem(
                    styleName: "Grant Green 風",
                    text: "\(tok(6))と\(tok(10))を意識して次の V7 の3度・♭9へ滑らかに繋ぐのがコツです。",
                    lickTitle: "ブルージー・ハーフディミニッシュ",
                    steps: [LickStep(4, 0), LickStep(4, 2), LickStep(3, 0), LickStep(3, 3), LickStep(3, 2), LickStep(3, 0, "~")]
                )
            ]

        case .wholeTone:
            return [
                ScaleTipItem(
                    styleName: "Thelonious Monk 風",
                    text: "すべて全音間隔の対称スケール。\(tok(6, fallbackDegree: "♯4"))や\(tok(8, fallbackDegree: "♯5"))を含む浮遊フレーズで緊張感を作れます。",
                    lickTitle: "全音上昇・浮遊ターンアラウンド",
                    steps: [LickStep(4, 2), LickStep(4, 4), LickStep(3, 1), LickStep(3, 3), LickStep(2, 1), LickStep(2, 3, "~")]
                ),
                ScaleTipItem(
                    styleName: "Allan Holdsworth（WT）風",
                    text: "2フレット（全音）ずつ同じパターンを横にずらせるため、印象的なシーケンスフレーズが作れます。",
                    lickTitle: "全音シフト・対称レガート",
                    steps: [LickStep(3, 1, "h"), LickStep(3, 3), LickStep(2, 1, "h"), LickStep(2, 3), LickStep(1, 0, "h"), LickStep(1, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "John Scofield（WT）風",
                    text: "V7のターンアラウンドなど短い区間でスパイスとして使うと、不思議でおしゃれなアウト感が出ます。",
                    lickTitle: "ドミナント・スパイス下降",
                    steps: [LickStep(1, 2), LickStep(1, 0), LickStep(2, 3), LickStep(2, 1), LickStep(3, 3), LickStep(3, 1, "~")]
                ),
                ScaleTipItem(
                    styleName: "Wayne Krantz 風",
                    text: "オーギュメントトライアド（\(tok(0))・\(tok(4))・\(tok(8, fallbackDegree: "♯5"))）の分散和音から入ると綺麗にハマります。",
                    lickTitle: "オーギュメント分散フレーズ",
                    steps: [LickStep(4, 2), LickStep(3, 1), LickStep(2, 1), LickStep(1, 0), LickStep(2, 3), LickStep(3, 3, "~")]
                )
            ]

        case .combDim:
            return [
                ScaleTipItem(
                    styleName: "Robben Ford（CombDim）風",
                    text: "半音・全音が交互に並ぶ8音スケール。3フレット（短3度）ごとに同じ運指をずらすとジャズ・フュージョン感が出ます。",
                    lickTitle: "短3度シフト・コンディミリリック",
                    steps: [LickStep(4, 2), LickStep(4, 3), LickStep(3, 0), LickStep(3, 1), LickStep(3, 3), LickStep(2, 0), LickStep(2, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Scott Henderson（7th）風",
                    text: "ドミナント7thの\(tok(4))・\(tok(10))に加え、♭9・♯9・♯11・13をすべて含む万能ドミナントスケールです。",
                    lickTitle: "13th＆♯11 モダンドミナント",
                    steps: [LickStep(3, 1), LickStep(3, 3), LickStep(2, 0), LickStep(2, 2), LickStep(2, 3), LickStep(1, 1), LickStep(1, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Greg Howe 風",
                    text: "3フレット飛ばしの対称パターンで駆け上がってからトニックへ着地すると、スリリングな展開が作れます。",
                    lickTitle: "フュージョン・対称上昇ラン",
                    steps: [LickStep(4, 0, "h"), LickStep(4, 2), LickStep(4, 3), LickStep(3, 0, "h"), LickStep(3, 1), LickStep(3, 3), LickStep(2, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Michael Brecker 風",
                    text: "\(tok(9))（13th）が入っているため、オルタードよりも少し明るく都会的なドミナントサウンドになります。",
                    lickTitle: "サックス風・ディミニッシュモチーフ",
                    steps: [LickStep(2, 2), LickStep(2, 0), LickStep(3, 3), LickStep(3, 1), LickStep(3, 0), LickStep(4, 3), LickStep(4, 2, "~")]
                )
            ]

        case .hmp5Below:
            return [
                ScaleTipItem(
                    styleName: "Django Reinhardt（V7）風",
                    text: "\(tok(4))と\(tok(1))の増2度が特徴。マイナーキーの V7 から Im へ解決する直前で使うと強烈に映えます。",
                    lickTitle: "ジプシージャズ・V7増2度下降",
                    steps: [LickStep(2, 0), LickStep(3, 2), LickStep(3, 1), LickStep(4, 3), LickStep(4, 2), LickStep(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Yngwie Malmsteen（HMP5）風",
                    text: "完全4度上のハーモニックマイナーと同じ音並びなので、解決先マイナーキーの響きを先取りできます。",
                    lickTitle: "ネオクラシカル・スパニッシュV7",
                    steps: [LickStep(1, 0), LickStep(1, 1), LickStep(1, 4), LickStep(1, 1), LickStep(1, 0), LickStep(2, 3), LickStep(2, 1), LickStep(2, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Al Di Meola（HMP5）風",
                    text: "\(tok(4)) → \(tok(1)) → \(tok(0))の下降ラインは、スパニッシュ系の王道フレーズです。",
                    lickTitle: "フラメンコフュージョン・速弾きモチーフ",
                    steps: [LickStep(3, 1), LickStep(4, 3), LickStep(4, 2), LickStep(3, 1), LickStep(3, 2), LickStep(2, 0), LickStep(2, 1), LickStep(2, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Marty Friedman（HMP5）風",
                    text: "\(tok(8))（♭13）と\(tok(1))（♭9）を強調すると、V7(♭9,♭13) の哀愁ある緊張感がくっきり出ます。",
                    lickTitle: "♭13＆♭9 哀愁ドミナントフレーズ",
                    steps: [LickStep(2, 1), LickStep(2, 0), LickStep(3, 2), LickStep(3, 1), LickStep(4, 3), LickStep(4, 2, "~")]
                )
            ]
        }
    }
}

// MARK: - Overlay Scale Hybrid Lick Generator

public enum OverlayLickGenerator {
    public static func hybridTips(
        primary: ScaleType,
        secondary: ScaleType,
        root: PitchClass,
        preferFlat: Bool,
        labelMode: MarkerLabelMode,
        instrument: Instrument
    ) -> [ScaleTipItem] {
        guard primary != secondary else { return [] }

        let primarySet = Set(primary.intervals)
        let addedIntervals = secondary.intervals.filter { !primarySet.contains($0) }.sorted()

        func tok(_ semitones: Int) -> String {
            switch labelMode {
            case .degree:
                return secondary.degreeLabel(forInterval: semitones)
            case .noteName:
                let deg = secondary.degreeLabel(forInterval: semitones)
                let noteName = root.transposed(by: semitones).displayName(preferFlat: preferFlat)
                return "\(deg)（\(noteName)）"
            }
        }

        func b(_ bassString: Int, _ offset: Int, _ suffix: String = "", rhythm: LickRhythm? = nil) -> LickStep {
            LickStep(bassString + 2, offset, suffix, rhythm: rhythm)
        }

        let pair: Set<ScaleType> = [primary, secondary]

        // 1. Curated iconic hybrid combinations (Guitar & Bass)
        if pair == [.minorPentatonic, .dorian] {
            if instrument == .bass {
                return [
                    ScaleTipItem(
                        styleName: "重ね技：Jaco / Pino 風",
                        text: "マイナーペンタの骨組みに、ドリアンの\(tok(2))と\(tok(9))を差し込むと、一発モノのグルーヴが一気に都会的になります。",
                        lickTitle: "ペンタ＋ドリアン（2・6度）ポケットライン",
                        steps: [b(4, 0), b(4, 2), b(4, 3), b(3, 2), b(3, 4), b(2, 0), b(2, 2), b(3, 4, "~")]
                    ),
                    ScaleTipItem(
                        styleName: "重ね技：Bootsy / ファンク風",
                        text: "ペンタの\(tok(10))→\(tok(0))にドリアン特性音の\(tok(9))を1音だけ足すだけで、ファンクの洒落たフィルが完成します。",
                        lickTitle: "ドリアン6度差し込みファンクフィル",
                        steps: [b(4, 0, "", rhythm: .quarter), b(2, 0, "h"), b(2, 2), b(1, 0), b(2, -1), b(2, 0), b(2, 2, "~", rhythm: .quarter)]
                    )
                ]
            } else {
                return [
                    ScaleTipItem(
                        styleName: "重ね技：Santana / Carlton 風",
                        text: "マイナーペンタの定番運指に、ドリアン特有の\(tok(2))と\(tok(9))を1音ずつ混ぜるだけで、おしゃれなフュージョン感が出ます。",
                        lickTitle: "ペンタ＋ドリアン（2・6度）歌うライン",
                        steps: [LickStep(4, 2), LickStep(3, -1, "h"), LickStep(3, 0), LickStep(3, 2), LickStep(2, 0), LickStep(2, 2, "~"), LickStep(2, 0), LickStep(3, 0, "~")]
                    ),
                    ScaleTipItem(
                        styleName: "重ね技：Robben Ford 風",
                        text: "マイナーペンタの\(tok(3))とドリアンの\(tok(9))を行き来すると、ブルージーさと都会的なジャズ感が絶妙に融合します。",
                        lickTitle: "♭3とナチュラル6度のハイブリッド",
                        steps: [LickStep(3, 0), LickStep(2, 2), LickStep(2, 3), LickStep(2, 2), LickStep(2, 0), LickStep(3, 2), LickStep(3, 0), LickStep(4, 2, "~")]
                    )
                ]
            }
        }

        if pair == [.minorPentatonic, .majorPentatonic] {
            if instrument == .bass {
                return [
                    ScaleTipItem(
                        styleName: "重ね技：James Jamerson 風",
                        text: "マイナーペンタの\(tok(3))からメジャーペンタの\(tok(4))へ半音ハンマリングすると、ソウル／R&Bの王道グルーヴになります。",
                        lickTitle: "♭3→3 メジャー＆マイナー融合ベース",
                        steps: [b(4, 0), b(4, 3, "h"), b(4, 4), b(3, 2), b(3, 4), b(2, 2), b(2, 0), b(4, 0, "~")]
                    )
                ]
            } else {
                return [
                    ScaleTipItem(
                        styleName: "重ね技：B.B. King / Clapton 風",
                        text: "マイナーペンタの\(tok(3))からメジャーペンタの\(tok(4))へ滑らかに繋ぎ、\(tok(9))を混ぜると甘くブルージーな王道ソロになります。",
                        lickTitle: "メジャー＆マイナーペンタ融合リック",
                        steps: [LickStep(4, 2), LickStep(3, 0, "h"), LickStep(3, 1), LickStep(2, 0), LickStep(2, 2), LickStep(1, 0), LickStep(2, 3), LickStep(2, 0, "~")]
                    ),
                    ScaleTipItem(
                        styleName: "重ね技：Eric Johnson 風",
                        text: "上昇はメジャーペンタ（\(tok(2))・\(tok(4))・\(tok(9))）で明るく駆け上がり、下降はマイナーペンタで渋く着地する対比が強力です。",
                        lickTitle: "上昇メジャー×下降マイナー・ハイブリッド",
                        steps: [LickStep(4, 2), LickStep(3, -1), LickStep(3, 1), LickStep(2, 0), LickStep(2, 2), LickStep(2, 3, "p"), LickStep(2, 0), LickStep(3, 0, "~")]
                    )
                ]
            }
        }

        if pair == [.minorPentatonic, .mixolydian] || pair == [.blues, .mixolydian] {
            if instrument == .bass {
                return [
                    ScaleTipItem(
                        styleName: "重ね技：Jaco / Rocco 風",
                        text: "ペンタの太いボトムにミクソリディアンの\(tok(4))と\(tok(9))を混ぜると、ブルース＆ファンクの7thコード感がくっきり出ます。",
                        lickTitle: "ペンタ＋ミクソリディアン 7thライン",
                        steps: [b(4, 0), b(4, 3, "h"), b(4, 4), b(3, 2), b(3, 4), b(2, 0), b(2, 2), b(2, 0, "~")]
                    )
                ]
            } else {
                return [
                    ScaleTipItem(
                        styleName: "重ね技：Robben Ford / Larry Carlton 風",
                        text: "マイナーペンタにミクソリディアンの\(tok(4))と\(tok(9))を融合させると、ブルース進行の7thコードでプロ級の説得力が出ます。",
                        lickTitle: "ペンタ＋ミクソリディアン 7thハイブリッド",
                        steps: [LickStep(3, 0, "h"), LickStep(3, 1), LickStep(2, 0), LickStep(2, 2), LickStep(2, 3), LickStep(2, 2), LickStep(2, 0), LickStep(3, 1, "~")]
                    )
                ]
            }
        }

        // 2. Dynamic universal hybrid generator for ANY other scale combination!
        guard !addedIntervals.isEmpty else { return [] }
        let addedNames = addedIntervals.prefix(3).map(tok).joined(separator: "・")

        // Build a playable ascending-and-resolving TAB using root + primary anchor + added color tones
        let candidateIntervals = [0] + Array(primary.intervals.dropFirst().prefix(2)) + Array(addedIntervals.prefix(3)) + [0]
        let dynamicSteps: [LickStep] = candidateIntervals.enumerated().map { idx, semitone in
            let isLast = (idx == candidateIntervals.count - 1)
            let suffix = isLast ? "~" : ""
            if instrument == .bass {
                let (bs, off) = bassPosition(forSemitone: semitone)
                return b(bs, off, suffix, rhythm: isLast ? .quarter : .eighth)
            } else {
                let (gs, off) = guitarPosition(forSemitone: semitone)
                return LickStep(gs, off, suffix, rhythm: isLast ? .quarter : .eighth)
            }
        }

        return [
            ScaleTipItem(
                styleName: "重ね技：\(primary.shortName)×\(secondary.shortName)",
                text: "\(primary.shortName)を軸に、重ねた\(secondary.shortName)の追加音「\(addedNames)」を経過音やアクセントで混ぜると独特のカラーが出ます。",
                lickTitle: "\(secondary.shortName)の追加音（\(addedNames)）ブレンド",
                steps: dynamicSteps
            )
        ]
    }

    private static func guitarPosition(forSemitone s: Int) -> (Int, Int) {
        switch ((s % 12) + 12) % 12 {
        case 0: return (4, 2)
        case 1: return (4, 3)
        case 2: return (3, -1)
        case 3: return (3, 0)
        case 4: return (3, 1)
        case 5: return (3, 2)
        case 6: return (3, 3)
        case 7: return (2, 0)
        case 8: return (2, 1)
        case 9: return (2, 2)
        case 10: return (2, 3)
        case 11: return (2, 4)
        default: return (4, 2)
        }
    }

    private static func bassPosition(forSemitone s: Int) -> (Int, Int) {
        switch ((s % 12) + 12) % 12 {
        case 0: return (4, 0)
        case 1: return (4, 1)
        case 2: return (4, 2)
        case 3: return (4, 3)
        case 4: return (3, -1)
        case 5: return (3, 0)
        case 6: return (3, 1)
        case 7: return (3, 2)
        case 8: return (3, 3)
        case 9: return (3, 4)
        case 10: return (2, 0)
        case 11: return (2, 1)
        default: return (4, 0)
        }
    }
}
