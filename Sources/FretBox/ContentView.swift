import FretBoxCore
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme
    @State private var showFavoritesPopover: Bool = false
    @AppStorage("com.nanonigit.FretBox.practiceTipIndex") private var practiceTipIndex: Int = 0
    @State private var draggingSection: WorkspaceSection? = nil

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if let audioError = state.audioErrorMessage {
                        Text(audioError)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    ForEach(state.settings.sectionOrder) { section in
                        if section != .settings || state.showSettings {
                            reorderableRow(for: section)
                        }
                    }
                }
                .padding(16)
            }
            .background(theme.windowBackground)

            bottomActionBar
        }
        .frame(minWidth: 680, minHeight: 520)
        .preferredColorScheme(state.settings.themeMode.colorScheme)
        .sheet(isPresented: $state.showHelp) {
            HelpSheetView(state: state)
                .preferredColorScheme(state.settings.themeMode.colorScheme)
        }
        .sheet(isPresented: $state.showPhraseBrowser) {
            PhraseBrowserSheet(state: state)
                .preferredColorScheme(state.settings.themeMode.colorScheme)
        }
        .overlay(alignment: .top) {
            if let message = state.toastMessage {
                Text(message)
                    .font(.system(size: 12 * textScale, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.black.opacity(0.84)))
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigation) {
                instrumentSwitcherPill
                    .padding(.leading, 16)
            }
            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: 12) {
                    favoritesToolbarButton

                    Divider()
                        .frame(height: 14)

                    textSizeToolbarControl

                    Divider()
                        .frame(height: 14)

                    themeToolbarButton
                }
                .padding(.leading, 12)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: state.showSettings)
        .animation(.easeInOut(duration: 0.2), value: state.toastMessage)
        .focusable()
        .onKeyPress(keys: [.space]) { press in
            if press.modifiers.contains(.shift) {
                state.toggleCurrentLickPreview()
            } else {
                state.togglePlayback()
            }
            return .handled
        }
        .onKeyPress(keys: [.leftArrow, .rightArrow]) { press in
            let delta = (press.key == .leftArrow) ? -1 : 1
            if press.modifiers.contains(.option) {
                state.moveLastBox(by: delta)
            } else if press.modifiers.contains(.shift) {
                state.resizeLastBox(endDelta: delta)
            } else {
                state.stepPhrase(by: delta)
            }
            return .handled
        }
        .onKeyPress(keys: [.upArrow, .downArrow]) { press in
            let step = press.modifiers.contains(.command) ? 1 : 5
            state.adjustBPM(by: press.key == .upArrow ? step : -step)
            return .handled
        }
        .onKeyPress(characters: CharacterSet(charactersIn: "pPlL[]{}")) { press in
            let ch = press.characters.lowercased()
            switch ch {
            case "p":
                state.toggleCurrentLickPreview()
                return .handled
            case "l":
                state.loopLickPreview.toggle()
                return .handled
            case "[":
                state.transposeKey(by: -1)
                return .handled
            case "]":
                state.transposeKey(by: press.modifiers.contains(.shift) ? 5 : 1)
                return .handled
            case "}":
                state.transposeKey(by: 5)
                return .handled
            default:
                return .ignored
            }
        }
        .onKeyPress(.escape) {
            state.showSettings.toggle()
            return .handled
        }
    }

    // MARK: - Unified Single-Row Toolbar Controls

    private var instrumentSwitcherPill: some View {
        HStack(spacing: 2) {
            ForEach(Instrument.allCases) { instrument in
                let active = state.settings.instrument == instrument
                Button {
                    state.switchInstrument(instrument)
                } label: {
                    Text(instrument.shortName)
                        .font(.system(size: 11, weight: active ? .bold : .medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(active ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                                )
                        )
                        .foregroundStyle(active ? Color.white : theme.primaryText)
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
                    .foregroundStyle(favCount > 0 ? Color(red: 0.98, green: 0.78, blue: 0.16) : theme.secondaryText)
                if favCount > 0 {
                    Text("\(favCount)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.primaryText)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(theme.controlBackground)
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(theme.controlBorder, lineWidth: 1))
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
                    .padding(.horizontal, 6)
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
                    .padding(.horizontal, 6)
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
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundStyle(theme.primaryText)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(theme.controlBackground)
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(theme.controlBorder, lineWidth: 1))
            )
        }
        .buttonStyle(.plain)
        .help("外観テーマを切替（システム / ダーク / ライト）")
    }

    // MARK: - Favorites Quick Popover

    private var favoritesPopoverContent: some View {
        let favSet = Set(state.settings.favoritePhraseIDs)
        let favRecords = PhraseDatabase.shared.allPhrases.filter { favSet.contains($0.id) }

        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 12 * textScale))
                        .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.16))
                    Text("お気に入りフレーズ（\(favRecords.count)）")
                        .font(.system(size: 13 * textScale, weight: .bold))
                        .foregroundStyle(theme.primaryText)
                }
                Spacer()
                Button("辞典で開く") {
                    showFavoritesPopover = false
                    state.openBrowserOnFavorites = true
                    state.showPhraseBrowser = true
                }
                .font(.system(size: 11 * textScale, weight: .semibold))
                .buttonStyle(.plain)
                .foregroundStyle(theme.accentBlue)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            if favRecords.isEmpty {
                VStack(spacing: 6) {
                    Text("お気に入りがまだありません")
                        .font(.system(size: 12.5 * textScale, weight: .semibold))
                        .foregroundStyle(theme.primaryText)
                    Text("フレーズ横の ☆ を押すと、ここから1クリックで呼び出せます。")
                        .font(.system(size: 11 * textScale))
                        .foregroundStyle(theme.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .padding(.horizontal, 14)
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(favRecords) { record in
                            let tipItem = record.toScaleTipItem(
                                root: state.settings.key,
                                preferFlat: state.settings.key.prefersFlats,
                                labelMode: state.settings.labelMode
                            )
                            HStack(spacing: 8) {
                                Button {
                                    state.applyPhraseRecord(record)
                                    showFavoritesPopover = false
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 5) {
                                            Text(record.instrument.shortName)
                                                .font(.system(size: 9.5 * textScale, weight: .bold))
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(Capsule().fill(record.instrument == .guitar ? Color.orange.opacity(0.22) : Color.teal.opacity(0.24)))
                                                .foregroundStyle(record.instrument == .guitar ? Color.orange : Color.teal)
                                            Text(record.artistStyle)
                                                .font(.system(size: 10.5 * textScale, weight: .bold))
                                                .foregroundStyle(theme.accentBlue)
                                                .lineLimit(1)
                                        }
                                        Text(record.title)
                                            .font(.system(size: 12 * textScale, weight: .semibold))
                                            .foregroundStyle(theme.primaryText)
                                            .lineLimit(1)
                                        Text(record.overlayScale != nil
                                             ? "\(record.primaryScale.shortName) × \(record.overlayScale!.shortName)"
                                             : record.primaryScale.shortName)
                                            .font(.system(size: 10 * textScale))
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    state.previewLick(item: tipItem)
                                } label: {
                                    Image(systemName: "play.fill")
                                        .font(.system(size: 10 * textScale))
                                        .foregroundStyle(.white)
                                        .frame(width: 24, height: 24)
                                        .background(Circle().fill(theme.accentBlue))
                                }
                                .buttonStyle(.plain)
                                .help("試聴")

                                Button {
                                    state.toggleFavorite(phraseID: record.id)
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 10 * textScale, weight: .semibold))
                                        .foregroundStyle(theme.secondaryText)
                                        .frame(width: 20, height: 20)
                                }
                                .buttonStyle(.plain)
                                .help("お気に入りから外す")
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(theme.cardBackground)
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(theme.cardBorder, lineWidth: 1))
                            )
                        }
                    }
                    .padding(10)
                }
                .frame(maxHeight: 340)
            }
        }
        .frame(width: 360)
        .background(theme.windowBackground)
    }

    // MARK: - Top Controls Bar (Responsive)

    // MARK: - Unified Session & Scale Card (Key/Tempo + Primary/Other Scale + Overlay/Legend)

    private var sessionScaleCard: some View {
        let recs = state.settings.selectedScale.recommendedOverlays
        let recScales = Set(recs.map(\.scale))

        return VStack(alignment: .leading, spacing: 8) {
            // Row 1: Key + BPM (left)  |  Main Scale Quick Buttons + Other Scales Menu + Chord Tones (right)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    keyAndTempoControls
                    Spacer(minLength: 8)
                    quickScaleButtonsRow
                }

                VStack(alignment: .leading, spacing: 7) {
                    keyAndTempoControls
                    ScrollView(.horizontal, showsIndicators: false) {
                        quickScaleButtonsRow
                    }
                }
            }

            Divider().opacity(0.45)

            // Row 2: Compact Legend + Inline Overlay Scale Chips & Menu + Sound Guide
            HStack(spacing: 8) {
                // Compact Legend
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(theme.rootFillActive)
                        .frame(width: 9.5, height: 9.5)
                    Text("R")
                        .font(.system(size: 11 * textScale, weight: .bold))
                        .foregroundStyle(theme.primaryText)
                }

                HStack(spacing: 4) {
                    Circle()
                        .stroke(theme.scaleStrokeActive, lineWidth: 1.5)
                        .frame(width: 9.5, height: 9.5)
                    Text(state.legendDescription)
                        .font(.system(size: 11.5 * textScale, weight: .semibold))
                        .foregroundStyle(theme.primaryText)
                        .lineLimit(1)
                }

                if state.settings.displayMode != .scaleOnly {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(theme.chordFillActive)
                            .overlay(Circle().stroke(Color.black.opacity(0.65), lineWidth: 1))
                            .frame(width: 9.5, height: 9.5)
                        Text(state.settings.superimposition.label(over: state.activeBar, preferFlat: state.settings.key.prefersFlats))
                            .font(.system(size: 10.5 * textScale, weight: .medium))
                            .foregroundStyle(theme.secondaryText)
                            .lineLimit(1)
                    }
                }

                Rectangle()
                    .fill(theme.controlBorder)
                    .frame(width: 1, height: 14)

                // Overlay Toggle Chip
                Button {
                    state.settings.overlayEnabled.toggle()
                } label: {
                    HStack(spacing: 3.5) {
                        Circle()
                            .strokeBorder(
                                state.settings.overlayEnabled
                                    ? Color.white
                                    : Color(red: 0.24, green: 0.78, blue: 0.92),
                                style: StrokeStyle(lineWidth: 1.3, dash: [2, 1.5])
                            )
                            .frame(width: 9, height: 9)
                        Text("＋重ね")
                            .font(.system(size: 10.5 * textScale, weight: .bold))
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(state.settings.overlayEnabled
                                  ? Color(red: 0.12, green: 0.62, blue: 0.78)
                                  : theme.controlBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(state.settings.overlayEnabled
                                            ? Color(red: 0.28, green: 0.84, blue: 0.95)
                                            : theme.controlBorder, lineWidth: 1)
                            )
                    )
                    .foregroundStyle(state.settings.overlayEnabled ? Color.white : theme.primaryText)
                }
                .buttonStyle(.plain)
                .help("別スケールを重ねて表示（点線シアン）")

                // 1-click Recommended Overlay Chips + All Scales Menu
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(recs) { rec in
                            let isChosen = state.settings.overlayEnabled && state.settings.overlayScale == rec.scale
                            Button {
                                if isChosen {
                                    state.settings.overlayEnabled = false
                                } else {
                                    state.settings.overlayScale = rec.scale
                                    state.settings.overlayEnabled = true
                                }
                            } label: {
                                Text("\(rec.scale.shortName) \(rec.addedDegrees)")
                                    .font(.system(size: 10 * textScale, weight: isChosen ? .bold : .medium))
                                    .padding(.horizontal, 6.5)
                                    .padding(.vertical, 3)
                                    .background(
                                        RoundedRectangle(cornerRadius: 5)
                                            .fill(isChosen
                                                  ? Color(red: 0.12, green: 0.62, blue: 0.78).opacity(theme.isDark ? 0.34 : 0.18)
                                                  : theme.controlBackground)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 5)
                                                    .stroke(isChosen
                                                            ? Color(red: 0.28, green: 0.84, blue: 0.95)
                                                            : theme.controlBorder, lineWidth: 1)
                                            )
                                    )
                                    .foregroundStyle(isChosen
                                                     ? (theme.isDark ? Color(red: 0.54, green: 0.92, blue: 1.0) : Color(red: 0.04, green: 0.45, blue: 0.60))
                                                     : theme.secondaryText)
                            }
                            .buttonStyle(.plain)
                            .help(rec.character)
                        }

                        // Compact menu for any other overlay scale (avoids truncated wide picker)
                        let customOverlaySelected = state.settings.overlayEnabled && !recScales.contains(state.settings.overlayScale)
                        Menu {
                            Section("★ おすすめの重ね") {
                                ForEach(recs) { rec in
                                    Button("★ \(rec.scale.displayName)（\(rec.addedDegrees)）") {
                                        state.settings.overlayScale = rec.scale
                                        state.settings.overlayEnabled = true
                                    }
                                }
                            }
                            Section("その他のスケール") {
                                ForEach(ScaleType.allCases.filter { !recScales.contains($0) }) { scale in
                                    Button(scale.displayName) {
                                        state.settings.overlayScale = scale
                                        state.settings.overlayEnabled = true
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 3) {
                                Text(customOverlaySelected ? state.settings.overlayScale.shortName : "その他")
                                    .font(.system(size: 10 * textScale, weight: customOverlaySelected ? .bold : .medium))
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 8 * textScale, weight: .semibold))
                            }
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(customOverlaySelected
                                          ? Color(red: 0.12, green: 0.62, blue: 0.78).opacity(theme.isDark ? 0.34 : 0.18)
                                          : theme.controlBackground)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 5)
                                            .stroke(customOverlaySelected
                                                    ? Color(red: 0.28, green: 0.84, blue: 0.95)
                                                    : theme.controlBorder, lineWidth: 1)
                                    )
                            )
                            .foregroundStyle(customOverlaySelected
                                             ? (theme.isDark ? Color(red: 0.54, green: 0.92, blue: 1.0) : Color(red: 0.04, green: 0.45, blue: 0.60))
                                             : theme.secondaryText)
                        }
                        .menuStyle(.borderlessButton)
                        .fixedSize()
                        .help("全17スケールから重ねるスケールを選択")
                    }
                }

                if state.settings.overlayEnabled {
                    let guide = state.settings.selectedScale.overlayGuide(for: state.settings.overlayScale)
                    Text("→ \(guide.character)")
                        .font(.system(size: 10.5 * textScale, weight: .medium))
                        .foregroundStyle(theme.isDark ? Color(red: 0.48, green: 0.86, blue: 0.96) : Color(red: 0.05, green: 0.48, blue: 0.64))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .help("\(guide.addedDegrees) を追加 → \(guide.character)")
                }
            }
        }
    }

    private var keyAndTempoControls: some View {
        HStack(spacing: 10) {
            // Key Picker
            HStack(spacing: 4) {
                Text("キー")
                    .font(.system(size: 12 * textScale, weight: .medium))
                    .foregroundStyle(.secondary)
                Picker("", selection: $state.settings.key) {
                    ForEach(PitchClass.allCases) { pc in
                        Text(pc.keySelectorLabel).tag(pc)
                    }
                }
                .labelsHidden()
                .frame(width: 78)
            }

            // Tempo Control
            HStack(spacing: 4) {
                Text("テンポ")
                    .font(.system(size: 12 * textScale, weight: .medium))
                    .foregroundStyle(.secondary)

                TextField("BPM", value: $state.settings.bpm, format: .number)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 13 * textScale, weight: .bold, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .frame(width: 52)

                Stepper("", value: $state.settings.bpm, in: 40...300)
                    .labelsHidden()
                    .controlSize(.small)
            }
        }
    }

    private var quickScaleButtonsRow: some View {
        let isOtherActive = (state.settings.displayMode != .chordTonesOnly && !state.settings.selectedScale.isPrimary)
        return HStack(spacing: 5) {
            ForEach(ScaleType.primaryScales) { scale in
                let active = (state.settings.displayMode != .chordTonesOnly && state.settings.selectedScale == scale)
                quickButton(title: scale.shortName, isSelected: active) {
                    state.selectQuickScale(scale)
                }
            }

            // Other 12 scales menu right alongside primary scales
            Menu {
                ForEach(ScaleType.otherScales) { scale in
                    Button(scale.displayName) {
                        state.selectQuickScale(scale)
                    }
                }
            } label: {
                HStack(spacing: 3) {
                    Text(isOtherActive ? state.settings.selectedScale.shortName : "他のスケール")
                        .font(.system(size: 11.5 * textScale, weight: isOtherActive ? .bold : .medium))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5 * textScale, weight: .semibold))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isOtherActive ? theme.controlSelectedBackground : theme.controlBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(isOtherActive ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                        )
                )
                .foregroundStyle(isOtherActive ? Color.white : theme.primaryText)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help("ドリアン・ミクソリディアン・オルタードなど全12スケールから選択")

            quickButton(
                title: "コードトーン",
                isSelected: state.settings.displayMode == .chordTonesOnly
            ) {
                state.selectChordTonesQuickMode()
            }
        }
    }

    // MARK: - Unified Chord Progression Controls & Display

    private var chordProgressionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Controls row right above the live chord bars (with chord/degree toggle & active chord badge on the right)
            HStack(spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        HStack(spacing: 5) {
                            Text("進行")
                                .font(.system(size: 11.5 * textScale, weight: .semibold))
                                .foregroundStyle(theme.secondaryText)

                            Picker("", selection: Binding(
                                get: { state.settings.progression },
                                set: { newProg in
                                    state.settings.progression = newProg
                                    state.currentBarIndex = 0
                                }
                            )) {
                                ForEach(ProgressionType.allCases) { prog in
                                    Text(prog.displayName).tag(prog)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 152)
                        }

                        // Quick Band Groove & Keyboard Tone selectors
                        HStack(spacing: 5) {
                            Text("グルーヴ")
                                .font(.system(size: 11 * textScale, weight: .semibold))
                                .foregroundStyle(theme.secondaryText)

                            Picker("", selection: Binding(
                                get: { state.backingStyle },
                                set: { state.selectBackingStyle($0) }
                            )) {
                                ForEach(BackingStyle.allCases) { style in
                                    Text(style.displayName).tag(style)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 132)
                        }

                        HStack(spacing: 5) {
                            Text("鍵盤")
                                .font(.system(size: 11 * textScale, weight: .medium))
                                .foregroundStyle(theme.secondaryText)

                            Picker("", selection: $state.keyboardTone) {
                                ForEach(KeyboardTone.allCases) { tone in
                                    Text(tone.displayName).tag(tone)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 94)
                        }

                        if !state.settings.progression.isMultiBar {
                            HStack(spacing: 4) {
                                Text("コード")
                                    .font(.system(size: 11 * textScale, weight: .medium))
                                    .foregroundStyle(theme.secondaryText)

                                ForEach(ChordQuality.allCases) { quality in
                                    let active = state.settings.oneChordQuality == quality
                                    Button {
                                        state.settings.oneChordQuality = quality
                                    } label: {
                                        Text(quality.symbol)
                                            .font(.system(size: 11 * textScale, weight: active ? .bold : .medium, design: .monospaced))
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3.5)
                                            .background(
                                                RoundedRectangle(cornerRadius: 5)
                                                    .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 5)
                                                            .stroke(active ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                                                    )
                                            )
                                            .foregroundStyle(active ? .white : theme.primaryText)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        } else {
                            HStack(spacing: 4) {
                                Text("スケール追従")
                                    .font(.system(size: 11 * textScale, weight: .medium))
                                    .foregroundStyle(theme.secondaryText)

                                ForEach([(false, "キーのまま"), (true, "コードに合わせる")], id: \.0) { follow, title in
                                    let active = state.settings.followChordScale == follow
                                    Button {
                                        state.settings.followChordScale = follow
                                    } label: {
                                        Text(title)
                                            .font(.system(size: 11 * textScale, weight: active ? .bold : .medium))
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3.5)
                                            .background(
                                                RoundedRectangle(cornerRadius: 5)
                                                    .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 5)
                                                            .stroke(active ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                                                    )
                                            )
                                            .foregroundStyle(active ? .white : theme.primaryText)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            HStack(spacing: 5) {
                                Text(state.dominantBarLabel)
                                    .font(.system(size: 11 * textScale, weight: .medium))
                                    .foregroundStyle(theme.secondaryText)

                                Picker("", selection: $state.settings.v7Override) {
                                    let defaultLabel = "\(state.settings.key.displayName(preferFlat: state.settings.key.prefersFlats)) \(state.settings.selectedScale.shortName)"
                                    ForEach(V7ScaleOverride.allCases) { option in
                                        Text(option.displayName(defaultLabel: defaultLabel)).tag(option)
                                    }
                                }
                                .labelsHidden()
                                .frame(minWidth: 130, maxWidth: 190)
                            }
                        }
                    }
                }

                Spacer(minLength: 4)

                if state.settings.progression.isMultiBar {
                    HStack(spacing: 2) {
                        ForEach(ChordBarDisplayStyle.allCases) { style in
                            let selected = state.settings.chordBarDisplayStyle == style
                            Button {
                                state.settings.chordBarDisplayStyle = style
                            } label: {
                                Text(style.shortName)
                                    .font(.system(size: 10.5 * textScale, weight: selected ? .bold : .medium))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2.5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(selected ? theme.controlSelectedBackground : theme.controlBackground)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .stroke(selected ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                                            )
                                    )
                                    .foregroundStyle(selected ? Color.white : theme.primaryText)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Text("コード: \(activeChordBadgeText)")
                    .font(.system(size: 11.5 * textScale, weight: .bold))
                    .foregroundStyle(theme.primaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2.5)
                    .background(Capsule().fill(theme.controlBackground).overlay(Capsule().stroke(theme.controlBorder, lineWidth: 1)))
            }

            if state.bars.count > 1 {
                chordProgressionStrip
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(theme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(theme.cardBorder, lineWidth: 1)
                )
        )
    }

    // MARK: - Chord Progression Strip

    private var chordProgressionStrip: some View {
        let allBars = state.bars
        let columns = allBars.count > 4 ? 4 : allBars.count
        return LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns),
            spacing: 6
        ) {
            ForEach(Array(allBars.enumerated()), id: \.offset) { idx, bar in
                let isActive = idx == state.currentBarIndex
                Button {
                    state.selectBar(idx)
                } label: {
                    HStack {
                        Text("\(idx + 1)")
                            .font(.system(size: 10 * textScale, weight: .medium, design: .monospaced))
                            .foregroundStyle(isActive ? .white.opacity(0.75) : theme.secondaryText)
                        Spacer()
                        chordBarTitle(bar: bar, isActive: isActive)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(isActive ? theme.accentBlue : theme.controlBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(isActive ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Legend Line (+ Inline Overlay Scale Controls)

    private var legendLine: some View {
        let recs = state.settings.selectedScale.recommendedOverlays
        let recScales = Set(recs.map(\.scale))

        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(theme.rootFillActive)
                        .frame(width: 11, height: 11)
                    Text("ルート")
                        .font(.system(size: 12 * textScale, weight: .semibold))
                        .foregroundStyle(theme.primaryText)
                }

                HStack(spacing: 4) {
                    Circle()
                        .stroke(theme.scaleStrokeActive, lineWidth: 1.5)
                        .frame(width: 11, height: 11)
                    Text(state.legendDescription)
                        .font(.system(size: 12 * textScale, weight: .semibold))
                        .foregroundStyle(theme.primaryText)
                        .lineLimit(1)
                }

                if state.settings.displayMode != .scaleOnly {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(theme.chordFillActive)
                            .overlay(Circle().stroke(Color.black.opacity(0.7), lineWidth: 1))
                            .frame(width: 11, height: 11)
                        Text(state.settings.superimposition.label(over: state.activeBar, preferFlat: state.settings.key.prefersFlats))
                            .font(.system(size: 11 * textScale, weight: .medium))
                            .foregroundStyle(theme.secondaryText)
                            .lineLimit(1)
                    }
                }

                // Inline Overlay Scale Toggle + Picker (right above the fretboard)
                HStack(spacing: 6) {
                    Toggle("スケールを重ねる", isOn: $state.settings.overlayEnabled)
                        .toggleStyle(.checkbox)
                        .font(.system(size: 11.5 * textScale, weight: .semibold))

                    Picker("", selection: $state.settings.overlayScale) {
                        Section("★ おすすめの重ね") {
                            ForEach(recs) { rec in
                                Text("★ \(rec.scale.displayName)（\(rec.addedDegrees)）").tag(rec.scale)
                            }
                        }
                        Section("その他のスケール") {
                            ForEach(ScaleType.allCases.filter { !recScales.contains($0) }) { scale in
                                Text(scale.displayName).tag(scale)
                            }
                        }
                    }
                    .labelsHidden()
                    .frame(minWidth: 130, maxWidth: 195)
                    .disabled(!state.settings.overlayEnabled)
                }

                Spacer(minLength: 6)

                if state.settings.progression.isMultiBar {
                    HStack(spacing: 2) {
                        ForEach(ChordBarDisplayStyle.allCases) { style in
                            let selected = state.settings.chordBarDisplayStyle == style
                            Button {
                                state.settings.chordBarDisplayStyle = style
                            } label: {
                                Text(style.shortName)
                                    .font(.system(size: 10.5 * textScale, weight: selected ? .bold : .medium))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2.5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(selected ? theme.controlSelectedBackground : theme.controlBackground)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .stroke(selected ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                                            )
                                    )
                                    .foregroundStyle(selected ? Color.white : theme.primaryText)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Text("コード: \(activeChordBadgeText)")
                    .font(.system(size: 12 * textScale, weight: .bold))
                    .foregroundStyle(theme.primaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(theme.controlBackground).overlay(Capsule().stroke(theme.controlBorder, lineWidth: 1)))
            }

            // 1-click recommended overlay chips + sound guide (compact row right above fretboard)
            HStack(spacing: 6) {
                Text("★おすすめ重ね:")
                    .font(.system(size: 10 * textScale, weight: .bold))
                    .foregroundStyle(Color.orange)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(recs) { rec in
                            let isChosen = state.settings.overlayEnabled && state.settings.overlayScale == rec.scale
                            Button {
                                if isChosen {
                                    state.settings.overlayEnabled = false
                                } else {
                                    state.settings.overlayScale = rec.scale
                                    state.settings.overlayEnabled = true
                                }
                            } label: {
                                Text("\(rec.scale.shortName) (\(rec.addedDegrees))")
                                    .font(.system(size: 10 * textScale, weight: isChosen ? .bold : .medium))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(isChosen
                                                  ? Color(red: 0.12, green: 0.62, blue: 0.78)
                                                  : theme.controlBackground)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .stroke(isChosen
                                                            ? Color(red: 0.26, green: 0.82, blue: 0.92)
                                                            : theme.controlBorder, lineWidth: 1)
                                            )
                                    )
                                    .foregroundStyle(isChosen ? Color.white : theme.primaryText)
                            }
                            .buttonStyle(.plain)
                            .help(rec.character)
                        }
                    }
                }

                if state.settings.overlayEnabled {
                    let guide = state.settings.selectedScale.overlayGuide(for: state.settings.overlayScale)
                    Text("｜ \(guide.addedDegrees) 追加 → \(guide.character)")
                        .font(.system(size: 10.5 * textScale, weight: .medium))
                        .foregroundStyle(theme.isDark ? Color(red: 0.48, green: 0.86, blue: 0.96) : Color(red: 0.05, green: 0.48, blue: 0.64))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .help("\(guide.addedDegrees) を追加 → \(guide.character)")
                }
            }
        }
    }

    private var activeChordBadgeText: String {
        let name = state.activeBar.symbol(preferFlat: state.settings.key.prefersFlats)
        let degree = state.activeBar.romanDegreeSymbol(relativeTo: state.settings.key)
        switch state.settings.chordBarDisplayStyle {
        case .chordName: return name
        case .degree: return degree
        case .both: return "\(name) (\(degree))"
        }
    }

    @ViewBuilder
    private func chordBarTitle(bar: ChordBar, isActive: Bool) -> some View {
        let name = bar.symbol(preferFlat: state.settings.key.prefersFlats)
        let degree = bar.romanDegreeSymbol(relativeTo: state.settings.key)
        switch state.settings.chordBarDisplayStyle {
        case .chordName:
            Text(name)
                .font(.system(size: 13 * textScale, weight: .bold))
                .foregroundStyle(isActive ? .white : theme.primaryText)
        case .degree:
            Text(degree)
                .font(.system(size: 13 * textScale, weight: .bold))
                .foregroundStyle(isActive ? .white : theme.primaryText)
        case .both:
            HStack(spacing: 5) {
                Text(name)
                    .font(.system(size: 13 * textScale, weight: .bold))
                    .foregroundStyle(isActive ? .white : theme.primaryText)
                Text(degree)
                    .font(.system(size: 11 * textScale, weight: .semibold))
                    .foregroundStyle(isActive ? .white.opacity(0.82) : theme.secondaryText)
            }
        }
    }

    // MARK: - Reorderable Block Wrapper (⋮⋮ Drag Handle)

    @ViewBuilder
    private func reorderableRow(for section: WorkspaceSection) -> some View {
        HStack(alignment: .center, spacing: 6) {
            // Drag Handle (⋮⋮)
            Text("⋮⋮")
                .font(.system(size: 14 * textScale, weight: .bold))
                .foregroundStyle(draggingSection == section ? theme.accentBlue : theme.secondaryText.opacity(0.72))
                .frame(width: 18, height: 34)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(draggingSection == section ? theme.accentBlue.opacity(0.16) : Color.clear)
                )
                .contentShape(Rectangle())
                .help("ドラッグしてブロックの上下を並べ替え")
                .onDrag {
                    draggingSection = section
                    return NSItemProvider(object: section.rawValue as NSString)
                }

            sectionBody(for: section)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .opacity(draggingSection == section ? 0.6 : 1.0)
        .onDrop(
            of: [UTType.text],
            delegate: SectionDropDelegate(
                target: section,
                sections: $state.settings.sectionOrder,
                draggingSection: $draggingSection
            )
        )
    }

    @ViewBuilder
    private func sectionBody(for section: WorkspaceSection) -> some View {
        switch section {
        case .fretboard:
            VStack(alignment: .leading, spacing: 8) {
                sessionScaleCard
                Divider()
                    .opacity(0.65)
                FretboardView(state: state)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(theme.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(theme.cardBorder, lineWidth: 1)
                    )
            )
        case .backing:
            chordProgressionSection
        case .phraseTab:
            PhraseSectionView(state: state)
        case .settings:
            SettingsPanelView(state: state)
                .transition(.opacity.combined(with: .move(edge: .top)))
        case .practiceTip:
            practiceTipStrip
        }
    }

    // MARK: - Practice Tip Strip (Book-Distilled Wisdom)

    private var practiceTipStrip: some View {
        let tips = PracticeTipLibrary.tips(for: state.settings.instrument)
        let count = max(tips.count, 1)
        let safeIdx = ((practiceTipIndex % count) + count) % count
        let tip = tips[safeIdx]

        return HStack(alignment: .center, spacing: 10) {
            HStack(spacing: 4) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 12 * textScale))
                    .foregroundStyle(Color(red: 0.96, green: 0.76, blue: 0.16))
                Text(tip.category)
                    .font(.system(size: 10.5 * textScale, weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(Color(red: 0.96, green: 0.76, blue: 0.16).opacity(theme.isDark ? 0.22 : 0.18))
                    )
                    .foregroundStyle(theme.isDark ? Color(red: 0.99, green: 0.84, blue: 0.36) : Color(red: 0.56, green: 0.38, blue: 0.02))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(tip.title)
                    .font(.system(size: 12.5 * textScale, weight: .bold))
                    .foregroundStyle(theme.primaryText)
                Text(tip.body)
                    .font(.system(size: 12 * textScale))
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            HStack(spacing: 3) {
                Button {
                    practiceTipIndex = (safeIdx - 1 + count) % count
                } label: {
                    Text("◁")
                        .font(.system(size: 10.5 * textScale, weight: .bold))
                        .frame(width: 22, height: 20)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.controlBorder, lineWidth: 1))
                        )
                        .foregroundStyle(theme.primaryText)
                }
                .buttonStyle(.plain)

                Text("\(safeIdx + 1)/\(count)")
                    .font(.system(size: 10.5 * textScale, weight: .semibold, design: .monospaced))
                    .foregroundStyle(theme.secondaryText)
                    .frame(minWidth: 32)

                Button {
                    practiceTipIndex = (safeIdx + 1) % count
                } label: {
                    Text("▷")
                        .font(.system(size: 10.5 * textScale, weight: .bold))
                        .frame(width: 22, height: 20)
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
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(theme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.cardBorder, lineWidth: 1))
        )
    }

    // MARK: - Bottom Action Bar

    private var bottomActionBar: some View {
        HStack(spacing: 12) {
            Button {
                state.togglePlayback()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: state.isPlaying ? "stop.fill" : "play.fill")
                    Text(state.isPlaying ? "バッキング停止" : "バッキング再生")
                        .font(.system(size: 14 * textScale, weight: .bold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(state.isPlaying
                              ? Color(red: 0.86, green: 0.24, blue: 0.22)
                              : Color(red: 0.98, green: 0.80, blue: 0.20))
                )
                .foregroundStyle(state.isPlaying ? .white : .black)
            }
            .buttonStyle(.plain)

            Button {
                state.showSettings.toggle()
            } label: {
                Text(state.showSettings ? "設定を閉じる" : "設定を開く")
                    .font(.system(size: 13 * textScale, weight: .semibold))
                    .frame(minWidth: 110, maxWidth: 180)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 7)
                            .fill(theme.isDark ? Color(red: 0.20, green: 0.23, blue: 0.29) : Color.white)
                    )
                    .foregroundStyle(theme.isDark ? Color.white : Color.black)
            }
            .buttonStyle(.plain)

            Button {
                state.showHelp = true
            } label: {
                Text("使い方・キー操作")
                    .font(.system(size: 13 * textScale, weight: .semibold))
                    .frame(minWidth: 110, maxWidth: 150)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 7)
                            .fill(theme.isDark ? Color(red: 0.20, green: 0.23, blue: 0.29) : Color.white)
                    )
                    .foregroundStyle(theme.isDark ? Color.white : Color.black)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(theme.footerBackground)
    }

    @ViewBuilder
    private func quickButton(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12 * textScale, weight: isSelected ? .bold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isSelected ? theme.quickSelectedBackground : theme.controlBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(isSelected ? theme.accentBlue : theme.controlBorder, lineWidth: isSelected ? 1.8 : 1)
                        )
                )
                .foregroundStyle(theme.primaryText)
        }
        .buttonStyle(.plain)
    }
}

private struct SectionDropDelegate: DropDelegate {
    let target: WorkspaceSection
    @Binding var sections: [WorkspaceSection]
    @Binding var draggingSection: WorkspaceSection?

    func dropEntered(info: DropInfo) {
        guard let dragged = draggingSection, dragged != target,
              let fromIndex = sections.firstIndex(of: dragged),
              let toIndex = sections.firstIndex(of: target) else {
            return
        }
        withAnimation(.easeInOut(duration: 0.16)) {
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
