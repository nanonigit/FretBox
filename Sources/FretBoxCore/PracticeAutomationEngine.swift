import Foundation

// MARK: - Wave D08: Key Cycle Engine (6 Patterns across all 12 Keys)

public enum KeyCyclePattern: String, CaseIterable, Codable, Sendable, Identifiable {
    case halfStepUp
    case halfStepDown
    case circleOfFourths
    case circleOfFifths
    case random
    case customOrder

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .halfStepUp: return "半音上昇 (+1)"
        case .halfStepDown: return "半音下降 (-1)"
        case .circleOfFourths: return "完全4度循環 (+5)"
        case .circleOfFifths: return "完全5度循環 (+7)"
        case .random: return "ランダム"
        case .customOrder: return "カスタム順"
        }
    }
}

public enum KeyCycleEngine {
    /// Computes the next key in a 12-key cycle pattern.
    public static func nextKey(
        after current: PitchClass,
        pattern: KeyCyclePattern,
        customOrder: [PitchClass] = [.c, .f, .bFlat, .eFlat, .aFlat, .cSharp, .fSharp, .b, .e, .a, .d, .g]
    ) -> PitchClass {
        switch pattern {
        case .halfStepUp:
            return current.transposed(by: 1)
        case .halfStepDown:
            return current.transposed(by: -1)
        case .circleOfFourths:
            return current.transposed(by: 5)
        case .circleOfFifths:
            return current.transposed(by: 7)
        case .random:
            let others = PitchClass.allCases.filter { $0 != current }
            return others.randomElement() ?? current.transposed(by: 5)
        case .customOrder:
            guard !customOrder.isEmpty else { return current.transposed(by: 5) }
            if let idx = customOrder.firstIndex(of: current) {
                return customOrder[(idx + 1) % customOrder.count]
            }
            return customOrder[0]
        }
    }
}

// MARK: - Wave D07: Auto Difficulty Step Coordinator (Strictly Bar-Boundary Driven, No Fake Skill Judgment)

public struct AutoDifficultyConfig: Equatable, Codable, Sendable {
    public var isEnabled: Bool = false
    public var loopsPerStep: Int = 4
    public var bpmStep: Int = 5
    public var maxBPM: Int = 160
    public var reduceMemoryHint: Bool = false
    public var cycleKey: Bool = false
    public var keyCyclePattern: KeyCyclePattern = .circleOfFourths
    public var shiftPosition: Bool = false

    public init(
        isEnabled: Bool = false,
        loopsPerStep: Int = 4,
        bpmStep: Int = 5,
        maxBPM: Int = 160,
        reduceMemoryHint: Bool = false,
        cycleKey: Bool = false,
        keyCyclePattern: KeyCyclePattern = .circleOfFourths,
        shiftPosition: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.loopsPerStep = max(1, loopsPerStep)
        self.bpmStep = max(0, bpmStep)
        self.maxBPM = min(max(maxBPM, 40), 300)
        self.reduceMemoryHint = reduceMemoryHint
        self.cycleKey = cycleKey
        self.keyCyclePattern = keyCyclePattern
        self.shiftPosition = shiftPosition
    }
}

public struct AutoDifficultyAction: Equatable, Sendable {
    public let newBPM: Int?
    public let newHintLevel: MemoryHintLevel?
    public let newKey: PitchClass?
    public let shouldShiftPosition: Bool
}

public struct AutoDifficultyTracker: Equatable, Sendable {
    public private(set) var completedLoops: Int = 0

    public init() {}

    public mutating func reset() {
        completedLoops = 0
    }

    /// Invoked strictly on progression loop wrap (bar boundary).
    public mutating func onLoopWrapped(
        config: AutoDifficultyConfig,
        currentBPM: Int,
        currentHint: MemoryHintLevel,
        currentKey: PitchClass,
        customKeyOrder: [PitchClass] = []
    ) -> AutoDifficultyAction? {
        guard config.isEnabled else { return nil }
        completedLoops += 1
        guard completedLoops % config.loopsPerStep == 0 else { return nil }

        let nextBPM: Int? = (config.bpmStep > 0 && currentBPM < config.maxBPM)
            ? min(currentBPM + config.bpmStep, config.maxBPM)
            : nil

        let nextHint: MemoryHintLevel? = (config.reduceMemoryHint && currentHint.rawValue < MemoryHintLevel.blank.rawValue)
            ? MemoryHintLevel(rawValue: currentHint.rawValue + 1)
            : nil

        let nextKey: PitchClass? = config.cycleKey
            ? KeyCycleEngine.nextKey(after: currentKey, pattern: config.keyCyclePattern, customOrder: customKeyOrder)
            : nil

        return AutoDifficultyAction(
            newBPM: nextBPM,
            newHintLevel: nextHint,
            newKey: nextKey,
            shouldShiftPosition: config.shiftPosition
        )
    }
}

// MARK: - Wave D10: Practice Routines (5min / 15min / 30min Editable Menus + Wave F History Ready)

public struct PracticeRoutineBlock: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var mode: PracticeMode
    public var durationMinutes: Double
    public var focusNote: String

    public init(id: UUID = UUID(), title: String, mode: PracticeMode, durationMinutes: Double, focusNote: String) {
        self.id = id
        self.title = title
        self.mode = mode
        self.durationMinutes = max(0.5, durationMinutes)
        self.focusNote = focusNote
    }
}

public struct PracticeRoutine: Identifiable, Equatable, Codable, Sendable {
    public let id: String
    public var name: String
    public var blocks: [PracticeRoutineBlock]

    public var totalMinutes: Double {
        blocks.reduce(0) { $0 + $1.durationMinutes }
    }

    public init(id: String, name: String, blocks: [PracticeRoutineBlock]) {
        self.id = id
        self.name = name
        self.blocks = blocks
    }

    public static let defaultRoutines: [PracticeRoutine] = [
        PracticeRoutine(
            id: "routine-5min",
            name: "5分クイック練習",
            blocks: [
                PracticeRoutineBlock(title: "ポジション確認", mode: .positionTraining, durationMinutes: 1.5, focusNote: "5〜8Fのルートと3度を丁寧に確認"),
                PracticeRoutineBlock(title: "制約付きアドリブ", mode: .freeImprov, durationMinutes: 1.5, focusNote: "3音限定でリズムのバリエーションを作る"),
                PracticeRoutineBlock(title: "フリー演奏", mode: .freeImprov, durationMinutes: 2.0, focusNote: "制約を外して自由に歌う")
            ]
        ),
        PracticeRoutine(
            id: "routine-15min",
            name: "15分基礎練習",
            blocks: [
                PracticeRoutineBlock(title: "スケール", mode: .positionTraining, durationMinutes: 3.0, focusNote: "ポジション内で上下行と音飛ばし"),
                PracticeRoutineBlock(title: "コードトーン", mode: .chordTone, durationMinutes: 3.0, focusNote: "R・3・5・7だけでラインを組み立てる"),
                PracticeRoutineBlock(title: "ガイドトーン", mode: .chordChanges, durationMinutes: 3.0, focusNote: "3度と7度の滑らかな連結を体得"),
                PracticeRoutineBlock(title: "Call & Response", mode: .phraseTraining, durationMinutes: 3.0, focusNote: "2小節お手本→2小節応答を繰り返す"),
                PracticeRoutineBlock(title: "フリー演奏", mode: .freeImprov, durationMinutes: 3.0, focusNote: "学んだ要素を混ぜて自由にアドリブ")
            ]
        ),
        PracticeRoutine(
            id: "routine-30min",
            name: "30分実践練習",
            blocks: [
                PracticeRoutineBlock(title: "ウォームアップ", mode: .positionTraining, durationMinutes: 4.0, focusNote: "遅めのテンポで指板とリズムを整える"),
                PracticeRoutineBlock(title: "音程・指板暗記", mode: .memoryTraining, durationMinutes: 4.0, focusNote: "Lv.1→Lv.5へ段階的にヒントを削減"),
                PracticeRoutineBlock(title: "Voice Leading", mode: .chordChanges, durationMinutes: 5.0, focusNote: "半音・共通音でコード境界を滑らかに接続"),
                PracticeRoutineBlock(title: "Approach Note", mode: .chordChanges, durationMinutes: 4.0, focusNote: "半音上下・エンクロージャーでターゲット着地"),
                PracticeRoutineBlock(title: "リズム練習", mode: .freeImprov, durationMinutes: 4.0, focusNote: "裏拍・シンコペーション・休符を強化"),
                PracticeRoutineBlock(title: "Call & Response", mode: .phraseTraining, durationMinutes: 5.0, focusNote: "Echo→Variation→Answerへ発展"),
                PracticeRoutineBlock(title: "フリー演奏", mode: .freeImprov, durationMinutes: 4.0, focusNote: "実践セッション想定の通し演奏")
            ]
        )
    ]
}

public struct PracticeRoutineSummary: Equatable, Sendable {
    public let routineName: String
    public let completedBlockTitles: [String]
    public let elapsedMinutes: Double
    public var selfRating: Int // 1...5 user self-assessment (never auto-judged)
}

public struct PracticeRoutineRunner: Equatable, Sendable {
    public let routine: PracticeRoutine
    public private(set) var currentBlockIndex: Int = 0
    public private(set) var isPaused: Bool = false
    public private(set) var isCompleted: Bool = false
    public private(set) var completedBlockTitles: [String] = []
    public let startedAt: Date

    public init(routine: PracticeRoutine, startedAt: Date = Date()) {
        self.routine = routine
        self.startedAt = startedAt
    }

    public var currentBlock: PracticeRoutineBlock? {
        guard !isCompleted, routine.blocks.indices.contains(currentBlockIndex) else { return nil }
        return routine.blocks[currentBlockIndex]
    }

    public var nextBlock: PracticeRoutineBlock? {
        let next = currentBlockIndex + 1
        guard !isCompleted, routine.blocks.indices.contains(next) else { return nil }
        return routine.blocks[next]
    }

    public mutating func togglePause() {
        isPaused.toggle()
    }

    public mutating func skipToNextBlock() -> PracticeRoutineBlock? {
        guard !isCompleted else { return nil }
        if let curr = currentBlock {
            completedBlockTitles.append(curr.title)
        }
        currentBlockIndex += 1
        if currentBlockIndex >= routine.blocks.count {
            isCompleted = true
            return nil
        }
        return routine.blocks[currentBlockIndex]
    }

    public func makeSummary(now: Date = Date(), selfRating: Int = 4) -> PracticeRoutineSummary {
        let elapsedMin = max(now.timeIntervalSince(startedAt) / 60.0, 0.1)
        return PracticeRoutineSummary(
            routineName: routine.name,
            completedBlockTitles: completedBlockTitles,
            elapsedMinutes: elapsedMin,
            selfRating: min(max(selfRating, 1), 5)
        )
    }
}
