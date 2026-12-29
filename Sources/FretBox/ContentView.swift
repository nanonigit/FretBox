import AppKit
import FretBoxCore
import SwiftUI
import UniformTypeIdentifiers

/// Practice sub-tab inside Region 5 (keeps single-screen layout without vertical scrolling).
private enum PracticeAreaTab: String, CaseIterable, Identifiable {
    case phraseTab
    case practiceTip

    var id: String { rawValue }

    var title: String {
        switch self {
        case .phraseTab: return "フレーズ・TAB"
        case .practiceTip: return "練習ヒント"
        }
    }

    var icon: String {
        switch self {
        case .phraseTab: return "music.quarternote.3"
        case .practiceTip: return "lightbulb.fill"
        }
    }
}

/// Wave A: 6-Region Single-Screen Studio Shell
/// Header (Toolbar) · SessionBar · ProgressionTimeline · Pinned Fretboard · Practice Area · TransportBar
/// + Right-Side Collapsible Inspector (A04)
struct ContentView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme
    @State private var showFavoritesPopover: Bool = false
    @State private var practiceTab: PracticeAreaTab = .phraseTab
    @State private var draggingSection: WorkspaceSection? = nil
    @State private var keyMonitorToken: Any? = nil
    @AppStorage("com.nanonigit.FretBox.practiceTipIndex") private var practiceTipIndex: Int = 0

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    var body: some View {
        Group {
            if state.isFocusMode {
                FocusModeView(state: state)
            } else {
                VStack(spacing: 0) {
                    // Main Workspace + Right-Side Collapsible Inspector (A04)
                    HStack(spacing: 0) {
                        mainPracticeColumn
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(theme.windowBackground)

                        if state.showSettings {
                            InspectorPanelView(state: state)
                                .transition(.move(edge: .trailing).combined(with: .opacity))
                        }
                    }

                    // Region 6: Fixed Transport Footer
                    TransportBarView(state: state)
                }
            }
        }
        .frame(minWidth: 900, minHeight: 640)
        .preferredColorScheme(state.settings.themeMode.colorScheme)
        .sheet(isPresented: $state.showHelp) {
            HelpSheetView(state: state)
                .preferredColorScheme(state.settings.themeMode.colorScheme)
        }
        .sheet(isPresented: $state.showShortcutSheet) {
            ShortcutGuideSheetView()
                .preferredColorScheme(state.settings.themeMode.colorScheme)
        }
        .sheet(isPresented: $state.showHistoryDashboard) {
            PracticeHistoryDashboardView(state: state)
                .preferredColorScheme(state.settings.themeMode.colorScheme)
        }
        .sheet(isPresented: $state.showPhraseBrowser) {
            PhraseBrowserSheet(state: state)
                .preferredColorScheme(state.settings.themeMode.colorScheme)
        }
        .overlay(alignment: .top) {
            if let message = state.toastMessage {
                Text(message)
                    .font(DS.Typography.label(textScale, weight: .semibold))
                    .foregroundStyle(DS.Palette.darkPrimaryText)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(DS.Palette.darkElevatedBg.opacity(0.95))
                            .overlay(Capsule().stroke(theme.accentMint.opacity(0.55), lineWidth: 1))
                    )
                    .padding(.top, 10)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigation) {
                instrumentSwitcherPill
                    .padding(.leading, 14)
            }
            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: 10) {
                    favoritesToolbarButton

                    Divider().frame(height: 14)

                    textSizeToolbarControl

                    Divider().frame(height: 14)

                    themeToolbarButton
                }
                .padding(.leading, 10)
            }
        }
        .animation(.easeInOut(duration: DS.Duration.panel), value: state.showSettings)
        .animation(.easeInOut(duration: DS.Duration.normal), value: state.toastMessage)
        .onAppear { installKeyboardMonitor() }
        .onDisappear { removeKeyboardMonitor() }
    }

    // MARK: - Wave E02: AppKit Local KeyDown Monitor (IME / TextField / KeyRepeat / Inactive Guard)

    private func installKeyboardMonitor() {
        guard keyMonitorToken == nil else { return }
        keyMonitorToken = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard let token = Self.keyToken(from: event) else { return event }
            let mods = Self.modifiers(from: event.modifierFlags)
            let responder = NSApp.keyWindow?.firstResponder
            let isText = (responder is NSTextView) || (responder is NSTextField)
            let isIME = (responder as? NSTextInputClient)?.hasMarkedText() ?? false
            let ctx = KeyboardGuardContext(
                isAppActive: NSApp.isActive,
                isEditingText: isText,
                isIMEComposing: isIME,
                isMenuOpen: NSApp.mainMenu?.highlightedItem != nil,
                isKeyRepeat: event.isARepeat
            )
            guard let cmd = KeyboardCommandRouter.route(key: token, modifiers: mods, context: ctx) else {
                return event
            }
            Task { @MainActor in
                state.executeKeyboardCommand(cmd)
            }
            return nil
        }
    }

    private func removeKeyboardMonitor() {
        if let tok = keyMonitorToken {
            NSEvent.removeMonitor(tok)
            keyMonitorToken = nil
        }
    }

    private static func keyToken(from event: NSEvent) -> KeyboardKeyToken? {
        switch event.keyCode {
        case 49: return .space
        case 53: return .escape
        case 126: return .upArrow
        case 125: return .downArrow
        case 123: return .leftArrow
        case 124: return .rightArrow
        default:
            guard let chars = event.charactersIgnoringModifiers?.lowercased(), !chars.isEmpty else { return nil }
            return .character(String(chars.prefix(1)))
        }
    }

    private static func modifiers(from flags: NSEvent.ModifierFlags) -> KeyboardModifiers {
        var m: KeyboardModifiers = []
        if flags.contains(.shift) { m.insert(.shift) }
        if flags.contains(.command) { m.insert(.command) }
        if flags.contains(.option) { m.insert(.option) }
        if flags.contains(.control) { m.insert(.control) }
        return m
    }

    // MARK: - Main 4-Region Vertical Stack (Zero Outer Vertical Scroll)

    private var mainPracticeColumn: some View {
        Group {
            if state.useCustomSectionOrder {
                ScrollView {
                    VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                        if let audioError = state.audioErrorMessage {
                            Text(audioError)
                                .font(DS.Typography.caption(textScale, weight: .semibold))
                                .foregroundStyle(DS.Palette.dangerCoral)
                        }
                        SessionBarView(state: state)
                        ForEach(state.settings.sectionOrder.filter { $0 != .settings }) { section in
                            customReorderableRow(for: section)
                        }
                    }
                    .padding(.horizontal, DS.Spacing.lg)
                    .padding(.vertical, DS.Spacing.sm)
                }
            } else {
                VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                    if let audioError = state.audioErrorMessage {
                        Text(audioError)
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .foregroundStyle(DS.Palette.dangerCoral)
                    }

                    // Wave B04: Prominent Practice Mode Selector + Quick Start
                    PracticeModeBarView(state: state)

                    // Wave D09: High-contrast 1m-legible Live Practice Status Banner (shown only during active C&R / Routine / Auto-Step)
                    if state.callAndResponseEnabled || state.activeRoutineRunner != nil || state.autoDifficultyConfig.isEnabled {
                        livePracticeStatusBanner
                    }

                    // Region 2: Session Bar (hidden in Memory Training to reduce theory clutter per B05)
                    if state.practiceMode != .memoryTraining {
                        SessionBarView(state: state)
                    }

                    // Region 3: Priority-1 Large Chord + Interactive Timeline (respects Memory Training showChordProgression toggle per D01)
                    if state.practiceMode != .memoryTraining || state.memoryConfig.showChordProgression {
                        ProgressionTimelineView(
                            state: state,
                            emphasizeChords: state.practiceMode == .chordChanges || state.practiceMode == .freeImprov
                        )
                    }

                    // Region 4 & 5: Dynamic space allocation per practice mode (Wave B09)
                    let tabTakesPriority = (state.practiceMode == .phraseTraining)
                        || (state.practiceMode == .freeImprov && state.freeImprovShowTab)

                    fretboardCenterpieceCard
                        .frame(maxWidth: .infinity, maxHeight: tabTakesPriority ? nil : .infinity)

                    ModePracticeAreaView(state: state)
                        .frame(maxWidth: .infinity, maxHeight: tabTakesPriority ? .infinity : nil)
                }
                .padding(.horizontal, DS.Spacing.lg)
                .padding(.vertical, 6)
            }
        }
    }

    @ViewBuilder
    private func customReorderableRow(for section: WorkspaceSection) -> some View {
        HStack(alignment: .center, spacing: 6) {
            Text("⋮⋮")
                .font(.system(size: 13 * textScale, weight: .bold))
                .foregroundStyle(draggingSection == section ? theme.accentMint : theme.secondaryText.opacity(0.75))
                .frame(width: 18, height: 32)
                .contentShape(Rectangle())
                .help("ドラッグしてセクションを上下に並べ替え")
                .onDrag {
                    draggingSection = section
                    return NSItemProvider(object: section.rawValue as NSString)
                }

            Group {
                switch section {
                case .fretboard: fretboardCenterpieceCard
                case .backing: ProgressionTimelineView(state: state)
                case .phraseTab: PhraseSectionView(state: state)
                case .practiceTip: practiceTipCardContent
                case .settings: EmptyView()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .opacity(draggingSection == section ? 0.6 : 1.0)
        .onDrop(
            of: [UTType.text],
            delegate: WaveASectionDropDelegate(
                target: section,
                sections: $state.settings.sectionOrder,
                draggingSection: $draggingSection
            )
        )
    }

    // MARK: - Wave D09 / FIX-09: 1m-Legible Live Practice Status Banner (Large LISTEN / PLAY / REST + Routine Countdown)

    private var livePracticeStatusBanner: some View {
        let phase = state.callAndResponseEngine.phase
        let isPlay = (phase == .play)
        let isListen = (phase == .listen)
        let isRest = (phase == .rest)
        let badgeColor: Color = isPlay ? theme.accentMint : (isListen ? theme.targetGold : (isRest ? Color.blue : theme.secondaryText))
        let remainingBeats = state.isPlaying && state.currentBeatIndex >= 0 ? (4 - state.currentBeatIndex) : 4

        return HStack(spacing: DS.Spacing.md) {
            if state.callAndResponseEnabled {
                HStack(spacing: 8) {
                    Image(systemName: isPlay ? "guitars.fill" : (isListen ? "ear.fill" : (isRest ? "moon.zzz.fill" : "pause.circle.fill")))
                        .font(.system(size: 18 * min(textScale, 1.15), weight: .heavy))
                    Text(phase.badgeText)
                        .font(.system(size: 20 * min(textScale, 1.15), weight: .black, design: .rounded))
                        .tracking(0.8)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.sm)
                        .fill(badgeColor.opacity(0.24))
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.sm).stroke(badgeColor, lineWidth: 2.0))
                )
                .foregroundStyle(badgeColor)

                VStack(alignment: .leading, spacing: 1) {
                    Text("残 \(state.callAndResponseEngine.barsRemainingInPhase)小節・\(remainingBeats)拍  |  \(state.callAndResponseEngine.currentCycle)周目")
                        .font(DS.Typography.mono(textScale, size: 13, weight: .heavy))
                        .foregroundStyle(theme.primaryText)
                    Text("NEXT: \(state.callAndResponseEngine.nextPhaseLabel(config: state.callAndResponseConfig))")
                        .font(DS.Typography.mono(textScale, size: 11, weight: .bold))
                        .foregroundStyle(badgeColor.opacity(0.95))
                }
            }

            if let runner = state.activeRoutineRunner, let block = runner.currentBlock {
                HStack(spacing: 8) {
                    Image(systemName: "list.bullet.clipboard.fill")
                        .font(.system(size: 14 * textScale, weight: .bold))
                        .foregroundStyle(theme.accentMint)
                    Text("\(runner.routine.name): \(block.title)")
                        .font(DS.Typography.label(textScale, weight: .bold))
                        .foregroundStyle(theme.accentMint)
                    Text(runner.formattedRemainingTime)
                        .font(DS.Typography.mono(textScale, size: 15, weight: .heavy))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 4).fill(theme.accentMint.opacity(0.18)))
                        .foregroundStyle(theme.accentMint)
                    if let next = runner.nextBlock {
                        Text("→ NEXT: \(next.title)")
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)
                    }
                }
            }

            if state.autoDifficultyConfig.isEnabled {
                Text("自動ステップON（\(state.autoDifficultyConfig.loopsPerStep)周ごと）")
                    .font(DS.Typography.caption(textScale, weight: .bold))
                    .foregroundStyle(theme.targetGold)
            }

            Spacer()

            Text("\(state.settings.bpm) BPM  ・  \(state.memoryHintLevel.shortLabel)")
                .font(DS.Typography.mono(textScale, size: 12, weight: .bold))
                .foregroundStyle(theme.secondaryText)

            if state.activeRoutineRunner != nil {
                Button("スキップ") { state.skipRoutineBlock() }
                    .font(DS.Typography.caption(textScale, weight: .bold))
            }
        }
        .padding(.horizontal, DS.Spacing.md)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.sm)
                .fill(theme.elevatedBackground)
                .overlay(RoundedRectangle(cornerRadius: DS.Radius.sm).stroke(badgeColor.opacity(0.65), lineWidth: 1.6))
        )
    }

    // MARK: - Region 4: Pinned Fretboard Card

    private var fretboardCenterpieceCard: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.xs) {
            // Compact Fretboard Legend + Quick Display Mode Strip (Redacted in Memory Lv.5 Blank per D01!)
            if !state.isMemoryAnswerRedacted {
                HStack(spacing: DS.Spacing.md) {
                    HStack(spacing: 5) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(theme.rootFillActive)
                            .frame(width: 10, height: 10)
                        Text("ルート")
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .foregroundStyle(theme.accentMint)
                    }

                    HStack(spacing: 5) {
                        Circle()
                            .fill(theme.chordFillActive)
                            .frame(width: 10, height: 10)
                        Text("コードトーン")
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .foregroundStyle(theme.primaryText)
                    }

                    HStack(spacing: 5) {
                        Circle()
                            .stroke(theme.scaleStrokeActive, lineWidth: 1.5)
                            .frame(width: 10, height: 10)
                        Text(state.legendDescription)
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)
                            .lineLimit(1)
                    }

                    if state.practiceMode == .chordChanges {
                        HStack(spacing: 4) {
                            ZStack {
                                Circle().stroke(theme.targetGold, lineWidth: 1.6).frame(width: 11, height: 11)
                                Circle().stroke(theme.targetGold.opacity(0.8), lineWidth: 1).frame(width: 6, height: 6)
                            }
                            Text("ターゲット")
                                .font(DS.Typography.caption(textScale, weight: .bold))
                                .foregroundStyle(theme.targetGold)
                        }
                        HStack(spacing: 4) {
                            Rectangle()
                                .fill(DS.Palette.overlayCyan)
                                .frame(width: 6, height: 6)
                                .rotationEffect(.degrees(45))
                            Text("共通音")
                                .font(DS.Typography.caption(textScale, weight: .semibold))
                                .foregroundStyle(DS.Palette.overlayCyan)
                        }
                    }

                    if state.settings.overlayEnabled {
                        let guide = state.settings.selectedScale.overlayGuide(for: state.settings.overlayScale)
                        Text("+\(state.settings.overlayScale.shortName) (\(guide.addedDegrees))")
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .foregroundStyle(theme.isDark ? DS.Palette.overlayCyan : Color(hex: 0x055C73))
                            .lineLimit(1)
                            .help(guide.character)
                    }

                    Spacer(minLength: 4)

                    // Quick Display Mode selector (Both / Scale / Chord Tones)
                    HStack(spacing: 2) {
                        ForEach(FretboardDisplayMode.allCases) { mode in
                            let selected = state.settings.displayMode == mode
                            Button {
                                state.settings.displayMode = mode
                            } label: {
                                Text(mode.displayName)
                                    .font(.system(size: 10 * textScale, weight: selected ? .bold : .medium))
                                    .padding(.horizontal, 7)
                                    .frame(height: 20)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(selected ? theme.controlSelectedBackground : theme.controlBackground)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .stroke(selected ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline)
                                            )
                                    )
                                    .foregroundStyle(selected ? theme.controlSelectedForeground : theme.primaryText)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            } else {
                HStack {
                    Image(systemName: "eye.slash.fill")
                        .foregroundStyle(theme.accentMint)
                    Text("暗記モード Lv.5 — 視覚ヒント完全非表示（耳と記憶だけで演奏）")
                        .font(DS.Typography.caption(textScale, weight: .bold))
                        .foregroundStyle(theme.secondaryText)
                    Spacer()
                }
            }

            let isExpandedFretboard = !((state.practiceMode == .phraseTraining)
                || (state.practiceMode == .freeImprov && state.freeImprovShowTab))
            FretboardView(state: state, expanded: isExpandedFretboard)
        }
        .padding(.horizontal, DS.Spacing.md)
        .padding(.vertical, DS.Spacing.sm)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.lg)
                .fill(theme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.lg)
                        .stroke(theme.cardBorder, lineWidth: DS.Border.hairline)
                )
        )
    }

    // MARK: - Region 5: Practice Area Card

    private var practiceAreaCard: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.xs) {
            HStack(spacing: DS.Spacing.xs) {
                ForEach(PracticeAreaTab.allCases) { tab in
                    let active = practiceTab == tab
                    Button {
                        practiceTab = tab
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 10 * textScale, weight: .semibold))
                            Text(tab.title)
                                .font(DS.Typography.caption(textScale, weight: active ? .bold : .medium))
                        }
                        .padding(.horizontal, DS.Spacing.sm)
                        .frame(height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .fill(active ? theme.quickSelectedBackground : Color.clear)
                                .overlay(
                                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                                        .stroke(active ? theme.accentMint : Color.clear, lineWidth: DS.Border.hairline)
                                )
                        )
                        .foregroundStyle(active ? theme.accentMint : theme.secondaryText)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()
            }
            .padding(.horizontal, DS.Spacing.md)
            .padding(.top, DS.Spacing.xs)

            ScrollView(.vertical, showsIndicators: true) {
                Group {
                    switch practiceTab {
                    case .phraseTab:
                        PhraseSectionView(state: state)
                    case .practiceTip:
                        practiceTipCardContent
                    }
                }
                .padding(.horizontal, DS.Spacing.sm)
                .padding(.bottom, DS.Spacing.xs)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.md)
                .fill(theme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.md)
                        .stroke(theme.cardBorder, lineWidth: DS.Border.hairline)
                )
        )
    }

    private var practiceTipCardContent: some View {
        let tips = PracticeTipLibrary.tips(for: state.settings.instrument)
        let count = max(tips.count, 1)
        let safeIdx = ((practiceTipIndex % count) + count) % count
        let tip = tips[safeIdx]

        return HStack(alignment: .center, spacing: DS.Spacing.md) {
            HStack(spacing: 5) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 13 * textScale))
                    .foregroundStyle(theme.targetGold)
                Text(tip.category)
                    .font(DS.Typography.caption(textScale, weight: .bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(theme.targetGold.opacity(0.18)))
                    .foregroundStyle(theme.targetGold)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(tip.title)
                    .font(DS.Typography.title(textScale, weight: .bold))
                    .foregroundStyle(theme.primaryText)
                Text(tip.body)
                    .font(DS.Typography.body(textScale))
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            HStack(spacing: 4) {
                Button {
                    practiceTipIndex = (safeIdx - 1 + count) % count
                } label: {
                    Text("◁")
                        .font(DS.Typography.caption(textScale, weight: .bold))
                        .frame(width: 24, height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.controlBorder, lineWidth: 1))
                        )
                        .foregroundStyle(theme.primaryText)
                }
                .buttonStyle(.plain)

                Text("\(safeIdx + 1)/\(count)")
                    .font(DS.Typography.mono(textScale, size: 10.5, weight: .semibold))
                    .foregroundStyle(theme.secondaryText)
                    .frame(minWidth: 34)

                Button {
                    practiceTipIndex = (safeIdx + 1) % count
                } label: {
                    Text("▷")
                        .font(DS.Typography.caption(textScale, weight: .bold))
                        .frame(width: 24, height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.controlBorder, lineWidth: 1))
                        )
                        .foregroundStyle(theme.primaryText)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(DS.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.sm)
                .fill(theme.elevatedBackground)
                .overlay(RoundedRectangle(cornerRadius: DS.Radius.sm).stroke(theme.cardBorder, lineWidth: 1))
        )
    }

    // MARK: - Unified Single-Row Toolbar Controls (Header)

    private var instrumentSwitcherPill: some View {
        HStack(spacing: 2) {
            ForEach(Instrument.allCases) { instrument in
                let active = state.settings.instrument == instrument
                Button {
                    state.switchInstrument(instrument)
                } label: {
                    Text(instrument.shortName)
                        .font(.system(size: 11, weight: active ? .bold : .medium))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3.5)
                        .background(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                                        .stroke(active ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline)
                                )
                        )
                        .foregroundStyle(active ? theme.controlSelectedForeground : theme.primaryText)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var favoritesToolbarButton: some View {
        Button {
            showFavoritesPopover.toggle()
        } label: {
            let favCount = state.settings.favoritePhraseIDs.count
            HStack(spacing: 4) {
                Image(systemName: favCount > 0 ? "star.fill" : "star")
                    .font(.system(size: 11))
                    .foregroundStyle(favCount > 0 ? theme.targetGold : theme.secondaryText)
                if favCount > 0 {
                    Text("\(favCount)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.primaryText)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.xs)
                    .fill(theme.controlBackground)
                    .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.controlBorder, lineWidth: DS.Border.hairline))
            )
        }
        .buttonStyle(.plain)
        .help("★ お気に入りフレーズをすぐ呼び出す")
        .popover(isPresented: $showFavoritesPopover, arrowEdge: .bottom) {
            favoritesPopoverContent
                .preferredColorScheme(state.settings.themeMode.colorScheme)
        }
    }

    private var textSizeToolbarControl: some View {
        HStack(spacing: 2) {
            Button {
                state.decreaseTextSize()
            } label: {
                Text("A-")
                    .font(.system(size: 10.5, weight: .semibold))
                    .fixedSize()
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(theme.controlBackground)
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.controlBorder, lineWidth: 1))
                    )
                    .foregroundStyle(state.settings.textSize == .small ? theme.secondaryText : theme.primaryText)
            }
            .buttonStyle(.plain)
            .disabled(state.settings.textSize == .small)
            .help("文字を小さく（⌘-）")

            Text(state.settings.textSize.displayName)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(theme.secondaryText)
                .frame(minWidth: 26)

            Button {
                state.increaseTextSize()
            } label: {
                Text("A+")
                    .font(.system(size: 10.5, weight: .semibold))
                    .fixedSize()
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(theme.controlBackground)
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.controlBorder, lineWidth: 1))
                    )
                    .foregroundStyle(state.settings.textSize == .extraLarge ? theme.secondaryText : theme.primaryText)
            }
            .buttonStyle(.plain)
            .disabled(state.settings.textSize == .extraLarge)
            .help("文字を大きく（⌘+）")
        }
    }

    private var themeToolbarButton: some View {
        Button {
            state.settings.themeMode = state.settings.themeMode.next
        } label: {
            HStack(spacing: 4) {
                Image(systemName: state.settings.themeMode.iconName)
                    .font(.system(size: 11))
                Text(state.settings.themeMode.displayName)
                    .font(.system(size: 10.5, weight: .semibold))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.xs)
                    .fill(theme.controlBackground)
                    .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.controlBorder, lineWidth: DS.Border.hairline))
            )
            .foregroundStyle(theme.primaryText)
        }
        .buttonStyle(.plain)
        .help("テーマ切替（システム / ダーク / ライト）")
    }

    private var favoritesPopoverContent: some View {
        let favIDs = Set(state.settings.favoritePhraseIDs)
        let favRecords = PhraseDatabase.shared.allPhrases.filter { favIDs.contains($0.id) }
        return VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack {
                Image(systemName: "star.fill")
                    .foregroundStyle(theme.targetGold)
                Text("お気に入りフレーズ (\(favRecords.count))")
                    .font(DS.Typography.title(textScale, weight: .bold))
                Spacer()
                Button("辞典で開く") {
                    showFavoritesPopover = false
                    state.openBrowserOnFavorites = true
                    state.showPhraseBrowser = true
                }
                .font(DS.Typography.caption(textScale, weight: .semibold))
            }

            Divider()

            if favRecords.isEmpty {
                Text("まだお気に入りがありません。\nフレーズ横の ☆ をクリックするとここに登録されます。")
                    .font(DS.Typography.body(textScale))
                    .foregroundStyle(theme.secondaryText)
                    .padding(.vertical, 12)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(favRecords) { rec in
                            Button {
                                state.applyPhraseRecord(rec)
                                showFavoritesPopover = false
                            } label: {
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(rec.title)
                                            .font(DS.Typography.label(textScale, weight: .semibold))
                                            .foregroundStyle(theme.primaryText)
                                            .lineLimit(1)
                                        Text("\(rec.instrument.shortName) ・ \(rec.primaryScale.shortName) ・ \(rec.genre.displayName)")
                                            .font(DS.Typography.caption(textScale))
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                    Spacer()
                                    Image(systemName: "arrow.right.circle")
                                        .foregroundStyle(theme.accentMint)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                                        .fill(theme.controlBackground)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 280)
            }
        }
        .padding(DS.Spacing.md)
        .frame(width: 340)
    }
}

private struct WaveASectionDropDelegate: DropDelegate {
    let target: WorkspaceSection
    @Binding var sections: [WorkspaceSection]
    @Binding var draggingSection: WorkspaceSection?

    func dropEntered(info: DropInfo) {
        guard let dragged = draggingSection, dragged != target,
              let fromIndex = sections.firstIndex(of: dragged),
              let toIndex = sections.firstIndex(of: target) else {
            return
        }
        withAnimation(.easeInOut(duration: DS.Duration.fast)) {
            sections.move(fromOffsets: IndexSet(integer: fromIndex), toOffset: toIndex > fromIndex ? toIndex + 1 : toIndex)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        draggingSection = nil
        return true
    }
}
