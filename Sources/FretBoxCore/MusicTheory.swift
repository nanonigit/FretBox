import Foundation

// MARK: - PitchClass

public enum PitchClass: Int, CaseIterable, Codable, Sendable, Identifiable {
    case c = 0
    case cSharp = 1
    case d = 2
    case eFlat = 3
    case e = 4
    case f = 5
    case fSharp = 6
    case g = 7
    case aFlat = 8
    case a = 9
    case bFlat = 10
    case b = 11

    public var id: Int { rawValue }

    public var sharpName: String {
        switch self {
        case .c: return "C"
        case .cSharp: return "C♯"
        case .d: return "D"
        case .eFlat: return "D♯"
        case .e: return "E"
        case .f: return "F"
        case .fSharp: return "F♯"
        case .g: return "G"
        case .aFlat: return "G♯"
        case .a: return "A"
        case .bFlat: return "A♯"
        case .b: return "B"
        }
    }

    public var flatName: String {
        switch self {
        case .c: return "C"
        case .cSharp: return "D♭"
        case .d: return "D"
        case .eFlat: return "E♭"
        case .e: return "E"
        case .f: return "F"
        case .fSharp: return "G♭"
        case .g: return "G"
        case .aFlat: return "A♭"
        case .a: return "A"
        case .bFlat: return "B♭"
        case .b: return "B"
        }
    }

    public var keySelectorLabel: String {
        switch self {
        case .cSharp: return "C♯ / D♭"
        case .eFlat: return "E♭"
        case .fSharp: return "F♯ / G♭"
        case .aFlat: return "A♭ / G♯"
        case .bFlat: return "B♭"
        default: return sharpName
        }
    }

    public var prefersFlats: Bool {
        switch self {
        case .f, .bFlat, .eFlat, .aFlat, .cSharp:
            return true
        default:
            return false
        }
    }

    public func displayName(preferFlat: Bool) -> String {
        preferFlat ? flatName : sharpName
    }

    public func transposed(by semitones: Int) -> PitchClass {
        let normalized = ((rawValue + semitones) % 12 + 12) % 12
        return PitchClass(rawValue: normalized) ?? .c
    }

    public func interval(to other: PitchClass) -> Int {
        ((other.rawValue - rawValue) % 12 + 12) % 12
    }

    public static func degreeLabel(forSemitones semitones: Int) -> String {
        let normalized = ((semitones % 12) + 12) % 12
        switch normalized {
        case 0: return "R"
        case 1: return "♭2"
        case 2: return "2"
        case 3: return "♭3"
        case 4: return "3"
        case 5: return "4"
        case 6: return "♭5"
        case 7: return "5"
        case 8: return "♭6"
        case 9: return "6"
        case 10: return "♭7"
        case 11: return "7"
        default: return "R"
        }
    }
}

// MARK: - Instrument

public enum Instrument: String, CaseIterable, Codable, Sendable, Identifiable {
    case guitar
    case bass

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .guitar: return "ギター（6弦）"
        case .bass: return "ベース（4弦）"
        }
    }

    public var shortName: String {
        switch self {
        case .guitar: return "ギター"
        case .bass: return "ベース"
        }
    }

    /// MIDI note numbers from 1st string (highest) to lowest string.
    public var openStringMidiNotes: [Int] {
        switch self {
        case .guitar:
            return [64, 59, 55, 50, 45, 40] // E4, B3, G3, D3, A2, E2
        case .bass:
            return [43, 38, 33, 28]         // G2, D2, A1, E1
        }
    }

    public var stringCount: Int { openStringMidiNotes.count }

    public func pitchClass(stringIndex: Int, fret: Int) -> PitchClass {
        guard openStringMidiNotes.indices.contains(stringIndex) else { return .c }
        let midi = openStringMidiNotes[stringIndex] + fret
        let pc = ((midi % 12) + 12) % 12
        return PitchClass(rawValue: pc) ?? .c
    }
}

// MARK: - ScaleType

public enum ScaleType: String, CaseIterable, Codable, Sendable, Identifiable {
    // Primary 5
    case minorPentatonic
    case majorPentatonic
    case blues
    case major
    case naturalMinor

    // Additional 12
    case dorian
    case phrygian
    case lydian
    case mixolydian
    case locrian
    case harmonicMinor
    case melodicMinor
    case altered
    case halfDiminished
    case wholeTone
    case combDim
    case hmp5Below

    public var id: String { rawValue }

    public static let primaryScales: [ScaleType] = [
        .minorPentatonic, .majorPentatonic, .blues, .major, .naturalMinor
    ]

    public static let otherScales: [ScaleType] = [
        .dorian, .phrygian, .lydian, .mixolydian, .locrian,
        .harmonicMinor, .melodicMinor, .altered, .halfDiminished,
        .wholeTone, .combDim, .hmp5Below
    ]

    public var isPrimary: Bool {
        Self.primaryScales.contains(self)
    }

    public var shortName: String {
        switch self {
        case .minorPentatonic: return "マイナーペンタ"
        case .majorPentatonic: return "メジャーペンタ"
        case .blues: return "ブルース"
        case .major: return "メジャー"
        case .naturalMinor: return "マイナー"
        case .dorian: return "ドリアン"
        case .phrygian: return "フリジアン"
        case .lydian: return "リディアン"
        case .mixolydian: return "ミクソリディアン"
        case .locrian: return "ロクリアン"
        case .harmonicMinor: return "ハーモニックマイナー"
        case .melodicMinor: return "メロディックマイナー"
        case .altered: return "オルタード"
        case .halfDiminished: return "ハーフディミニッシュ"
        case .wholeTone: return "ホールトーン"
        case .combDim: return "コンディミ"
        case .hmp5Below: return "HMP5ビロウ"
        }
    }

    public var displayName: String {
        switch self {
        case .minorPentatonic: return "マイナーペンタトニック"
        case .majorPentatonic: return "メジャーペンタトニック"
        case .blues: return "ブルーススケール"
        case .major: return "メジャースケール"
        case .naturalMinor: return "ナチュラルマイナー"
        case .dorian: return "ドリアン"
        case .phrygian: return "フリジアン"
        case .lydian: return "リディアン"
        case .mixolydian: return "ミクソリディアン"
        case .locrian: return "ロクリアン"
        case .harmonicMinor: return "ハーモニックマイナー"
        case .melodicMinor: return "メロディックマイナー"
        case .altered: return "オルタード"
        case .halfDiminished: return "ハーフディミニッシュ（ロクリアン♮2）"
        case .wholeTone: return "ホールトーン"
        case .combDim: return "コンディミ（コンビネーション・オブ・ディミニッシュ）"
        case .hmp5Below: return "HMP5ビロウ（ハーモニックマイナー・パーフェクト5thビロウ）"
        }
    }

    public var intervals: [Int] {
        switch self {
        case .minorPentatonic: return [0, 3, 5, 7, 10]
        case .majorPentatonic: return [0, 2, 4, 7, 9]
        case .blues: return [0, 3, 5, 6, 7, 10]
        case .major: return [0, 2, 4, 5, 7, 9, 11]
        case .naturalMinor: return [0, 2, 3, 5, 7, 8, 10]
        case .dorian: return [0, 2, 3, 5, 7, 9, 10]
        case .phrygian: return [0, 1, 3, 5, 7, 8, 10]
        case .lydian: return [0, 2, 4, 6, 7, 9, 11]
        case .mixolydian: return [0, 2, 4, 5, 7, 9, 10]
        case .locrian: return [0, 1, 3, 5, 6, 8, 10]
        case .harmonicMinor: return [0, 2, 3, 5, 7, 8, 11]
        case .melodicMinor: return [0, 2, 3, 5, 7, 9, 11]
        case .altered: return [0, 1, 3, 4, 6, 8, 10]
        case .halfDiminished: return [0, 2, 3, 5, 6, 8, 10]
        case .wholeTone: return [0, 2, 4, 6, 8, 10]
        case .combDim: return [0, 1, 3, 4, 6, 7, 9, 10]
        case .hmp5Below: return [0, 1, 4, 5, 7, 8, 10]
        }
    }

    public func degreeLabel(forInterval interval: Int) -> String {
        let normalized = ((interval % 12) + 12) % 12
        if self == .lydian && normalized == 6 { return "♯4" }
        if self == .altered {
            switch normalized {
            case 1: return "♭9"
            case 3: return "♯9"
            case 6: return "♭5"
            case 8: return "♯5"
            default: break
            }
        }
        if self == .wholeTone {
            switch normalized {
            case 6: return "♯4"
            case 8: return "♯5"
            default: break
            }
        }
        return PitchClass.degreeLabel(forSemitones: normalized)
    }

    public func pitchClasses(root: PitchClass) -> Set<PitchClass> {
        Set(intervals.map { root.transposed(by: $0) })
    }
}

// MARK: - ChordQuality

public enum ChordQuality: String, CaseIterable, Codable, Sendable, Identifiable {
    case maj7
    case dom7
    case m7
    case m7b5
    case dim7
    case mMaj7
    case sixth

    public var id: String { rawValue }

    public var symbol: String {
        switch self {
        case .maj7: return "maj7"
        case .dom7: return "7"
        case .m7: return "m7"
        case .m7b5: return "m7♭5"
        case .dim7: return "dim7"
        case .mMaj7: return "mM7"
        case .sixth: return "6"
        }
    }

    public var triadIntervals: [Int] {
        switch self {
        case .maj7, .dom7, .sixth:
            return [0, 4, 7]
        case .m7, .mMaj7:
            return [0, 3, 7]
        case .m7b5, .dim7:
            return [0, 3, 6]
        }
    }

    public var seventhIntervals: [Int] {
        switch self {
        case .maj7: return [0, 4, 7, 11]
        case .dom7: return [0, 4, 7, 10]
        case .m7: return [0, 3, 7, 10]
        case .m7b5: return [0, 3, 6, 10]
        case .dim7: return [0, 3, 6, 9]
        case .mMaj7: return [0, 3, 7, 11]
        case .sixth: return [0, 4, 7, 9]
        }
    }

    public func intervals(voicing: VoicingSize) -> [Int] {
        switch voicing {
        case .triad: return triadIntervals
        case .tetrad: return seventhIntervals
        }
    }

    public var defaultScale: ScaleType {
        switch self {
        case .maj7, .sixth: return .major
        case .dom7: return .mixolydian
        case .m7: return .dorian
        case .m7b5: return .halfDiminished
        case .dim7: return .combDim
        case .mMaj7: return .melodicMinor
        }
    }

    /// MIDI notes for organ comping in the clear midrange (G3–G4 root).
    public func organMidiNotes(root: PitchClass) -> [Int] {
        let base = 60 + root.rawValue
        let adjustedBase = base > 67 ? base - 12 : base
        return seventhIntervals.map { adjustedBase + $0 }
    }

    /// MIDI note for bass root (E2–D#3 range for clear audibility on laptop speakers & headphones).
    public func bassRootMidi(root: PitchClass) -> Int {
        let raw = 40 + ((root.rawValue - 4 + 12) % 12)
        return raw
    }
}

// MARK: - VoicingSize

public enum VoicingSize: String, CaseIterable, Codable, Sendable, Identifiable {
    case triad
    case tetrad

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .triad: return "トライアド（3音）"
        case .tetrad: return "四和音（4音）"
        }
    }
}

// MARK: - ProgressionType & ChordBar

public struct ChordBar: Equatable, Hashable, Codable, Sendable, Identifiable {
    public let id: Int
    public let root: PitchClass
    public let quality: ChordQuality
    public let isDominantV7: Bool

    public init(id: Int, root: PitchClass, quality: ChordQuality, isDominantV7: Bool = false) {
        self.id = id
        self.root = root
        self.quality = quality
        self.isDominantV7 = isDominantV7
    }

    public func symbol(preferFlat: Bool) -> String {
        "\(root.displayName(preferFlat: preferFlat))\(quality.symbol)"
    }

    public func romanDegreeSymbol(relativeTo key: PitchClass) -> String {
        let interval = key.interval(to: root)
        let numeral: String
        switch interval {
        case 0: numeral = "I"
        case 1: numeral = "♭II"
        case 2: numeral = "II"
        case 3: numeral = "♭III"
        case 4: numeral = "III"
        case 5: numeral = "IV"
        case 6: numeral = "♭V"
        case 7: numeral = "V"
        case 8: numeral = "♭VI"
        case 9: numeral = "VI"
        case 10: numeral = "♭VII"
        case 11: numeral = "VII"
        default: numeral = "I"
        }
        return "\(numeral)\(quality.symbol)"
    }
}

public enum ChordBarDisplayStyle: String, CaseIterable, Codable, Sendable, Identifiable {
    case chordName
    case degree
    case both

    public var id: String { rawValue }

    public var shortName: String {
        switch self {
        case .chordName: return "コード"
        case .degree: return "度数"
        case .both: return "両方"
        }
    }
}

public enum ProgressionType: String, CaseIterable, Codable, Sendable, Identifiable {
    case oneChord
    case bluesMajor
    case bluesMinor
    case turnaround1625Major
    case turnaround1625Minor

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .oneChord: return "コード一発"
        case .bluesMajor: return "ブルース メジャー"
        case .bluesMinor: return "ブルース マイナー"
        case .turnaround1625Major: return "1625 メジャー"
        case .turnaround1625Minor: return "1625 マイナー"
        }
    }

    public var isMultiBar: Bool {
        self != .oneChord
    }

    public func bars(key: PitchClass, oneChordQuality: ChordQuality) -> [ChordBar] {
        switch self {
        case .oneChord:
            return [ChordBar(id: 0, root: key, quality: oneChordQuality, isDominantV7: oneChordQuality == .dom7)]

        case .bluesMajor:
            let spec: [(Int, ChordQuality, Bool)] = [
                (0, .dom7, false), (5, .dom7, false), (0, .dom7, false), (0, .dom7, false),
                (5, .dom7, false), (5, .dom7, false), (0, .dom7, false), (0, .dom7, false),
                (7, .dom7, true),  (5, .dom7, false), (0, .dom7, false), (7, .dom7, true)
            ]
            return spec.enumerated().map { idx, item in
                ChordBar(id: idx, root: key.transposed(by: item.0), quality: item.1, isDominantV7: item.2)
            }

        case .bluesMinor:
            let spec: [(Int, ChordQuality, Bool)] = [
                (0, .m7, false),   (5, .m7, false),   (0, .m7, false),  (0, .m7, false),
                (5, .m7, false),   (5, .m7, false),   (0, .m7, false),  (0, .m7, false),
                (8, .maj7, false), (7, .dom7, true),  (0, .m7, false),  (7, .dom7, true)
            ]
            return spec.enumerated().map { idx, item in
                ChordBar(id: idx, root: key.transposed(by: item.0), quality: item.1, isDominantV7: item.2)
            }

        case .turnaround1625Major:
            let spec: [(Int, ChordQuality, Bool)] = [
                (0, .maj7, false),
                (9, .m7, false),
                (2, .m7, false),
                (7, .dom7, true)
            ]
            return spec.enumerated().map { idx, item in
                ChordBar(id: idx, root: key.transposed(by: item.0), quality: item.1, isDominantV7: item.2)
            }

        case .turnaround1625Minor:
            let spec: [(Int, ChordQuality, Bool)] = [
                (0, .m7, false),
                (8, .maj7, false),
                (2, .m7b5, false),
                (7, .dom7, true)
            ]
            return spec.enumerated().map { idx, item in
                ChordBar(id: idx, root: key.transposed(by: item.0), quality: item.1, isDominantV7: item.2)
            }
        }
    }
}

// MARK: - V7 Scale Override

public enum V7ScaleOverride: String, CaseIterable, Codable, Sendable, Identifiable {
    case none
    case altered
    case wholeTone
    case combDim
    case hmp5Below

    public var id: String { rawValue }

    public var scaleType: ScaleType? {
        switch self {
        case .none: return nil
        case .altered: return .altered
        case .wholeTone: return .wholeTone
        case .combDim: return .combDim
        case .hmp5Below: return .hmp5Below
        }
    }

    public func displayName(defaultLabel: String) -> String {
        switch self {
        case .none: return "変えない（\(defaultLabel)）"
        case .altered: return "オルタード"
        case .wholeTone: return "ホールトーン"
        case .combDim: return "コンディミ"
        case .hmp5Below: return "HMP5ビロウ"
        }
    }
}

// MARK: - Superimposition ("黄色い丸")

public enum SuperimpositionOption: String, CaseIterable, Codable, Sendable, Identifiable {
    case currentChord
    case thirdUp
    case fifthUp
    case seventhUp
    case sixthUp
    case domSecond
    case domFlatThird
    case domFlatFifth
    case domFlatSixth

    public var id: String { rawValue }

    public static func availableOptions(for progression: ProgressionType, activeBar: ChordBar) -> [SuperimpositionOption] {
        var base: [SuperimpositionOption] = [.currentChord, .thirdUp, .fifthUp, .seventhUp, .sixthUp]
        if progression.isMultiBar || activeBar.quality == .dom7 {
            base.append(contentsOf: [.domSecond, .domFlatThird, .domFlatFifth, .domFlatSixth])
        }
        return base
    }

    public func resolvedChord(over bar: ChordBar) -> (root: PitchClass, quality: ChordQuality, degreesSummary: String) {
        switch self {
        case .currentChord:
            return (bar.root, bar.quality, "R・3・5・7")

        case .thirdUp:
            switch bar.quality {
            case .maj7, .sixth:
                return (bar.root.transposed(by: 4), .m7, "3・5・7・9")
            case .dom7:
                return (bar.root.transposed(by: 4), .m7b5, "3・5・♭7・9")
            case .m7:
                return (bar.root.transposed(by: 3), .maj7, "♭3・5・♭7・9")
            case .m7b5:
                return (bar.root.transposed(by: 3), .m7, "♭3・♭5・♭7・9")
            case .dim7:
                return (bar.root.transposed(by: 3), .dim7, "♭3・♭5・6・R")
            case .mMaj7:
                return (bar.root.transposed(by: 3), .maj7, "♭3・5・7・9")
            }

        case .fifthUp:
            switch bar.quality {
            case .maj7, .sixth:
                return (bar.root.transposed(by: 7), .dom7, "5・7・9・11")
            case .dom7:
                return (bar.root.transposed(by: 7), .m7, "5・♭7・9・11")
            case .m7:
                return (bar.root.transposed(by: 7), .m7, "5・♭7・9・11")
            case .m7b5:
                return (bar.root.transposed(by: 6), .maj7, "♭5・♭7・♭9・11")
            case .dim7:
                return (bar.root.transposed(by: 6), .dim7, "♭5・6・R・♭3")
            case .mMaj7:
                return (bar.root.transposed(by: 7), .dom7, "5・7・9・11")
            }

        case .seventhUp:
            switch bar.quality {
            case .maj7, .sixth:
                return (bar.root.transposed(by: 11), .m7, "7・9・♯11・13")
            case .dom7:
                return (bar.root.transposed(by: 10), .maj7, "♭7・9・11・13")
            case .m7:
                return (bar.root.transposed(by: 10), .maj7, "♭7・9・11・13")
            case .m7b5:
                return (bar.root.transposed(by: 10), .m7, "♭7・♭9・11・♭13")
            case .dim7:
                return (bar.root.transposed(by: 9), .dim7, "6・R・♭3・♭5")
            case .mMaj7:
                return (bar.root.transposed(by: 11), .m7b5, "7・9・11・13")
            }

        case .sixthUp:
            switch bar.quality {
            case .maj7, .sixth:
                return (bar.root.transposed(by: 9), .m7, "13・R・3・5")
            case .dom7:
                return (bar.root.transposed(by: 9), .m7, "13・R・3・5")
            case .m7:
                return (bar.root.transposed(by: 9), .m7b5, "13・R・♭3・5")
            case .m7b5:
                return (bar.root.transposed(by: 8), .maj7, "♭13・R・♭3・♭5")
            case .dim7:
                return (bar.root.transposed(by: 9), .dim7, "6・R・♭3・♭5")
            case .mMaj7:
                return (bar.root.transposed(by: 9), .m7b5, "13・R・♭3・5")
            }

        case .domSecond:
            return (bar.root.transposed(by: 2), .maj7, "9・♯11・13")
        case .domFlatThird:
            return (bar.root.transposed(by: 3), .maj7, "♯9・5・♭7")
        case .domFlatFifth:
            return (bar.root.transposed(by: 6), .maj7, "♭5・♭7・♭9")
        case .domFlatSixth:
            return (bar.root.transposed(by: 8), .maj7, "♭13・R・♯9")
        }
    }

    public func label(over bar: ChordBar, preferFlat: Bool) -> String {
        if self == .currentChord {
            return "鳴っているコード"
        }
        let resolved = resolvedChord(over: bar)
        let chordText = "\(resolved.root.displayName(preferFlat: preferFlat))\(resolved.quality.symbol)"
        let prefix: String
        switch self {
        case .currentChord: prefix = ""
        case .thirdUp: prefix = "3度上"
        case .fifthUp: prefix = "5度上"
        case .seventhUp: prefix = "7度上"
        case .sixthUp: prefix = "6度上"
        case .domSecond: prefix = "2度（US）"
        case .domFlatThird: prefix = "♭3度（US）"
        case .domFlatFifth: prefix = "♭5度（US）"
        case .domFlatSixth: prefix = "♭6度（US）"
        }
        return "\(prefix)（\(chordText)） \(resolved.degreesSummary)"
    }

    public func pitchClasses(over bar: ChordBar, voicing: VoicingSize) -> Set<PitchClass> {
        let resolved = resolvedChord(over: bar)
        return Set(resolved.quality.intervals(voicing: voicing).map { resolved.root.transposed(by: $0) })
    }
}

// MARK: - Display Enums & PositionBox

public enum FretboardDisplayMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case both
    case scaleOnly
    case chordTonesOnly

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .both: return "両方表示"
        case .scaleOnly: return "スケール"
        case .chordTonesOnly: return "コードトーンだけ"
        }
    }
}

public enum MarkerLabelMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case noteName
    case degree

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .noteName: return "音名（A・C）"
        case .degree: return "度数（R・♭3）"
        }
    }
}

public enum FretRangeOption: String, CaseIterable, Codable, Sendable, Identifiable {
    case auto
    case f12
    case f15
    case f19
    case f22

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .auto: return "自動"
        case .f12: return "12F"
        case .f15: return "15F"
        case .f19: return "19F"
        case .f22: return "22F"
        }
    }

    public func resolvedMaxFret(availableWidth: CGFloat) -> Int {
        switch self {
        case .auto:
            if availableWidth >= 980 { return 22 }
            if availableWidth >= 820 { return 19 }
            if availableWidth >= 680 { return 15 }
            return 12
        case .f12: return 12
        case .f15: return 15
        case .f19: return 19
        case .f22: return 22
        }
    }
}

public struct PositionBox: Equatable, Hashable, Codable, Sendable, Identifiable {
    public static let minFret = 0
    public static let maxFret = 22
    public static let maxBoxCount = 6

    public let id: UUID
    public var startFret: Int
    public var endFret: Int

    public init(id: UUID = UUID(), startFret: Int, endFret: Int) {
        self.id = id
        let clampedA = min(max(startFret, Self.minFret), Self.maxFret)
        let clampedB = min(max(endFret, Self.minFret), Self.maxFret)
        self.startFret = min(clampedA, clampedB)
        self.endFret = max(clampedA, clampedB)
    }

    public func contains(fret: Int) -> Bool {
        fret >= startFret && fret <= endFret
    }

    public func shifted(by delta: Int) -> PositionBox {
        let width = endFret - startFret
        let newStart = min(max(startFret + delta, Self.minFret), Self.maxFret - width)
        return PositionBox(id: id, startFret: newStart, endFret: newStart + width)
    }

    public func resized(startDelta: Int = 0, endDelta: Int = 0) -> PositionBox {
        let newStart = min(max(startFret + startDelta, Self.minFret), endFret)
        let newEnd = max(min(endFret + endDelta, Self.maxFret), newStart)
        return PositionBox(id: id, startFret: newStart, endFret: newEnd)
    }
}

// MARK: - Fretboard Cell State & Calculator

public struct FretCellMarker: Equatable, Sendable {
    public let pitchClass: PitchClass
    public let isRoot: Bool
    public let inPrimaryScale: Bool
    public let inSecondaryScale: Bool
    public let inChordTones: Bool
    public let label: String

    public var isVisible: Bool {
        inPrimaryScale || inSecondaryScale || inChordTones
    }
}

public struct ActiveScaleContext: Equatable, Sendable {
    public let root: PitchClass
    public let scale: ScaleType
    public let chordBar: ChordBar
    public let primaryPitchClasses: Set<PitchClass>
    public let secondaryPitchClasses: Set<PitchClass>
    public let chordTonePitchClasses: Set<PitchClass>
}

public enum FretboardCalculator {
    public static func activeContext(
        key: PitchClass,
        selectedScale: ScaleType,
        overlayEnabled: Bool,
        overlayScale: ScaleType,
        followChordScale: Bool,
        v7Override: V7ScaleOverride,
        superimposition: SuperimpositionOption,
        voicing: VoicingSize,
        activeBar: ChordBar
    ) -> ActiveScaleContext {
        let effectiveRoot: PitchClass
        let effectiveScale: ScaleType

        if activeBar.isDominantV7, let v7Scale = v7Override.scaleType {
            effectiveRoot = activeBar.root
            effectiveScale = v7Scale
        } else if followChordScale {
            effectiveRoot = activeBar.root
            effectiveScale = activeBar.quality.defaultScale
        } else {
            effectiveRoot = key
            effectiveScale = selectedScale
        }

        let primary = effectiveScale.pitchClasses(root: effectiveRoot)
        let secondary: Set<PitchClass> = overlayEnabled ? overlayScale.pitchClasses(root: effectiveRoot) : []
        let chordTones = superimposition.pitchClasses(over: activeBar, voicing: voicing)

        return ActiveScaleContext(
            root: effectiveRoot,
            scale: effectiveScale,
            chordBar: activeBar,
            primaryPitchClasses: primary,
            secondaryPitchClasses: secondary,
            chordTonePitchClasses: chordTones
        )
    }

    public static func marker(
        for pitchClass: PitchClass,
        context: ActiveScaleContext,
        displayMode: FretboardDisplayMode,
        labelMode: MarkerLabelMode,
        hideNonRoots: Bool
    ) -> FretCellMarker? {
        let isRoot = (displayMode == .chordTonesOnly)
            ? (pitchClass == context.chordBar.root)
            : (pitchClass == context.root)

        let rawPrimary = context.primaryPitchClasses.contains(pitchClass)
        let rawSecondary = context.secondaryPitchClasses.contains(pitchClass)
        let rawChord = context.chordTonePitchClasses.contains(pitchClass)

        let inPrimary: Bool
        let inSecondary: Bool
        let inChord: Bool

        switch displayMode {
        case .both:
            inPrimary = rawPrimary
            inSecondary = rawSecondary
            inChord = rawChord
        case .scaleOnly:
            inPrimary = rawPrimary
            inSecondary = rawSecondary
            inChord = false
        case .chordTonesOnly:
            inPrimary = false
            inSecondary = false
            inChord = rawChord
        }

        guard inPrimary || inSecondary || inChord else { return nil }
        if hideNonRoots && !isRoot { return nil }

        let labelRoot = (displayMode == .chordTonesOnly) ? context.chordBar.root : context.root
        let label: String
        switch labelMode {
        case .noteName:
            label = pitchClass.displayName(preferFlat: labelRoot.prefersFlats)
        case .degree:
            let interval = labelRoot.interval(to: pitchClass)
            label = context.scale.degreeLabel(forInterval: interval)
        }

        return FretCellMarker(
            pitchClass: pitchClass,
            isRoot: isRoot,
            inPrimaryScale: inPrimary,
            inSecondaryScale: inSecondary,
            inChordTones: inChord,
            label: label
        )
    }
}

// MARK: - Improvisation Advice Engine

public struct ImprovAdvice: Equatable, Sendable {
    public let primaryTip: String?
    public let scaleTips: [String]

    public var scaleTip: String {
        scaleTips.first ?? ""
    }

    public init(primaryTip: String?, scaleTips: [String]) {
        self.primaryTip = primaryTip
        self.scaleTips = scaleTips
    }
}

public enum ImprovAdvisor {
    public static func advice(
        context: ActiveScaleContext,
        superimposition: SuperimpositionOption,
        voicing: VoicingSize,
        displayMode: FretboardDisplayMode,
        labelMode: MarkerLabelMode = .noteName
    ) -> ImprovAdvice {
        let preferFlat = context.root.prefersFlats
        let chordBar = context.chordBar
        let chordName = chordBar.symbol(preferFlat: preferFlat)
        let intervals = chordBar.quality.intervals(voicing: voicing)

        func formatPitch(_ pc: PitchClass, relativeTo refRoot: PitchClass) -> String {
            switch labelMode {
            case .noteName:
                return pc.displayName(preferFlat: preferFlat)
            case .degree:
                return context.scale.degreeLabel(forInterval: refRoot.interval(to: pc))
            }
        }

        // 1. Primary tip (chord-vs-scale diff, superimposition, or guide-tone focus)
        let primaryTip: String?
        if displayMode == .chordTonesOnly {
            let thirdInterval = chordBar.quality.triadIntervals.count > 1 ? chordBar.quality.triadIntervals[1] : 4
            let seventhInterval = chordBar.quality.seventhIntervals.count > 3 ? chordBar.quality.seventhIntervals[3] : 10
            let thirdLabel = formatPitch(chordBar.root.transposed(by: thirdInterval), relativeTo: chordBar.root)
            let seventhLabel = formatPitch(chordBar.root.transposed(by: seventhInterval), relativeTo: chordBar.root)
            if labelMode == .degree {
                primaryTip = "※ コード「\(chordName)」のガイドトーン（\(thirdLabel)・\(seventhLabel)）をフレーズの着地点にするとコード進行がくっきり聴こえます。"
            } else {
                primaryTip = "※ コード「\(chordName)」のガイドトーン（3度: \(thirdLabel)・7度: \(seventhLabel)）をフレーズの着地点にするとコード進行がくっきり聴こえます。"
            }
        } else if superimposition != .currentChord && displayMode == .both {
            let resolved = superimposition.resolvedChord(over: chordBar)
            let upperChord = "\(resolved.root.displayName(preferFlat: preferFlat))\(resolved.quality.symbol)"
            primaryTip = "※ 黄色い丸「\(upperChord)」のアルペジオを混ぜると、\(chordName) 上で「\(resolved.degreesSummary)」のテンション感が出ます。"
        } else {
            // Detect chord tones of activeBar that are outside the active primary scale
            let missingNotes: [String] = intervals.compactMap { interval in
                let pc = chordBar.root.transposed(by: interval)
                guard !context.primaryPitchClasses.contains(pc) else { return nil }
                return formatPitch(pc, relativeTo: context.root)
            }
            if !missingNotes.isEmpty {
                let joined = missingNotes.joined(separator: "・")
                let unit = (labelMode == .degree) ? "度数" : "音"
                primaryTip = "※ コード「\(chordName)」の\(unit)「\(joined)」は、\(context.scale.displayName)にない音です。混ぜるとコード感が出ます。"
            } else {
                primaryTip = nil
            }
        }

        // 2. Scale-specific practical improvisation tips (4 per scale)
        let tips = scalePracticeTips(
            scale: context.scale,
            root: context.root,
            preferFlat: preferFlat,
            labelMode: labelMode
        )
        return ImprovAdvice(primaryTip: primaryTip, scaleTips: tips)
    }

    private static func scalePracticeTips(
        scale: ScaleType,
        root: PitchClass,
        preferFlat: Bool,
        labelMode: MarkerLabelMode
    ) -> [String] {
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
                "\(tok(3))をわずかにクォーターチョーキングしたり、\(tok(7))から\(tok(0))へ解決させるとブルージーに決まります。",
                "\(tok(5))を全音チョーキングして\(tok(7))へ持ち上げると、ロック・ブルースの定番クライマックスが作れます。",
                "まずは1つの囲みの中で3音（例：\(tok(0))・\(tok(3))・\(tok(5))）だけに絞ってリズムを変えると、歌うようなフレーズになります。",
                "\(tok(10))から\(tok(0))へハンマリングで入る動きを多用すると、グルーヴ感のある跳ねるフレーズになります。"
            ]
        case .majorPentatonic:
            return [
                "\(tok(2))から\(tok(4))へのハンマリングやスライドを多用すると、明るく歌うようなフレーズになります。",
                "\(tok(9))から\(tok(0))へ解決させると、カントリーやソウル風の心地よい浮遊感が出ます。",
                "\(tok(2))を全音チョーキングして\(tok(4))に届かせると、感情のこもったメロディックなリードになります。",
                "マイナーペンタと重ねて、明るい場面で\(tok(4))や\(tok(9))を混ぜると一気にプロっぽい表現力が出ます。"
            ]
        case .blues:
            return [
                "ブルーノート\(tok(6))は伸ばしすぎず、\(tok(5)) ↔ \(tok(7))の経過音として半音で繋ぐと自然です。",
                "\(tok(5))から半音チョーキングで\(tok(6))に触れてすぐ戻すと、泣きのブルースニュアンスが出ます。",
                "下降フレーズで\(tok(7)) → \(tok(6)) → \(tok(5)) → \(tok(3)) → \(tok(0))と一気に駆け降りると王道のキメになります。",
                "\(tok(6))を拍の表ではなく裏拍（弱拍）に置くと、濁らずにカッコいいうねりが生まれます。"
            ]
        case .major:
            return [
                "\(tok(5))はアボイドになりやすいため経過音で使い、\(tok(4))や\(tok(11))に着地すると安定します。",
                "1音飛ばしの3度インターバル（例：\(tok(0)) → \(tok(4)) → \(tok(2)) → \(tok(5))）で弾くと、単調なスケール練習から脱却できます。",
                "\(tok(11))をロングトーンで響かせてから\(tok(0))へ半音上げると、爽やかで洗練されたメロディになります。",
                "\(tok(2))や\(tok(9))をフレーズの終わり（着地点）に使うと、ポップス・フュージョン風の洒落た響きになります。"
            ]
        case .naturalMinor:
            return [
                "\(tok(8))を\(tok(7))へ半音下げて解決させると、マイナーらしい切ない表情が出ます。",
                "\(tok(2))を強調して伸ばすと、マイナーペンタにはない哀愁のあるメロウな響きになります。",
                "\(tok(3))と\(tok(7))を軸にしつつ、アクセントとして\(tok(8))を1回だけ混ぜるとドラマチックに映えます。",
                "\(tok(10)) → \(tok(0))の柔らかい解決を使うと、ハードすぎないモダンなマイナーフレーズになります。"
            ]
        case .dorian:
            return [
                "特性音の\(tok(9))を強調すると、マイナーペンタにはない都会的でおしゃれな響きになります。",
                "\(tok(3))と\(tok(9))のトライトーンを意識して絡めると、ファンキー＆ジャジーなドリアン感が一気に際立ちます。",
                "フレーズの着地点に\(tok(2))（9th）や\(tok(9))（13th）を選ぶと、一発モノのグルーヴが洗練されます。",
                "マイナーペンタを軸に、要所で\(tok(9))へスライドして戻るだけでもドリアンらしさを簡単に演出できます。"
            ]
        case .phrygian:
            return [
                "特性音の\(tok(1))から\(tok(0))へ半音降りる動きを入れると、スパニッシュ／エキゾチックな雰囲気が出ます。",
                "\(tok(0))と\(tok(1))を交互にトリルやハンマリングすると、フラメンコやメタル風のスリリングなリフになります。",
                "\(tok(8)) → \(tok(7))と\(tok(1)) → \(tok(0))の2箇所の半音下降を組み合わせると強烈な個性が出ます。",
                "開放弦の\(tok(0))をペダルのように鳴らしながら上声で\(tok(1))・\(tok(3))・\(tok(5))を動かすと効果的です。"
            ]
        case .lydian:
            return [
                "特性音の\(tok(6, fallbackDegree: "♯4"))をロングトーンやアルペジオの頂点に置くと、浮遊感のある広がりが生まれます。",
                "\(tok(6, fallbackDegree: "♯4"))から\(tok(7))へ半音解決させると、映画音楽のような幻想的な響きになります。",
                "メジャートライアド（\(tok(0))・\(tok(4))・\(tok(7))）に全音上のトライアドを重ねると、リディアン特有の明るい浮遊フレーズが作れます。",
                "\(tok(11))と\(tok(6, fallbackDegree: "♯4"))を響かせると、フュージョンやネオソウル風の洗練されたサウンドになります。"
            ]
        case .mixolydian:
            return [
                "\(tok(4))と\(tok(10))のトライトーンを意識すると、ブルースやファンクのドミナント感が際立ちます。",
                "\(tok(3))から\(tok(4))への半音ハンマリングを混ぜると、ブルースとミクソリディアンが自然に融合します。",
                "\(tok(9))（13th）をカッティングや単音フレーズのアクセントにすると、ファンキーな躍動感が出ます。",
                "\(tok(10)) → \(tok(9)) → \(tok(7))の下降ラインは、ロック〜ジャズまで幅広く使える万能フレーズです。"
            ]
        case .locrian:
            return [
                "\(tok(6))と\(tok(1))が不安定さを生むため、m7♭5コード上で次の V7 への橋渡しとして使うと効果的です。",
                "m7♭5のコードトーン（\(tok(0))・\(tok(3))・\(tok(6))・\(tok(10))）を軸に、\(tok(5))（11th）を加えると綺麗にまとまります。",
                "\(tok(1))は強く伸ばさず経過音として扱い、\(tok(3))や\(tok(6))に着地させるとコード感が保てます。",
                "マイナー2-5-1の II 小節で\(tok(6))を印象的に鳴らすと、続く V7 への緊張感がスムーズに繋がります。"
            ]
        case .harmonicMinor:
            return [
                "\(tok(8)) → \(tok(11))の増2度インターバルを活かすと、クラシカルでドラマチックなフレーズになります。",
                "\(tok(11))から\(tok(0))へ半音上がる強い導音の動きを意識すると、メロディに明確な終止感が出ます。",
                "ディミニッシュアルペジオ（\(tok(11))・\(tok(2))・\(tok(5))・\(tok(8))）を3フレットずつずらして弾くとネオクラシカルに決まります。",
                "\(tok(8))を強調してから\(tok(7))へ落とす動きは、情熱的なマイナーバラードにも相性抜群です。"
            ]
        case .melodicMinor:
            return [
                "\(tok(3))と\(tok(11))の対比が魅力。\(tok(9))や\(tok(2))を絡めるとジャズらしい洗練感が出ます。",
                "mM7コード上で\(tok(11))をトップノートに置くと、ミステリアスで大人っぽい響きになります。",
                "3度上（\(tok(3))）から始まるオーギュメントトライアドを意識すると、モダンジャズ風のラインが作れます。",
                "\(tok(0))・\(tok(2))・\(tok(3))・\(tok(7))・\(tok(9))の5音に絞ると、扱いやすいジャズマイナーペンタとして使えます。"
            ]
        case .altered:
            return [
                "\(tok(1, fallbackDegree: "♭9"))・\(tok(3, fallbackDegree: "♯9"))・\(tok(6, fallbackDegree: "♭5"))・\(tok(8, fallbackDegree: "♯5"))の緊張音を、次の I コードの3度や5度へ半音解決させると決まります。",
                "半音上のメロディックマイナーと同じ指板配置なので、慣れた運指を1フレット上げる感覚で弾けます。",
                "\(tok(4))と\(tok(10))のガイドトーンを要所で押さえつつオルタードテンションを散らすと、アウトしすぎず説得力が出ます。",
                "V7小節の後半2拍だけオルタードを入れると、解決時のカタルシスが最大限に引き立ちます。"
            ]
        case .halfDiminished:
            return [
                "ナチュラル\(tok(2))が入ることでロクリアンより滑らか。m7♭5上で\(tok(6))と\(tok(2))を絡めるとモダンに響きます。",
                "短3度上のメロディックマイナーと同じ配置なので、3フレット上の運指イメージで素早く展開できます。",
                "\(tok(2))（9th）から\(tok(3))へ繋ぐ動きを入れると、ジャズのマイナー2-5-1が一気に垢抜けます。",
                "\(tok(6))と\(tok(10))を意識して次の V7 の3度・♭9へ滑らかに繋ぐのがコツです。"
            ]
        case .wholeTone:
            return [
                "すべて全音間隔の対称スケール。\(tok(6, fallbackDegree: "♯4"))や\(tok(8, fallbackDegree: "♯5"))を含む浮遊フレーズでドミナント7thに緊張感を作れます。",
                "2フレット（全音）ずつ同じパターンを横にずらせるため、印象的なシーケンスフレーズが作りやすいです。",
                "長く弾き続けると調性感が薄れるので、V7のターンアラウンドなど短い区間でスパイスとして使うのが効果的です。",
                "オーギュメントトライアド（\(tok(0))・\(tok(4))・\(tok(8, fallbackDegree: "♯5"))）の分散和音から入ると綺麗にハマります。"
            ]
        case .combDim:
            return [
                "半音・全音が交互に並ぶ8音スケール。3フレット（短3度）ごとに同じ運指をずらして弾くとジャズ・フュージョン感が出ます。",
                "ドミナント7thの\(tok(4))・\(tok(10))に加えて\(tok(1))（♭9）・\(tok(3))（♯9）・\(tok(6))（♯11）・\(tok(9))（13）をすべて含みます。",
                "3フレット飛ばしの対称パターンで駆け上がってからトニックへ着地すると、スリリングな展開が作れます。",
                "\(tok(9))（13th）が入っているため、オルタードよりも少し明るく都会的なドミナントサウンドになります。"
            ]
        case .hmp5Below:
            return [
                "\(tok(4))と\(tok(1))の増2度が特徴。マイナーキーの V7 から Im へ解決する直前で使うと強烈に映えます。",
                "完全4度上のハーモニックマイナーと同じ音並びなので、解決先マイナーキーの響きを先取りできます。",
                "\(tok(4)) → \(tok(1)) → \(tok(0))の下降ラインは、ジプシージャズやスパニッシュ系の王道フレーズです。",
                "\(tok(8))（♭13）と\(tok(1))（♭9）を強調すると、V7(♭9,♭13) の哀愁ある緊張感がくっきり出ます。"
            ]
        }
    }
}
