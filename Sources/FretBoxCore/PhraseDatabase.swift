import Foundation

// MARK: - Phrase Genre & Difficulty

public enum PhraseGenre: String, CaseIterable, Codable, Sendable, Identifiable {
    case blues
    case rnb
    case funk
    case jazz
    case rock
    case fusion
    case cityPop

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .blues: return "ブルース"
        case .rnb: return "R&B / ソウル"
        case .funk: return "ファンク"
        case .jazz: return "ジャズ"
        case .rock: return "ロック"
        case .fusion: return "フュージョン"
        case .cityPop: return "シティポップ"
        }
    }
}

// MARK: - JSON DTOs

public struct PhraseNoteDTO: Codable, Equatable, Sendable {
    /// String number: 1...6 for guitar, 1...4 for bass
    public let s: Int
    /// Fret offset relative to root anchor on lowest string
    public let o: Int
    /// Optional technique suffix ("", "b", "¼", "h", "p", "/", "~")
    public let t: String?

    public init(s: Int, o: Int, t: String? = nil) {
        self.s = s
        self.o = o
        self.t = t
    }
}

public struct PhraseStepDTO: Codable, Equatable, Sendable {
    public let n: [PhraseNoteDTO]
    /// Optional rhythm override: "q" (quarter), "8" (eighth), "t" (triplet), "16" (sixteenth), "h" (half)
    public let r: String?

    public init(n: [PhraseNoteDTO], r: String? = nil) {
        self.n = n
        self.r = r
    }
}

public struct RelativeChordBarDTO: Codable, Equatable, Hashable, Sendable {
    /// Semitone offset relative to song key (0...11)
    public let o: Int
    /// Chord quality for this bar
    public let q: ChordQuality
    /// Optional dominant V7 override flag
    public let isV7: Bool?

    public init(o: Int, q: ChordQuality, isV7: Bool? = nil) {
        self.o = o
        self.q = q
        self.isV7 = isV7
    }

    public func toChordBar(id: Int, key: PitchClass) -> ChordBar {
        let normalizedOffset = ((o % 12) + 12) % 12
        return ChordBar(
            id: id,
            root: key.transposed(by: normalizedOffset),
            quality: q,
            isDominantV7: isV7 ?? (q == .dom7 && normalizedOffset == 7)
        )
    }
}

public struct PhraseRecord: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let instrument: Instrument
    public let primaryScale: ScaleType
    public let overlayScale: ScaleType?
    public let artistStyle: String
    public let genre: PhraseGenre
    public let difficulty: Int
    public let title: String
    /// Tip text supporting `{d:<semitones>}` or `{d:<semitones>:<overrideDegree>}` tokens
    public let tipTemplate: String
    /// Optional groove hint: "q", "8", "t", "16"
    public let groove: String?
    public let steps: [PhraseStepDTO]
    public let sourceTag: String?
    public let bars: Int?
    /// Optional bar-by-bar chord progression relative to the current key (for 4/6/8/12-bar lines)
    public let chordProgression: [RelativeChordBarDTO]?

    public var isOverlay: Bool { overlayScale != nil }

    public var resolvedBarCount: Int {
        if let bars, bars >= 1 { return bars }
        let defaultBeats = Self.parseRhythm(groove)?.beats ?? 0.5
        var cursor = 0.0
        var lastStart = 0.0
        for step in steps {
            lastStart = cursor
            cursor += (Self.parseRhythm(step.r)?.beats ?? defaultBeats)
        }
        return max(1, Int(floor((lastStart + 0.001) / 4.0)) + 1)
    }

    public var difficultyStars: String {
        let clamped = min(max(difficulty, 1), 3)
        return String(repeating: "★", count: clamped) + String(repeating: "☆", count: 3 - clamped)
    }

    public func toScaleTipItem(
        root: PitchClass,
        preferFlat: Bool,
        labelMode: MarkerLabelMode
    ) -> ScaleTipItem {
        let refScale = overlayScale ?? primaryScale
        let renderedText = Self.renderTemplate(
            tipTemplate,
            scale: refScale,
            root: root,
            preferFlat: preferFlat,
            labelMode: labelMode
        )

        let lickSteps: [LickStep] = steps.map { dto in
            let notes: [LickNote] = dto.n.map { n in
                // Bass strings 1...4 map to guitar strings 3...6 in LickStep's unified G-D-A-E coordinate space
                let mappedString = (instrument == .bass) ? (n.s + 2) : n.s
                return LickNote(mappedString, n.o, n.t ?? "")
            }
            return LickStep(notes: notes, rhythm: Self.parseRhythm(dto.r))
        }

        return ScaleTipItem(
            id: id,
            styleName: artistStyle,
            text: renderedText,
            lickTitle: title,
            steps: lickSteps,
            genre: genre,
            difficulty: difficulty,
            sourceTag: sourceTag,
            explicitGroove: Self.parseRhythm(groove),
            isOverlay: isOverlay,
            barCount: resolvedBarCount,
            chordProgression: chordProgression
        )
    }

    private static func parseRhythm(_ code: String?) -> LickRhythm? {
        guard let code else { return nil }
        switch code {
        case "q": return .quarter
        case "8": return .eighth
        case "t": return .triplet
        case "16": return .sixteenth
        case "h": return .half
        default: return nil
        }
    }

    /// Expands `{d:<semitones>}` or `{d:<semitones>:<fallbackDegree>}` into degree or degree(noteName).
    static func renderTemplate(
        _ template: String,
        scale: ScaleType,
        root: PitchClass,
        preferFlat: Bool,
        labelMode: MarkerLabelMode
    ) -> String {
        var output = ""
        var index = template.startIndex
        while index < template.endIndex {
            if template[index] == "{",
               let close = template[index...].firstIndex(of: "}") {
                let inner = String(template[template.index(after: index)..<close])
                let parts = inner.split(separator: ":")
                if parts.count >= 2, parts[0] == "d", let semitones = Int(parts[1]) {
                    let fallback = parts.count >= 3 ? String(parts[2]) : nil
                    let deg = fallback ?? scale.degreeLabel(forInterval: semitones)
                    switch labelMode {
                    case .degree:
                        output += deg
                    case .noteName:
                        let note = root.transposed(by: semitones).displayName(preferFlat: preferFlat)
                        output += "\(deg)（\(note)）"
                    }
                    index = template.index(after: close)
                    continue
                }
            }
            output.append(template[index])
            index = template.index(after: index)
        }
        return output
    }
}

// MARK: - PhraseDatabase

public final class PhraseDatabase: Sendable {
    public static let shared = PhraseDatabase()

    public let singlePhrases: [PhraseRecord]
    public let overlayPhrases: [PhraseRecord]

    public var allPhrases: [PhraseRecord] {
        singlePhrases + overlayPhrases
    }

    public init() {
        self.singlePhrases = Self.loadJSON(named: "licks_single")
        self.overlayPhrases = Self.loadJSON(named: "licks_overlay")
    }

    public func singleItems(
        for scale: ScaleType,
        instrument: Instrument,
        root: PitchClass,
        preferFlat: Bool,
        labelMode: MarkerLabelMode,
        genre: PhraseGenre? = nil
    ) -> [ScaleTipItem] {
        singlePhrases
            .filter { record in
                record.instrument == instrument &&
                record.primaryScale == scale &&
                (genre == nil || record.genre == genre)
            }
            .map { $0.toScaleTipItem(root: root, preferFlat: preferFlat, labelMode: labelMode) }
    }

    public func overlayItems(
        primary: ScaleType,
        secondary: ScaleType,
        instrument: Instrument,
        root: PitchClass,
        preferFlat: Bool,
        labelMode: MarkerLabelMode,
        genre: PhraseGenre? = nil
    ) -> [ScaleTipItem] {
        guard primary != secondary else { return [] }
        let pair: Set<ScaleType> = [primary, secondary]
        return overlayPhrases
            .filter { record in
                guard record.instrument == instrument, let ov = record.overlayScale else { return false }
                let recordPair: Set<ScaleType> = [record.primaryScale, ov]
                return recordPair == pair && (genre == nil || record.genre == genre)
            }
            .map { $0.toScaleTipItem(root: root, preferFlat: preferFlat, labelMode: labelMode) }
    }

    /// Returns all phrases (single + overlay) for the given instrument, for cross-scale strict filtering.
    public func allItems(
        forInstrument instrument: Instrument,
        root: PitchClass,
        preferFlat: Bool,
        labelMode: MarkerLabelMode,
        genre: PhraseGenre? = nil
    ) -> [ScaleTipItem] {
        allPhrases
            .filter { record in
                record.instrument == instrument &&
                (genre == nil || record.genre == genre)
            }
            .map { $0.toScaleTipItem(root: root, preferFlat: preferFlat, labelMode: labelMode) }
    }

    private static func loadJSON(named filename: String) -> [PhraseRecord] {
        let candidateBundles: [Bundle] = [
            Bundle.module,
            Bundle.main
        ]

        var resolvedURL: URL?
        for bundle in candidateBundles {
            if let url = bundle.url(forResource: filename, withExtension: "json") {
                resolvedURL = url
                break
            }
            if let nested = bundle.url(forResource: "FretBox_FretBoxCore", withExtension: "bundle"),
               let nestedBundle = Bundle(url: nested),
               let url = nestedBundle.url(forResource: filename, withExtension: "json") {
                resolvedURL = url
                break
            }
        }

        guard let url = resolvedURL,
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([PhraseRecord].self, from: data) else {
            return []
        }
        return decoded
    }
}
