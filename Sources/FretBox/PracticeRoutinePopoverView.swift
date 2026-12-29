import FretBoxCore
import SwiftUI

/// Wave D07 / D08 / D10 Popover: Practice Menus (5/15/30 min) + Auto Difficulty + 12-Key Cycle.
/// Keeps the main screen clean via Progressive Disclosure.
struct PracticeRoutinePopoverView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Spacing.md) {
                // Section 1: Practice Menus (D10)
                HStack {
                    Image(systemName: "list.bullet.clipboard.fill")
                        .foregroundStyle(theme.accentMint)
                    Text("練習メニュー（5分 / 15分 / 30分）")
                        .font(DS.Typography.title(textScale, weight: .bold))
                    Spacer()
                }

                if let runner = state.activeRoutineRunner, !runner.isCompleted, let block = runner.currentBlock {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("実施中: \(runner.routine.name) — \(block.title)（\(String(format: "%.1f", block.durationMinutes))分）")
                            .font(DS.Typography.label(textScale, weight: .bold))
                            .foregroundStyle(theme.accentMint)
                        Text(block.focusNote)
                            .font(DS.Typography.caption(textScale))
                            .foregroundStyle(theme.secondaryText)
                        HStack(spacing: DS.Spacing.xs) {
                            Button(runner.isPaused ? "再開" : "一時停止") {
                                state.toggleRoutinePause()
                            }
                            Button("次の項目へスキップ") {
                                state.skipRoutineBlock()
                            }
                            Spacer()
                            Button("終了") {
                                state.finishRoutineEarly()
                            }
                            .foregroundStyle(DS.Palette.dangerCoral)
                        }
                        .font(DS.Typography.caption(textScale, weight: .bold))
                    }
                    .padding(DS.Spacing.sm)
                    .background(RoundedRectangle(cornerRadius: DS.Radius.xs).fill(theme.quickSelectedBackground).overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.accentMint, lineWidth: 1)))
                } else if let summary = state.lastRoutineSummary {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("お疲れさまでした！ \(summary.routineName) 完了")
                            .font(DS.Typography.label(textScale, weight: .bold))
                            .foregroundStyle(theme.targetGold)
                        Text("実施内容: \(summary.completedBlockTitles.joined(separator: " → "))")
                            .font(DS.Typography.caption(textScale))
                            .foregroundStyle(theme.secondaryText)
                        HStack {
                            Text("自己評価:")
                                .font(DS.Typography.caption(textScale, weight: .semibold))
                            ForEach(1...5, id: \.self) { star in
                                Button {
                                    state.setRoutineSelfRating(star)
                                } label: {
                                    Image(systemName: star <= summary.selfRating ? "star.fill" : "star")
                                        .foregroundStyle(theme.targetGold)
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                            Button("閉じる") { state.lastRoutineSummary = nil }
                                .font(DS.Typography.caption(textScale))
                        }
                    }
                    .padding(DS.Spacing.sm)
                    .background(RoundedRectangle(cornerRadius: DS.Radius.xs).fill(theme.targetGold.opacity(0.14)).overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.targetGold, lineWidth: 1)))
                }

                VStack(spacing: DS.Spacing.xs) {
                    ForEach(state.practiceRoutines) { routine in
                        Button {
                            state.startPracticeRoutine(routine)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(routine.name)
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
                            .padding(.horizontal, DS.Spacing.sm)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: DS.Radius.xs).fill(theme.controlBackground).overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.controlBorder, lineWidth: 1)))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider()

                // Section 2: Auto Difficulty Step (D07) & 12-Key Cycle (D08)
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
        .frame(width: 420, height: 430)
    }
}
