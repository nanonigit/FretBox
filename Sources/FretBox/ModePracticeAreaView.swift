import FretBoxCore
import SwiftUI

/// Wave B05 / B07 / B08: Mode-specific Practice Area (Region 5) with tailored controls and live Japanese coaching prompt.
struct ModePracticeAreaView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme
    @State private var showTaskDetailPopover: Bool = false
    @State private var showCallResponsePopover: Bool = false
    @State private var showConstraintsPopover: Bool = false
    @State private var showRhythmPopover: Bool = false

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.xs) {
            switch state.practiceMode {
            case .freeImprov:
                freeImprovContent
            case .chordTone:
                chordToneContent
            case .phraseTraining:
                phraseTrainingContent
            case .positionTraining:
                positionTrainingContent
            case .chordChanges:
                chordChangesContent
            case .memoryTraining:
                memoryTrainingContent
            }
        }
        .padding(.horizontal, DS.Spacing.md)
        .padding(.vertical, DS.Spacing.sm)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.md)
                .fill(theme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.md)
                        .stroke(theme.cardBorder, lineWidth: DS.Border.hairline)
                )
        )
    }

    // MARK: - Coaching Prompt Banner (B07)

    private func coachingBanner(_ text: String, accent: Color? = nil) -> some View {
        let color = accent ?? theme.targetGold
        return HStack(spacing: DS.Spacing.sm) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: 12 * textScale))
                .foregroundStyle(color)
            Text(text)
                .font(.system(size: 13.5 * textScale, weight: .semibold))
                .foregroundStyle(theme.primaryText)
                .lineLimit(2)
            Spacer(minLength: 4)

            if !state.isMemoryAnswerRedacted {
                Button {
                    showTaskDetailPopover.toggle()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 10 * textScale, weight: .semibold))
                        Text("課題詳細")
                            .font(.system(size: 10 * textScale, weight: .bold))
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 4).fill(theme.controlBackground).overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.controlBorder, lineWidth: 1)))
                    .foregroundStyle(theme.secondaryText)
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showTaskDetailPopover, arrowEdge: .top) {
                    structuredTaskPopover
                        .preferredColorScheme(state.settings.themeMode.colorScheme)
                }
            }
        }
        .padding(.horizontal, DS.Spacing.md)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.sm)
                .fill(color.opacity(theme.isDark ? 0.11 : 0.09))
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.sm)
                        .stroke(color.opacity(0.32), lineWidth: DS.Border.hairline)
                )
        )
    }

    // MARK: - 1. Free Improvisation (TAB collapsed by default)

    private var freeImprovContent: some View {
        let eval = state.constraintEvaluation
        return VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            if eval.isEmptyConflict, let reason = eval.conflictReason {
                HStack(spacing: DS.Spacing.sm) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(DS.Palette.dangerCoral)
                    Text(reason)
                        .font(DS.Typography.caption(textScale, weight: .semibold))
                        .foregroundStyle(theme.primaryText)
                    Spacer()
                    Button("制約を解除") {
                        state.activeConstraints.removeAll()
                    }
                    .font(DS.Typography.caption(textScale, weight: .bold))
                }
                .padding(.horizontal, DS.Spacing.md)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: DS.Radius.xs).fill(DS.Palette.dangerCoral.opacity(0.16)).overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(DS.Palette.dangerCoral, lineWidth: 1)))
            }

            HStack(spacing: DS.Spacing.sm) {
                coachingBanner(state.activeConstraints.isEmpty ? state.currentCoachingPrompt : "制約中: \(eval.activeSummary) — \(state.currentCoachingPrompt)")

                // Wave D05: Constrained Improv Popover
                Button {
                    showConstraintsPopover.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "slider.vertical.3")
                            .font(.system(size: 10 * textScale, weight: .semibold))
                        Text(state.activeConstraints.isEmpty ? "制約" : "制約(\(state.activeConstraints.count))")
                            .font(DS.Typography.caption(textScale, weight: .bold))
                    }
                    .padding(.horizontal, DS.Spacing.sm)
                    .frame(height: 30)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                            .fill(state.activeConstraints.isEmpty ? theme.controlBackground : theme.targetGold.opacity(0.22))
                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(state.activeConstraints.isEmpty ? theme.controlBorder : theme.targetGold, lineWidth: 1))
                    )
                    .foregroundStyle(state.activeConstraints.isEmpty ? theme.primaryText : theme.targetGold)
                }
                .buttonStyle(.plain)
                .fixedSize()
                .popover(isPresented: $showConstraintsPopover, arrowEdge: .top) {
                    constraintsPopover
                        .preferredColorScheme(state.settings.themeMode.colorScheme)
                }

                // Wave D06: Rhythm Training Popover
                Button {
                    showRhythmPopover.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "metronome")
                            .font(.system(size: 10 * textScale, weight: .semibold))
                        Text("リズム課題")
                            .font(DS.Typography.caption(textScale, weight: .bold))
                    }
                    .padding(.horizontal, DS.Spacing.sm)
                    .frame(height: 30)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                            .fill(theme.controlBackground)
                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.controlBorder, lineWidth: 1))
                    )
                    .foregroundStyle(theme.primaryText)
                }
                .buttonStyle(.plain)
                .fixedSize()
                .popover(isPresented: $showRhythmPopover, arrowEdge: .top) {
                    rhythmTrainingPopover
                        .preferredColorScheme(state.settings.themeMode.colorScheme)
                }

                Button {
                    withAnimation(.easeInOut(duration: DS.Duration.fast)) {
                        state.freeImprovShowTab.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: state.freeImprovShowTab ? "chevron.up" : "music.quarternote.3")
                            .font(.system(size: 10.5 * textScale, weight: .semibold))
                        Text(state.freeImprovShowTab ? "TABをたたむ" : "参考TABを開く")
                            .font(DS.Typography.caption(textScale, weight: .bold))
                    }
                    .padding(.horizontal, DS.Spacing.sm)
                    .frame(height: 30)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                            .fill(theme.controlBackground)
                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.controlBorder, lineWidth: 1))
                    )
                    .foregroundStyle(theme.primaryText)
                }
                .buttonStyle(.plain)
                .fixedSize()
            }

            if state.freeImprovShowTab {
                ScrollView(.vertical, showsIndicators: true) {
                    PhraseSectionView(state: state)
                }
            }
        }
    }

    private var constraintsPopover: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack {
                Text("制約付きアドリブ（複数組合せ可）")
                    .font(DS.Typography.title(textScale, weight: .bold))
                Spacer()
                if !state.activeConstraints.isEmpty {
                    Button("すべて解除") { state.activeConstraints.removeAll() }
                        .font(DS.Typography.caption(textScale, weight: .bold))
                        .foregroundStyle(DS.Palette.dangerCoral)
                }
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                ForEach(ImprovConstraint.allCases) { c in
                    let on = state.activeConstraints.contains(c)
                    Button {
                        if on { state.activeConstraints.remove(c) } else { state.activeConstraints.insert(c) }
                    } label: {
                        HStack {
                            Image(systemName: on ? "checkmark.square.fill" : "square")
                                .foregroundStyle(on ? theme.accentMint : theme.secondaryText)
                            Text(c.displayName)
                                .font(DS.Typography.caption(textScale, weight: on ? .bold : .medium))
                                .foregroundStyle(theme.primaryText)
                            Spacer()
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 5).fill(on ? theme.quickSelectedBackground : theme.controlBackground))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(DS.Spacing.md)
        .frame(width: 380)
    }

    private var rhythmTrainingPopover: some View {
        let ex = state.selectedRhythmExercise
        return VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack {
                Text("リズムトレーニング（8課題）")
                    .font(DS.Typography.title(textScale, weight: .bold))
                Spacer()
                Button {
                    state.settings.grooveFeel = ex.recommendedGroove
                    state.auditionRhythmExercise()
                } label: {
                    Label("お手本試聴", systemImage: "play.fill")
                        .font(DS.Typography.caption(textScale, weight: .bold))
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 5) {
                ForEach(RhythmExerciseKind.allCases) { kind in
                    let active = state.selectedRhythmExercise == kind
                    Button {
                        state.selectedRhythmExercise = kind
                        state.settings.grooveFeel = kind.recommendedGroove
                    } label: {
                        Text(kind.displayName)
                            .font(DS.Typography.caption(textScale, weight: active ? .bold : .medium))
                            .frame(maxWidth: .infinity, minHeight: 24)
                            .background(RoundedRectangle(cornerRadius: 5).fill(active ? theme.controlSelectedBackground : theme.controlBackground))
                            .foregroundStyle(active ? theme.controlSelectedForeground : theme.primaryText)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Visual Beat Grid
            HStack(spacing: 4) {
                ForEach(Array(ex.visualGrid.enumerated()), id: \.offset) { idx, mark in
                    Text(mark)
                        .font(.system(size: 13 * textScale, weight: .bold, design: .monospaced))
                        .foregroundStyle(mark == "●" ? theme.accentMint : theme.secondaryText.opacity(0.45))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 3).fill(idx % (ex.visualGrid.count / 4) == 0 ? theme.elevatedBackground : Color.clear))
                }
            }

            Text(ex.guideText)
                .font(DS.Typography.body(textScale))
                .foregroundStyle(theme.secondaryText)
        }
        .padding(DS.Spacing.md)
        .frame(width: 420)
    }

    // MARK: - 2. Chord Tone Mode (Root/3rd/5th/7th toggle + Current Chord Tones list)

    private var chordToneContent: some View {
        let bar = state.activeBar
        let preferFlat = state.settings.key.prefersFlats
        let intervals = bar.quality.intervals(voicing: .tetrad)

        return VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack(spacing: DS.Spacing.md) {
                // Current chord tone badges
                HStack(spacing: DS.Spacing.xs) {
                    Text("\(bar.symbol(preferFlat: preferFlat)) 構成音")
                        .font(DS.Typography.caption(textScale, weight: .bold))
                        .foregroundStyle(theme.secondaryText)

                    ForEach(intervals, id: \.self) { iv in
                        let noteName = bar.root.transposed(by: iv).displayName(preferFlat: preferFlat)
                        let degName = degreeName(for: iv)
                        let highlighted = state.chordToneFilter.matches(intervalFromChordRoot: iv, quality: bar.quality)
                        HStack(spacing: 3) {
                            Text(degName)
                                .font(DS.Typography.mono(textScale, size: 10, weight: .bold))
                                .foregroundStyle(iv == 0 ? theme.accentMint : theme.targetGold)
                            Text(noteName)
                                .font(DS.Typography.mono(textScale, size: 12, weight: .heavy))
                                .foregroundStyle(theme.primaryText)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .fill(highlighted ? theme.elevatedBackground : theme.controlBackground.opacity(0.4))
                                .overlay(
                                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                                        .stroke(highlighted ? (iv == 0 ? theme.accentMint : theme.targetGold) : theme.controlBorder, lineWidth: highlighted ? 1.5 : 1)
                                )
                        )
                        .opacity(highlighted ? 1.0 : 0.45)
                    }
                }

                Spacer(minLength: 6)

                // Root / 3rd / 5th / 7th / 3rd+7th filter pills
                HStack(spacing: 3) {
                    ForEach(ChordToneDegreeFilter.allCases) { filter in
                        let active = state.chordToneFilter == filter
                        Button {
                            state.chordToneFilter = filter
                        } label: {
                            Text(filter.displayName)
                                .font(DS.Typography.caption(textScale, weight: active ? .bold : .medium))
                                .padding(.horizontal, 8)
                                .frame(height: 24)
                                .background(
                                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                                        .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(active ? theme.accentMint : theme.controlBorder, lineWidth: 1))
                                )
                                .foregroundStyle(active ? theme.controlSelectedForeground : theme.primaryText)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            coachingBanner(state.currentCoachingPrompt, accent: theme.accentMint)
        }
    }

    // MARK: - 3. Phrase Training Mode (Expanded TAB + Prominent Demo Playback / Stepper / Loop)

    private var phraseTrainingContent: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: DS.Spacing.sm) {
                Button {
                    state.toggleCurrentLickPreview()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: state.isPreviewingLick ? "stop.fill" : "play.fill")
                            .font(.system(size: 10.5 * textScale, weight: .bold))
                        Text(state.isPreviewingLick ? "お手本停止" : "お手本を再生")
                            .font(DS.Typography.caption(textScale, weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                            .fill(state.isPreviewingLick ? DS.Palette.dangerCoral : theme.controlSelectedBackground)
                    )
                    .foregroundStyle(state.isPreviewingLick ? Color.white : theme.controlSelectedForeground)
                }
                .buttonStyle(.plain)

                Button {
                    state.loopLickPreview.toggle()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "repeat")
                            .font(.system(size: 10 * textScale, weight: .bold))
                        Text("リピート")
                            .font(DS.Typography.caption(textScale, weight: state.loopLickPreview ? .bold : .medium))
                    }
                    .padding(.horizontal, 8)
                    .frame(height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                            .fill(state.loopLickPreview ? theme.quickSelectedBackground : theme.controlBackground)
                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(state.loopLickPreview ? theme.accentMint : theme.controlBorder, lineWidth: 1))
                    )
                    .foregroundStyle(state.loopLickPreview ? theme.accentMint : theme.primaryText)
                }
                .buttonStyle(.plain)

                Button {
                    state.toggleCallAndResponse()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: state.callAndResponseEnabled ? "stop.circle.fill" : "waveform.and.mic")
                            .font(.system(size: 10.5 * textScale, weight: .bold))
                        Text(state.callAndResponseEnabled ? "C&R 停止 (\(state.callAndResponseEngine.phase.badgeText))" : "Call & Response")
                            .font(DS.Typography.caption(textScale, weight: .bold))
                    }
                    .padding(.horizontal, 9)
                    .frame(height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                            .fill(state.callAndResponseEnabled ? theme.targetGold.opacity(0.24) : theme.controlBackground)
                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(state.callAndResponseEnabled ? theme.targetGold : theme.controlBorder, lineWidth: 1))
                    )
                    .foregroundStyle(state.callAndResponseEnabled ? theme.targetGold : theme.primaryText)
                }
                .buttonStyle(.plain)

                Button {
                    showCallResponsePopover.toggle()
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 10.5 * textScale, weight: .semibold))
                        .frame(width: 24, height: 24)
                        .background(RoundedRectangle(cornerRadius: DS.Radius.xs).fill(theme.controlBackground).overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.controlBorder, lineWidth: 1)))
                        .foregroundStyle(theme.secondaryText)
                }
                .buttonStyle(.plain)
                .help("Call & Response 設定（タイプ・小節数・回数・カウントイン）")
                .popover(isPresented: $showCallResponsePopover, arrowEdge: .top) {
                    callAndResponseSettingsPopover
                        .preferredColorScheme(state.settings.themeMode.colorScheme)
                }

                Text(state.callAndResponseEnabled
                     ? "\(state.callAndResponseEngine.phase.japaneseGuide)（残\(state.callAndResponseEngine.barsRemainingInPhase)小節 / \(state.callAndResponseConfig.practiceType.displayName)）"
                     : state.currentCoachingPrompt)
                    .font(DS.Typography.caption(textScale))
                    .foregroundStyle(state.callAndResponseEnabled ? theme.targetGold : theme.secondaryText)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer()
            }

            if !state.callAndResponseEnabled || state.callAndResponseConfig.showTab {
                ScrollView(.vertical, showsIndicators: true) {
                    PhraseSectionView(state: state)
                }
            } else {
                coachingBanner(state.callAndResponseConfig.practiceType.instruction, accent: theme.targetGold)
            }
        }
    }

    // MARK: - 4. Position Training Mode (Position Box Switcher + Out-of-Box Dimming)

    private var positionTrainingContent: some View {
        let boxes = state.orderedPositionBoxes
        return VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack(spacing: DS.Spacing.sm) {
                Text("練習ポジション")
                    .font(DS.Typography.caption(textScale, weight: .bold))
                    .foregroundStyle(theme.secondaryText)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(Array(boxes.enumerated()), id: \.element.id) { idx, box in
                            let selected = state.boxSelectionMode == .single(box.id)
                            Button {
                                state.selectBoxMode(.single(box.id))
                            } label: {
                                Text("\(PositionBox.circledNumber(for: idx)) \(box.startFret)F–\(box.endFret)F")
                                    .font(DS.Typography.mono(textScale, size: 11, weight: selected ? .bold : .semibold))
                                    .padding(.horizontal, 9)
                                    .frame(height: 26)
                                    .background(
                                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                                            .fill(selected ? theme.controlSelectedBackground : theme.controlBackground)
                                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(selected ? theme.accentMint : theme.controlBorder, lineWidth: 1))
                                    )
                                    .foregroundStyle(selected ? theme.controlSelectedForeground : theme.primaryText)
                            }
                            .buttonStyle(.plain)
                        }

                        if boxes.count >= 2 {
                            let allBoxesActive = state.boxSelectionMode == .allBoxes
                            Button {
                                state.selectBoxMode(.allBoxes)
                            } label: {
                                Text("全囲み合算")
                                    .font(DS.Typography.caption(textScale, weight: allBoxesActive ? .bold : .medium))
                                    .padding(.horizontal, 8)
                                    .frame(height: 26)
                                    .background(
                                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                                            .fill(allBoxesActive ? theme.controlSelectedBackground : theme.controlBackground)
                                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(allBoxesActive ? theme.accentMint : theme.controlBorder, lineWidth: 1))
                                    )
                                    .foregroundStyle(allBoxesActive ? theme.controlSelectedForeground : theme.primaryText)
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            let nextStart = min((boxes.last?.endFret ?? 1) + 2, 16)
                            state.addPositionBox(startFret: nextStart, endFret: min(nextStart + 3, 20))
                        } label: {
                            Label("囲み追加", systemImage: "plus")
                                .font(DS.Typography.caption(textScale, weight: .semibold))
                                .padding(.horizontal, 8)
                                .frame(height: 26)
                                .background(
                                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                                        .fill(theme.controlBackground)
                                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.controlBorder, lineWidth: 1))
                                )
                                .foregroundStyle(theme.primaryText)
                        }
                        .buttonStyle(.plain)
                        .disabled(boxes.count >= PositionBox.maxBoxCount)
                    }
                }
            }

            coachingBanner(state.currentCoachingPrompt, accent: theme.accentMint)
        }
    }

    // MARK: - 5. Chord Changes Mode (Wave C Hub: Target / VL / Guide Tone / Approach / Comparison / Audition)

    private var chordChangesContent: some View {
        ChordChangesHubView(state: state)
    }

    // MARK: - 6. Memory Training Mode (Hint Level 1–5 + Answer Reveal Toggle)

    private var memoryTrainingContent: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack(spacing: DS.Spacing.sm) {
                Text("ヒントレベル")
                    .font(DS.Typography.caption(textScale, weight: .bold))
                    .foregroundStyle(theme.secondaryText)

                HStack(spacing: 3) {
                    ForEach(MemoryHintLevel.allCases) { level in
                        let active = state.memoryHintLevel == level
                        Button {
                            state.memoryHintLevel = level
                            state.memoryRevealAnswer = false
                        } label: {
                            Text(level.shortLabel)
                                .font(DS.Typography.caption(textScale, weight: active ? .bold : .medium))
                                .padding(.horizontal, 8)
                                .frame(height: 26)
                                .background(
                                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                                        .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(active ? theme.accentMint : theme.controlBorder, lineWidth: 1))
                                )
                                .foregroundStyle(active ? theme.controlSelectedForeground : theme.primaryText)
                        }
                        .buttonStyle(.plain)
                        .help(level.description)
                    }
                }

                Spacer(minLength: 6)

                // Wave D01: Auto step-down bars + Chord progression visibility toggle
                Picker("", selection: $state.memoryConfig.autoStepDownEveryBars) {
                    Text("手動").tag(0)
                    Text("2小節ごと削減").tag(2)
                    Text("4小節ごと削減").tag(4)
                    Text("8小節ごと削減").tag(8)
                }
                .labelsHidden()
                .frame(width: 112)

                Toggle("進行表示", isOn: $state.memoryConfig.showChordProgression)
                    .toggleStyle(.checkbox)
                    .font(DS.Typography.caption(textScale))

                Button {
                    state.memoryRevealAnswer.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: state.memoryRevealAnswer ? "eye.fill" : "eye")
                            .font(.system(size: 11 * textScale, weight: .semibold))
                        Text(state.memoryRevealAnswer ? "答えを隠す" : "答えを一時表示")
                            .font(DS.Typography.caption(textScale, weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                            .fill(state.memoryRevealAnswer ? theme.targetGold.opacity(0.24) : theme.controlBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: DS.Radius.xs)
                                    .stroke(state.memoryRevealAnswer ? theme.targetGold : theme.controlBorder, lineWidth: 1)
                            )
                    )
                    .foregroundStyle(state.memoryRevealAnswer ? theme.targetGold : theme.primaryText)
                }
                .buttonStyle(.plain)
            }

            coachingBanner(state.currentCoachingPrompt, accent: theme.accentMint)
        }
    }

    private var structuredTaskPopover: some View {
        let task = state.currentStructuredTask
        return VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack {
                Text(task.title)
                    .font(DS.Typography.title(textScale, weight: .bold))
                    .foregroundStyle(theme.primaryText)
                Spacer()
                Text("推奨 \(task.recommendedBPM) BPM ・ \(task.bars)小節")
                    .font(DS.Typography.mono(textScale, size: 10, weight: .semibold))
                    .foregroundStyle(theme.accentMint)
            }
            Divider()
            labeledRow("目的", task.goal)
            labeledRow("演奏方法", task.howToPlay)
            labeledRow("ヒント", task.hint)
            labeledRow("音楽理論", task.theoryExplanation)
        }
        .padding(DS.Spacing.md)
        .frame(width: 380)
    }

    private func labeledRow(_ label: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(DS.Typography.caption(textScale, weight: .bold))
                .foregroundStyle(theme.targetGold)
            Text(text)
                .font(DS.Typography.body(textScale))
                .foregroundStyle(theme.primaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var callAndResponseSettingsPopover: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            Text("Call & Response 設定（小節境界同期）")
                .font(DS.Typography.title(textScale, weight: .bold))
                .foregroundStyle(theme.primaryText)

            Picker("練習タイプ", selection: Binding(
                get: { state.callAndResponseConfig.practiceType },
                set: {
                    state.callAndResponseConfig.practiceType = $0
                    state.callAndResponseConfig.showTab = $0.defaultShowTab
                }
            )) {
                ForEach(CallAndResponseType.allCases) { t in
                    Text(t.displayName).tag(t)
                }
            }

            HStack {
                Picker("お手本", selection: $state.callAndResponseConfig.listenBars) {
                    ForEach([1, 2, 4, 8], id: \.self) { b in Text("\(b)小節").tag(b) }
                }
                Picker("演奏", selection: $state.callAndResponseConfig.playBars) {
                    ForEach([1, 2, 4, 8], id: \.self) { b in Text("\(b)小節").tag(b) }
                }
                Picker("休憩", selection: $state.callAndResponseConfig.restBars) {
                    ForEach([0, 1, 2, 4], id: \.self) { b in Text("\(b)小節").tag(b) }
                }
            }

            HStack {
                Toggle("無限ループ", isOn: $state.callAndResponseConfig.infiniteLoop)
                Toggle("カウントイン", isOn: $state.callAndResponseConfig.countInEnabled)
                Toggle("TAB表示", isOn: $state.callAndResponseConfig.showTab)
            }
            .toggleStyle(.checkbox)
            .font(DS.Typography.caption(textScale))

            HStack {
                Text("お手本音量")
                    .font(DS.Typography.caption(textScale))
                Slider(value: $state.callAndResponseConfig.demoVolume, in: 0...100, step: 1)
                    .tint(theme.targetGold)
                Text("\(Int(state.callAndResponseConfig.demoVolume))")
                    .font(DS.Typography.mono(textScale, size: 10.5))
            }
        }
        .padding(DS.Spacing.md)
        .frame(width: 380)
    }

    private func degreeName(for interval: Int) -> String {
        switch ((interval % 12) + 12) % 12 {
        case 0: return "R"
        case 3: return "♭3"
        case 4: return "3"
        case 6: return "♭5"
        case 7: return "5"
        case 8: return "♯5"
        case 9: return "6"
        case 10: return "♭7"
        case 11: return "7"
        default: return "\(interval)"
        }
    }
}
