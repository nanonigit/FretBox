import Foundation

// MARK: - Wave D01: Progressive Memory Training Coordinator

public struct MemoryTrainingConfig: Equatable, Codable, Sendable {
    public var startLevel: MemoryHintLevel = .allScale
    public var autoStepDownEveryBars: Int = 0 // 0 = off (manual), or 2, 4, 8 bars
    public var showChordProgression: Bool = true

    public init(startLevel: MemoryHintLevel = .allScale, autoStepDownEveryBars: Int = 0, showChordProgression: Bool = true) {
        self.startLevel = startLevel
        self.autoStepDownEveryBars = autoStepDownEveryBars
        self.showChordProgression = showChordProgression
    }
}

public struct MemoryTrainingTracker: Equatable, Sendable {
    public var currentLevel: MemoryHintLevel
    public var barsElapsedAtLevel: Int = 0

    public init(startLevel: MemoryHintLevel) {
        self.currentLevel = startLevel
    }

    /// Advances strictly on audio-engine bar boundaries (beat == 0).
    public mutating func advanceBar(config: MemoryTrainingConfig) -> Bool {
        guard config.autoStepDownEveryBars > 0 else { return false }
        barsElapsedAtLevel += 1
        if barsElapsedAtLevel >= config.autoStepDownEveryBars {
            barsElapsedAtLevel = 0
            if currentLevel.rawValue < MemoryHintLevel.blank.rawValue,
               let next = MemoryHintLevel(rawValue: currentLevel.rawValue + 1) {
                currentLevel = next
                return true
            }
        }
        return false
    }
}

// MARK: - Wave D02 & D04: Audio-Bar-Synchronized Call & Response Engine (Zero UI Timers)

public enum CallAndResponsePhase: String, Equatable, Sendable {
    case ready
    case countIn
    case listen
    case play
    case rest
    case repeatTransition
    case paused
    case completed

    public var badgeText: String {
        switch self {
        case .ready: return "READY"
        case .countIn: return "COUNT IN"
        case .listen: return "LISTEN"
        case .play: return "PLAY"
        case .rest: return "REST"
        case .repeatTransition: return "REPEAT"
        case .paused: return "PAUSED"
        case .completed: return "DONE"
        }
    }

    public var japaneseGuide: String {
        switch self {
        case .ready: return "準備完了 — 再生で開始"
        case .countIn: return "カウントイン — 準備してください"
        case .listen: return "お手本を聴く"
        case .play: return "自分で演奏する"
        case .rest: return "休憩 — 次のフレーズをイメージ"
        case .repeatTransition: return "次のサイクルへ"
        case .paused: return "一時停止中"
        case .completed: return "セッション完了"
        }
    }
}

public enum CallAndResponseType: String, CaseIterable, Codable, Sendable, Identifiable {
    case echo
    case answer
    case variation
    case trading
    case targetLanding

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .echo: return "Echo（再現）"
        case .answer: return "Answer（応答）"
        case .variation: return "Variation（変奏）"
        case .trading: return "Trading（交互）"
        case .targetLanding: return "Target Landing（着地）"
        }
    }

    public var instruction: String {
        switch self {
        case .echo: return "お手本フレーズの音程とリズムをそのまま再現してみましょう。"
        case .answer: return "お手本の問いかけに対して、自分なりの答えのフレーズを返してみましょう。"
        case .variation: return "お手本のリズムか音の一部を変えて、自分流にアレンジしてみましょう。"
        case .trading: return "指定小節ごとにバンドと交互にソロを回してみましょう。"
        case .targetLanding: return "演奏パートの最後の着地音を、指定コードトーン（3度・7度）に合わせてみましょう。"
        }
    }

    public var defaultShowTab: Bool {
        switch self {
        case .echo, .variation: return true
        case .answer, .trading, .targetLanding: return false
        }
    }
}

public struct CallAndResponseConfig: Equatable, Codable, Sendable {
    public var practiceType: CallAndResponseType = .echo
    public var listenBars: Int = 2        // 1, 2, 4, 8
    public var playBars: Int = 2          // 1, 2, 4, 8
    public var restBars: Int = 0          // 0, 1, 2, 4
    public var totalCycles: Int = 4       // 1...16
    public var infiniteLoop: Bool = true
    public var countInEnabled: Bool = true
    public var demoVolume: Double = 80
    public var showTab: Bool = true
    public var showHintsDuringPlay: Bool = true

    public init(
        practiceType: CallAndResponseType = .echo,
        listenBars: Int = 2,
        playBars: Int = 2,
        restBars: Int = 0,
        totalCycles: Int = 4,
        infiniteLoop: Bool = true,
        countInEnabled: Bool = true,
        demoVolume: Double = 80,
        showTab: Bool = true,
        showHintsDuringPlay: Bool = true
    ) {
        self.practiceType = practiceType
        self.listenBars = max(1, listenBars)
        self.playBars = max(1, playBars)
        self.restBars = max(0, restBars)
        self.totalCycles = max(1, totalCycles)
        self.infiniteLoop = infiniteLoop
        self.countInEnabled = countInEnabled
        self.demoVolume = demoVolume
        self.showTab = showTab
        self.showHintsDuringPlay = showHintsDuringPlay
    }
}

public struct CallAndResponseStepEvent: Equatable, Sendable {
    public let enteredPhase: CallAndResponsePhase
    public let shouldTriggerDemo: Bool
    public let didCompleteCycle: Bool
    public let didCompleteSession: Bool
}

public struct CallAndResponseEngine: Equatable, Sendable {
    public private(set) var phase: CallAndResponsePhase = .ready
    public private(set) var barsRemainingInPhase: Int = 0
    public private(set) var currentCycle: Int = 0
    private var pausedFromPhase: CallAndResponsePhase = .ready

    public init() {}

    public mutating func start(config: CallAndResponseConfig) -> CallAndResponseStepEvent {
        currentCycle = 1
        if config.countInEnabled {
            phase = .countIn
            barsRemainingInPhase = 1
            return CallAndResponseStepEvent(enteredPhase: .countIn, shouldTriggerDemo: false, didCompleteCycle: false, didCompleteSession: false)
        } else {
            phase = .listen
            barsRemainingInPhase = config.listenBars
            return CallAndResponseStepEvent(enteredPhase: .listen, shouldTriggerDemo: true, didCompleteCycle: false, didCompleteSession: false)
        }
    }

    public mutating func pause() {
        guard phase != .ready && phase != .completed && phase != .paused else { return }
        pausedFromPhase = phase
        phase = .paused
    }

    public mutating func resume() {
        guard phase == .paused else { return }
        phase = pausedFromPhase
    }

    public mutating func reset() {
        phase = .ready
        barsRemainingInPhase = 0
        currentCycle = 0
    }

    /// Invoked strictly on audio-engine bar boundaries (beat == 0) while running.
    public mutating func advanceBar(config: CallAndResponseConfig) -> CallAndResponseStepEvent? {
        guard phase == .countIn || phase == .listen || phase == .play || phase == .rest || phase == .repeatTransition else {
            return nil
        }

        barsRemainingInPhase -= 1
        if barsRemainingInPhase > 0 {
            return nil
        }

        switch phase {
        case .countIn:
            phase = .listen
            barsRemainingInPhase = config.listenBars
            return CallAndResponseStepEvent(enteredPhase: .listen, shouldTriggerDemo: true, didCompleteCycle: false, didCompleteSession: false)

        case .listen:
            phase = .play
            barsRemainingInPhase = config.playBars
            return CallAndResponseStepEvent(enteredPhase: .play, shouldTriggerDemo: false, didCompleteCycle: false, didCompleteSession: false)

        case .play:
            if config.restBars > 0 {
                phase = .rest
                barsRemainingInPhase = config.restBars
                return CallAndResponseStepEvent(enteredPhase: .rest, shouldTriggerDemo: false, didCompleteCycle: false, didCompleteSession: false)
            }
            return finishCycle(config: config)

        case .rest:
            return finishCycle(config: config)

        case .repeatTransition:
            phase = .listen
            barsRemainingInPhase = config.listenBars
            return CallAndResponseStepEvent(enteredPhase: .listen, shouldTriggerDemo: true, didCompleteCycle: false, didCompleteSession: false)

        default:
            return nil
        }
    }

    private mutating func finishCycle(config: CallAndResponseConfig) -> CallAndResponseStepEvent {
        if !config.infiniteLoop && currentCycle >= config.totalCycles {
            phase = .completed
            barsRemainingInPhase = 0
            return CallAndResponseStepEvent(enteredPhase: .completed, shouldTriggerDemo: false, didCompleteCycle: true, didCompleteSession: true)
        }
        currentCycle += 1
        phase = .listen
        barsRemainingInPhase = config.listenBars
        return CallAndResponseStepEvent(enteredPhase: .listen, shouldTriggerDemo: true, didCompleteCycle: true, didCompleteSession: false)
    }

    public func nextPhaseLabel(config: CallAndResponseConfig) -> String {
        switch phase {
        case .countIn: return "LISTEN (\(config.listenBars)小節)"
        case .listen: return "PLAY (\(config.playBars)小節)"
        case .play: return config.restBars > 0 ? "REST (\(config.restBars)小節)" : "LISTEN (\(config.listenBars)小節)"
        case .rest: return "LISTEN (\(config.listenBars)小節)"
        default: return "—"
        }
    }

    /// D5-01: Returns the upcoming LISTEN cycle number if the very next bar boundary will enter `.listen`.
    public func upcomingListenCycleOnNextBar(config: CallAndResponseConfig) -> Int? {
        guard barsRemainingInPhase == 1 else { return nil }
        switch phase {
        case .countIn:
            return currentCycle
        case .repeatTransition:
            return currentCycle
        case .play:
            guard config.restBars == 0 else { return nil }
            guard config.infiniteLoop || currentCycle < config.totalCycles else { return nil }
            return currentCycle + 1
        case .rest:
            guard config.infiniteLoop || currentCycle < config.totalCycles else { return nil }
            return currentCycle + 1
        default:
            return nil
        }
    }
}

/// D5-01 & D5-02: Shared product-path audio scheduling coordinator for Call & Response.
/// Guarantees that every LISTEN cycle schedules and starts its demo EXACTLY ONCE,
/// eliminating Count-In + LISTEN duplicate starts and removing MainActor latency from cycle 2+ onsets.
public struct CallAndResponseAudioDirective: Equatable, Sendable {
    public enum ScheduleMode: Equatable, Sendable {
        case immediate(cycle: Int)
        case onNextBarBoundary(cycle: Int)
    }
    public let shouldSilenceNow: Bool
    public let schedule: ScheduleMode?

    public static let none = CallAndResponseAudioDirective(shouldSilenceNow: false, schedule: nil)
}

public struct CallAndResponseAudioCoordinator: Equatable, Sendable {
    public private(set) var preScheduledListenCycle: Int? = nil
    public private(set) var startedListenCycles: [Int] = []

    public init() {}

    public mutating func reset() {
        preScheduledListenCycle = nil
        startedListenCycles = []
    }

    /// Called immediately after `CallAndResponseEngine.start(config:)`.
    public mutating func onStart(
        engine: CallAndResponseEngine,
        event: CallAndResponseStepEvent,
        config: CallAndResponseConfig
    ) -> CallAndResponseAudioDirective {
        reset()
        if event.enteredPhase == .listen {
            startedListenCycles.append(engine.currentCycle)
            return CallAndResponseAudioDirective(shouldSilenceNow: false, schedule: .immediate(cycle: engine.currentCycle))
        }
        if let upcoming = engine.upcomingListenCycleOnNextBar(config: config) {
            preScheduledListenCycle = upcoming
            return CallAndResponseAudioDirective(shouldSilenceNow: false, schedule: .onNextBarBoundary(cycle: upcoming))
        }
        return .none
    }

    /// Called on every audio bar boundary AFTER `CallAndResponseEngine.advanceBar(config:)`.
    public mutating func onBarBoundary(
        engine: CallAndResponseEngine,
        event: CallAndResponseStepEvent?,
        config: CallAndResponseConfig
    ) -> CallAndResponseAudioDirective {
        var shouldSilence = false
        var schedule: CallAndResponseAudioDirective.ScheduleMode? = nil

        if let ev = event {
            switch ev.enteredPhase {
            case .play, .rest, .completed:
                shouldSilence = true
            case .listen:
                // D5-01 CRITICAL: If this LISTEN cycle was already pre-scheduled on the audio clock,
                // do NOT re-schedule on MainActor (prevents double-start & MainActor jitter).
                if preScheduledListenCycle == engine.currentCycle {
                    preScheduledListenCycle = nil
                    startedListenCycles.append(engine.currentCycle)
                } else if startedListenCycles.last != engine.currentCycle {
                    startedListenCycles.append(engine.currentCycle)
                    schedule = .immediate(cycle: engine.currentCycle)
                }
            default:
                break
            }
        }

        // Pre-schedule upcoming LISTEN cycle 1 bar ahead (e.g. last bar of PLAY or REST, including 1-bar PLAY/REST!)
        if schedule == nil,
           let upcoming = engine.upcomingListenCycleOnNextBar(config: config),
           preScheduledListenCycle != upcoming {
            preScheduledListenCycle = upcoming
            schedule = .onNextBarBoundary(cycle: upcoming)
        }

        return CallAndResponseAudioDirective(shouldSilenceNow: shouldSilence, schedule: schedule)
    }

    /// Called when pausing playback mid-session.
    public mutating func onPause() -> CallAndResponseAudioDirective {
        preScheduledListenCycle = nil
        return CallAndResponseAudioDirective(shouldSilenceNow: true, schedule: nil)
    }

    /// Called when resuming from pause.
    public mutating func onResume(
        engine: CallAndResponseEngine,
        config: CallAndResponseConfig
    ) -> CallAndResponseAudioDirective {
        if engine.phase == .listen {
            // Re-arm once for resumed LISTEN if silenced during pause
            return CallAndResponseAudioDirective(shouldSilenceNow: false, schedule: .immediate(cycle: engine.currentCycle))
        }
        if let upcoming = engine.upcomingListenCycleOnNextBar(config: config),
           preScheduledListenCycle != upcoming {
            preScheduledListenCycle = upcoming
            return CallAndResponseAudioDirective(shouldSilenceNow: false, schedule: .onNextBarBoundary(cycle: upcoming))
        }
        return .none
    }
}

// MARK: - Wave D03: Structured Dynamic Practice Task (No Fake Scoring)

public struct StructuredPracticeTask: Equatable, Sendable {
    public let title: String
    public let goal: String
    public let howToPlay: String
    public let difficulty: Int // 1...3
    public let recommendedBPM: Int
    public let bars: Int
    public let hint: String
    public let theoryExplanation: String

    public static func generate(
        mode: PracticeMode,
        activeBar: ChordBar,
        nextBar: ChordBar,
        scale: ScaleType,
        preferFlat: Bool,
        activeBox: PositionBox?,
        instrument: Instrument
    ) -> StructuredPracticeTask {
        let curr = activeBar.symbol(preferFlat: preferFlat)
        let next = nextBar.symbol(preferFlat: preferFlat)
        let boxText = activeBox.map { "\($0.startFret)〜\($0.endFret)F" } ?? "得意なポジション"

        switch mode {
        case .freeImprov:
            return StructuredPracticeTask(
                title: "\(curr) \(scale.shortName)・スペース重視アドリブ",
                goal: "休符と呼吸を活かした歌うフレージングを身につける",
                howToPlay: "\(boxText) を中心に、2小節弾いたら1拍以上休んで次のアイデアへつなげましょう。",
                difficulty: 1,
                recommendedBPM: 84,
                bars: 4,
                hint: "同じモチーフを少しリズムだけ変えて繰り返すとプロっぽく聴こえます。",
                theoryExplanation: "\(scale.displayName) は \(curr) のコードトーンと自然に調和します。"
            )

        case .chordTone:
            let tones = activeBar.quality.exactChordTones(root: activeBar.root)
                .map { "\($0.degreeLabel):\($0.pitchClass.displayName(preferFlat: preferFlat))" }
                .joined(separator: " / ")
            return StructuredPracticeTask(
                title: "\(curr) コードトーン着地ドリル",
                goal: "伴奏なしでもコード進行が聴こえるラインを作る",
                howToPlay: "1拍目と3拍目に必ずコード構成音（\(tones)）を置いて演奏しましょう。",
                difficulty: 2,
                recommendedBPM: 80,
                bars: 4,
                hint: "ルートだけでなく3度・7度で止めるとコードの色彩が一気に際立ちます。",
                theoryExplanation: "コードの性格（メジャー／マイナー／ドミナント）を決定づけるのは3度と7度です。"
            )

        case .phraseTraining:
            return StructuredPracticeTask(
                title: "Call & Response フレーズ定着練習",
                goal: "お手本のニュアンスと譜割りを耳と指に定着させる",
                howToPlay: "お手本を聴いた直後に同じリズムで再現し、慣れたら一部を変えて応答してみましょう。",
                difficulty: 2,
                recommendedBPM: 90,
                bars: 2,
                hint: "Shift+Space でお手本試聴、L キーでリピートを切り替えられます。",
                theoryExplanation: "フレーズの着地音（解決先）を意識すると別のコード進行にも応用できます。"
            )

        case .positionTraining:
            return StructuredPracticeTask(
                title: "\(boxText) ボックス完結フレージング",
                goal: "ポジション移動に頼らず縦の弦移動で自由に歌う",
                howToPlay: "\(boxText) の枠内だけを使い、低音弦から高音弦まで往復してメロディを作りましょう。",
                difficulty: 2,
                recommendedBPM: 88,
                bars: 4,
                hint: "「囲みを拡大」を使うと1m離れても運指がはっきり見えます。",
                theoryExplanation: "1つのポジション内で度数（R・3・5・7）を把握すると全12キー移調が容易になります。"
            )

        case .chordChanges:
            let preview = PracticeCoachingEngine.nextThirdTarget(
                nextBar: nextBar,
                preferFlat: preferFlat,
                instrument: instrument,
                fretWindow: activeBox.map { $0.startFret...$0.endFret } ?? 4...9
            )
            return StructuredPracticeTask(
                title: "\(curr) → \(next) ガイドトーン着地",
                goal: "コード変化の瞬間に狙った音へ滑らかに解決する",
                howToPlay: "次の小節の1拍目に \(next) の \(preview.targetDegreeLabel)「\(preview.targetNoteName)」へ着地しましょう。",
                difficulty: 3,
                recommendedBPM: 84,
                bars: 4,
                hint: "直前の小節の4拍目に半音上下のアプローチ音を置くとさらに自然です。",
                theoryExplanation: "コード間の半音・全音移動（Voice Leading）はジャズ・R&Bの核心です。"
            )

        case .memoryTraining:
            return StructuredPracticeTask(
                title: "段階的ヒント削減・指板マッピング",
                goal: "視覚に頼らず頭の中の指板マップで音を選べるようにする",
                howToPlay: "Lv.1 から始めて数小節ごとにヒントを減らし、Lv.5（完全非表示）でもルートと3度を狙いましょう。",
                difficulty: 3,
                recommendedBPM: 76,
                bars: 8,
                hint: "迷ったときだけ「答えを一時表示」で確認し、すぐ隠して再挑戦しましょう。",
                theoryExplanation: "音名と度数を視覚補助なしで引き出す反復が即興力の土台になります。"
            )
        }
    }
}
