import AppKit
import Foundation
import FretBoxCore
import Observation

enum PositionBoxSelectionMode: Equatable, Sendable {
    case allPositions
    case allBoxes
    case single(UUID)
}

enum WorkspaceSection: String, CaseIterable, Codable, Sendable, Identifiable {
    case fretboard
    case backing
    case phraseTab
    case settings
    case practiceTip

    var id: String { rawValue }
}

struct PersistedSettings: Codable, Equatable {
    var instrument: Instrument = .guitar
    var key: PitchClass = .a
    var bpm: Int = 108
    var selectedScale: ScaleType = .minorPentatonic
    var overlayEnabled: Bool = false
    var overlayScale: ScaleType = .majorPentatonic
    var progression: ProgressionType = .oneChord
    var oneChordQuality: ChordQuality = .m7
    var followChordScale: Bool = false
    var v7Override: V7ScaleOverride = .none
    var displayMode: FretboardDisplayMode = .scaleOnly
    var superimposition: SuperimpositionOption = .currentChord
    var voicing: VoicingSize = .tetrad
    var labelMode: MarkerLabelMode = .degree
    var fretRange: FretRangeOption = .auto
    var hideNonRoots: Bool = false
    var positionBoxes: [PositionBox] = [
        PositionBox(startFret: 5, endFret: 8),
        PositionBox(startFret: 12, endFret: 15)
    ]
    var organEnabled: Bool = true
    var organStyle: PlayStyle = .staccato
    var organVolume: Double = 70
    var bassEnabled: Bool = true
    var bassStyle: PlayStyle = .staccato
    var bassVolume: Double = 80
    var rhythmEnabled: Bool = true
    var rhythmMode: RhythmMode = .click
    var rhythmVolume: Double = 80
    var clickSound: ClickSound = .electronic
    var accentBeatOne: Bool = true
    var grooveFeel: GrooveFeel = .straight
    var themeMode: ThemeMode = .system
    var chordBarDisplayStyle: ChordBarDisplayStyle = .chordName
    var textSize: TextSizeOption = .medium
    var favoritePhraseIDs: [String] = []
    var sectionOrder: [WorkspaceSection] = WorkspaceSection.allCases
}

@MainActor
@Observable
final class AppState {
    private static let storageKey = "com.nanonigit.FretBox.settings.v8"
    private static let tabColorKey = "com.nanonigit.FretBox.tabColorHighlight"
    private static let tabDegreeKey = "com.nanonigit.FretBox.tabShowDegrees"
    private static let clickPatternKey = "com.nanonigit.FretBox.clickPattern"
    private static let phraseTipIndexKey = "com.nanonigit.FretBox.phraseTipIndex"
    private static let countInKey = "com.nanonigit.FretBox.countInEnabled"
    private static let scaleStrictKey = "com.nanonigit.FretBox.scaleStrictFilter.v2"
    private static let barCountFilterKey = "com.nanonigit.FretBox.selectedBarCountFilter"
    private static let boxSelectionModeKey = "com.nanonigit.FretBox.boxSelectionMode"
    private static let backingStyleKey = "com.nanonigit.FretBox.backingStyle"
    private static let keyboardToneKey = "com.nanonigit.FretBox.keyboardTone"
    private static let drumFillKey = "com.nanonigit.FretBox.drumFillEnabled"
    private static let customSectionOrderKey = "com.nanonigit.FretBox.useCustomSectionOrder"
    private static let practiceModeKey = "com.nanonigit.FretBox.practiceMode"
    private static let chordToneFilterKey = "com.nanonigit.FretBox.chordToneFilter"
    private static let memoryHintLevelKey = "com.nanonigit.FretBox.memoryHintLevel"
    private static let lastPresetIDKey = "com.nanonigit.FretBox.lastPresetID"
    private static let targetRuleKey = "com.nanonigit.FretBox.targetSelectionRule"
    private static let targetTimingKey = "com.nanonigit.FretBox.targetTimingMode"
    private static let pathDisplayKey = "com.nanonigit.FretBox.pathDisplayMode"
    private static let approachPatternKey = "com.nanonigit.FretBox.approachPattern"
    private static let targetPreviewVolKey = "com.nanonigit.FretBox.targetPreviewVolume"
    private static let routinesStorageKey = "com.nanonigit.FretBox.practiceRoutines.v1"
    private static let rhythmBoxConfigKey = "com.nanonigit.FretBox.rhythmBoxConfig.v1"

    private var isRestoringState: Bool = false
    private var isBatchUpdatingSettings: Bool = false
    private var routineTickTask: Task<Void, Never>? = nil
    private var standaloneCheckpointTask: Task<Void, Never>? = nil

    private let audioEngine = BackingAudioEngine()
    private let lickPreviewPlayer = LickPreviewPlayer()
    private let targetPreviewPlayer = TargetNotePreviewPlayer()

    // MARK: - Persisted Settings
    var settings: PersistedSettings {
        didSet {
            if oldValue.key != settings.key {
                let transposedBoxes = settings.positionBoxes.map {
                    $0.transposed(from: oldValue.key, to: settings.key)
                }
                if transposedBoxes != settings.positionBoxes {
                    settings.positionBoxes = transposedBoxes
                    return
                }
            }
            persistSettings()
            syncAudioConfig()
            notifySegmentStateChanged()
        }
    }

    // MARK: - Ephemeral UI & Transport State
    var isPlaying: Bool = false
    var isPreviewingLick: Bool = false
    var loopLickPreview: Bool = false {
        didSet {
            lickPreviewPlayer.setLoop(loopLickPreview)
        }
    }
    var autoTempoUpEnabled: Bool = false {
        didSet {
            lickPreviewPlayer.setAutoTempoUp(autoTempoUpEnabled)
        }
    }
    var countInEnabled: Bool = false {
        didSet {
            UserDefaults.standard.set(countInEnabled, forKey: Self.countInKey)
        }
    }
    var activeLickStepIndex: Int? = nil
    var activeLickNotes: [(stringIndex: Int, fret: Int)] = []
    var activeLickBPM: Int? = nil

    var clickPattern: ClickPattern = .allBeats {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(clickPattern.rawValue, forKey: Self.clickPatternKey)
            syncAudioConfig()
        }
    }
    var backingStyle: BackingStyle = .standard {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(backingStyle.rawValue, forKey: Self.backingStyleKey)
            syncAudioConfig()
        }
    }
    var keyboardTone: KeyboardTone = .organ {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(keyboardTone.rawValue, forKey: Self.keyboardToneKey)
            syncAudioConfig()
        }
    }
    var drumFillEnabled: Bool = true {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(drumFillEnabled, forKey: Self.drumFillKey)
            syncAudioConfig()
        }
    }
    var useCustomSectionOrder: Bool = false {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(useCustomSectionOrder, forKey: Self.customSectionOrderKey)
        }
    }
    var practiceMode: PracticeMode = .freeImprov {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(practiceMode.rawValue, forKey: Self.practiceModeKey)
            notifySegmentStateChanged()
        }
    }
    var chordToneFilter: ChordToneDegreeFilter = .all {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(chordToneFilter.rawValue, forKey: Self.chordToneFilterKey)
        }
    }
    var memoryHintLevel: MemoryHintLevel = .rootsOnly {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(memoryHintLevel.rawValue, forKey: Self.memoryHintLevelKey)
            notifySegmentStateChanged()
        }
    }
    var memoryRevealAnswer: Bool = false
    var memoryConfig: MemoryTrainingConfig = MemoryTrainingConfig()
    var memoryTracker: MemoryTrainingTracker = MemoryTrainingTracker(startLevel: .rootsOnly)
    var callAndResponseEnabled: Bool = false
    var callAndResponseConfig: CallAndResponseConfig = CallAndResponseConfig()
    var callAndResponseEngine: CallAndResponseEngine = CallAndResponseEngine()
    var activeConstraints: Set<ImprovConstraint> = []
    var constraintAllowedStrings: Set<Int> = [0, 1, 2]
    var selectedRhythmExercise: RhythmExerciseKind = .eighthNotes
    var autoDifficultyConfig: AutoDifficultyConfig = AutoDifficultyConfig()
    var autoDifficultyTracker: AutoDifficultyTracker = AutoDifficultyTracker()
    var practiceRoutines: [PracticeRoutine] = PracticeRoutine.defaultRoutines {
        didSet {
            guard !isRestoringState else { return }
            if let data = try? JSONEncoder().encode(practiceRoutines) {
                UserDefaults.standard.set(data, forKey: Self.routinesStorageKey)
            }
        }
    }
    var activeRoutineRunner: PracticeRoutineRunner? = nil
    var lastRoutineSummary: PracticeRoutineSummary? = nil
    var showRoutinePopover: Bool = false
    var freeImprovShowTab: Bool = false
    var positionZoomEnabled: Bool = false
    var targetSelectionRule: TargetSelectionRule = .voiceLeading {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(targetSelectionRule.rawValue, forKey: Self.targetRuleKey)
            notifySegmentStateChanged()
        }
    }
    var targetTimingMode: TargetTimingMode = .always {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(targetTimingMode.rawValue, forKey: Self.targetTimingKey)
        }
    }
    var pathDisplayMode: PathDisplayMode = .recommendedPath {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(pathDisplayMode.rawValue, forKey: Self.pathDisplayKey)
        }
    }
    var approachPattern: ApproachPattern = .halfStepBelow {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(approachPattern.rawValue, forKey: Self.approachPatternKey)
        }
    }
    var targetPreviewVolume: Double = 78 {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(targetPreviewVolume, forKey: Self.targetPreviewVolKey)
            targetPreviewPlayer.setVolume(Float(targetPreviewVolume / 100.0))
        }
    }
    var userReferencePosition: FretPosition? = nil
    var lastTargetPosition: FretPosition? = nil
    var loopBarRange: ClosedRange<Int>? = nil {
        didSet {
            if let r = loopBarRange, !r.contains(currentBarIndex) {
                currentBarIndex = r.lowerBound
            }
            syncAudioConfig()
        }
    }
    var selectedGuideToneRouteIndex: Int = 0
    var chordChangesSubTab: Int = 0 // 0: Target & VL, 1: Guide Tone, 2: Approach, 3: Chord Compare
    var lastPresetID: String? = nil {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(lastPresetID, forKey: Self.lastPresetIDKey)
        }
    }
    var showQuickStartPopover: Bool = false
    var phraseTipIndex: Int = 0 {
        didSet {
            UserDefaults.standard.set(phraseTipIndex, forKey: Self.phraseTipIndexKey)
            if followPhraseProgression {
                currentBarIndex = 0
                syncAudioConfig()
            }
        }
    }
    var tabColorHighlight: Bool = true {
        didSet {
            UserDefaults.standard.set(tabColorHighlight, forKey: Self.tabColorKey)
        }
    }
    var tabShowDegrees: Bool = false {
        didSet {
            UserDefaults.standard.set(tabShowDegrees, forKey: Self.tabDegreeKey)
        }
    }
    var scaleStrictFilter: Bool = true {
        didSet {
            guard !isRestoringState else { return }
            UserDefaults.standard.set(scaleStrictFilter, forKey: Self.scaleStrictKey)
            phraseTipIndex = 0
        }
    }
    var followPhraseProgression: Bool = false {
        didSet {
            currentBarIndex = 0
            syncAudioConfig()
        }
    }
    var currentBarIndex: Int = 0
    var currentBeatIndex: Int = -1
    var showSettings: Bool = false
    var showHelp: Bool = false
    var showPhraseBrowser: Bool = false
    // Wave E01: Focus Mode (independent display state, zero audio interruption)
    var isFocusMode: Bool = false
    var focusLayout: FocusLayoutKind = .fretboardFocus
    private var savedShowSettingsBeforeFocus: Bool = false
    var showShortcutSheet: Bool = false
    var showHistoryDashboard: Bool = false
    // Wave G: Rhythm Box State & Persistence
    var rhythmBoxConfig: RhythmBoxConfig = RhythmBoxConfig() {
        didSet {
            guard !isRestoringState else { return }
            if let data = try? JSONEncoder().encode(rhythmBoxConfig) {
                UserDefaults.standard.set(data, forKey: Self.rhythmBoxConfigKey)
            }
            syncAudioConfig()
        }
    }
    var activeRhythmGenre: RhythmGenre = .eightBeat
    var activeRhythmVariation: RhythmVariation = .a
    var pendingRhythmPatternChange: PendingPatternChange? = nil
    var rhythmFillState: FillState = .idle
    var rhythmCountInBarsRemaining: Int = 0
    var showRhythmBoxPopover: Bool = false
    var showRhythmPerformancePanel: Bool = false
    var rhythmPerformancePanelAlwaysOnTop: Bool = true
    private var tapTempoEstimator = TapTempoEstimator()
    // Wave F01 / F.4 / F.5: Crash-Safe Local Practice History Store & 3-Step Segment Recorder
    let historyStore: PracticeHistoryStore
    var practiceHistory: [PracticeSessionRecord] = []
    var historyStoreError: String? = nil
    var lastSavedHistorySessionID: UUID? = nil
    var segmentRecorder = PracticeSessionSegmentRecorder()
    private var activeSessionStartBPM: Int = 108
    private var activeSessionLoopCount: Int = 0
    private var checkpointCounter: Int = 0
    private var pendingUnsavedRecords: [PracticeSessionRecord] = []
    var openBrowserOnFavorites: Bool = false
    var selectedGenreFilter: PhraseGenre? = nil
    var selectedBarCountFilter: Int? = nil {
        didSet {
            guard !isRestoringState else { return }
            if let v = selectedBarCountFilter {
                UserDefaults.standard.set(v, forKey: Self.barCountFilterKey)
            } else {
                UserDefaults.standard.removeObject(forKey: Self.barCountFilterKey)
            }
        }
    }
    var favoritesOnlyFilter: Bool = false
    var boxSelectionMode: PositionBoxSelectionMode = .allPositions {
        didSet {
            guard !isRestoringState else { return }
            switch boxSelectionMode {
            case .allPositions:
                UserDefaults.standard.set("allPositions", forKey: Self.boxSelectionModeKey)
            case .allBoxes:
                UserDefaults.standard.set("allBoxes", forKey: Self.boxSelectionModeKey)
            case .single(let id):
                UserDefaults.standard.set("single:\(id.uuidString)", forKey: Self.boxSelectionModeKey)
            }
        }
    }
    var pendingPhraseIDToFocus: String? = nil
    var toastMessage: String? = nil
    var audioErrorMessage: String? = nil

    private var toastTask: Task<Void, Never>?
    private var pendingManualBarJump: Bool = false
    private var callAndResponseCoordinator = CallAndResponseAudioCoordinator()

    init() {
        // Support isolated history directory for GUI verification & endurance tests without touching user data
        if let dirIdx = ProcessInfo.processInfo.arguments.firstIndex(of: "--history-dir"),
           dirIdx + 1 < ProcessInfo.processInfo.arguments.count {
            self.historyStore = PracticeHistoryStore(directoryURL: URL(fileURLWithPath: ProcessInfo.processInfo.arguments[dirIdx + 1], isDirectory: true))
        } else {
            self.historyStore = PracticeHistoryStore()
        }
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(PersistedSettings.self, from: data) {
            self.settings = decoded
        } else {
            self.settings = PersistedSettings()
        }
        // Migrate legacy 4-section order to the new 5-section order (Scale+Fretboard -> Backing -> Phrase -> Settings -> Tip)
        if Set(self.settings.sectionOrder) != Set(WorkspaceSection.allCases) {
            self.settings.sectionOrder = WorkspaceSection.allCases
        }
        isRestoringState = true
        if let savedColor = UserDefaults.standard.object(forKey: Self.tabColorKey) as? Bool {
            self.tabColorHighlight = savedColor
        }
        if let savedDeg = UserDefaults.standard.object(forKey: Self.tabDegreeKey) as? Bool {
            self.tabShowDegrees = savedDeg
        }
        if let savedPatternRaw = UserDefaults.standard.string(forKey: Self.clickPatternKey),
           let savedPattern = ClickPattern(rawValue: savedPatternRaw) {
            self.clickPattern = savedPattern
        }
        if let savedStyleRaw = UserDefaults.standard.string(forKey: Self.backingStyleKey),
           let savedStyle = BackingStyle(rawValue: savedStyleRaw) {
            self.backingStyle = savedStyle
        }
        if let savedToneRaw = UserDefaults.standard.string(forKey: Self.keyboardToneKey),
           let savedTone = KeyboardTone(rawValue: savedToneRaw) {
            self.keyboardTone = savedTone
        }
        if let savedFill = UserDefaults.standard.object(forKey: Self.drumFillKey) as? Bool {
            self.drumFillEnabled = savedFill
        }
        if let savedCustomLayout = UserDefaults.standard.object(forKey: Self.customSectionOrderKey) as? Bool {
            self.useCustomSectionOrder = savedCustomLayout
        } else if self.settings.sectionOrder != WorkspaceSection.allCases {
            // Preserve legacy custom section order automatically on upgrade
            self.useCustomSectionOrder = true
        }
        if let savedModeRaw = UserDefaults.standard.string(forKey: Self.practiceModeKey),
           let savedMode = PracticeMode(rawValue: savedModeRaw) {
            self.practiceMode = savedMode
        }
        if let savedCTRaw = UserDefaults.standard.string(forKey: Self.chordToneFilterKey),
           let savedCT = ChordToneDegreeFilter(rawValue: savedCTRaw) {
            self.chordToneFilter = savedCT
        }
        if let savedMemRaw = UserDefaults.standard.object(forKey: Self.memoryHintLevelKey) as? Int,
           let savedMem = MemoryHintLevel(rawValue: savedMemRaw) {
            self.memoryHintLevel = savedMem
        }
        self.lastPresetID = UserDefaults.standard.string(forKey: Self.lastPresetIDKey)
        if let raw = UserDefaults.standard.string(forKey: Self.targetRuleKey),
           let v = TargetSelectionRule(rawValue: raw) {
            self.targetSelectionRule = v
        }
        if let raw = UserDefaults.standard.string(forKey: Self.targetTimingKey),
           let v = TargetTimingMode(rawValue: raw) {
            self.targetTimingMode = v
        }
        if let raw = UserDefaults.standard.string(forKey: Self.pathDisplayKey),
           let v = PathDisplayMode(rawValue: raw) {
            self.pathDisplayMode = v
        }
        if let raw = UserDefaults.standard.string(forKey: Self.approachPatternKey),
           let v = ApproachPattern(rawValue: raw) {
            self.approachPattern = v
        }
        if let vol = UserDefaults.standard.object(forKey: Self.targetPreviewVolKey) as? Double {
            self.targetPreviewVolume = vol
        }
        if let routineData = UserDefaults.standard.data(forKey: Self.routinesStorageKey),
           let decodedRoutines = try? JSONDecoder().decode([PracticeRoutine].self, from: routineData),
           !decodedRoutines.isEmpty {
            self.practiceRoutines = decodedRoutines
        }
        if let savedCountIn = UserDefaults.standard.object(forKey: Self.countInKey) as? Bool {
            self.countInEnabled = savedCountIn
        }
        if let savedStrict = UserDefaults.standard.object(forKey: Self.scaleStrictKey) as? Bool {
            self.scaleStrictFilter = savedStrict
        }
        if let savedBarCount = UserDefaults.standard.object(forKey: Self.barCountFilterKey) as? Int {
            self.selectedBarCountFilter = savedBarCount
        }
        if let savedBoxMode = UserDefaults.standard.string(forKey: Self.boxSelectionModeKey) {
            if savedBoxMode == "allBoxes", self.settings.positionBoxes.count >= 2 {
                self.boxSelectionMode = .allBoxes
            } else if savedBoxMode.hasPrefix("single:"),
                      let uuid = UUID(uuidString: String(savedBoxMode.dropFirst("single:".count))),
                      self.settings.positionBoxes.contains(where: { $0.id == uuid }) {
                self.boxSelectionMode = .single(uuid)
            } else {
                self.boxSelectionMode = .allPositions
            }
        }
        if let savedTipIdx = UserDefaults.standard.object(forKey: Self.phraseTipIndexKey) as? Int {
            self.phraseTipIndex = max(0, savedTipIdx)
        }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--open-inspector") {
            self.showSettings = true
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-light") {
            self.settings.themeMode = .light
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-dark") {
            self.settings.themeMode = .dark
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-bass") {
            self.settings.instrument = .bass
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-guitar") {
            self.settings.instrument = .guitar
        }
        if let modeArgIdx = ProcessInfo.processInfo.arguments.firstIndex(of: "--verify-mode"),
           modeArgIdx + 1 < ProcessInfo.processInfo.arguments.count,
           let mode = PracticeMode(rawValue: ProcessInfo.processInfo.arguments[modeArgIdx + 1]) {
            self.practiceMode = mode
            if mode == .chordChanges {
                self.settings.progression = .iiVIMajor
                self.settings.key = .g
                self.settings.selectedScale = .major
            } else if mode == .chordTone {
                self.settings.displayMode = .both
            } else if mode == .positionTraining, let first = self.orderedPositionBoxes.first {
                self.boxSelectionMode = .single(first.id)
            }
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-blues") {
            self.settings.progression = .bluesMinor
        }
        if ProcessInfo.processInfo.arguments.contains("--open-quickstart") {
            self.showQuickStartPopover = true
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-memory-blank") {
            self.practiceMode = .memoryTraining
            self.memoryHintLevel = .blank
            self.memoryRevealAnswer = false
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-zoom") {
            self.positionZoomEnabled = true
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-loop-3-7") {
            self.settings.progression = .bluesMinor
            self.loopBarRange = 2...6 // 3〜7小節
            self.currentBarIndex = 2
            self.practiceMode = .chordChanges
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-routine-summary") {
            var runner = PracticeRoutineRunner(routine: self.practiceRoutines[0], startMonotonicSeconds: 0.0)
            _ = runner.tick(nowMonotonicSeconds: 10.0, activePhase: .countIn)
            _ = runner.tick(nowMonotonicSeconds: 45.0, activePhase: .listen)
            _ = runner.tick(nowMonotonicSeconds: 95.0, activePhase: .play)
            _ = runner.tick(nowMonotonicSeconds: 115.0, activePhase: .rest)
            self.lastRoutineSummary = runner.makeSummary(selfRating: nil) // 未入力
            self.showRoutinePopover = true
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-cr") {
            self.practiceMode = .phraseTraining
            self.callAndResponseEnabled = true
            _ = self.callAndResponseEngine.start(config: self.callAndResponseConfig)
            _ = self.callAndResponseEngine.advanceBar(config: self.callAndResponseConfig) // Enter LISTEN for clear screenshot
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-routine") {
            self.showRoutinePopover = true
        }
        if ProcessInfo.processInfo.arguments.contains("--verify-constraints") {
            self.practiceMode = .freeImprov
            self.activeConstraints = [.noRoot, .guideTonesOnly]
        }
        if let fIdx = ProcessInfo.processInfo.arguments.firstIndex(of: "--verify-focus"),
           fIdx + 1 < ProcessInfo.processInfo.arguments.count,
           let layout = FocusLayoutKind(rawValue: ProcessInfo.processInfo.arguments[fIdx + 1]) {
            self.isFocusMode = true
            self.focusLayout = layout
            if layout == .chordFocus {
                self.practiceMode = .chordChanges
                self.settings.progression = .iiVIMajor
                self.settings.key = .g
                self.settings.selectedScale = .major
            } else if layout == .phraseFocus {
                self.practiceMode = .phraseTraining
                self.callAndResponseEnabled = true
                _ = self.callAndResponseEngine.start(config: self.callAndResponseConfig)
                _ = self.callAndResponseEngine.advanceBar(config: self.callAndResponseConfig)
            }
        }
        if let subIdx = ProcessInfo.processInfo.arguments.firstIndex(of: "--verify-cc-tab"),
           subIdx + 1 < ProcessInfo.processInfo.arguments.count,
           let tabVal = Int(ProcessInfo.processInfo.arguments[subIdx + 1]) {
            self.practiceMode = .chordChanges
            self.settings.progression = .iiVIMajor
            self.settings.key = .g
            self.settings.selectedScale = .major
            self.chordChangesSubTab = tabVal
        }
        #endif
        isRestoringState = false

        // Wave F01 / F4-01 / F4-02 / F5-04: Checked load & stale-safe checkpoint recovery
        reloadPracticeHistoryChecked()
        do {
            if let recovered = try historyStore.recoverCheckpointIfNeededChecked() {
                reloadPracticeHistoryChecked()
                self.toastMessage = "前回の異常終了セッションを復旧しました（\(recovered.practiceMode.displayName)）"
            }
        } catch {
            self.historyStoreError = error.localizedDescription
        }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--verify-history") {
            self.showHistoryDashboard = true
        }
        #endif
        if let data = UserDefaults.standard.data(forKey: Self.rhythmBoxConfigKey),
           let decoded = try? JSONDecoder().decode(RhythmBoxConfig.self, from: data) {
            self.rhythmBoxConfig = decoded
            self.activeRhythmGenre = decoded.genre
            self.activeRhythmVariation = decoded.variation
        } else if !self.drumFillEnabled {
            // G07: Migrate legacy 4-bar auto-fill toggle cleanly
            self.rhythmBoxConfig.autoFillMode = .off
        }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--verify-rhythm-box") {
            self.rhythmBoxConfig.isEnabled = true
            self.showRhythmBoxPopover = true
        }
        #endif
        audioEngine.setOnRhythmBoxStateChanged { [weak self] genre, variation, pending, fill, countInRem, appliedUptime in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.applyRhythmBoxAudioState(
                    genre: genre,
                    variation: variation,
                    pending: pending,
                    fill: fill,
                    countInRemaining: countInRem,
                    appliedUptime: appliedUptime
                )
            }
        }
        audioEngine.setOnCountInBeat { [weak self] remainingBars, beatIndex in
            Task { @MainActor [weak self] in
                guard let self, self.isPlaying else { return }
                self.rhythmCountInBarsRemaining = remainingBars
                self.currentBeatIndex = beatIndex
            }
        }
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.finalizeSessionOnTermination()
            }
        }

        audioEngine.setOnBeat { [weak self] barIndex, beatIndex in
            Task { @MainActor [weak self] in
                guard let self, self.isPlaying else { return }
                let prevBar = self.currentBarIndex
                let isNewBar = (beatIndex == 0 && self.currentBeatIndex != 0)
                let wasManual = self.pendingManualBarJump
                if isNewBar {
                    self.pendingManualBarJump = false
                }
                let didWrapLoop = isNewBar && self.currentAudioConfig.didNaturallyWrapLoop(
                    from: prevBar,
                    to: barIndex,
                    wasManualJump: wasManual
                )
                self.currentBarIndex = barIndex
                self.currentBeatIndex = beatIndex
                if isNewBar {
                    self.handleAudioBarBoundary(didWrapLoop: didWrapLoop)
                }
            }
        }
        syncAudioConfig()
    }

    // MARK: - Derived Music Theory State

    var bars: [ChordBar] {
        if followPhraseProgression,
           let phraseBars = currentPhraseChordBars,
           !phraseBars.isEmpty {
            return phraseBars
        }
        return settings.progression.bars(key: settings.key, oneChordQuality: settings.oneChordQuality)
    }

    /// Resolves chord bars from the active phrase if it carries a `chordProgression`.
    private var currentPhraseChordBars: [ChordBar]? {
        // Use a lightweight non-recursive lookup against settings.key (avoiding activeContext -> activeBar -> bars cycle)
        let baseCtx = FretboardCalculator.activeContext(
            key: settings.key,
            selectedScale: settings.selectedScale,
            overlayEnabled: settings.overlayEnabled,
            overlayScale: settings.overlayScale,
            followChordScale: false,
            v7Override: .none,
            superimposition: settings.superimposition,
            voicing: settings.voicing,
            activeBar: ChordBar(id: 0, root: settings.key, quality: settings.oneChordQuality)
        )
        let advice = ImprovAdvisor.advice(
            context: baseCtx,
            superimposition: settings.superimposition,
            voicing: settings.voicing,
            displayMode: settings.displayMode,
            labelMode: settings.labelMode,
            instrument: settings.instrument,
            overlayScale: settings.overlayEnabled ? settings.overlayScale : nil,
            genreFilter: selectedGenreFilter,
            barCountFilter: selectedBarCountFilter,
            favoritesOnly: favoritesOnlyFilter,
            favoriteIDs: Set(settings.favoritePhraseIDs)
        )
        guard !advice.items.isEmpty else { return nil }
        let safeIdx = ((phraseTipIndex % advice.items.count) + advice.items.count) % advice.items.count
        return advice.items[safeIdx].resolvedChordBars(for: settings.key)
    }

    var activeBar: ChordBar {
        let all = bars
        guard !all.isEmpty else {
            return ChordBar(id: 0, root: settings.key, quality: settings.oneChordQuality)
        }
        let safeIndex = min(max(currentBarIndex, 0), all.count - 1)
        return all[safeIndex]
    }

    var activeContext: ActiveScaleContext {
        FretboardCalculator.activeContext(
            key: settings.key,
            selectedScale: settings.selectedScale,
            overlayEnabled: settings.overlayEnabled,
            overlayScale: settings.overlayScale,
            followChordScale: settings.progression.isMultiBar && settings.followChordScale,
            v7Override: settings.progression.isMultiBar ? settings.v7Override : .none,
            superimposition: settings.superimposition,
            voicing: settings.voicing,
            activeBar: activeBar
        )
    }

    var dominantBarLabel: String {
        let vRoot = settings.key.transposed(by: 7)
        return "\(vRoot.displayName(preferFlat: settings.key.prefersFlats))7の小節"
    }

    var legendDescription: String {
        let rootName = activeContext.root.displayName(preferFlat: activeContext.root.prefersFlats)
        if settings.displayMode == .chordTonesOnly {
            let chord = activeBar.symbol(preferFlat: settings.key.prefersFlats)
            return "\(chord) コードトーン"
        }
        return "\(rootName) \(activeContext.scale.displayName)"
    }

    // MARK: - Actions

    func togglePlayback() {
        if isPlaying {
            stopPlayback()
        } else {
            startPlayback()
        }
    }

    func startPlayback() {
        audioErrorMessage = nil
        syncAudioConfig()
        do {
            try audioEngine.start(fromBar: currentBarIndex)
            isPlaying = true
            beginHistorySessionIfNeeded()
            startStandaloneCheckpointLoopIfNeeded()
        } catch {
            isPlaying = false
            audioErrorMessage = "オーディオの再生を開始できませんでした: \(error.localizedDescription)"
        }
    }

    func stopPlayback() {
        audioEngine.stop()
        isPlaying = false
        currentBeatIndex = -1
        standaloneCheckpointTask?.cancel()
        standaloneCheckpointTask = nil
        // F4-05: If not inside a managed routine, finalize standalone backing/C&R session (>= 5s active)
        if activeRoutineRunner == nil {
            finalizeStandaloneSessionIfEligible(status: .completed)
        }
    }

    func previewLick(item: ScaleTipItem) {
        audioErrorMessage = nil
        let resolved = item.resolvedSteps(
            root: activeContext.root,
            instrument: settings.instrument,
            constrainedBoxes: activeConstraintBoxes
        ) ?? item.resolvedSteps(root: activeContext.root, instrument: settings.instrument)
        do {
            isPreviewingLick = true
            activeLickStepIndex = nil
            activeLickNotes = []
            activeLickBPM = settings.bpm
            try lickPreviewPlayer.play(
                steps: resolved,
                bpm: Double(settings.bpm),
                grooveFeel: settings.grooveFeel,
                instrument: settings.instrument,
                loop: loopLickPreview,
                autoTempoUp: autoTempoUpEnabled,
                autoTempoUpStep: 5,
                loopsPerRamp: 2,
                maxBpm: 200.0,
                countIn: countInEnabled,
                onStepChanged: { [weak self] stepIdx in
                    Task { @MainActor [weak self] in
                        guard let self, self.isPreviewingLick else { return }
                        self.activeLickStepIndex = stepIdx
                        if let idx = stepIdx, resolved.indices.contains(idx) {
                            self.activeLickNotes = resolved[idx].notes.map { ($0.stringIndex, $0.fret) }
                        } else {
                            self.activeLickNotes = []
                        }
                    }
                },
                onBPMChanged: { [weak self] newBPM in
                    Task { @MainActor [weak self] in
                        guard let self, self.isPreviewingLick else { return }
                        self.activeLickBPM = Int(newBPM.rounded())
                    }
                },
                onFinished: { [weak self] in
                    Task { @MainActor [weak self] in
                        self?.isPreviewingLick = false
                        self?.activeLickStepIndex = nil
                        self?.activeLickNotes = []
                        self?.activeLickBPM = nil
                    }
                }
            )
        } catch {
            isPreviewingLick = false
            activeLickStepIndex = nil
            activeLickNotes = []
            activeLickBPM = nil
            audioErrorMessage = "フレーズの試聴を開始できませんでした: \(error.localizedDescription)"
        }
    }

    func stopLickPreview() {
        lickPreviewPlayer.stop()
        isPreviewingLick = false
        activeLickStepIndex = nil
        activeLickNotes = []
        activeLickBPM = nil
    }

    var orderedPositionBoxes: [PositionBox] {
        settings.positionBoxes.sorted {
            if $0.startFret != $1.startFret { return $0.startFret < $1.startFret }
            if $0.endFret != $1.endFret { return $0.endFret < $1.endFret }
            return $0.id.uuidString < $1.id.uuidString
        }
    }

    var selectedBoxID: UUID? {
        if case .single(let id) = boxSelectionMode { return id }
        return nil
    }

    var selectedBox: PositionBox? {
        guard let id = selectedBoxID else { return nil }
        return settings.positionBoxes.first(where: { $0.id == id })
    }

    var activeConstraintBoxes: [PositionBox] {
        switch boxSelectionMode {
        case .allPositions:
            return []
        case .allBoxes:
            return orderedPositionBoxes
        case .single(let id):
            if let box = settings.positionBoxes.first(where: { $0.id == id }) {
                return [box]
            }
            return []
        }
    }

    var activeBoxConstraintBadgeText: String? {
        switch boxSelectionMode {
        case .allPositions:
            return nil
        case .allBoxes:
            let count = orderedPositionBoxes.count
            guard count >= 2 else { return nil }
            let nums = (0..<count).map { PositionBox.circledNumber(for: $0) }.joined(separator: "+")
            return "全囲み(\(nums)) 運指"
        case .single(let id):
            guard let idx = orderedPositionBoxes.firstIndex(where: { $0.id == id }) else { return nil }
            let box = orderedPositionBoxes[idx]
            return "\(PositionBox.circledNumber(for: idx)) \(box.startFret)-\(box.endFret)F 運指"
        }
    }

    var allBoxesShortLabel: String {
        let count = orderedPositionBoxes.count
        guard count >= 2 else { return "全囲み" }
        let nums = (0..<count).map { PositionBox.circledNumber(for: $0) }.joined(separator: "+")
        return "全囲み(\(nums))"
    }

    func isBoxHighlighted(_ id: UUID) -> Bool {
        switch boxSelectionMode {
        case .allPositions:
            return false
        case .allBoxes:
            return true
        case .single(let selected):
            return selected == id
        }
    }

    func selectBoxMode(_ mode: PositionBoxSelectionMode) {
        guard boxSelectionMode != mode else { return }
        if isPreviewingLick {
            stopLickPreview()
        }
        boxSelectionMode = mode
        phraseTipIndex = 0
    }

    func toggleSelectedBox(id: UUID) {
        if case .single(let current) = boxSelectionMode, current == id {
            selectBoxMode(.allPositions)
        } else {
            selectBoxMode(.single(id))
        }
    }

    func selectBox(id: UUID?) {
        if let id {
            selectBoxMode(.single(id))
        } else {
            selectBoxMode(.allPositions)
        }
    }

    var currentAdvice: ImprovAdvice {
        let base = ImprovAdvisor.advice(
            context: activeContext,
            superimposition: settings.superimposition,
            voicing: settings.voicing,
            displayMode: settings.displayMode,
            labelMode: settings.labelMode,
            instrument: settings.instrument,
            overlayScale: settings.overlayEnabled ? settings.overlayScale : nil,
            genreFilter: selectedGenreFilter,
            barCountFilter: selectedBarCountFilter,
            favoritesOnly: favoritesOnlyFilter,
            favoriteIDs: Set(settings.favoritePhraseIDs),
            scaleStrictCrossSearch: scaleStrictFilter
        )
        let boxes = activeConstraintBoxes
        guard !boxes.isEmpty else { return base }
        let filtered = base.items.filter { item in
            item.resolvedSteps(root: activeContext.root, instrument: settings.instrument, constrainedBoxes: boxes) != nil
        }
        return ImprovAdvice(primaryTip: base.primaryTip, items: filtered)
    }

    var currentPhraseItem: ScaleTipItem? {
        let items = currentAdvice.items
        guard !items.isEmpty else { return nil }
        let safeIdx = ((phraseTipIndex % items.count) + items.count) % items.count
        return items[safeIdx]
    }

    func stepPhrase(by delta: Int) {
        let count = currentAdvice.items.count
        guard count > 0 else { return }
        if isPreviewingLick {
            stopLickPreview()
        }
        phraseTipIndex = (((phraseTipIndex + delta) % count) + count) % count
    }

    func toggleCurrentLickPreview() {
        if isPreviewingLick {
            stopLickPreview()
        } else if let item = currentPhraseItem {
            previewLick(item: item)
        }
    }

    func transposeKey(by semitones: Int) {
        settings.key = settings.key.transposed(by: semitones)
    }

    func selectBar(_ index: Int) {
        let all = bars
        guard all.indices.contains(index) else { return }
        pendingManualBarJump = true
        currentBarIndex = index
        if isPlaying {
            audioEngine.jumpToBar(index)
        }
    }

    func adjustBPM(by delta: Int) {
        settings.bpm = min(max(settings.bpm + delta, 40), 300)
    }

    func increaseTextSize() {
        settings.textSize = settings.textSize.larger
    }

    func decreaseTextSize() {
        settings.textSize = settings.textSize.smaller
    }

    func resetTextSize() {
        settings.textSize = .medium
    }

    func isFavorite(phraseID: String) -> Bool {
        settings.favoritePhraseIDs.contains(phraseID)
    }

    func toggleFavorite(phraseID: String) {
        if let idx = settings.favoritePhraseIDs.firstIndex(of: phraseID) {
            settings.favoritePhraseIDs.remove(at: idx)
        } else {
            settings.favoritePhraseIDs.append(phraseID)
        }
    }

    func applyPhraseRecord(_ record: PhraseRecord) {
        if settings.instrument != record.instrument {
            switchInstrument(record.instrument)
        }
        settings.selectedScale = record.primaryScale
        if !settings.progression.isMultiBar {
            settings.oneChordQuality = record.primaryScale.recommendedChordQuality
        }
        if settings.displayMode == .chordTonesOnly {
            settings.displayMode = .scaleOnly
        }
        if let ov = record.overlayScale {
            settings.overlayEnabled = true
            settings.overlayScale = ov
        } else {
            settings.overlayEnabled = false
        }
        selectedGenreFilter = nil
        selectedBarCountFilter = nil
        favoritesOnlyFilter = false
        pendingPhraseIDToFocus = record.id
        showPhraseBrowser = false
    }

    func selectQuickScale(_ scale: ScaleType) {
        settings.selectedScale = scale
        if !settings.progression.isMultiBar {
            settings.oneChordQuality = scale.recommendedChordQuality
        }
        if settings.displayMode == .chordTonesOnly {
            settings.displayMode = .scaleOnly
        }
    }

    func selectChordTonesQuickMode() {
        settings.displayMode = .chordTonesOnly
    }

    func switchInstrument(_ instrument: Instrument) {
        guard settings.instrument != instrument else { return }
        targetPreviewPlayer.stop()
        userReferencePosition = nil
        lastTargetPosition = nil
        settings.instrument = instrument
        switch instrument {
        case .bass:
            settings.bassEnabled = false
            settings.organEnabled = true
            showToast("ベース（4弦）に切替えました（バッキングベースをOFF・オルガンをONにしました）")
        case .guitar:
            settings.bassEnabled = true
            settings.organEnabled = false
            showToast("ギター（6弦）に切替えました")
        }
    }

    func addPositionBox(startFret: Int, endFret: Int) {
        guard settings.positionBoxes.count < PositionBox.maxBoxCount else {
            showToast("囲みは最大\(PositionBox.maxBoxCount)個まで作成できます")
            return
        }
        let box = PositionBox(startFret: startFret, endFret: endFret)
        settings.positionBoxes.append(box)
        // Auto-select newly created box so TAB immediately syncs to it
        selectBoxMode(.single(box.id))
    }

    func removePositionBox(id: UUID) {
        settings.positionBoxes.removeAll { $0.id == id }
        switch boxSelectionMode {
        case .single(let selectedID) where selectedID == id:
            selectBoxMode(.allPositions)
        case .allBoxes where settings.positionBoxes.count < 2:
            selectBoxMode(.allPositions)
        default:
            break
        }
    }

    func updatePositionBox(_ updated: PositionBox) {
        guard let idx = settings.positionBoxes.firstIndex(where: { $0.id == updated.id }) else { return }
        settings.positionBoxes[idx] = updated
    }

    func moveLastBox(by delta: Int) {
        guard let last = settings.positionBoxes.last else { return }
        settings.positionBoxes[settings.positionBoxes.count - 1] = last.shifted(by: delta)
    }

    func resizeLastBox(endDelta: Int) {
        guard let last = settings.positionBoxes.last else { return }
        settings.positionBoxes[settings.positionBoxes.count - 1] = last.resized(endDelta: endDelta)
    }

    func selectBackingStyle(_ style: BackingStyle) {
        backingStyle = style
        settings.grooveFeel = style.recommendedGrooveFeel
        keyboardTone = style.recommendedKeyboardTone
        if style != .standard && settings.rhythmMode == .click {
            settings.rhythmMode = .drums
        }
        showToast("グルーヴ: \(style.displayName)")
    }

    func resetSectionOrder() {
        settings.sectionOrder = WorkspaceSection.allCases
        showToast("セクション配置を初期順に戻しました")
    }

    // MARK: - Wave E01: Focus Mode (Zero playback stop, zero bar reset, full layout restoration)

    func enterFocusMode(layout: FocusLayoutKind? = nil) {
        guard !isFocusMode else {
            if let layout { focusLayout = layout }
            return
        }
        savedShowSettingsBeforeFocus = showSettings
        showSettings = false
        focusLayout = layout ?? practiceMode.recommendedFocusLayout
        isFocusMode = true
    }

    func exitFocusMode() {
        guard isFocusMode else { return }
        isFocusMode = false
        showSettings = savedShowSettingsBeforeFocus
    }

    func toggleFocusMode() {
        if isFocusMode {
            exitFocusMode()
        } else {
            enterFocusMode()
        }
    }

    func cycleHintLevel() {
        if practiceMode == .memoryTraining {
            memoryHintLevel = memoryHintLevel.next
            memoryRevealAnswer = false
            showToast("ヒントレベル: \(memoryHintLevel.shortLabel)")
        } else {
            let all = MemoryHintLevel.allCases
            if let idx = all.firstIndex(of: memoryHintLevel) {
                memoryHintLevel = all[(idx + 1) % all.count]
                showToast("ヒントレベル: \(memoryHintLevel.shortLabel)")
            }
        }
    }

    // MARK: - Wave E02: Unified Keyboard Command Dispatcher

    func executeKeyboardCommand(_ command: FretBoxCommand) {
        switch command {
        case .togglePlayback:
            togglePlayback()
        case .toggleDemoPreview:
            toggleCurrentLickPreview()
        case .toggleFocusMode:
            toggleFocusMode()
        case .cycleHintLevel:
            cycleHintLevel()
        case .toggleLoop:
            loopLickPreview.toggle()
            showToast(loopLickPreview ? "試聴ループ ON" : "試聴ループ OFF")
        case .adjustBPM(let delta):
            adjustBPM(by: delta)
        case .contextualHorizontalStep(let delta):
            if practiceMode == .chordChanges && bars.count > 1 {
                let nextIdx = ((currentBarIndex + delta) % bars.count + bars.count) % bars.count
                selectBar(nextIdx)
            } else {
                stepPhrase(by: delta)
            }
        case .shiftPositionBox(let delta):
            moveLastBox(by: delta)
        case .resizePositionBox(let delta):
            resizeLastBox(endDelta: delta)
        case .transposeKey(let semitones):
            transposeKey(by: semitones)
        case .escapeDismiss:
            handleEscapeDismiss()
        case .toggleSettings:
            if isFocusMode { exitFocusMode() }
            showSettings.toggle()
        case .showShortcutGuide:
            showShortcutSheet.toggle()
        case .adjustTextSize(let delta):
            if delta > 0 { increaseTextSize() }
            else if delta < 0 { decreaseTextSize() }
            else { resetTextSize() }
        }
    }

    func handleEscapeDismiss() {
        if showShortcutSheet {
            showShortcutSheet = false
        } else if showHistoryDashboard {
            showHistoryDashboard = false
        } else if showHelp {
            showHelp = false
        } else if showPhraseBrowser {
            showPhraseBrowser = false
        } else if showQuickStartPopover {
            showQuickStartPopover = false
        } else if showRoutinePopover {
            showRoutinePopover = false
        } else if isFocusMode {
            exitFocusMode()
        } else if showSettings {
            showSettings = false
        }
    }

    // MARK: - Practice Mode & Quick Start (Wave B)

    func switchPracticeMode(_ mode: PracticeMode) {
        targetPreviewPlayer.stop()
        // F5-01 & F5-02: Batch mode + related side-effect updates so Step 1 (close OLD) -> Step 2 (mutate) -> Step 3 (open NEW)
        // happens ONCE with the exact same monotonic boundary timestamp!
        performBatchSettingsUpdate {
            practiceMode = mode
            memoryRevealAnswer = false
            switch mode {
            case .freeImprov:
                break
            case .chordTone:
                if settings.displayMode == .scaleOnly {
                    settings.displayMode = .both
                }
            case .phraseTraining:
                break
            case .positionTraining:
                if settings.positionBoxes.isEmpty {
                    addPositionBox(startFret: 5, endFret: 8)
                } else if boxSelectionMode == .allPositions, let first = orderedPositionBoxes.first {
                    selectBoxMode(.single(first.id))
                }
            case .chordChanges:
                if !settings.progression.isMultiBar {
                    settings.progression = .iiVIMajor
                    currentBarIndex = 0
                }
            case .memoryTraining:
                break
            }
        }
    }

    func applyQuickStartPreset(_ preset: PracticePreset, startPlayback: Bool = true) {
        performBatchSettingsUpdate {
            settings.key = preset.key
            settings.selectedScale = preset.scale
            settings.progression = preset.progression
            settings.oneChordQuality = preset.oneChordQuality
            settings.bpm = preset.bpm
            settings.overlayEnabled = false
            currentBarIndex = 0
            selectBackingStyle(preset.backingStyle)
            keyboardTone = preset.keyboardTone
            switchPracticeMode(preset.mode)
        }
        lastPresetID = preset.id
        showQuickStartPopover = false
        showToast("開始: \(preset.title)（\(preset.bpm) BPM）")
        if startPlayback && !isPlaying {
            togglePlayback()
        }
    }

    func setLoopBarRange(_ range: ClosedRange<Int>?) {
        guard let range else {
            loopBarRange = nil
            showToast("小節区間ループを解除しました")
            return
        }
        let maxIdx = max(bars.count - 1, 0)
        let lo = max(0, min(range.lowerBound, maxIdx))
        let hi = max(lo, min(range.upperBound, maxIdx))
        pendingManualBarJump = true
        loopBarRange = lo...hi
        currentBarIndex = lo
        audioEngine.jumpToBar(lo)
        showToast("区間ループ: \(lo + 1)〜\(hi + 1)小節")
    }

    func toggleUserReferencePosition(stringIndex: Int, fret: Int) {
        guard stringIndex >= 0, stringIndex < settings.instrument.stringCount, fret >= 0, fret <= 22 else { return }
        let tapped = FretPosition(stringIndex: stringIndex, fret: fret, instrument: settings.instrument)
        if userReferencePosition == tapped {
            userReferencePosition = nil
            showToast("基準音を自動推定に戻しました")
        } else {
            userReferencePosition = tapped
            let name = tapped.pitchClass.displayName(preferFlat: settings.key.prefersFlats)
            showToast("基準音を設定: \(name)（\(tapped.label)）")
        }
    }

    func adoptCurrentTargetAsReference() {
        if let targetPos = currentTargetResolution.primaryCandidate?.targetPosition {
            lastTargetPosition = targetPos
            userReferencePosition = targetPos
            let name = targetPos.pitchClass.displayName(preferFlat: settings.key.prefersFlats)
            showToast("ターゲット \(name)（\(targetPos.label)）を次の基準音に設定")
        }
    }

    var nextBar: ChordBar {
        let all = bars
        guard !all.isEmpty else { return activeBar }
        let nextIdx: Int
        if let range = loopBarRange {
            let lo = max(0, min(range.lowerBound, all.count - 1))
            let hi = max(lo, min(range.upperBound, all.count - 1))
            nextIdx = (currentBarIndex >= hi || currentBarIndex < lo) ? lo : (currentBarIndex + 1)
        } else {
            nextIdx = (currentBarIndex + 1) % all.count
        }
        return all[nextIdx]
    }

    var currentCoachingPrompt: String {
        PracticeCoachingEngine.prompt(
            mode: practiceMode,
            activeBar: activeBar,
            nextBar: nextBar,
            preferFlat: settings.key.prefersFlats,
            activeBox: activeConstraintBoxes.first ?? orderedPositionBoxes.first,
            chordToneFilter: chordToneFilter,
            memoryLevel: memoryHintLevel,
            instrument: settings.instrument
        )
    }

    var nextChordTargetPreview: NextChordTargetPreview {
        let window: ClosedRange<Int> = {
            if let box = activeConstraintBoxes.first ?? orderedPositionBoxes.first {
                return box.startFret...box.endFret
            }
            return 4...9
        }()
        return PracticeCoachingEngine.nextThirdTarget(
            nextBar: nextBar,
            preferFlat: settings.key.prefersFlats,
            instrument: settings.instrument,
            fretWindow: window
        )
    }

    // MARK: - Wave C Derived State & Independent Audition (C02–C11)

    var shouldShowTargetCueNow: Bool {
        if practiceMode == .memoryTraining && !memoryRevealAnswer && memoryHintLevel == .blank {
            return false
        }
        return targetTimingMode.isVisible(beatIndex: currentBeatIndex, isPlaying: isPlaying)
    }

    var currentTargetResolution: TargetResolutionResult {
        TargetNoteEngine.resolve(
            rule: targetSelectionRule,
            currentBar: activeBar,
            nextBar: nextBar,
            instrument: settings.instrument,
            selectedBoxes: activeConstraintBoxes.isEmpty ? orderedPositionBoxes : activeConstraintBoxes,
            userReferencePosition: userReferencePosition,
            preferFlat: settings.key.prefersFlats
        )
    }

    var currentGuideToneRoutes: [GuideToneRoute] {
        GuideToneRouteEngine.routes(
            bars: bars,
            instrument: settings.instrument,
            selectedBoxes: activeConstraintBoxes.isEmpty ? orderedPositionBoxes : activeConstraintBoxes,
            preferFlat: settings.key.prefersFlats
        )
    }

    var currentChordComparison: ChordComparisonResult {
        ChordComparisonEngine.compare(
            currentBar: activeBar,
            nextBar: nextBar,
            preferFlat: settings.key.prefersFlats
        )
    }

    var currentApproachSequence: [ApproachNoteStep] {
        let res = currentTargetResolution
        guard let targetPos = res.primaryCandidate?.targetPosition else { return [] }
        let scalePCs = activeContext.primaryPitchClasses.union(activeContext.secondaryPitchClasses)
        return ApproachNoteEngine.sequence(
            pattern: approachPattern,
            target: targetPos,
            scalePitchClasses: scalePCs,
            instrument: settings.instrument,
            preferFlat: settings.key.prefersFlats
        )
    }

    /// Active Guide Tone transition for the currently selected bar (Wave C14 full sync).
    var activeGuideToneTransition: (from: GuideToneStep, to: GuideToneStep, motion: VoiceMotionKind, semitoneDelta: Int)? {
        let routes = currentGuideToneRoutes
        guard !routes.isEmpty else { return nil }
        let safeIdx = min(max(selectedGuideToneRouteIndex, 0), routes.count - 1)
        let steps = routes[safeIdx].steps
        guard !steps.isEmpty else { return nil }
        let currIdx = min(max(currentBarIndex, 0), steps.count - 1)
        let nextIdx: Int
        if let range = loopBarRange {
            let lo = max(0, min(range.lowerBound, steps.count - 1))
            let hi = max(lo, min(range.upperBound, steps.count - 1))
            nextIdx = (currIdx >= hi || currIdx < lo) ? lo : (currIdx + 1)
        } else {
            nextIdx = (currIdx + 1) % steps.count
        }
        let fromStep = steps[currIdx]
        let toStep = steps[nextIdx]
        let delta = toStep.position.midiNote - fromStep.position.midiNote
        return (fromStep, toStep, VoiceMotionKind.classify(semitoneDelta: delta), delta)
    }

    // MARK: - Wave D.1: Memory Zero-Leakage, Call & Response Bar Sync & Structured Task

    var isMemoryAnswerRedacted: Bool {
        practiceMode == .memoryTraining && memoryHintLevel == .blank && !memoryRevealAnswer
    }

    var currentStructuredTask: StructuredPracticeTask {
        StructuredPracticeTask.generate(
            mode: practiceMode,
            activeBar: activeBar,
            nextBar: nextBar,
            scale: settings.selectedScale,
            preferFlat: settings.key.prefersFlats,
            activeBox: activeConstraintBoxes.first ?? orderedPositionBoxes.first,
            instrument: settings.instrument
        )
    }

    var constraintEvaluation: ConstraintEvaluationResult {
        let box = activeConstraintBoxes.first ?? orderedPositionBoxes.first
        let range = box.map { $0.startFret...$0.endFret } ?? 5...8
        let scalePCs = activeContext.primaryPitchClasses.union(activeContext.secondaryPitchClasses)
        return ConstraintEvaluator.evaluate(
            constraints: activeConstraints,
            allowedStrings: constraintAllowedStrings,
            fretRange: range,
            scalePitchClasses: scalePCs,
            activeBar: activeBar,
            instrument: settings.instrument
        )
    }

    /// FIX-01 & FIX-04: Uses exact `Instrument.referenceRootMidi(for:)` and event-based onset/rest scheduling.
    func auditionRhythmExercise() {
        let rootMidi = settings.instrument.referenceRootMidi(for: activeBar.root)
        let rhythmEvents = selectedRhythmExercise.scheduledEvents(rootMidi: rootMidi)
        let demoEvents = ScheduledDemoEvent.from(rhythmEvents: rhythmEvents)
        targetPreviewPlayer.playScheduled(
            events: demoEvents,
            bpm: Double(settings.bpm),
            windowBeats: 4.0,
            instrument: settings.instrument,
            volume: Float(targetPreviewVolume / 100.0)
        )
    }

    func toggleCallAndResponse() {
        if callAndResponseEnabled {
            callAndResponseEnabled = false
            callAndResponseEngine.reset()
            callAndResponseCoordinator.reset()
            audioEngine.silenceDemo()
            if var runner = activeRoutineRunner {
                _ = runner.recordPhaseTransition(to: nil, atMonotonicSeconds: ProcessInfo.processInfo.systemUptime)
                activeRoutineRunner = runner
            }
            showToast("Call & Response を終了しました")
        } else {
            callAndResponseEnabled = true
            let ev = callAndResponseEngine.start(config: callAndResponseConfig)
            if var runner = activeRoutineRunner {
                _ = runner.recordPhaseTransition(to: ev.enteredPhase, atMonotonicSeconds: ProcessInfo.processInfo.systemUptime)
                activeRoutineRunner = runner
            }
            if !isPlaying {
                togglePlayback()
            }
            let directive = callAndResponseCoordinator.onStart(
                engine: callAndResponseEngine,
                event: ev,
                config: callAndResponseConfig
            )
            applyCallAndResponseDirective(directive)
            showToast("Call & Response 開始: \(callAndResponseConfig.practiceType.displayName)")
        }
    }

    private func applyCallAndResponseDirective(_ directive: CallAndResponseAudioDirective) {
        if directive.shouldSilenceNow {
            audioEngine.silenceDemo()
        }
        if let sched = directive.schedule {
            switch sched {
            case .immediate:
                triggerCallAndResponseDemo(onNextBarBoundary: false)
            case .onNextBarBoundary:
                triggerCallAndResponseDemo(onNextBarBoundary: true)
            }
        }
    }

    /// FIX-02 & FIX-03: Preserves single notes, double-stops/chords, rests, onsets, durations,
    /// clips strictly to LISTEN bar window (zero spillover into PLAY), and schedules on BackingAudioEngine's shared clock.
    private func triggerCallAndResponseDemo(onNextBarBoundary: Bool = false) {
        let advice = currentAdvice
        guard !advice.items.isEmpty else { return }
        let safeIdx = ((phraseTipIndex % advice.items.count) + advice.items.count) % advice.items.count
        let item = advice.items[safeIdx]
        let steps = item.resolvedSteps(
            root: activeContext.root,
            instrument: settings.instrument,
            constrainedBoxes: activeConstraintBoxes
        ) ?? item.resolvedSteps(root: activeContext.root, instrument: settings.instrument)
        guard !steps.isEmpty else { return }

        let listenWindowBeats = Double(max(callAndResponseConfig.listenBars, 1)) * 4.0
        let demoEvents = ScheduledDemoEvent.from(steps: steps, maxBeats: listenWindowBeats)
        guard !demoEvents.isEmpty else { return }

        audioEngine.scheduleDemo(
            events: demoEvents,
            windowBeats: listenWindowBeats,
            instrument: settings.instrument,
            volume: Float(callAndResponseConfig.demoVolume / 100.0),
            onNextBarBoundary: onNextBarBoundary
        )
    }

    // MARK: - Wave D.3: Auto Difficulty, Key Cycling & Practice Routine Controls (D07–D10)

    func advanceKeyCycleNow() {
        let nextKey = KeyCycleEngine.nextKey(after: settings.key, pattern: autoDifficultyConfig.keyCyclePattern)
        userReferencePosition = nil
        settings.key = nextKey
        showToast("キー循環 → Key of \(nextKey.displayName(preferFlat: nextKey.prefersFlats))")
    }

    func startPracticeRoutine(_ routine: PracticeRoutine) {
        let runner = PracticeRoutineRunner(routine: routine, startMonotonicSeconds: ProcessInfo.processInfo.systemUptime)
        activeRoutineRunner = runner
        lastRoutineSummary = nil
        showRoutinePopover = false
        beginHistorySessionTracking()
        if let first = runner.currentBlock {
            switchPracticeMode(first.mode)
            showToast("メニュー開始: \(routine.name) — \(first.title)")
        }
        if !isPlaying {
            togglePlayback()
        }
        startRoutineTickLoop()
    }

    private func startRoutineTickLoop() {
        routineTickTask?.cancel()
        routineTickTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(500))
                guard !Task.isCancelled, let self else { break }
                guard var runner = self.activeRoutineRunner else { break }
                let phase: CallAndResponsePhase? = {
                    if self.rhythmCountInBarsRemaining > 0 { return .countIn }
                    if self.callAndResponseEnabled { return self.callAndResponseEngine.phase }
                    return nil
                }()
                let event = runner.tick(nowMonotonicSeconds: ProcessInfo.processInfo.systemUptime, activePhase: phase)
                self.activeRoutineRunner = runner
                self.checkpointCounter += 1
                if self.checkpointCounter % 30 == 0 { // Every ~15s periodic crash-recovery checkpoint
                    self.saveActiveHistoryCheckpoint(from: runner)
                }
                switch event {
                case .none:
                    break
                case .advancedToBlock(let nextBlock):
                    self.switchPracticeMode(nextBlock.mode)
                    self.showToast("自動切替 → \(nextBlock.title)（\(nextBlock.mode.displayName)）")
                case .completed:
                    let summary = runner.makeSummary(selfRating: nil)
                    self.lastRoutineSummary = summary
                    self.finalizeHistorySession(from: summary, status: .completed)
                    self.activeRoutineRunner = nil
                    if self.isPlaying { self.togglePlayback() }
                    self.showRoutinePopover = true
                    self.showToast("練習メニュー完走！")
                    return
                }
            }
        }
    }

    func toggleRoutinePause() {
        guard var runner = activeRoutineRunner else { return }
        let now = Date()
        let up = ProcessInfo.processInfo.systemUptime
        runner.togglePause(nowMonotonicSeconds: up)
        activeRoutineRunner = runner
        if runner.isPaused {
            segmentRecorder.pause(at: now, uptime: up)
            if isPlaying { togglePlayback() }
        } else {
            segmentRecorder.resume(with: currentSegmentState(), at: now, uptime: up)
            if !isPlaying { togglePlayback() }
        }
    }

    func skipRoutineBlock() {
        guard var runner = activeRoutineRunner else { return }
        if let nextBlock = runner.skipToNextBlock(nowMonotonicSeconds: ProcessInfo.processInfo.systemUptime) {
            activeRoutineRunner = runner
            switchPracticeMode(nextBlock.mode)
            showToast("次の練習: \(nextBlock.title)")
        } else {
            routineTickTask?.cancel()
            let summary = runner.makeSummary(selfRating: nil)
            lastRoutineSummary = summary
            finalizeHistorySession(from: summary, status: .endedEarly)
            activeRoutineRunner = nil
            if isPlaying { togglePlayback() }
            showRoutinePopover = true
            showToast("練習メニュー完了！")
        }
    }

    func finishRoutineEarly() {
        routineTickTask?.cancel()
        guard var runner = activeRoutineRunner else { return }
        let summary = runner.finishNow(atMonotonicSeconds: ProcessInfo.processInfo.systemUptime, selfRating: nil)
        lastRoutineSummary = summary
        finalizeHistorySession(from: summary, status: .endedEarly)
        activeRoutineRunner = nil
        if isPlaying { togglePlayback() }
        showRoutinePopover = true
    }

    func setRoutineSelfRating(_ rating: Int?) {
        let normalized: Int? = rating.map { min(max($0, 1), 5) }
        if lastRoutineSummary?.selfRating == normalized {
            lastRoutineSummary?.selfRating = nil
            if let id = lastSavedHistorySessionID {
                updateHistorySessionRating(id: id, rating: nil)
            }
            return
        }
        lastRoutineSummary?.selfRating = normalized
        if let id = lastSavedHistorySessionID {
            updateHistorySessionRating(id: id, rating: normalized)
        }
    }

    // MARK: - Wave F01 / F.4: Checked History Store, Segment Tracking, 13-Field Resume & Crash Recovery

    func reloadPracticeHistoryChecked() {
        switch historyStore.loadSessionsChecked() {
        case .firstLaunchMissingFile, .validEmpty:
            practiceHistory = []
            historyStoreError = nil
        case .valid(let list):
            practiceHistory = list
            historyStoreError = nil
        case .readFailed(let m), .corruptedJSON(let m), .migrationFailed(let m):
            historyStoreError = m
        case .unsupportedSchema(let v):
            historyStoreError = "非対応の履歴スキーマバージョン (v\(v)) です。既存ファイルは保護されています。"
        }
    }

    func restoreLatestGenerationalBackup() {
        guard let latest = historyStore.listGenerationalBackups().first,
              let data = try? Data(contentsOf: latest) else {
            showToast("復元可能な世代バックアップが見つかりません")
            return
        }
        do {
            practiceHistory = try historyStore.importBackupJSON(data, merge: false)
            historyStoreError = nil
            showToast("世代バックアップから \(practiceHistory.count) 件を復元しました")
        } catch {
            historyStoreError = error.localizedDescription
            showToast("バックアップ復元に失敗しました")
        }
    }

    private func currentPositionDescription() -> String {
        if let box = activeConstraintBoxes.first {
            return "\(box.startFret)–\(box.endFret)F"
        }
        return "全ポジ"
    }

    func captureResumeSnapshot() -> PracticeResumeSnapshot {
        let ordered = orderedPositionBoxes
        let selIdx: Int? = {
            switch boxSelectionMode {
            case .allPositions: return nil
            case .allBoxes: return -1
            case .single(let id): return ordered.firstIndex(where: { $0.id == id })
            }
        }()
        return PracticeResumeSnapshot(
            positionBoxes: ordered,
            selectedBoxIndex: selIdx,
            loopBarRange: loopBarRange,
            activeConstraints: Array(activeConstraints).sorted { $0.rawValue < $1.rawValue },
            callAndResponseConfig: callAndResponseConfig
        )
    }

    private func currentSegmentState() -> PracticeSegmentState {
        PracticeSegmentState(
            instrument: settings.instrument,
            practiceMode: practiceMode,
            key: settings.key,
            scale: settings.selectedScale,
            progression: settings.progression,
            bpm: settings.bpm,
            positionDescription: currentPositionDescription(),
            hintLevel: memoryHintLevel,
            targetRule: targetSelectionRule,
            rhythmGenre: rhythmBoxConfig.isEnabled ? activeRhythmGenre : nil,
            rhythmPatternID: rhythmBoxConfig.isEnabled ? RhythmPatternLibrary.pattern(genre: activeRhythmGenre, variation: activeRhythmVariation).id : nil,
            rhythmVariation: rhythmBoxConfig.isEnabled ? activeRhythmVariation : nil,
            rhythmSwing: rhythmBoxConfig.isEnabled ? rhythmBoxConfig.swingAmount : nil,
            rhythmAutoFill: rhythmBoxConfig.isEnabled ? rhythmBoxConfig.autoFillMode : nil,
            rhythmMixPreset: rhythmBoxConfig.isEnabled ? rhythmBoxConfig.mixPreset : nil
        )
    }

    // MARK: - Wave G (G04–G13): Rhythm Box Actions (Zero Engine Restart, Preserves Session ID & Chord Settings)

    func setRhythmBoxEnabled(_ enabled: Bool) {
        rhythmBoxConfig.isEnabled = enabled
        if enabled {
            settings.rhythmEnabled = true
            settings.rhythmMode = .drums
            activeRhythmGenre = rhythmBoxConfig.genre
            activeRhythmVariation = rhythmBoxConfig.variation
        } else {
            pendingRhythmPatternChange = nil
            rhythmFillState = .idle
            audioEngine.cancelPendingRhythmPatternChange()
        }
    }

    func selectRhythmBoxPattern(genre: RhythmGenre, variation: RhythmVariation) {
        let wasEnabled = rhythmBoxConfig.isEnabled
        rhythmBoxConfig.isEnabled = true
        rhythmBoxConfig.genre = genre
        rhythmBoxConfig.variation = variation
        let p = RhythmPatternLibrary.pattern(genre: genre, variation: variation)
        // Only enable drums without altering existing bass/organ/chord settings (G10)
        if !settings.rhythmEnabled || settings.rhythmMode != .drums {
            settings.rhythmEnabled = true
            settings.rhythmMode = .drums
        }
        if !isPlaying || !wasEnabled {
            activeRhythmGenre = genre
            activeRhythmVariation = variation
            pendingRhythmPatternChange = nil
            audioEngine.selectRhythmPattern(genre: genre, variation: variation)
            notifySegmentStateChanged()
        } else if activeRhythmGenre == genre && activeRhythmVariation == variation {
            pendingRhythmPatternChange = nil
            audioEngine.cancelPendingRhythmPatternChange()
        } else {
            pendingRhythmPatternChange = PendingPatternChange(genre: genre, variation: variation, patternID: p.id)
            audioEngine.selectRhythmPattern(genre: genre, variation: variation)
        }
    }

    func cancelPendingRhythmPattern() {
        pendingRhythmPatternChange = nil
        audioEngine.cancelPendingRhythmPatternChange()
    }

    func cancelPendingRhythmFill() {
        audioEngine.cancelPendingManualFill()
        if rhythmFillState.isQueued {
            rhythmFillState = .idle
        }
    }

    /// G6-04: Applies audio-thread Rhythm Box state transition using the EXACT audio-thread monotonic uptime
    /// so PracticeSegment boundaries never drift even under MainActor UI lag (120ms / 500ms+).
    func applyRhythmBoxAudioState(
        genre: RhythmGenre,
        variation: RhythmVariation,
        pending: PendingPatternChange?,
        fill: FillState,
        countInRemaining: Int,
        appliedUptime: Double
    ) {
        let patternChanged = (activeRhythmGenre != genre || activeRhythmVariation != variation)
        activeRhythmGenre = genre
        activeRhythmVariation = variation
        pendingRhythmPatternChange = pending
        rhythmFillState = fill
        rhythmCountInBarsRemaining = countInRemaining
        if patternChanged {
            let nowUptime = ProcessInfo.processInfo.systemUptime
            let lagSeconds = max(0, nowUptime - appliedUptime)
            let appliedDate = Date().addingTimeInterval(-lagSeconds)
            notifySegmentStateChanged(at: appliedDate, uptime: appliedUptime)
        }
    }

    func triggerRhythmFill(_ kind: FillKind) {
        guard isPlaying else { return }
        if !rhythmBoxConfig.isEnabled {
            setRhythmBoxEnabled(true)
        }
        audioEngine.triggerManualFill(kind)
        if !rhythmFillState.isPlaying {
            rhythmFillState = .queued(kind)
        }
    }

    func registerTapTempo() {
        if let bpm = tapTempoEstimator.registerTap(atMonotonicSeconds: ProcessInfo.processInfo.systemUptime) {
            settings.bpm = bpm
            showToast("TAP TEMPO: \(bpm) BPM")
        }
    }

    func setRhythmSwing(_ amount: Double) {
        rhythmBoxConfig.swingAmount = min(max(amount, 0.0), 1.0)
        settings.grooveFeel = (rhythmBoxConfig.swingAmount >= 0.45) ? .shuffle : .straight
        notifySegmentStateChanged()
    }

    func setRhythmAutoFill(_ mode: AutoFillMode) {
        rhythmBoxConfig.autoFillMode = mode
        drumFillEnabled = (mode != .off)
        notifySegmentStateChanged()
    }

    func setRhythmCountIn(_ mode: CountInMode) {
        rhythmBoxConfig.countInMode = mode
    }

    /// G10: One-touch accompaniment mix preset preserving all individual channel volumes.
    func applyAccompanimentMixPreset(_ preset: AccompanimentMixPreset) {
        rhythmBoxConfig.mixPreset = preset
        performBatchSettingsUpdate {
            switch preset {
            case .drumsOnly:
                settings.rhythmEnabled = true; settings.rhythmMode = .drums
                settings.bassEnabled = false; settings.organEnabled = false
            case .drumsAndBass:
                settings.rhythmEnabled = true; settings.rhythmMode = .drums
                settings.bassEnabled = true; settings.organEnabled = false
            case .fullBand:
                settings.rhythmEnabled = true; settings.rhythmMode = .drums
                settings.bassEnabled = true; settings.organEnabled = true
            case .drumsAndKeyboard:
                settings.rhythmEnabled = true; settings.rhythmMode = .drums
                settings.bassEnabled = false; settings.organEnabled = true
            case .metronome:
                rhythmBoxConfig.isEnabled = false
                settings.rhythmEnabled = true; settings.rhythmMode = .click
                settings.bassEnabled = false; settings.organEnabled = false
            case .custom:
                break
            }
        }
    }

    func performBatchSettingsUpdate(_ body: () -> Void) {
        let wasBatching = isBatchUpdatingSettings
        isBatchUpdatingSettings = true
        body()
        isBatchUpdatingSettings = wasBatching
        if !wasBatching {
            notifySegmentStateChanged()
        }
    }

    func notifySegmentStateChanged(
        at now: Date = Date(),
        uptime: Double = ProcessInfo.processInfo.systemUptime
    ) {
        guard !isRestoringState, !isBatchUpdatingSettings, segmentRecorder.isActive else { return }
        segmentRecorder.transitionState(to: currentSegmentState(), at: now, uptime: uptime)
    }

    private func beginHistorySessionIfNeeded() {
        guard !segmentRecorder.isActive else { return }
        beginHistorySessionTracking()
    }

    private func beginHistorySessionTracking() {
        // Retry any previously failed unsaved records before starting a new session so nothing is lost (F5-05)
        flushPendingUnsavedRecords()
        activeSessionStartBPM = settings.bpm
        activeSessionLoopCount = 0
        checkpointCounter = 0
        segmentRecorder.startSession(
            id: UUID(),
            state: currentSegmentState(),
            at: Date(),
            uptime: ProcessInfo.processInfo.systemUptime
        )
    }

    private func startStandaloneCheckpointLoopIfNeeded() {
        guard activeRoutineRunner == nil else { return }
        standaloneCheckpointTask?.cancel()
        standaloneCheckpointTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(15))
                guard !Task.isCancelled, let self, self.isPlaying, self.activeRoutineRunner == nil else { break }
                self.saveStandaloneHistoryCheckpoint()
            }
        }
    }

    private func flushPendingUnsavedRecords() {
        guard !pendingUnsavedRecords.isEmpty else { return }
        var remaining: [PracticeSessionRecord] = []
        for rec in pendingUnsavedRecords {
            do {
                practiceHistory = try historyStore.finalizeWithCheckpointVerification(rec)
                lastSavedHistorySessionID = rec.id
                historyStoreError = nil
            } catch {
                remaining.append(rec)
                historyStoreError = error.localizedDescription
            }
        }
        pendingUnsavedRecords = remaining
    }

    private func buildSessionRecord(
        sessionID: UUID,
        startedAt: Date,
        from summary: PracticeRoutineSummary,
        status: SessionCompletionStatus,
        segments: [PracticeSegment],
        now: Date
    ) -> PracticeSessionRecord {
        PracticeSessionRecord(
            id: sessionID,
            startedAt: startedAt,
            endedAt: now,
            timeZoneIdentifier: TimeZone.current.identifier,
            instrument: settings.instrument,
            practiceMode: practiceMode,
            routineName: summary.routineName,
            key: settings.key,
            scale: settings.selectedScale,
            progression: settings.progression,
            startBPM: activeSessionStartBPM,
            endBPM: settings.bpm,
            positionDescription: currentPositionDescription(),
            targetRule: targetSelectionRule,
            hintLevel: memoryHintLevel,
            taskTitle: currentStructuredTask.title,
            loopCount: activeSessionLoopCount,
            totalElapsedSeconds: summary.totalElapsedSeconds,
            activeSessionSeconds: summary.activeSessionSeconds,
            listenSeconds: summary.listenSeconds,
            playOpportunitySeconds: summary.playOpportunitySeconds,
            restSeconds: summary.restSeconds,
            countInSeconds: summary.countInSeconds,
            pausedSeconds: summary.pausedSeconds,
            selfRating: summary.selfRating,
            memo: nil,
            completionStatus: status,
            segments: segments.isEmpty ? nil : segments,
            resumeSnapshot: captureResumeSnapshot()
        )
    }

    private func saveActiveHistoryCheckpoint(from runner: PracticeRoutineRunner) {
        guard let sid = segmentRecorder.sessionID else { return }
        let now = Date()
        let up = ProcessInfo.processInfo.systemUptime
        let startedAt = segmentRecorder.sessionStartedAt ?? now
        let inProgressSegs = segmentRecorder.snapshotSegmentsIncludingInProgress(at: now, uptime: up)
        let rec = buildSessionRecord(
            sessionID: sid,
            startedAt: startedAt,
            from: runner.makeSummary(selfRating: nil),
            status: .endedEarly,
            segments: inProgressSegs,
            now: now
        )
        do {
            try historyStore.saveCheckpoint(rec)
        } catch {
            historyStoreError = error.localizedDescription
        }
    }

    private func saveStandaloneHistoryCheckpoint() {
        guard let sid = segmentRecorder.sessionID, let startedAt = segmentRecorder.sessionStartedAt else { return }
        let now = Date()
        let up = ProcessInfo.processInfo.systemUptime
        let totals = segmentRecorder.currentTotals(uptime: up)
        let segs = segmentRecorder.snapshotSegmentsIncludingInProgress(at: now, uptime: up)
        let rec = PracticeSessionRecord(
            id: sid,
            startedAt: startedAt,
            endedAt: now,
            timeZoneIdentifier: TimeZone.current.identifier,
            instrument: settings.instrument,
            practiceMode: practiceMode,
            routineName: nil,
            key: settings.key,
            scale: settings.selectedScale,
            progression: settings.progression,
            startBPM: activeSessionStartBPM,
            endBPM: settings.bpm,
            positionDescription: currentPositionDescription(),
            targetRule: targetSelectionRule,
            hintLevel: memoryHintLevel,
            taskTitle: currentStructuredTask.title,
            loopCount: activeSessionLoopCount,
            totalElapsedSeconds: totals.total,
            activeSessionSeconds: totals.active,
            playOpportunitySeconds: totals.active,
            pausedSeconds: totals.paused,
            selfRating: nil,
            memo: nil,
            completionStatus: .endedEarly,
            segments: segs.isEmpty ? nil : segs,
            resumeSnapshot: captureResumeSnapshot()
        )
        do {
            try historyStore.saveCheckpoint(rec)
        } catch {
            historyStoreError = error.localizedDescription
        }
    }

    private func finalizeHistorySession(from summary: PracticeRoutineSummary, status: SessionCompletionStatus) {
        let now = Date()
        let up = ProcessInfo.processInfo.systemUptime
        // F6-01: finish() returns immutable sessionID & startedAt BEFORE reset()!
        let finished = segmentRecorder.finish(at: now, uptime: up)
        let rec = buildSessionRecord(
            sessionID: finished.sessionID,
            startedAt: finished.startedAt,
            from: summary,
            status: status,
            segments: finished.segments,
            now: now
        )
        do {
            practiceHistory = try historyStore.finalizeWithCheckpointVerification(rec)
            lastSavedHistorySessionID = rec.id
            historyStoreError = nil
        } catch {
            // F4-02 & F5-05 & F6-01: Keep checkpoint & retain unsaved record with SAME sessionID!
            if !pendingUnsavedRecords.contains(where: { $0.id == rec.id }) {
                pendingUnsavedRecords.append(rec)
            }
            historyStoreError = error.localizedDescription
            showToast("履歴の保存に失敗しました（チェックポイントを保持）")
        }
    }

    private func finalizeStandaloneSessionIfEligible(status: SessionCompletionStatus) {
        guard segmentRecorder.isActive else { return }
        let now = Date()
        let up = ProcessInfo.processInfo.systemUptime
        let totals = segmentRecorder.currentTotals(uptime: up)
        // Explicit rule (F4-05): ignore accidental < 5s tone checks; persist real practice sessions >= 5s
        guard totals.active >= 5.0 else {
            segmentRecorder.reset()
            historyStore.clearCheckpoint()
            return
        }
        let finished = segmentRecorder.finish(at: now, uptime: up)
        let rec = PracticeSessionRecord(
            id: finished.sessionID,
            startedAt: finished.startedAt,
            endedAt: now,
            timeZoneIdentifier: TimeZone.current.identifier,
            instrument: settings.instrument,
            practiceMode: practiceMode,
            routineName: nil,
            key: settings.key,
            scale: settings.selectedScale,
            progression: settings.progression,
            startBPM: activeSessionStartBPM,
            endBPM: settings.bpm,
            positionDescription: currentPositionDescription(),
            targetRule: targetSelectionRule,
            hintLevel: memoryHintLevel,
            taskTitle: currentStructuredTask.title,
            loopCount: activeSessionLoopCount,
            totalElapsedSeconds: finished.totalElapsedSeconds,
            activeSessionSeconds: finished.activeSeconds,
            playOpportunitySeconds: finished.activeSeconds,
            pausedSeconds: finished.pausedSeconds,
            selfRating: nil,
            memo: nil,
            completionStatus: status,
            segments: finished.segments.isEmpty ? nil : finished.segments,
            resumeSnapshot: captureResumeSnapshot()
        )
        do {
            practiceHistory = try historyStore.finalizeWithCheckpointVerification(rec)
            lastSavedHistorySessionID = rec.id
            historyStoreError = nil
        } catch {
            if !pendingUnsavedRecords.contains(where: { $0.id == rec.id }) {
                pendingUnsavedRecords.append(rec)
            }
            historyStoreError = error.localizedDescription
        }
    }

    func finalizeSessionOnTermination() {
        if var runner = activeRoutineRunner {
            let summary = runner.finishNow(atMonotonicSeconds: ProcessInfo.processInfo.systemUptime, selfRating: nil)
            finalizeHistorySession(from: summary, status: .endedEarly)
            activeRoutineRunner = nil
        } else {
            finalizeStandaloneSessionIfEligible(status: .endedEarly)
        }
    }

    func updateHistorySessionRating(id: UUID, rating: Int?) {
        guard var rec = practiceHistory.first(where: { $0.id == id }) else { return }
        rec.selfRating = rating.map { min(max($0, 1), 5) }
        do {
            practiceHistory = try historyStore.saveOrUpdate(rec)
            historyStoreError = nil
        } catch {
            historyStoreError = error.localizedDescription
            showToast("自己評価の保存に失敗しました")
        }
    }

    func updateHistorySessionMemo(id: UUID, memo: String?) {
        guard var rec = practiceHistory.first(where: { $0.id == id }) else { return }
        let trimmed = memo?.trimmingCharacters(in: .whitespacesAndNewlines)
        rec.memo = (trimmed?.isEmpty ?? true) ? nil : trimmed
        do {
            practiceHistory = try historyStore.saveOrUpdate(rec)
            historyStoreError = nil
        } catch {
            historyStoreError = error.localizedDescription
            showToast("メモの保存に失敗しました")
        }
    }

    func deleteHistorySession(id: UUID) {
        do {
            practiceHistory = try historyStore.deleteSession(id: id)
            historyStoreError = nil
            showToast("練習履歴を1件削除しました")
        } catch {
            historyStoreError = error.localizedDescription
            showToast("履歴の削除に失敗しました")
        }
    }

    func deleteAllHistorySessions() {
        do {
            try historyStore.deleteAllSessions()
            practiceHistory = []
            historyStoreError = nil
            showToast("すべての練習履歴を削除しました")
        } catch {
            historyStoreError = error.localizedDescription
            showToast("履歴の削除に失敗しました")
        }
    }

    /// F4-06: Restores all 13 structured parameters from history without relying on display strings.
    func resumePracticeFromHistory(_ session: PracticeSessionRecord) {
        if settings.instrument != session.instrument {
            switchInstrument(session.instrument)
        }
        settings.key = session.key
        settings.selectedScale = session.scale
        settings.progression = session.progression
        settings.bpm = session.endBPM
        targetSelectionRule = session.targetRule
        memoryHintLevel = session.hintLevel
        if let snap = session.resumeSnapshot {
            settings.positionBoxes = snap.positionBoxes
            if let selIdx = snap.selectedBoxIndex {
                if selIdx == -1 && snap.positionBoxes.count >= 2 {
                    boxSelectionMode = .allBoxes
                } else if snap.positionBoxes.indices.contains(selIdx) {
                    boxSelectionMode = .single(snap.positionBoxes[selIdx].id)
                } else {
                    boxSelectionMode = .allPositions
                }
            } else {
                boxSelectionMode = .allPositions
            }
            loopBarRange = snap.loopBarRange
            activeConstraints = Set(snap.activeConstraints)
            callAndResponseConfig = snap.callAndResponseConfig
        }
        switchPracticeMode(session.practiceMode)
        showHistoryDashboard = false
        showToast("履歴の条件を完全復元しました: \(session.key.displayName(preferFlat: session.key.prefersFlats)) \(session.scale.shortName) (\(session.endBPM) BPM)")
    }

    // MARK: - FIX-06: Practice Routine Editor CRUD

    func addRoutineBlock(to routineID: String) {
        guard let idx = practiceRoutines.firstIndex(where: { $0.id == routineID }) else { return }
        practiceRoutines[idx].blocks.append(
            PracticeRoutineBlock(title: "新しい練習", mode: .freeImprov, durationMinutes: 2.0, focusNote: "テーマを決めて演奏")
        )
    }

    func deleteRoutineBlock(routineID: String, blockID: UUID) {
        guard let idx = practiceRoutines.firstIndex(where: { $0.id == routineID }),
              practiceRoutines[idx].blocks.count > 1 else { return }
        practiceRoutines[idx].blocks.removeAll { $0.id == blockID }
    }

    func moveRoutineBlock(routineID: String, fromIndex: Int, toIndex: Int) {
        guard let idx = practiceRoutines.firstIndex(where: { $0.id == routineID }) else { return }
        let blocks = practiceRoutines[idx].blocks
        guard blocks.indices.contains(fromIndex), blocks.indices.contains(toIndex), fromIndex != toIndex else { return }
        var updated = blocks
        let item = updated.remove(at: fromIndex)
        updated.insert(item, at: toIndex)
        practiceRoutines[idx].blocks = updated
    }

    func duplicateRoutine(routineID: String) {
        guard let src = practiceRoutines.first(where: { $0.id == routineID }) else { return }
        let copy = PracticeRoutine(
            id: "routine-custom-\(UUID().uuidString.prefix(8))",
            name: "\(src.name) (コピー)",
            blocks: src.blocks.map { PracticeRoutineBlock(title: $0.title, mode: $0.mode, durationMinutes: $0.durationMinutes, focusNote: $0.focusNote) }
        )
        practiceRoutines.append(copy)
        showToast("メニューを複製しました: \(copy.name)")
    }

    func restoreDefaultRoutines() {
        practiceRoutines = PracticeRoutine.defaultRoutines
        showToast("練習メニューをデフォルトへ復元しました")
    }

    private func handleAudioBarBoundary(didWrapLoop: Bool) {
        // Wave D01: Progressive Memory auto step-down strictly on audio bar boundaries
        if practiceMode == .memoryTraining && !memoryRevealAnswer && memoryConfig.autoStepDownEveryBars > 0 {
            memoryTracker.currentLevel = memoryHintLevel
            if memoryTracker.advanceBar(config: memoryConfig) {
                memoryHintLevel = memoryTracker.currentLevel
                showToast("暗記ヒント自動削減 → \(memoryHintLevel.shortLabel)")
            }
        }

        // Wave D02 + D5-01/D5-03: Call & Response phase transition strictly on audio bar boundaries (zero double-start)
        if callAndResponseEnabled {
            let ev = callAndResponseEngine.advanceBar(config: callAndResponseConfig)
            if let ev, var runner = activeRoutineRunner {
                _ = runner.recordPhaseTransition(to: ev.enteredPhase, atMonotonicSeconds: ProcessInfo.processInfo.systemUptime)
                activeRoutineRunner = runner
            }
            let directive = callAndResponseCoordinator.onBarBoundary(
                engine: callAndResponseEngine,
                event: ev,
                config: callAndResponseConfig
            )
            applyCallAndResponseDirective(directive)
            if ev?.didCompleteSession == true {
                callAndResponseEnabled = false
                callAndResponseCoordinator.reset()
                if isPlaying { togglePlayback() }
                showToast("Call & Response 全サイクル完了！")
            }
        }

        // Wave D07 / D08: Auto Difficulty Step & Key Cycling strictly on loop wrap bar boundaries
        if didWrapLoop {
            activeSessionLoopCount += 1
        }
        if didWrapLoop && autoDifficultyConfig.isEnabled {
            if let action = autoDifficultyTracker.onLoopWrapped(
                config: autoDifficultyConfig,
                currentBPM: settings.bpm,
                currentHint: memoryHintLevel,
                currentKey: settings.key
            ) {
                if let newBPM = action.newBPM {
                    settings.bpm = newBPM
                }
                if let newHint = action.newHintLevel {
                    memoryHintLevel = newHint
                }
                if let newKey = action.newKey {
                    userReferencePosition = nil
                    settings.key = newKey
                }
                if action.shouldShiftPosition {
                    moveLastBox(by: 2)
                }
            }
        }
    }

    func auditionReferenceNote() {
        let pos = currentTargetResolution.referencePosition
        targetPreviewPlayer.play(
            midiNotes: [(pos.midiNote, 0.75)],
            instrument: settings.instrument,
            volume: Float(targetPreviewVolume / 100.0)
        )
    }

    func auditionTargetNote() {
        guard let cand = currentTargetResolution.primaryCandidate else { return }
        targetPreviewPlayer.play(
            midiNotes: [(cand.targetPosition.midiNote, 0.85)],
            instrument: settings.instrument,
            volume: Float(targetPreviewVolume / 100.0)
        )
    }

    func auditionVoiceLeadingTransition() {
        let res = currentTargetResolution
        guard let cand = res.primaryCandidate else { return }
        targetPreviewPlayer.play(
            midiNotes: [
                (res.referencePosition.midiNote, 0.55),
                (cand.targetPosition.midiNote, 0.85)
            ],
            instrument: settings.instrument,
            volume: Float(targetPreviewVolume / 100.0)
        )
    }

    func auditionSelectedGuideToneRoute() {
        let routes = currentGuideToneRoutes
        guard !routes.isEmpty else { return }
        let safeIdx = min(max(selectedGuideToneRouteIndex, 0), routes.count - 1)
        let notes = routes[safeIdx].steps.map { ($0.position.midiNote, 0.65) }
        targetPreviewPlayer.play(
            midiNotes: notes,
            instrument: settings.instrument,
            volume: Float(targetPreviewVolume / 100.0)
        )
    }

    func auditionApproachSequence() {
        let seq = currentApproachSequence
        guard !seq.isEmpty else { return }
        let notes = seq.enumerated().map { idx, step in
            (step.position.midiNote, idx == seq.count - 1 ? 0.75 : 0.28)
        }
        targetPreviewPlayer.play(
            midiNotes: notes,
            instrument: settings.instrument,
            volume: Float(targetPreviewVolume / 100.0)
        )
    }

    func resetToDefaults() {
        stopPlayback()
        currentBarIndex = 0
        boxSelectionMode = .allPositions
        backingStyle = .standard
        keyboardTone = .organ
        drumFillEnabled = true
        useCustomSectionOrder = false
        settings = PersistedSettings()
        showToast("設定を初期状態に戻しました")
    }

    func showToast(_ message: String) {
        toastTask?.cancel()
        toastMessage = message
        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.8))
            guard !Task.isCancelled else { return }
            self?.toastMessage = nil
        }
    }

    // MARK: - Persistence & Audio Sync

    private func persistSettings() {
        if let encoded = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(encoded, forKey: Self.storageKey)
        }
    }

    var currentAudioConfig: BackingAudioConfig {
        let currentBars = bars
        let safeRange: ClosedRange<Int>? = loopBarRange.flatMap { r in
            guard !currentBars.isEmpty else { return nil }
            let lo = max(0, min(r.lowerBound, currentBars.count - 1))
            let hi = max(lo, min(r.upperBound, currentBars.count - 1))
            return lo...hi
        }
        // G11: Suppress Rhythm Box Count-In when Call & Response already manages Count-In (zero double count-in!)
        var effectiveRhythmBox = rhythmBoxConfig
        if callAndResponseEnabled && callAndResponseConfig.countInEnabled {
            effectiveRhythmBox.countInMode = .off
        }
        return BackingAudioConfig(
            bpm: Double(settings.bpm),
            bars: currentBars,
            organEnabled: settings.organEnabled,
            organStyle: settings.organStyle,
            organVolume: Float(settings.organVolume / 100.0),
            bassEnabled: settings.bassEnabled,
            bassStyle: settings.bassStyle,
            bassVolume: Float(settings.bassVolume / 100.0),
            rhythmEnabled: settings.rhythmEnabled,
            rhythmMode: settings.rhythmMode,
            rhythmVolume: Float(settings.rhythmVolume / 100.0),
            clickSound: settings.clickSound,
            clickPattern: clickPattern,
            accentBeatOne: settings.accentBeatOne,
            grooveFeel: settings.grooveFeel,
            backingStyle: backingStyle,
            keyboardTone: keyboardTone,
            drumFillEnabled: drumFillEnabled,
            loopBarRange: safeRange,
            rhythmBox: effectiveRhythmBox
        )
    }

    private func syncAudioConfig() {
        let currentBars = bars
        if currentBarIndex >= currentBars.count {
            currentBarIndex = 0
        }
        if let r = loopBarRange, r.upperBound >= currentBars.count {
            if currentBars.count <= 1 {
                loopBarRange = nil
            } else {
                let lo = min(r.lowerBound, currentBars.count - 1)
                loopBarRange = lo...(currentBars.count - 1)
            }
        }
        audioEngine.updateConfig(currentAudioConfig)
    }
}
