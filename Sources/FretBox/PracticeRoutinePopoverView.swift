import FretBoxCore
import SwiftUI

/// Wave D07 / D08 / D10 + FIX-05 / FIX-06 / FIX-07 Popover:
/// Editable Practice Menus (5/15/30 min) + Accurate Time Breakdown + Unset Self-Rating + Auto Difficulty + 12-Key Cycle.
struct PracticeRoutinePopoverView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme
    @State private var editingRoutineID: String? = nil

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Spacing.md) {
                // Header
                HStack {
                    Image(systemName: "list.bullet.clipboard.fill")
                        .foregroundStyle(theme.accentMint)
                    Text("練習メニュー（自動進行・編集対応）")
                        .font(DS.Typography.title(textScale, weight: .bold))
                    Spacer()
                    Button("初期値復元") {
                        editingRoutineID = nil
                        state.restoreDefaultRoutines()
                    }
                    .font(DS.Typography.caption(textScale, weight: .semibold))
                }

                // Active Runner Card (FIX-05: live remaining countdown + pause/skip/finish)
                if let runner = state.activeRoutineRunner, !runner.isCompleted, let block = runner.currentBlock {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("実施中: \(runner.routine.name) — \(block.title)")
                                .font(DS.Typography.label(textScale, weight: .bold))
                                .foregroundStyle(theme.accentMint)
                            Spacer()
                            Text("残り \(runner.formattedRemainingTime)")
                                .font(DS.Typography.mono(textScale, size: 12, weight: .heavy))
                                .foregroundStyle(theme.targetGold)
                        }
                        Text(block.focusNote)
                            .font(DS.Typography.caption(textScale))
                            .foregroundStyle(theme.secondaryText)
                        HStack(spacing: DS.Spacing.xs) {
                            Button(runner.isPaused ? "再開" : "一時停止") { state.toggleRoutinePause() }
                            Button("次の項目へスキップ") { state.skipRoutineBlock() }
                            Spacer()
                            Button("終了") { state.finishRoutineEarly() }
                                .foregroundStyle(DS.Palette.dangerCoral)
                        }
                        .font(DS.Typography.caption(textScale, weight: .bold))
                    }
                    .padding(DS.Spacing.sm)
                    .background(RoundedRectangle(cornerRadius: DS.Radius.xs).fill(theme.quickSelectedBackground).overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.accentMint, lineWidth: 1)))
                }

                // Post-Session Summary Card (FIX-07: Exact time breakdown + Unset self-rating)
                if let summary = state.lastRoutineSummary {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("セッション終了: \(summary.routineName)")
                            .font(DS.Typography.label(textScale, weight: .bold))
                            .foregroundStyle(theme.targetGold)

                        Text(String(
                            format: "稼働 %.1f分 / 総経過 %.1f分（演奏機会 %.1f分・LISTEN %.1f分・休憩 %.1f分・一時停止 %.1f分）",
                            summary.activeSessionSeconds / 60.0,
                            summary.totalElapsedSeconds / 60.0,
                            summary.playOpportunitySeconds / 60.0,
                            summary.listenSeconds / 60.0,
                            summary.restSeconds / 60.0,
                            summary.pausedSeconds / 60.0
                        ))
                        .font(DS.Typography.caption(textScale))
                        .foregroundStyle(theme.primaryText)

                        if !summary.completedBlockTitles.isEmpty {
                            Text("完了: \(summary.completedBlockTitles.joined(separator: " → "))")
                                .font(DS.Typography.caption(textScale))
                                .foregroundStyle(theme.secondaryText)
                        }
                        if !summary.skippedBlockTitles.isEmpty {
                            Text("スキップ: \(summary.skippedBlockTitles.joined(separator: " / "))")
                                .font(DS.Typography.caption(textScale))
                                .foregroundStyle(theme.secondaryText)
                        }

                        HStack(spacing: 6) {
                            Text("自己評価:")
                                .font(DS.Typography.caption(textScale, weight: .semibold))
                            ForEach(1...5, id: \.self) { star in
                                Button {
                                    state.setRoutineSelfRating(star)
                                } label: {
                                    Image(systemName: (summary.selfRating ?? 0) >= star ? "star.fill" : "star")
                                        .foregroundStyle(theme.targetGold)
                                }
                                .buttonStyle(.plain)
                            }
                            Text(summary.selfRating.map { "\($0)/5" } ?? "未入力")
                                .font(DS.Typography.caption(textScale, weight: .bold))
                                .foregroundStyle(summary.selfRating == nil ? theme.secondaryText : theme.targetGold)
                            if summary.selfRating != nil {
                                Button("解除") { state.setRoutineSelfRating(nil) }
                                    .font(DS.Typography.caption(textScale))
                                    .buttonStyle(.plain)
                                    .foregroundStyle(theme.secondaryText)
                            }
                            Spacer()
                            Button("閉じる") { state.lastRoutineSummary = nil }
                                .font(DS.Typography.caption(textScale))
                        }
                    }
                    .padding(DS.Spacing.sm)
                    .background(RoundedRectangle(cornerRadius: DS.Radius.xs).fill(theme.targetGold.opacity(0.14)).overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.targetGold, lineWidth: 1)))
                }

                // Routine List + Inline Editor (FIX-06)
                VStack(spacing: DS.Spacing.xs) {
                    ForEach(Array(state.practiceRoutines.enumerated()), id: \.element.id) { rIdx, routine in
                        let isEditing = editingRoutineID == routine.id
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: DS.Spacing.xs) {
                                Button {
                                    state.startPracticeRoutine(routine)
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("\(routine.name)（計 \(String(format: "%.1f", routine.totalMinutes))分）")
                                                .font(DS.Typography.label(textScale, weight: .bold))
                                                .foregroundStyle(theme.primaryText)
                                            Text(routine.blocks.map(\.title).joined(separator: " → "))
                                                .font(DS.Typography.caption(textScale))
                                                .foregroundStyle(theme.secondaryText)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        Image(systemName: "play.fill")
                                            .foregroundStyle(theme.accentMint)
                                    }
                                }
                                .buttonStyle(.plain)

                                Button(isEditing ? "完了" : "編集") {
                                    editingRoutineID = isEditing ? nil : routine.id
                                }
                                .font(DS.Typography.caption(textScale, weight: .semibold))

                                Button {
                                    state.duplicateRoutine(routineID: routine.id)
                                } label: {
                                    Image(systemName: "doc.on.doc")
                                        .font(.system(size: 11))
                                }
                                .buttonStyle(.plain)
                                .help("メニューを複製")
                            }

                            if isEditing {
                                Divider()
                                TextField("メニュー名", text: $state.practiceRoutines[rIdx].name)
                                    .textFieldStyle(.roundedBorder)
                                    .font(DS.Typography.caption(textScale))

                                ForEach(Array(state.practiceRoutines[rIdx].blocks.enumerated()), id: \.element.id) { bIdx, block in
                                    HStack(spacing: 4) {
                                        TextField("項目名", text: $state.practiceRoutines[rIdx].blocks[bIdx].title)
                                            .textFieldStyle(.roundedBorder)
                                            .frame(width: 110)

                                        Picker("", selection: $state.practiceRoutines[rIdx].blocks[bIdx].mode) {
                                            ForEach(PracticeMode.allCases) { m in Text(m.shortName).tag(m) }
                                        }
                                        .labelsHidden()
                                        .frame(width: 84)

                                        Stepper(
                                            "\(String(format: "%.1f", block.durationMinutes))分",
                                            value: $state.practiceRoutines[rIdx].blocks[bIdx].durationMinutes,
                                            in: 0.5...30.0,
                                            step: 0.5
                                        )
                                        .font(DS.Typography.caption(textScale))

                                        Button("↑") { state.moveRoutineBlock(routineID: routine.id, fromIndex: bIdx, toIndex: max(0, bIdx - 1)) }
                                            .disabled(bIdx == 0)
                                        Button("↓") { state.moveRoutineBlock(routineID: routine.id, fromIndex: bIdx, toIndex: min(routine.blocks.count - 1, bIdx + 1)) }
                                            .disabled(bIdx >= routine.blocks.count - 1)
                                        Button {
                                            state.deleteRoutineBlock(routineID: routine.id, blockID: block.id)
                                        } label: {
                                            Image(systemName: "trash").foregroundStyle(DS.Palette.dangerCoral)
                                        }
                                        .buttonStyle(.plain)
                                        .disabled(routine.blocks.count <= 1)
                                    }
                                    .font(DS.Typography.caption(textScale))
                                }

                                Button("+ 練習項目を追加") {
                                    state.addRoutineBlock(to: routine.id)
                                }
                                .font(DS.Typography.caption(textScale, weight: .bold))
                            }
                        }
                        .padding(.horizontal, DS.Spacing.sm)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: DS.Radius.xs).fill(theme.controlBackground).overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(isEditing ? theme.accentMint : theme.controlBorder, lineWidth: 1)))
                    }
                }

                Divider()

                // Auto Difficulty Step (D07) & 12-Key Cycle (D08)
                HStack {
                    Image(systemName: "arrow.up.right.circle.fill")
                        .foregroundStyle(theme.targetGold)
                    Text("自動難易度ステップ & キー循環（小節境界同期）")
                        .font(DS.Typography.label(textScale, weight: .bold))
                    Spacer()
                }

                Toggle("自動ステップを有効化", isOn: $state.autoDifficultyConfig.isEnabled)
                    .toggleStyle(.switch)
                    .font(DS.Typography.caption(textScale, weight: .semibold))

                HStack(spacing: DS.Spacing.sm) {
                    Picker("間隔", selection: $state.autoDifficultyConfig.loopsPerStep) {
                        ForEach([1, 2, 4, 8], id: \.self) { n in Text("\(n)周ごと").tag(n) }
                    }
                    Picker("BPM上昇", selection: $state.autoDifficultyConfig.bpmStep) {
                        ForEach([0, 2, 5, 10], id: \.self) { s in Text("+\(s)").tag(s) }
                    }
                    Picker("上限", selection: $state.autoDifficultyConfig.maxBPM) {
                        ForEach([100, 120, 140, 160, 200, 240], id: \.self) { m in Text("\(m)").tag(m) }
                    }
                }
                .font(DS.Typography.caption(textScale))

                HStack(spacing: DS.Spacing.md) {
                    Toggle("ヒント削減", isOn: $state.autoDifficultyConfig.reduceMemoryHint)
                    Toggle("キー循環", isOn: $state.autoDifficultyConfig.cycleKey)
                    Toggle("ポジション移動", isOn: $state.autoDifficultyConfig.shiftPosition)
                }
                .toggleStyle(.checkbox)
                .font(DS.Typography.caption(textScale))

                HStack {
                    Picker("キー循環パターン", selection: $state.autoDifficultyConfig.keyCyclePattern) {
                        ForEach(KeyCyclePattern.allCases) { pat in
                            Text(pat.displayName).tag(pat)
                        }
                    }
                    Button("今すぐ次のキーへ") {
                        state.advanceKeyCycleNow()
                    }
                    .font(DS.Typography.caption(textScale, weight: .bold))
                }
            }
            .padding(DS.Spacing.md)
        }
        .frame(width: 480, height: 480)
    }
}
