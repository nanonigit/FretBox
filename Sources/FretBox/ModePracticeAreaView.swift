import FretBoxCore
import SwiftUI

/// Wave B05 / B07 / B08: Mode-specific Practice Area (Region 5) with tailored controls and live Japanese coaching prompt.
struct ModePracticeAreaView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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
                .font(DS.Typography.body(textScale, weight: .medium))
                .foregroundStyle(theme.primaryText)
                .lineLimit(2)
            Spacer(minLength: 4)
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
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack(spacing: DS.Spacing.sm) {
                coachingBanner(state.currentCoachingPrompt)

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

                Text(state.currentCoachingPrompt)
                    .font(DS.Typography.caption(textScale))
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer()
            }

            ScrollView(.vertical, showsIndicators: true) {
                PhraseSectionView(state: state)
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

    // MARK: - 5. Chord Changes Mode (Next-Chord Target Preview Area — Wave C Foundation)

    private var chordChangesContent: some View {
        let preview = state.nextChordTargetPreview
        let currName = state.activeBar.symbol(preferFlat: state.settings.key.prefersFlats)

        return HStack(spacing: DS.Spacing.lg) {
            // Big Gold Target Note Callout (matches FretBox.html aside aesthetic)
            VStack(spacing: 2) {
                Text("NEXT TARGET")
                    .font(.system(size: 9 * textScale, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.targetGold.opacity(0.88))
                Text(preview.targetNoteName)
                    .font(.system(size: 32 * min(textScale, 1.15), weight: .heavy, design: .rounded))
                    .foregroundStyle(theme.targetGold)
            }
            .frame(minWidth: 88)
            .padding(.vertical, 6)
            .padding(.horizontal, DS.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.sm)
                    .fill(theme.targetGold.opacity(theme.isDark ? 0.14 : 0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: DS.Radius.sm)
                            .stroke(theme.targetGold.opacity(0.55), lineWidth: 1.5)
                    )
            )

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: DS.Spacing.sm) {
                    Text("\(currName)  →  \(preview.nextChordName)")
                        .font(DS.Typography.title(textScale, weight: .bold))
                        .foregroundStyle(theme.primaryText)

                    Text(preview.targetDegreeLabel)
                        .font(DS.Typography.caption(textScale, weight: .bold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(theme.targetGold.opacity(0.20)))
                        .foregroundStyle(theme.targetGold)

                    if !preview.candidatePositions.isEmpty {
                        Text("候補: \(preview.candidatePositions.joined(separator: " ・ "))")
                            .font(DS.Typography.mono(textScale, size: 11, weight: .semibold))
                            .foregroundStyle(theme.accentMint)
                    }
                }

                Text(state.currentCoachingPrompt)
                    .font(DS.Typography.body(textScale))
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(2)
            }

            Spacer(minLength: 4)
        }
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
