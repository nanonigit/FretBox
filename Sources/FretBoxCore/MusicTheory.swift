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

    /// FIX-01: Returns an idiomatic, in-range reference root MIDI note whose pitch class (midi % 12)
    /// ALWAYS matches `root.rawValue`.
    /// - Bass:   E2 (40) ... E♭3 (51)
    /// - Guitar: E3 (52) ... E♭4 (63) (exactly 1 octave above Bass)
    public func referenceRootMidi(for root: PitchClass) -> Int {
        let baseC = (self == .bass) ? 36 : 48 // C2 = 36 (bass), C3 = 48 (guitar)
        let minMidi = (self == .bass) ? 40 : 52 // E2 = 40 (bass), E3 = 52 (guitar)
        var midi = baseC + root.rawValue
        if midi < minMidi {
            midi += 12
        }
        return midi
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
        if self == .combDim {
            switch normalized {
            case 1: return "♭9"
            case 3: return "♯9"
            case 6: return "♯11"
            case 9: return "13"
            default: break
            }
        }
        if self == .hmp5Below {
            switch normalized {
            case 1: return "♭9"
            case 8: return "♭13"
            default: break
            }
        }
        return PitchClass.degreeLabel(forSemitones: normalized)
    }

    public func pitchClasses(root: PitchClass) -> Set<PitchClass> {
        Set(intervals.map { root.transposed(by: $0) })
    }

    public var recommendedChordQuality: ChordQuality {
        switch self {
        case .minorPentatonic, .blues, .naturalMinor, .dorian, .phrygian:
            return .m7
        case .majorPentatonic, .major, .lydian:
            return .maj7
        case .mixolydian, .altered, .wholeTone, .combDim, .hmp5Below:
            return .dom7
        case .locrian, .halfDiminished:
            return .m7b5
        case .harmonicMinor, .melodicMinor:
            return .mMaj7
        }
    }

    public struct RecommendedOverlay: Equatable, Hashable, Sendable, Identifiable {
        public let scale: ScaleType
        public let addedDegrees: String
        public let character: String

        public var id: String { scale.rawValue }

        public init(scale: ScaleType, addedDegrees: String, character: String) {
            self.scale = scale
            self.addedDegrees = addedDegrees
            self.character = character
        }
    }

    /// Curated musically effective overlay scale recommendations for every scale.
    public var recommendedOverlays: [RecommendedOverlay] {
        switch self {
        case .minorPentatonic:
            return [
                RecommendedOverlay(scale: .blues, addedDegrees: "+♭5", character: "ブルーノート追加で泥臭い泣きのブルース感"),
                RecommendedOverlay(scale: .dorian, addedDegrees: "+2, +6", character: "都会的でおしゃれなファンク／ネオソウル／フュージョン感"),
                RecommendedOverlay(scale: .naturalMinor, addedDegrees: "+2, +♭6", character: "切ない哀愁・ドラマチックなロックバラード感"),
                RecommendedOverlay(scale: .majorPentatonic, addedDegrees: "+3, +6", character: "明暗ミックスでB.B.キング／R&Bのプロっぽい歌心")
            ]
        case .majorPentatonic:
            return [
                RecommendedOverlay(scale: .major, addedDegrees: "+4, +7", character: "王道の明るさと透明感あるポップ／メロディック感"),
                RecommendedOverlay(scale: .mixolydian, addedDegrees: "+4, +♭7", character: "ブルージーでグルーヴィーなロック／ソウル感"),
                RecommendedOverlay(scale: .lydian, addedDegrees: "+♯4, +7", character: "浮遊感と煌びやかなフュージョン／映画音楽感"),
                RecommendedOverlay(scale: .minorPentatonic, addedDegrees: "+♭3, +♭7", character: "メジャー×マイナー混合で一気にブルース／カントリー感")
            ]
        case .blues:
            return [
                RecommendedOverlay(scale: .majorPentatonic, addedDegrees: "+2, +3, +6", character: "長3度＆6度を混ぜる本場シカゴ／テキサス・ブルース感"),
                RecommendedOverlay(scale: .dorian, addedDegrees: "+2, +6", character: "モダンで洗練されたジャズブルース／フュージョン感"),
                RecommendedOverlay(scale: .mixolydian, addedDegrees: "+2, +3, +6", character: "ドミナント7th上でコード感くっきりの王道セッション感")
            ]
        case .major:
            return [
                RecommendedOverlay(scale: .lydian, addedDegrees: "+♯4", character: "♯4のアクセントで洗練された浮遊感・コンテンポラリー感"),
                RecommendedOverlay(scale: .mixolydian, addedDegrees: "+♭7", character: "♭7のスパイスでブルージーなロック／R&Bニュアンス"),
                RecommendedOverlay(scale: .majorPentatonic, addedDegrees: "核の5音強調", character: "アボイド音(4度)を避けて歌いやすいフレーズ核を可視化")
            ]
        case .naturalMinor:
            return [
                RecommendedOverlay(scale: .dorian, addedDegrees: "+6", character: "明るい6度を足して重すぎないモダン・マイナー感"),
                RecommendedOverlay(scale: .harmonicMinor, addedDegrees: "+7", character: "導音(7)追加でネオクラシカル／情熱的な解決感"),
                RecommendedOverlay(scale: .blues, addedDegrees: "+♭5", character: "♭5経過音でロック／ブルースの粘りをプラス")
            ]
        case .dorian:
            return [
                RecommendedOverlay(scale: .blues, addedDegrees: "+♭5", character: "ブルーノート追加でファンキー＆ブルージーな味付け"),
                RecommendedOverlay(scale: .melodicMinor, addedDegrees: "+7", character: "ジャズ・フュージョンらしい緊張感と都会的クロマチック"),
                RecommendedOverlay(scale: .mixolydian, addedDegrees: "+3", character: "♭3→3のブルージーなコード感（ファンク2コードに最適）")
            ]
        case .phrygian:
            return [
                RecommendedOverlay(scale: .hmp5Below, addedDegrees: "+3", character: "スパニッシュ／フラメンコ風のエキゾチックな響き"),
                RecommendedOverlay(scale: .minorPentatonic, addedDegrees: "核の5音強調", character: "♭2の緊張感とペンタの歌いやすさを両立"),
                RecommendedOverlay(scale: .naturalMinor, addedDegrees: "+2", character: "ダークさとメロディックな展開を自在に行き来")
            ]
        case .lydian:
            return [
                RecommendedOverlay(scale: .majorPentatonic, addedDegrees: "核の5音強調", character: "♯4をここぞで光らせるメロディックなフュージョン感"),
                RecommendedOverlay(scale: .major, addedDegrees: "+4", character: "♯4と4の対比で色彩豊かな現代ジャズ感"),
                RecommendedOverlay(scale: .melodicMinor, addedDegrees: "+♭3", character: "リディアン・オーギュメント的な浮遊コンテンポラリー感")
            ]
        case .mixolydian:
            return [
                RecommendedOverlay(scale: .blues, addedDegrees: "+♭3, +♭5", character: "長3度と♭3度を行き来する極上ブルース／ファンク感"),
                RecommendedOverlay(scale: .altered, addedDegrees: "+♭9, ♯9, ♭5, ♯5", character: "V7で一気にジャズのアウトサイド・テンションへ突入"),
                RecommendedOverlay(scale: .combDim, addedDegrees: "+♭9, ♯9, ♯11", character: "対称ディミニッシュの華麗なジャズ／フュージョン感")
            ]
        case .locrian:
            return [
                RecommendedOverlay(scale: .halfDiminished, addedDegrees: "+2(9)", character: "♭2を♮2(9th)にしてm7♭5上を美しく滑らかに歌う"),
                RecommendedOverlay(scale: .blues, addedDegrees: "+5", character: "ダークなm7♭5にブルージーな推進力をプラス"),
                RecommendedOverlay(scale: .phrygian, addedDegrees: "+5", character: "マイナーII-V前の緊迫した経過ラインに最適")
            ]
        case .harmonicMinor:
            return [
                RecommendedOverlay(scale: .melodicMinor, addedDegrees: "+6", character: "増2度の癖を和らげて滑らかなジャズ・マイナーへ"),
                RecommendedOverlay(scale: .naturalMinor, addedDegrees: "+♭7", character: "下降時はナチュラルマイナーで自然な歌心を作る"),
                RecommendedOverlay(scale: .blues, addedDegrees: "+♭5, +♭7", character: "ネオクラシカルにブルースのワイルドさを融合")
            ]
        case .melodicMinor:
            return [
                RecommendedOverlay(scale: .dorian, addedDegrees: "+♭7", character: "ジャズ・マイナーの緊張感とドリアンのグルーヴを両立"),
                RecommendedOverlay(scale: .harmonicMinor, addedDegrees: "+♭6", character: "ドラマチックなクラシカル＆マイナー解決感"),
                RecommendedOverlay(scale: .blues, addedDegrees: "+♭5, +♭7", character: "モダン・フュージョン定番のコンテンポラリー感")
            ]
        case .altered:
            return [
                RecommendedOverlay(scale: .combDim, addedDegrees: "+5, +13", character: "V7オルタードに13thの明るさを足すジャズ定番アプローチ"),
                RecommendedOverlay(scale: .wholeTone, addedDegrees: "+2(9)", character: "浮遊感ある全音音階モチーフでアウト感を演出"),
                RecommendedOverlay(scale: .minorPentatonic, addedDegrees: "+4, +5", character: "緊張したV7から自然に着地するためのガイド軸")
            ]
        case .halfDiminished:
            return [
                RecommendedOverlay(scale: .locrian, addedDegrees: "+♭2", character: "マイナーII-Vで♭9へ向かうダークなアプローチ"),
                RecommendedOverlay(scale: .dorian, addedDegrees: "+5, +6", character: "m7♭5とm7の響きを滑らかに繋ぐモダンジャズ感"),
                RecommendedOverlay(scale: .minorPentatonic, addedDegrees: "+5", character: "♭5を軸にしつつ手癖ペンタで歌いやすく展開")
            ]
        case .wholeTone:
            return [
                RecommendedOverlay(scale: .altered, addedDegrees: "+♭9, +♯9", character: "浮遊感あるホールトーンに♭9/♯9の鋭い解決力を追加"),
                RecommendedOverlay(scale: .mixolydian, addedDegrees: "+4, +5, +6", character: "ドミナント7thの王道ラインから一瞬だけ夢幻的に飛ばす"),
                RecommendedOverlay(scale: .combDim, addedDegrees: "+♭9, +♯9, +5, +13", character: "対称スケール同士の高度なジャズ・テンション対比")
            ]
        case .combDim:
            return [
                RecommendedOverlay(scale: .mixolydian, addedDegrees: "+2, +4", character: "13th/♯11の華やかさを王道ドミナントへ自然に接続"),
                RecommendedOverlay(scale: .altered, addedDegrees: "+♯5(♭13)", character: "♭13を追加してマイナーIへの強い解決感を演出"),
                RecommendedOverlay(scale: .blues, addedDegrees: "+4", character: "コンディミのジャズ感とブルースの土臭さを融合")
            ]
        case .hmp5Below:
            return [
                RecommendedOverlay(scale: .altered, addedDegrees: "+♯9, +♭5", character: "マイナーII-VのV7で♭9/♭13に♯9を足す王道ジャズ感"),
                RecommendedOverlay(scale: .phrygian, addedDegrees: "+♭3", character: "♭3と3の交差でスパニッシュ＆ブルージーな情熱表現"),
                RecommendedOverlay(scale: .combDim, addedDegrees: "+♯9, +♯11, +13", character: "エキゾチックな♭9/♭13から都会的ディミニッシュへ展開")
            ]
        }
    }

    /// Returns curated guide text if `overlay` is recommended, or dynamically computes added degrees otherwise.
    public func overlayGuide(for overlay: ScaleType) -> RecommendedOverlay {
        if let curated = recommendedOverlays.first(where: { $0.scale == overlay }) {
            return curated
        }
        let baseSet = Set(intervals)
        let added = overlay.intervals.filter { !baseSet.contains($0) }
        if added.isEmpty {
            return RecommendedOverlay(
                scale: overlay,
                addedDegrees: "内包スケール",
                character: "\(displayName)の構成音の中から重要な核となる音を強調表示します"
            )
        }
        let addedText = added.map { "+\(overlay.degreeLabel(forInterval: $0))" }.joined(separator: ", ")
        return RecommendedOverlay(
            scale: overlay,
            addedDegrees: addedText,
            character: "\(overlay.displayName)の色彩（\(addedText)）を加えて表現の幅を広げます"
        )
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

    /// Computes a close-voicing inversion whose centroid is closest to `targetCentroid` (MIDI 60–72 midrange).
    public func closeVoicingOrganMidiNotes(root: PitchClass, targetCentroid: Double = 65.0) -> [Int] {
        let baseNotes = seventhIntervals.map { 48 + root.rawValue + $0 }
        var bestNotes = organMidiNotes(root: root)
        var bestDistance = Double.greatestFiniteMagnitude

        // Evaluate all 4 inversions across nearby octaves
        for octaveShift in [-12, 0, 12] {
            for inv in 0..<baseNotes.count {
                var voiced: [Int] = []
                for i in 0..<baseNotes.count {
                    var note = baseNotes[(inv + i) % baseNotes.count] + octaveShift
                    if i > 0, let prev = voiced.last {
                        while note <= prev { note += 12 }
                    }
                    voiced.append(note)
                }
                guard let lowest = voiced.first, let highest = voiced.last,
                      lowest >= 52 && highest <= 79 else { continue }
                let centroid = Double(voiced.reduce(0, +)) / Double(voiced.count)
                let dist = abs(centroid - targetCentroid)
                if dist < bestDistance {
                    bestDistance = dist
                    bestNotes = voiced
                }
            }
        }
        return bestNotes
    }

    /// Rootless 9th/13th tension intervals (3rd, 5th/13th, 7th, 9th) for Jazz / Neo-Soul / Bossa / Lo-Fi comping.
    public var rootlessIntervals: [Int] {
        switch self {
        case .maj7:  return [4, 7, 11, 14] // 3, 5, 7, 9
        case .dom7:  return [4, 9, 10, 14] // 3, 13, b7, 9
        case .m7:    return [3, 7, 10, 14] // b3, 5, b7, 9
        case .m7b5:  return [3, 6, 10, 14] // b3, b5, b7, 9
        case .dim7:  return [3, 6, 9, 14]  // b3, b5, bb7, 9
        case .mMaj7: return [3, 7, 11, 14] // b3, 5, 7, 9
        case .sixth: return [4, 7, 9, 14]  // 3, 5, 6, 9
        }
    }

    /// Rootless close-voicing MIDI notes (MIDI 55...79) with smooth voice leading around `targetCentroid`.
    public func rootlessVoicingMidiNotes(root: PitchClass, targetCentroid: Double = 66.0) -> [Int] {
        let baseNotes = rootlessIntervals.map { 48 + root.rawValue + ($0 % 12) }
        var bestNotes = baseNotes.map { $0 + 12 }
        var bestDistance = Double.greatestFiniteMagnitude

        for octaveShift in [-12, 0, 12] {
            for inv in 0..<baseNotes.count {
                var voiced: [Int] = []
                for i in 0..<baseNotes.count {
                    var note = baseNotes[(inv + i) % baseNotes.count] + octaveShift
                    if i > 0, let prev = voiced.last {
                        while note <= prev { note += 12 }
                    }
                    voiced.append(note)
                }
                guard let lowest = voiced.first, let highest = voiced.last,
                      lowest >= 55 && highest <= 79 else { continue }
                let centroid = Double(voiced.reduce(0, +)) / Double(voiced.count)
                let dist = abs(centroid - targetCentroid)
                if dist < bestDistance {
                    bestDistance = dist
                    bestNotes = voiced
                }
            }
        }
        return bestNotes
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
    case iiVIMajor
    case iiVIMinor
    case neoSoulRnB
    case funkTwoChord
    case jazzBluesMajor

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .oneChord: return "コード一発"
        case .bluesMajor: return "ブルース メジャー"
        case .bluesMinor: return "ブルース マイナー"
        case .turnaround1625Major: return "1625 メジャー"
        case .turnaround1625Minor: return "1625 マイナー"
        case .iiVIMajor: return "II-V-I メジャー"
        case .iiVIMinor: return "II-V-I マイナー"
        case .neoSoulRnB: return "ネオ・ソウル / R&B"
        case .funkTwoChord: return "ファンク2コード"
        case .jazzBluesMajor: return "ジャズ・ブルース"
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

        case .iiVIMajor:
            let spec: [(Int, ChordQuality, Bool)] = [
                (2, .m7, false),
                (7, .dom7, true),
                (0, .maj7, false),
                (0, .maj7, false)
            ]
            return spec.enumerated().map { idx, item in
                ChordBar(id: idx, root: key.transposed(by: item.0), quality: item.1, isDominantV7: item.2)
            }

        case .iiVIMinor:
            let spec: [(Int, ChordQuality, Bool)] = [
                (2, .m7b5, false),
                (7, .dom7, true),
                (0, .m7, false),
                (0, .m7, false)
            ]
            return spec.enumerated().map { idx, item in
                ChordBar(id: idx, root: key.transposed(by: item.0), quality: item.1, isDominantV7: item.2)
            }

        case .neoSoulRnB:
            // Classic Just The Two Of Us / Neo-Soul cadence: IVmaj7 - III7 - VIm7 - I7
            let spec: [(Int, ChordQuality, Bool)] = [
                (5, .maj7, false),
                (4, .dom7, true),
                (9, .m7, false),
                (0, .dom7, true)
            ]
            return spec.enumerated().map { idx, item in
                ChordBar(id: idx, root: key.transposed(by: item.0), quality: item.1, isDominantV7: item.2)
            }

        case .funkTwoChord:
            // Classic Dorian / Funk 2-chord vamp: Im7 - Im7 - IV7 - IV7
            let spec: [(Int, ChordQuality, Bool)] = [
                (0, .m7, false),
                (0, .m7, false),
                (5, .dom7, false),
                (5, .dom7, false)
            ]
            return spec.enumerated().map { idx, item in
                ChordBar(id: idx, root: key.transposed(by: item.0), quality: item.1, isDominantV7: item.2)
            }

        case .jazzBluesMajor:
            // 12-bar Jazz Blues with #IVdim7 passing chord and II-V turnaround
            let spec: [(Int, ChordQuality, Bool)] = [
                (0, .dom7, false), (5, .dom7, false), (0, .dom7, false), (0, .dom7, false),
                (5, .dom7, false), (6, .dim7, false), (0, .dom7, false), (9, .dom7, true),
                (2, .m7, false),   (7, .dom7, true),  (0, .dom7, false), (7, .dom7, true)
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
                // Use Lydian-compatible maj7 (5, 7, 9, #11) to avoid the avoid 4th
                return (bar.root.transposed(by: 7), .maj7, "5・7・9・♯11")
            case .dom7:
                return (bar.root.transposed(by: 7), .m7, "5・♭7・9・11")
            case .m7:
                return (bar.root.transposed(by: 7), .m7, "5・♭7・9・11")
            case .m7b5:
                return (bar.root.transposed(by: 6), .maj7, "♭5・♭7・♭9・11")
            case .dim7:
                return (bar.root.transposed(by: 6), .dim7, "♭5・6・R・♭3")
            case .mMaj7:
                return (bar.root.transposed(by: 7), .maj7, "5・7・9・♯11")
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

    public var isUpperStructureTriad: Bool {
        switch self {
        case .domSecond, .domFlatThird, .domFlatFifth, .domFlatSixth:
            return true
        default:
            return false
        }
    }

    public func label(over bar: ChordBar, preferFlat: Bool) -> String {
        if self == .currentChord {
            return "鳴っているコード"
        }
        let resolved = resolvedChord(over: bar)
        let rootName = resolved.root.displayName(preferFlat: preferFlat)
        let chordText = isUpperStructureTriad ? "\(rootName) トライアド" : "\(rootName)\(resolved.quality.symbol)"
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
        // Upper-structure triads always use 3-note triad intervals to avoid dissonant 4th notes
        let effectiveVoicing: VoicingSize = isUpperStructureTriad ? .triad : voicing
        return Set(resolved.quality.intervals(voicing: effectiveVoicing).map { resolved.root.transposed(by: $0) })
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

    public static func circledNumber(for zeroBasedIndex: Int) -> String {
        let symbols = ["①", "②", "③", "④", "⑤", "⑥", "⑦", "⑧", "⑨"]
        if zeroBasedIndex >= 0 && zeroBasedIndex < symbols.count {
            return symbols[zeroBasedIndex]
        }
        return "\(zeroBasedIndex + 1)"
    }

    public func contains(fret: Int) -> Bool {
        fret >= startFret && fret <= endFret
    }

    public func shifted(by delta: Int) -> PositionBox {
        let width = endFret - startFret
        let newStart = min(max(startFret + delta, Self.minFret), Self.maxFret - width)
        return PositionBox(id: id, startFret: newStart, endFret: newStart + width)
    }

    public func transposed(from oldKey: PitchClass, to newKey: PitchClass) -> PositionBox {
        guard oldKey != newKey else { return self }
        var delta = (newKey.rawValue - oldKey.rawValue) % 12
        if delta > 6 { delta -= 12 }
        if delta < -6 { delta += 12 }

        let width = endFret - startFret
        var newStart = startFret + delta

        if newStart < Self.minFret, newStart + 12 + width <= Self.maxFret {
            newStart += 12
        } else if newStart + width > Self.maxFret, newStart - 12 >= Self.minFret {
            newStart -= 12
        }

        newStart = min(max(newStart, Self.minFret), Self.maxFret - width)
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
    public let items: [ScaleTipItem]

    public var scaleTips: [String] {
        items.map(\.text)
    }

    public var scaleTip: String {
        items.first?.text ?? ""
    }

    public init(primaryTip: String?, items: [ScaleTipItem]) {
        self.primaryTip = primaryTip
        self.items = items
    }
}

public enum ImprovAdvisor {
    public static func advice(
        context: ActiveScaleContext,
        superimposition: SuperimpositionOption,
        voicing: VoicingSize,
        displayMode: FretboardDisplayMode,
        labelMode: MarkerLabelMode = .noteName,
        instrument: Instrument = .guitar,
        overlayScale: ScaleType? = nil,
        genreFilter: PhraseGenre? = nil,
        barCountFilter: Int? = nil,
        favoritesOnly: Bool = false,
        favoriteIDs: Set<String> = [],
        scaleStrictCrossSearch: Bool = false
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

        // 2. Load curated phrases from PhraseDatabase (overlay first if active, then single-scale)
        var items: [ScaleTipItem] = []
        let db = PhraseDatabase.shared

        if let secondary = overlayScale, secondary != context.scale {
            let curatedOverlays = db.overlayItems(
                primary: context.scale,
                secondary: secondary,
                instrument: instrument,
                root: context.root,
                preferFlat: preferFlat,
                labelMode: labelMode,
                genre: genreFilter
            )
            if !curatedOverlays.isEmpty {
                items.append(contentsOf: curatedOverlays)
            } else if genreFilter == nil {
                items.append(contentsOf: OverlayLickGenerator.hybridTips(
                    primary: context.scale,
                    secondary: secondary,
                    root: context.root,
                    preferFlat: preferFlat,
                    labelMode: labelMode,
                    instrument: instrument
                ))
            }
        }

        let curatedSingles = db.singleItems(
            for: context.scale,
            instrument: instrument,
            root: context.root,
            preferFlat: preferFlat,
            labelMode: labelMode,
            genre: genreFilter
        )
        if !curatedSingles.isEmpty {
            items.append(contentsOf: curatedSingles)
        } else if genreFilter == nil {
            switch instrument {
            case .guitar:
                items.append(contentsOf: LickLibrary.tips(
                    for: context.scale,
                    root: context.root,
                    preferFlat: preferFlat,
                    labelMode: labelMode
                ))
            case .bass:
                items.append(contentsOf: BassLickLibrary.tips(
                    for: context.scale,
                    root: context.root,
                    preferFlat: preferFlat,
                    labelMode: labelMode
                ))
            }
        }

        if scaleStrictCrossSearch {
            let allowed = context.primaryPitchClasses.union(context.secondaryPitchClasses)
            // Keep primary/overlay matches that strictly fit first, then append cross-scale matches from the entire instrument DB
            var strictItems = items.filter {
                $0.fitsWithinScale(root: context.root, instrument: instrument, allowedPitchClasses: allowed)
            }
            var seenIDs = Set(strictItems.map(\.id))
            let allInstrumentItems = db.allItems(
                forInstrument: instrument,
                root: context.root,
                preferFlat: preferFlat,
                labelMode: labelMode,
                genre: genreFilter
            )
            for candidate in allInstrumentItems where !seenIDs.contains(candidate.id) {
                if candidate.fitsWithinScale(root: context.root, instrument: instrument, allowedPitchClasses: allowed) {
                    strictItems.append(candidate)
                    seenIDs.insert(candidate.id)
                }
            }
            items = strictItems
        }

        if let barCountFilter {
            if barCountFilter >= 6 {
                items = items.filter { $0.barCount >= 6 }
            } else {
                items = items.filter { $0.barCount == barCountFilter }
            }
        }

        if favoritesOnly {
            items = items.filter { favoriteIDs.contains($0.id) }
        }

        return ImprovAdvice(primaryTip: primaryTip, items: items)
    }
}
