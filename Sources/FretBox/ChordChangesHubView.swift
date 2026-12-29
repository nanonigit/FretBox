import FretBoxCore
import SwiftUI

/// Wave C Practice Hub inside Chord Changes mode:
/// Tab 0: ターゲット & Voice Leading (C02/C03/C05/C07/C09/C11)
/// Tab 1: ガイドトーン経路 (C06/C11)
/// Tab 2: アプローチノート (C08/C11)
/// Tab 3: コード比較 (C10)
struct ChordChangesHubView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    private static let tabItems: [(Int, String, String)] = [
        (0, "ターゲット / VL", "scope"),
        (1, "ガイドトーン", "point.topleft.down.curvedto.point.bottomright.up"),
        (2, "アプローチ", "arrow.turn.right.up"),
        (3, "コード比較", "square.split.2x1")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            // Top bar: Sub-tab selector + Independent Audition Volume & Timing controls
            HStack(spacing: DS.Spacing.sm) {
                HStack(spacing: 3) {
                    ForEach(Self.tabItems, id: \.0) { idx, title, icon in
                        let active = state.chordChangesSubTab == idx
                        Button {
                            state.chordChangesSubTab = idx
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: icon)
                                    .font(.system(size: 10 * textScale, weight: .semibold))
                                Text(title)
                                    .font(DS.Typography.caption(textScale, weight: active ? .bold : .medium))
                            }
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

                Spacer(minLength: 4)

                // Independent Target Audition Volume (Wave C11)
                HStack(spacing: 4) {
                    Image(systemName: "speaker.wave.1.fill")
                        .font(.system(size: 10 * textScale))
                        .foregroundStyle(theme.targetGold)
                    Slider(value: $state.targetPreviewVolume, in: 0...100, step: 1)
                        .tint(theme.targetGold)
                        .frame(width: 72)
                        .help("ターゲット試聴音量（伴奏と独立）")
                }
            }

            switch state.chordChangesSubTab {
            case 0:
                targetAndVoiceLeadingTab
            case 1:
                guideToneTab
            case 2:
                approachNoteTab
            default:
                chordComparisonTab
            }
        }
    }

    // MARK: - Tab 0: Target Note + Voice Leading + Theory Explanation + Audition (C02/C03/C05/C07/C09/C11)

    private var targetAndVoiceLeadingTab: some View {
        let res = state.currentTargetResolution
        let preferFlat = state.settings.key.prefersFlats
        let cand = res.primaryCandidate

        return VStack(alignment: .leading, spacing: DS.Spacing.xs) {
            // Controls row: Target Rule (8 modes) · Timing (4 modes) · Path Display (4 modes) · Audition buttons
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DS.Spacing.sm) {
                    HStack(spacing: 4) {
                        Text("狙い")
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)
                        Picker("", selection: $state.targetSelectionRule) {
                            ForEach(TargetSelectionRule.allCases) { rule in
                                Text(rule.displayName).tag(rule)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 126)
                    }

                    HStack(spacing: 4) {
                        Text("予告")
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)
                        Picker("", selection: $state.targetTimingMode) {
                            ForEach(TargetTimingMode.allCases) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 78)
                    }

                    HStack(spacing: 4) {
                        Text("経路")
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)
                        Picker("", selection: $state.pathDisplayMode) {
                            ForEach(PathDisplayMode.allCases) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 108)
                    }

                    Divider().frame(height: 16)

                    // Independent Audition Buttons (Wave C11 — never resets backing position)
                    auditionButton("基準音", icon: "play.fill") { state.auditionReferenceNote() }
                    auditionButton("ターゲット", icon: "scope") { state.auditionTargetNote() }
                    auditionButton("移動を試聴", icon: "arrow.right") { state.auditionVoiceLeadingTransition() }

                    Divider().frame(height: 16)

                    // Wave C12: Explicit Reference Note controls (click fretboard to set, or adopt target, or reset to auto)
                    Button {
                        state.adoptCurrentTargetAsReference()
                    } label: {
                        Text("次を基準音に")
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .padding(.horizontal, 7)
                            .frame(height: 23)
                            .background(RoundedRectangle(cornerRadius: DS.Radius.xs).fill(theme.controlBackground).overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.controlBorder, lineWidth: 1)))
                            .foregroundStyle(theme.primaryText)
                    }
                    .buttonStyle(.plain)
                    .help("現在のターゲットを次の基準音として採用（指板クリックでも基準音を設定・解除可能）")

                    if state.userReferencePosition != nil {
                        Button {
                            state.userReferencePosition = nil
                        } label: {
                            Text("自動推定へ")
                                .font(DS.Typography.caption(textScale, weight: .semibold))
                                .padding(.horizontal, 7)
                                .frame(height: 23)
                                .background(RoundedRectangle(cornerRadius: DS.Radius.xs).fill(theme.accentMint.opacity(0.18)).overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.accentMint, lineWidth: 1)))
                                .foregroundStyle(theme.accentMint)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Main Callout: Gold Target Badge + Voice Leading Metrics + Dynamic Japanese Explanation (C09)
            HStack(alignment: .center, spacing: DS.Spacing.md) {
                VStack(spacing: 2) {
                    Text(cand?.targetTone.degreeLabel ?? "–")
                        .font(.system(size: 10 * textScale, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.targetGold.opacity(0.9))
                    Text(cand.map { $0.targetTone.pitchClass.displayName(preferFlat: preferFlat) } ?? "なし")
                        .font(.system(size: 28 * min(textScale, 1.15), weight: .heavy, design: .rounded))
                        .foregroundStyle(theme.targetGold)
                }
                .frame(minWidth: 74)
                .padding(.vertical, 5)
                .padding(.horizontal, 10)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.sm)
                        .fill(theme.targetGold.opacity(theme.isDark ? 0.14 : 0.12))
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.sm).stroke(theme.targetGold.opacity(0.55), lineWidth: 1.5))
                )

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: DS.Spacing.sm) {
                        Text(res.referenceSourceLabel)
                            .font(DS.Typography.mono(textScale, size: 10.5, weight: .semibold))
                            .foregroundStyle(theme.accentMint)

                        if let c = cand {
                            Text("→ \(c.targetPosition.label)")
                                .font(DS.Typography.mono(textScale, size: 11.5, weight: .bold))
                                .foregroundStyle(theme.targetGold)

                            Text("\(c.motionKind.displayName) (\(c.semitoneDelta >= 0 ? "+\(c.semitoneDelta)" : "\(c.semitoneDelta)")半音)")
                                .font(DS.Typography.caption(textScale, weight: .bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(theme.targetGold.opacity(0.18)))
                                .foregroundStyle(theme.targetGold)

                            Text("運指: 弦差\(c.stringDelta) / フレット差\(c.fretDelta)")
                                .font(DS.Typography.caption(textScale))
                                .foregroundStyle(theme.secondaryText)

                            if !res.hasInBoxCandidate {
                                Text("ポジション外")
                                    .font(.system(size: 9.5 * textScale, weight: .bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 1.5)
                                    .background(Capsule().fill(Color.orange.opacity(0.22)))
                                    .foregroundStyle(Color.orange)
                            }
                        }
                    }

                    // Dynamic Music Theory Explanation (Wave C09)
                    Text(res.explanation)
                        .font(.system(size: 13 * textScale, weight: .medium))
                        .foregroundStyle(theme.primaryText)
                        .lineLimit(2)
                }

                Spacer(minLength: 4)
            }
        }
    }

    // MARK: - Tab 1: Guide Tone Routes (C06)

    private var guideToneTab: some View {
        let routes = state.currentGuideToneRoutes
        let preferFlat = state.settings.key.prefersFlats

        return VStack(alignment: .leading, spacing: DS.Spacing.xs) {
            HStack(spacing: DS.Spacing.sm) {
                ForEach(Array(routes.enumerated()), id: \.element.id) { idx, route in
                    let active = state.selectedGuideToneRouteIndex == idx
                    Button {
                        state.selectedGuideToneRouteIndex = idx
                    } label: {
                        Text(route.name)
                            .font(DS.Typography.caption(textScale, weight: active ? .bold : .medium))
                            .padding(.horizontal, 9)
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

                Spacer()

                auditionButton("選択経路を試聴", icon: "play.fill") {
                    state.auditionSelectedGuideToneRoute()
                }
            }

            if !routes.isEmpty {
                let safeIdx = min(max(state.selectedGuideToneRouteIndex, 0), routes.count - 1)
                let route = routes[safeIdx]
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: DS.Spacing.xs) {
                        ForEach(route.steps) { step in
                            let isCurrent = step.barIndex == state.currentBarIndex
                            if let motion = step.motionFromPrevious {
                                VStack(spacing: 1) {
                                    Image(systemName: "arrow.right")
                                        .font(.system(size: 9.5 * textScale, weight: .bold))
                                    Text(motion.displayName)
                                        .font(.system(size: 8.5 * textScale, weight: .semibold))
                                }
                                .foregroundStyle(motion == .commonTone ? DS.Palette.overlayCyan : theme.targetGold)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(step.chordName) (\(step.tone.degreeLabel))")
                                    .font(.system(size: 9.5 * textScale, weight: .semibold))
                                    .foregroundStyle(isCurrent ? theme.controlSelectedForeground.opacity(0.85) : theme.secondaryText)
                                HStack(spacing: 4) {
                                    Text(step.tone.pitchClass.displayName(preferFlat: preferFlat))
                                        .font(.system(size: 15 * textScale, weight: .heavy, design: .rounded))
                                    Text(step.position.label)
                                        .font(DS.Typography.mono(textScale, size: 10, weight: .semibold))
                                }
                                .foregroundStyle(isCurrent ? theme.controlSelectedForeground : theme.primaryText)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: DS.Radius.xs)
                                    .fill(isCurrent ? theme.controlSelectedBackground : theme.elevatedBackground)
                                    .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(isCurrent ? theme.accentMint : theme.controlBorder, lineWidth: 1))
                            )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Tab 2: Approach Notes (C08)

    private var approachNoteTab: some View {
        let seq = state.currentApproachSequence

        return VStack(alignment: .leading, spacing: DS.Spacing.xs) {
            HStack(spacing: DS.Spacing.xs) {
                ForEach(ApproachPattern.allCases) { pat in
                    let active = state.approachPattern == pat
                    Button {
                        state.approachPattern = pat
                    } label: {
                        Text(pat.displayName)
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

                Spacer()

                auditionButton("アプローチ試聴", icon: "play.fill") {
                    state.auditionApproachSequence()
                }
            }

            HStack(spacing: DS.Spacing.sm) {
                ForEach(Array(seq.enumerated()), id: \.element.id) { idx, step in
                    if idx > 0 {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 11 * textScale, weight: .bold))
                            .foregroundStyle(theme.secondaryText)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Text(step.noteName)
                                .font(.system(size: 16 * textScale, weight: .heavy, design: .rounded))
                                .foregroundStyle(step.isTarget ? theme.targetGold : theme.primaryText)
                            Text(step.position.label)
                                .font(DS.Typography.mono(textScale, size: 10.5, weight: .semibold))
                                .foregroundStyle(theme.accentMint)
                        }
                        Text(step.roleLabel)
                            .font(.system(size: 9.5 * textScale, weight: .semibold))
                            .foregroundStyle(step.isOutsideScale && !step.isTarget ? Color.orange : theme.secondaryText)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                            .fill(step.isTarget ? theme.targetGold.opacity(0.14) : theme.elevatedBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: DS.Radius.xs)
                                    .stroke(
                                        step.isTarget ? theme.targetGold
                                        : (step.isOutsideScale ? Color.orange : theme.controlBorder),
                                        style: step.isOutsideScale && !step.isTarget
                                            ? StrokeStyle(lineWidth: 1.4, dash: [3, 2])
                                            : StrokeStyle(lineWidth: 1.2)
                                    )
                            )
                    )
                }
                Spacer()
            }
        }
    }

    // MARK: - Tab 3: Chord Comparison (C10)

    private var chordComparisonTab: some View {
        let cmp = state.currentChordComparison
        let preferFlat = state.settings.key.prefersFlats

        return HStack(alignment: .top, spacing: DS.Spacing.md) {
            comparisonColumn(
                title: "◆ 共通音（そのまま使える）",
                accent: DS.Palette.overlayCyan,
                tones: cmp.commonTones,
                emptyText: "共通音なし",
                preferFlat: preferFlat
            )
            comparisonColumn(
                title: "★ 新しい音（変化を出す狙い目）",
                accent: theme.targetGold,
                tones: cmp.newTones,
                emptyText: "同じコード構成音",
                preferFlat: preferFlat
            )
            comparisonColumn(
                title: "○ 現在コード固有音（\(cmp.currentChordName)）",
                accent: theme.secondaryText,
                tones: cmp.currentOnlyTones,
                emptyText: "なし",
                preferFlat: preferFlat
            )
        }
    }

    private func comparisonColumn(
        title: String,
        accent: Color,
        tones: [ChordToneInfo],
        emptyText: String,
        preferFlat: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(DS.Typography.caption(textScale, weight: .bold))
                .foregroundStyle(accent)

            if tones.isEmpty {
                Text(emptyText)
                    .font(DS.Typography.caption(textScale))
                    .foregroundStyle(theme.secondaryText)
            } else {
                HStack(spacing: 5) {
                    ForEach(tones, id: \.self) { t in
                        HStack(spacing: 3) {
                            Text(t.degreeLabel)
                                .font(DS.Typography.mono(textScale, size: 9.5, weight: .bold))
                                .foregroundStyle(accent)
                            Text(t.pitchClass.displayName(preferFlat: preferFlat))
                                .font(DS.Typography.mono(textScale, size: 12.5, weight: .heavy))
                                .foregroundStyle(theme.primaryText)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .fill(theme.elevatedBackground)
                                .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(accent.opacity(0.65), lineWidth: 1.2))
                        )
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.xs)
                .fill(theme.controlBackground.opacity(0.6))
                .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.cardBorder, lineWidth: 1))
        )
    }

    private func auditionButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 9.5 * textScale, weight: .bold))
                Text(title)
                    .font(DS.Typography.caption(textScale, weight: .bold))
            }
            .padding(.horizontal, 8)
            .frame(height: 23)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.xs)
                    .fill(theme.targetGold.opacity(theme.isDark ? 0.18 : 0.14))
                    .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.targetGold.opacity(0.55), lineWidth: 1))
            )
            .foregroundStyle(theme.targetGold)
        }
        .buttonStyle(.plain)
    }
}
