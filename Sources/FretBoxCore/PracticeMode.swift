import Foundation

// MARK: - Practice Mode (Wave B01 / B04 / B05)

public enum PracticeMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case freeImprov
    case chordTone
    case phraseTraining
    case positionTraining
    case chordChanges
    case memoryTraining

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .freeImprov: return "フリーアドリブ"
        case .chordTone: return "コードトーン"
        case .phraseTraining: return "フレーズ練習"
        case .positionTraining: return "ポジション練習"
        case .chordChanges: return "コードチェンジ"
        case .memoryTraining: return "暗記練習"
        }
    }

    public var shortName: String {
        switch self {
        case .freeImprov: return "フリー"
        case .chordTone: return "コードトーン"
        case .phraseTraining: return "フレーズ"
        case .positionTraining: return "ポジション"
        case .chordChanges: return "コードチェンジ"
        case .memoryTraining: return "暗記"
        }
    }

    public var iconName: String {
        switch self {
        case .freeImprov: return "sparkles"
        case .chordTone: return "circle.grid.2x2.fill"
        case .phraseTraining: return "music.quarternote.3"
        case .positionTraining: return "rectangle.dashed"
        case .chordChanges: return "arrow.left.arrow.right"
        case .memoryTraining: return "eye.slash"
        }
    }

    public var summary: String {
        switch self {
        case .freeImprov: return "キー・スケール・コード進行を自由に組み合わせて演奏"
        case .chordTone: return "コード構成音（R・3・5・7）を意識して歌う練習"
        case .phraseTraining: return "実戦フレーズとTAB・お手本試聴で語彙を吸収"
        case .positionTraining: return "指定フレット範囲だけで弾き切る運指トレーニング"
        case .chordChanges: return "次のコードの3度・ガイドトーンを先読みして着地"
        case .memoryTraining: return "指板ヒントを段階的に減らして音名・度数を定着"
        }
    }

    public var recommendedFocusLayout: FocusLayoutKind {
        switch self {
        case .phraseTraining: return .phraseFocus
        case .chordChanges, .chordTone: return .chordFocus
        case .freeImprov, .positionTraining, .memoryTraining: return .fretboardFocus
        }
    }
}

// MARK: - Focus Mode Layout (Wave E01)

public enum FocusLayoutKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case fretboardFocus
    case chordFocus
    case phraseFocus

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .fretboardFocus: return "指板集中"
        case .chordFocus: return "コード集中"
        case .phraseFocus: return "フレーズ集中"
        }
    }

    public var icon: String {
        switch self {
        case .fretboardFocus: return "rectangle.expand.vertical"
        case .chordFocus: return "music.note"
        case .phraseFocus: return "music.quarternote.3"
        }
    }
}

// MARK: - Chord Tone Degree Filter (Wave B05: Chord Tone Mode)

public enum ChordToneDegreeFilter: String, CaseIterable, Codable, Sendable, Identifiable {
    case all
    case root
    case third
    case fifth
    case seventh
    case guideTones

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .all: return "全構成音"
        case .root: return "Root"
        case .third: return "3rd"
        case .fifth: return "5th"
        case .seventh: return "7th"
        case .guideTones: return "3rd + 7th"
        }
    }

    /// Returns whether a pitch class (expressed as semitone interval 0...11 from chord root) passes this filter.
    public func matches(intervalFromChordRoot interval: Int, quality: ChordQuality) -> Bool {
        let normalized = ((interval % 12) + 12) % 12
        let tones = quality.intervals(voicing: .tetrad)
        guard tones.contains(normalized) else { return false }

        switch self {
        case .all:
            return true
        case .root:
            return normalized == 0
        case .third:
            return normalized == 3 || normalized == 4
        case .fifth:
            return normalized == 6 || normalized == 7 || normalized == 8
        case .seventh:
            return normalized == 9 || normalized == 10 || normalized == 11
        case .guideTones:
            return normalized == 3 || normalized == 4 || normalized == 9 || normalized == 10 || normalized == 11
        }
    }
}

// MARK: - Progressive Memory Hint Level (Wave B05 / Wave D01 Foundation)

public enum MemoryHintLevel: Int, CaseIterable, Codable, Sendable, Identifiable {
    case allScale = 1
    case chordTones = 2
    case guideTones = 3
    case rootsOnly = 4
    case blank = 5

    public var id: Int { rawValue }

    public var shortLabel: String {
        switch self {
        case .allScale: return "Lv.1 全音"
        case .chordTones: return "Lv.2 構成音"
        case .guideTones: return "Lv.3 3・7度"
        case .rootsOnly: return "Lv.4 ルート"
        case .blank: return "Lv.5 非表示"
        }
    }

    public var description: String {
        switch self {
        case .allScale: return "スケール全音を表示"
        case .chordTones: return "コード構成音のみ表示"
        case .guideTones: return "3度と7度のみ表示"
        case .rootsOnly: return "ルート音のみ表示"
        case .blank: return "完全非表示（耳と記憶だけで演奏）"
        }
    }

    public var next: MemoryHintLevel {
        MemoryHintLevel(rawValue: (rawValue % 5) + 1) ?? .allScale
    }
}

// MARK: - Quick Start Presets (Wave B03 / B06)

public struct PracticePreset: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let mode: PracticeMode
    public let key: PitchClass
    public let scale: ScaleType
    public let progression: ProgressionType
    public let oneChordQuality: ChordQuality
    public let bpm: Int
    public let backingStyle: BackingStyle
    public let keyboardTone: KeyboardTone

    public init(
        id: String,
        title: String,
        subtitle: String,
        mode: PracticeMode,
        key: PitchClass,
        scale: ScaleType,
        progression: ProgressionType,
        oneChordQuality: ChordQuality = .m7,
        bpm: Int,
        backingStyle: BackingStyle,
        keyboardTone: KeyboardTone
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.mode = mode
        self.key = key
        self.scale = scale
        self.progression = progression
        self.oneChordQuality = oneChordQuality
        self.bpm = bpm
        self.backingStyle = backingStyle
        self.keyboardTone = keyboardTone
    }

    /// The 6 official Quick Start practice presets (Wave B03).
    public static let allPresets: [PracticePreset] = [
        PracticePreset(
            id: "preset-a-minor-penta",
            title: "A Minor Pentatonic",
            subtitle: "Am7 ・ 80 BPM ・ フリーアドリブ",
            mode: .freeImprov,
            key: .a,
            scale: .minorPentatonic,
            progression: .oneChord,
            oneChordQuality: .m7,
            bpm: 80,
            backingStyle: .chillRnBLoFi,
            keyboardTone: .electricPiano
        ),
        PracticePreset(
            id: "preset-a-minor-blues",
            title: "A Minor Blues",
            subtitle: "12小節マイナーブルース ・ 90 BPM",
            mode: .freeImprov,
            key: .a,
            scale: .blues,
            progression: .bluesMinor,
            oneChordQuality: .m7,
            bpm: 90,
            backingStyle: .bluesShuffle,
            keyboardTone: .organ
        ),
        PracticePreset(
            id: "preset-a-major-blues",
            title: "A Major Blues",
            subtitle: "12小節メジャーブルース ・ 90 BPM",
            mode: .chordChanges,
            key: .a,
            scale: .majorPentatonic,
            progression: .bluesMajor,
            oneChordQuality: .dom7,
            bpm: 90,
            backingStyle: .bluesShuffle,
            keyboardTone: .organ
        ),
        PracticePreset(
            id: "preset-g-major-251",
            title: "G Major II-V-I",
            subtitle: "Am7–D7–Gmaj7 ・ 84 BPM ・ コードチェンジ",
            mode: .chordChanges,
            key: .g,
            scale: .major,
            progression: .iiVIMajor,
            oneChordQuality: .maj7,
            bpm: 84,
            backingStyle: .jazzSwing,
            keyboardTone: .piano
        ),
        PracticePreset(
            id: "preset-c-major-1625",
            title: "C Major I-VI-II-V",
            subtitle: "Cmaj7–Am7–Dm7–G7 ・ 100 BPM ・ コードトーン",
            mode: .chordTone,
            key: .c,
            scale: .major,
            progression: .turnaround1625Major,
            oneChordQuality: .maj7,
            bpm: 100,
            backingStyle: .jazzSwing,
            keyboardTone: .piano
        ),
        PracticePreset(
            id: "preset-d-dorian",
            title: "D Dorian",
            subtitle: "Dm7 ・ 80 BPM ・ ポジション練習",
            mode: .positionTraining,
            key: .d,
            scale: .dorian,
            progression: .oneChord,
            oneChordQuality: .m7,
            bpm: 80,
            backingStyle: .funkNeoSoul,
            keyboardTone: .electricPiano
        )
    ]
}

// MARK: - Next Chord Guide Tone Preview (Wave B05 Chord Changes + Wave C Foundation)

public struct NextChordTargetPreview: Equatable, Sendable {
    public let nextChordName: String
    public let targetPitch: PitchClass
    public let targetNoteName: String
    public let targetDegreeLabel: String
    public let candidatePositions: [String] // e.g. ["2弦6F", "4弦3F"]
}

// MARK: - Practice Coaching Prompt Engine (Wave B07)

public enum PracticeCoachingEngine {
    /// Computes the primary 3rd target of the next chord for Chord Changes practice.
    public static func nextThirdTarget(
        nextBar: ChordBar,
        preferFlat: Bool,
        instrument: Instrument,
        fretWindow: ClosedRange<Int>
    ) -> NextChordTargetPreview {
        let thirdInterval: Int = {
            switch nextBar.quality {
            case .m7, .m7b5, .dim7, .mMaj7: return 3
            case .maj7, .dom7, .sixth: return 4
            }
        }()
        let targetPC = nextBar.root.transposed(by: thirdInterval)
        let targetName = targetPC.displayName(preferFlat: preferFlat)
        let degreeLabel = thirdInterval == 3 ? "短3度 (♭3)" : "長3度 (3)"

        var positions: [String] = []
        for s in 0..<instrument.stringCount {
            for f in fretWindow {
                if instrument.pitchClass(stringIndex: s, fret: f) == targetPC {
                    positions.append("\(s + 1)弦\(f)F")
                }
            }
        }
        return NextChordTargetPreview(
            nextChordName: nextBar.symbol(preferFlat: preferFlat),
            targetPitch: targetPC,
            targetNoteName: targetName,
            targetDegreeLabel: degreeLabel,
            candidatePositions: Array(positions.prefix(4))
        )
    }

    /// Returns a concise, actionable Japanese practice prompt tailored to the current mode and musical context.
    public static func prompt(
        mode: PracticeMode,
        activeBar: ChordBar,
        nextBar: ChordBar,
        preferFlat: Bool,
        activeBox: PositionBox?,
        chordToneFilter: ChordToneDegreeFilter,
        memoryLevel: MemoryHintLevel,
        instrument: Instrument
    ) -> String {
        let currName = activeBar.symbol(preferFlat: preferFlat)
        let nextName = nextBar.symbol(preferFlat: preferFlat)

        switch mode {
        case .freeImprov:
            if let box = activeBox {
                return "まずは \(box.startFret)〜\(box.endFret) フレットの範囲で、\(currName) の響きを聴きながら自由に弾いてみましょう。"
            }
            return "\(currName) のバックに合わせて、休符とリズムを意識しながら自由にアドリブしてみましょう。"

        case .chordTone:
            let tones = activeBar.quality.intervals(voicing: .tetrad)
                .map { activeBar.root.transposed(by: $0).displayName(preferFlat: preferFlat) }
                .joined(separator: "・")
            if chordToneFilter == .all {
                return "\(currName) の構成音（\(tones)）だけを狙って、コードの輪郭を歌わせてみましょう。"
            }
            return "\(currName) 上で「\(chordToneFilter.displayName)」の位置を意識して着地してみましょう。"

        case .phraseTraining:
            return "お手本を聴いて同じリズムとニュアンスで弾いてみましょう（Shift+Space で試聴、L でループ）。"

        case .positionTraining:
            if let box = activeBox {
                return "\(box.startFret)〜\(box.endFret) フレットの青い囲みの中だけで、ポジションを崩さずフレーズを組み立ててみましょう。"
            }
            return "指板をドラッグしてポジション囲みを作り、その範囲内だけで演奏してみましょう。"

        case .chordChanges:
            let window = activeBox.map { $0.startFret...$0.endFret } ?? 4...9
            let preview = nextThirdTarget(nextBar: nextBar, preferFlat: preferFlat, instrument: instrument, fretWindow: window)
            if activeBar.root == nextBar.root && activeBar.quality == nextBar.quality {
                return "同じコード（\(currName)）が続く小節です。同じ音を使ってリズムだけ変えてみましょう。"
            }
            let posText = preview.candidatePositions.isEmpty ? "" : "（\(preview.candidatePositions.prefix(3).joined(separator: " / "))）"
            return "コードが変わる瞬間（\(currName) → \(nextName)）の1拍目に、\(preview.targetDegreeLabel)の「\(preview.targetNoteName)」で着地してみましょう\(posText)。"

        case .memoryTraining:
            switch memoryLevel {
            case .allScale:
                return "まずは全音表示でポジションの形を焼き付け、慣れたらヒントレベルを下げてみましょう。"
            case .chordTones:
                return "コード構成音だけを手がかりに、間のスケール音を頭の中で補って弾いてみましょう。"
            case .guideTones:
                return "3度と7度だけが表示されています。コード感を保ちながら前後の音をつないでみましょう。"
            case .rootsOnly:
                return "ルート音だけを頼りに、スケールとコードトーンの位置を思い出して弾いてみましょう。"
            case .blank:
                return "完全非表示モードです。耳と指の感覚だけで演奏し、迷ったら「答えを一時表示」で確認しましょう。"
            }
        }
    }
}
