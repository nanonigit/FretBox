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

public struct PracticeRoutineSummary: Equatable, Codable, Sendable {
    public let routineName: String
    public let completedBlockTitles: [String]
    public let skippedBlockTitles: [String]
    public let totalElapsedSeconds: Double
    public let activeSessionSeconds: Double
    public let listenSeconds: Double
    public let playOpportunitySeconds: Double // Explicitly "演奏機会時間", never claims audio-detected playing
    public let restSeconds: Double
    public let countInSeconds: Double
    public let pausedSeconds: Double
    public var selfRating: Int? // FIX-07: Defaults to nil (未入力), never auto-filled!

    public var elapsedMinutes: Double {
        activeSessionSeconds / 60.0
    }
}

public enum PracticeRoutineTickEvent: Equatable, Sendable {
    case none
    case advancedToBlock(PracticeRoutineBlock)
    case completed
}

/// FIX-05 & FIX-07: Monotonic-clock automatic Practice Routine Runner with exact phase-time accounting.
/// Immune to system wall-clock jumps (`systemUptime` monotonic seconds).
public struct PracticeRoutineRunner: Equatable, Sendable {
    public let routine: PracticeRoutine
    public private(set) var currentBlockIndex: Int = 0
    public private(set) var isPaused: Bool = false
    public private(set) var isCompleted: Bool = false
    public private(set) var completedBlockTitles: [String] = []
    public private(set) var skippedBlockTitles: [String] = []

    // Monotonic clock state (seconds)
    public private(set) var lastTickMonotonic: Double
    public private(set) var currentPhase: CallAndResponsePhase? = nil
    public private(set) var currentBlockElapsedSeconds: Double = 0
    public private(set) var totalElapsedSeconds: Double = 0
    public private(set) var activeSessionSeconds: Double = 0
    public private(set) var listenSeconds: Double = 0
    public private(set) var playOpportunitySeconds: Double = 0
    public private(set) var restSeconds: Double = 0
    public private(set) var countInSeconds: Double = 0
    public private(set) var pausedSeconds: Double = 0
    public private(set) var transitionLog: [String] = []

    public init(
        routine: PracticeRoutine,
        startMonotonicSeconds: Double = ProcessInfo.processInfo.systemUptime,
        initialPhase: CallAndResponsePhase? = nil
    ) {
        self.routine = routine
        self.lastTickMonotonic = startMonotonicSeconds
        self.currentPhase = initialPhase
        if let first = routine.blocks.first {
            self.transitionLog.append("START \(first.title)")
        }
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

    public var remainingSecondsInCurrentBlock: Double {
        guard let block = currentBlock else { return 0 }
        return max(0, block.durationMinutes * 60.0 - currentBlockElapsedSeconds)
    }

    public var formattedRemainingTime: String {
        let total = Int(ceil(remainingSecondsInCurrentBlock))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    /// D5-03: Flushes elapsed time right up to the exact phase transition timestamp
    /// so phase boundaries (LISTEN / PLAY / REST / COUNT IN) never suffer 0.5s tick quantization error.
    @discardableResult
    public mutating func recordPhaseTransition(
        to newPhase: CallAndResponsePhase?,
        atMonotonicSeconds nowMonotonicSeconds: Double = ProcessInfo.processInfo.systemUptime
    ) -> PracticeRoutineTickEvent {
        let ev = tick(nowMonotonicSeconds: nowMonotonicSeconds, activePhase: currentPhase)
        currentPhase = newPhase
        return ev
    }

    public mutating func togglePause(nowMonotonicSeconds: Double = ProcessInfo.processInfo.systemUptime) {
        _ = tick(nowMonotonicSeconds: nowMonotonicSeconds, activePhase: currentPhase)
        isPaused.toggle()
        transitionLog.append(isPaused ? "PAUSED" : "RESUMED")
    }

    /// D5-03: Flushes exact fractional seconds up to manual stop timestamp before generating summary.
    public mutating func finishNow(
        atMonotonicSeconds nowMonotonicSeconds: Double = ProcessInfo.processInfo.systemUptime,
        selfRating: Int? = nil
    ) -> PracticeRoutineSummary {
        _ = tick(nowMonotonicSeconds: nowMonotonicSeconds, activePhase: currentPhase)
        isCompleted = true
        transitionLog.append("FINISHED")
        return makeSummary(selfRating: selfRating)
    }

    /// Advances monotonic time, updates phase-specific durations, and auto-transitions blocks when duration expires.
    @discardableResult
    public mutating func tick(
        nowMonotonicSeconds: Double,
        activePhase: CallAndResponsePhase? = nil
    ) -> PracticeRoutineTickEvent {
        guard !isCompleted else { return .none }
        let rawDelta = nowMonotonicSeconds - lastTickMonotonic
        if rawDelta <= 0 {
            // Monotonic guard: never double-count or go backwards
            return .none
        }
        lastTickMonotonic = nowMonotonicSeconds
        let delta = rawDelta

        totalElapsedSeconds += delta

        if isPaused {
            pausedSeconds += delta
            return .none
        }

        activeSessionSeconds += delta
        currentBlockElapsedSeconds += delta

        let effectivePhase = activePhase ?? currentPhase
        if let phase = effectivePhase {
            switch phase {
            case .listen: listenSeconds += delta
            case .play: playOpportunitySeconds += delta
            case .rest: restSeconds += delta
            case .countIn: countInSeconds += delta
            default: playOpportunitySeconds += delta
            }
        } else {
            playOpportunitySeconds += delta
        }

        guard let block = currentBlock else { return .none }
        let targetSec = block.durationMinutes * 60.0
        if currentBlockElapsedSeconds >= targetSec - 0.0001 {
            completedBlockTitles.append(block.title)
            currentBlockElapsedSeconds = 0
            currentBlockIndex += 1
            if currentBlockIndex >= routine.blocks.count {
                isCompleted = true
                transitionLog.append("COMPLETED")
                return .completed
            }
            let next = routine.blocks[currentBlockIndex]
            transitionLog.append("AUTO_NEXT \(next.title)")
            return .advancedToBlock(next)
        }
        return .none
    }

    /// Skips current block immediately WITHOUT crediting remaining unelapsed time (retains active time elapsed so far).
    public mutating func skipToNextBlock(nowMonotonicSeconds: Double = ProcessInfo.processInfo.systemUptime) -> PracticeRoutineBlock? {
        guard !isCompleted else { return nil }
        _ = tick(nowMonotonicSeconds: nowMonotonicSeconds, activePhase: currentPhase)
        guard !isCompleted else { return nil }
        if let curr = currentBlock {
            skippedBlockTitles.append(curr.title)
            transitionLog.append("SKIPPED \(curr.title)")
        }
        currentBlockElapsedSeconds = 0
        currentBlockIndex += 1
        if currentBlockIndex >= routine.blocks.count {
            isCompleted = true
            transitionLog.append("COMPLETED")
            return nil
        }
        let next = routine.blocks[currentBlockIndex]
        transitionLog.append("NEXT \(next.title)")
        return next
    }

    /// FIX-07: Produces exact time breakdown with zero artificial minimum floor and `selfRating = nil` by default.
    public func makeSummary(selfRating: Int? = nil) -> PracticeRoutineSummary {
        PracticeRoutineSummary(
            routineName: routine.name,
            completedBlockTitles: completedBlockTitles,
            skippedBlockTitles: skippedBlockTitles,
            totalElapsedSeconds: totalElapsedSeconds,
            activeSessionSeconds: activeSessionSeconds,
            listenSeconds: listenSeconds,
            playOpportunitySeconds: playOpportunitySeconds,
            restSeconds: restSeconds,
            countInSeconds: countInSeconds,
            pausedSeconds: pausedSeconds,
            selfRating: selfRating.map { min(max($0, 1), 5) }
        )
    }
}
