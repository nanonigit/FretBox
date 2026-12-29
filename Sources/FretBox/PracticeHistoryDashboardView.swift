import AppKit
import FretBoxCore
import SwiftUI
import UniformTypeIdentifiers

/// Wave F01 (F.2 + F.3): Local Practice History Dashboard
/// - Period filtering (Today / This Week / This Month / 7d / 30d / Custom)
/// - Summary & Mode/Scale/BPM/Hint/Rating breakdowns (strictly practice logs only — zero fabricated skill scores)
/// - Practice Calendar Heatmap with day drill-down
/// - 12-Key Coverage (Circle of Fifths + List toggle)
/// - Session list with Resume, Memo/Rating edit, Individual delete, CSV/JSON Export, Backup Restore & Confirmed Delete-All
struct PracticeHistoryDashboardView: View {
    @Bindable var state: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private enum PeriodChoice: String, CaseIterable, Identifiable {
        case today = "今日"
        case thisWeek = "今週"
        case thisMonth = "今月"
        case last7 = "過去7日"
        case last30 = "過去30日"
        case custom = "任意期間"
        var id: String { rawValue }
    }

    private enum DashboardTab: String, CaseIterable, Identifiable {
        case summary = "集計・推移"
        case calendar = "カレンダー"
        case keys12 = "12キー制覇"
        case sessions = "履歴・バックアップ"
        var id: String { rawValue }
    }

    @State private var periodChoice: PeriodChoice = .last30
    @State private var customStart: Date = Calendar.current.date(byAdding: .day, value: -14, to: Date()) ?? Date()
    @State private var customEnd: Date = Date()
    @State private var selectedTab: DashboardTab = .summary
    @State private var selectedDayKey: String? = nil
    @State private var showCircleOfFifths: Bool = true
    @State private var showDeleteAllConfirm: Bool = false
    @State private var editingMemoSessionID: UUID? = nil
    @State private var editingMemoDraft: String = ""

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }

    private var activePeriodFilter: HistoryPeriodFilter {
        switch periodChoice {
        case .today: return .today
        case .thisWeek: return .thisWeek
        case .thisMonth: return .thisMonth
        case .last7: return .last7Days
        case .last30: return .last30Days
        case .custom: return .custom(start: customStart, end: customEnd)
        }
    }

    private var filteredSessions: [PracticeSessionRecord] {
        PracticeHistoryAnalytics.filter(sessions: state.practiceHistory, period: activePeriodFilter)
    }

    private var stats: PracticeHistorySummaryStats {
        PracticeHistoryAnalytics.summarize(sessions: filteredSessions)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Image(systemName: "chart.bar.doc.horizontal")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(theme.accentMint)
                VStack(alignment: .leading, spacing: 1) {
                    Text("練習履歴・成長ログ（ローカル保存）")
                        .font(.system(size: 16, weight: .bold))
                    Text("練習時間・キー・モード・BPMの実績ログのみを記録します（演奏正答率等の自動推定は行いません）")
                        .font(.system(size: 10.5))
                        .foregroundStyle(theme.secondaryText)
                }
                Spacer()
                Button("閉じる (Esc)") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }

            // F4-01 / F4-02: Explicit Error Banner (zero silent data loss, Retry + Generational Backup Restore)
            if let err = state.historyStoreError {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(DS.Palette.dangerCoral)
                    Text(err)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(DS.Palette.dangerCoral)
                    Spacer()
                    Button("再読込") { state.reloadPracticeHistoryChecked() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("バックアップ復元") { state.restoreLatestGenerationalBackup() }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 6).fill(DS.Palette.dangerCoral.opacity(0.14)))
            }

            // Period & Tab Bar
            HStack(spacing: 8) {
                Picker("", selection: $periodChoice) {
                    ForEach(PeriodChoice.allCases) { p in Text(p.rawValue).tag(p) }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 420)

                if periodChoice == .custom {
                    DatePicker("", selection: $customStart, displayedComponents: .date).labelsHidden()
                    Text("〜")
                    DatePicker("", selection: $customEnd, displayedComponents: .date).labelsHidden()
                }

                Spacer()

                Picker("", selection: $selectedTab) {
                    ForEach(DashboardTab.allCases) { t in Text(t.rawValue).tag(t) }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 360)
            }

            // Top KPI Strip
            HStack(spacing: 10) {
                kpiCard(title: "稼働練習時間", value: String(format: "%.1f 分", stats.totalActiveSeconds / 60.0), accent: theme.accentMint)
                kpiCard(title: "練習日数", value: "\(stats.practiceDayCount) 日", accent: theme.primaryText)
                kpiCard(title: "セッション回数", value: "\(stats.sessionCount) 回", accent: theme.primaryText)
                let practicedKeys = stats.keyCoverage.filter(\.isPracticed).count
                kpiCard(title: "12キー制覇", value: "\(practicedKeys) / 12", accent: theme.targetGold)
            }

            Divider()

            // Main Tab Content
            Group {
                switch selectedTab {
                case .summary:
                    summaryTabContent
                case .calendar:
                    calendarTabContent
                case .keys12:
                    keys12TabContent
                case .sessions:
                    sessionsAndBackupTabContent
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(18)
        .frame(width: 920, height: 640)
        .background(theme.windowBackground)
        .alert("すべての練習履歴を削除しますか？", isPresented: $showDeleteAllConfirm) {
            Button("キャンセル", role: .cancel) {}
            Button("全件削除", role: .destructive) {
                state.deleteAllHistorySessions()
            }
        } message: {
            Text("保存されている \(state.practiceHistory.count) 件の練習履歴を削除します。事前にJSONバックアップを取ることをおすすめします。")
        }
    }

    private func kpiCard(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(theme.secondaryText)
            Text(value)
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundStyle(accent)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(theme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.cardBorder, lineWidth: 1))
        )
    }

    // MARK: - Tab 1: Summary & Trends

    private var summaryTabContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 14) {
                    // By Practice Mode
                    VStack(alignment: .leading, spacing: 8) {
                        Text("練習モード別時間")
                            .font(.system(size: 12.5, weight: .bold))
                        let maxMode = max(stats.secondsByMode.values.max() ?? 1, 1)
                        ForEach(PracticeMode.allCases) { mode in
                            let sec = stats.secondsByMode[mode, default: 0]
                            HStack(spacing: 8) {
                                Text(mode.displayName)
                                    .font(.system(size: 11))
                                    .frame(width: 110, alignment: .leading)
                                GeometryReader { g in
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(theme.accentMint.opacity(sec > 0 ? 0.85 : 0.15))
                                        .frame(width: max(4, g.size.width * CGFloat(sec / maxMode)))
                                }
                                .frame(height: 10)
                                Text(String(format: "%.1f分", sec / 60.0))
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .foregroundStyle(theme.secondaryText)
                                    .frame(width: 48, alignment: .trailing)
                            }
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(theme.cardBackground))

                    // By Scale (Top 6)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("スケール別練習量（上位）")
                            .font(.system(size: 12.5, weight: .bold))
                        let topScales = stats.secondsByScale.sorted { $0.value > $1.value }.prefix(6)
                        if topScales.isEmpty {
                            Text("この期間の記録がありません")
                                .font(.system(size: 11))
                                .foregroundStyle(theme.secondaryText)
                        } else {
                            let maxScale = max(topScales.first?.value ?? 1, 1)
                            ForEach(Array(topScales), id: \.key) { scale, sec in
                                HStack(spacing: 8) {
                                    Text(scale.shortName)
                                        .font(.system(size: 11))
                                        .frame(width: 110, alignment: .leading)
                                    GeometryReader { g in
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(theme.targetGold.opacity(0.85))
                                            .frame(width: max(4, g.size.width * CGFloat(sec / maxScale)))
                                    }
                                    .frame(height: 10)
                                    Text(String(format: "%.1f分", sec / 60.0))
                                        .font(.system(size: 10.5, design: .monospaced))
                                        .foregroundStyle(theme.secondaryText)
                                        .frame(width: 48, alignment: .trailing)
                                }
                            }
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(theme.cardBackground))
                }

                // BPM / Hint / Self-Rating Trends
                HStack(spacing: 12) {
                    trendStrip(title: "BPM推移（直近）", points: stats.bpmTrend.suffix(12).map(\.value), maxVal: 300, unit: "BPM", color: theme.accentMint)
                    trendStrip(title: "ヒントLv推移", points: stats.hintTrend.suffix(12).map(\.value), maxVal: 5, unit: "Lv", color: Color.cyan)
                    trendStrip(title: "自己評価推移（入力分のみ）", points: stats.ratingTrend.suffix(12).map(\.value), maxVal: 5, unit: "★", color: theme.targetGold)
                }
            }
        }
    }

    private func trendStrip(title: String, points: [Int], maxVal: Int, unit: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 11.5, weight: .bold))
                Spacer()
                if let last = points.last {
                    Text("\(last) \(unit)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(color)
                }
            }
            if points.isEmpty {
                Text("データなし").font(.system(size: 10.5)).foregroundStyle(theme.secondaryText)
                    .frame(height: 44)
            } else {
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(Array(points.enumerated()), id: \.offset) { _, val in
                        let frac = min(max(Double(val) / Double(max(maxVal, 1)), 0.1), 1.0)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(color.opacity(0.85))
                            .frame(maxWidth: .infinity)
                            .frame(height: CGFloat(frac * 44.0))
                    }
                }
                .frame(height: 44, alignment: .bottom)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8).fill(theme.cardBackground))
    }

    // MARK: - Tab 2: Calendar Heatmap

    private var calendarTabContent: some View {
        let buckets = PracticeHistoryAnalytics.dailyBuckets(sessions: state.practiceHistory, days: 35)
        let maxSec = max(buckets.map(\.totalActiveSeconds).max() ?? 1, 60)
        let selectedBucket = buckets.first { $0.id == selectedDayKey } ?? buckets.last

        return HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text("直近35日 練習ヒートマップ（日付をクリックで詳細表示）")
                    .font(.system(size: 12, weight: .bold))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(buckets) { b in
                        let intensity = b.totalActiveSeconds > 0 ? min(max(b.totalActiveSeconds / maxSec, 0.2), 1.0) : 0.0
                        let isSel = selectedBucket?.id == b.id
                        Button {
                            selectedDayKey = b.id
                        } label: {
                            VStack(spacing: 2) {
                                Text(String(b.id.suffix(2)))
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                Text(b.totalActiveSeconds > 0 ? String(format: "%.0fm", b.totalActiveSeconds / 60.0) : "—")
                                    .font(.system(size: 9, design: .monospaced))
                                    .foregroundStyle(b.totalActiveSeconds > 0 ? theme.primaryText : theme.secondaryText)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(intensity > 0 ? theme.accentMint.opacity(0.18 + intensity * 0.55) : theme.cardBackground)
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(isSel ? theme.targetGold : theme.cardBorder, lineWidth: isSel ? 2 : 1))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(width: 440)

            VStack(alignment: .leading, spacing: 8) {
                Text("選択日: \(selectedBucket?.id ?? "—")（\(selectedBucket?.sessionCount ?? 0)件）")
                    .font(.system(size: 12.5, weight: .bold))
                if let list = selectedBucket?.sessions, !list.isEmpty {
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(list) { s in
                                sessionRowCard(s)
                            }
                        }
                    }
                } else {
                    Text("この日の練習記録はありません。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(theme.secondaryText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Tab 3: 12-Key Coverage (Circle of Fifths + List Toggle)

    private var keys12TabContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("全12キー 練習カバレッジ")
                    .font(.system(size: 13, weight: .bold))
                Spacer()
                Picker("", selection: $showCircleOfFifths) {
                    Text("五度圏表示").tag(true)
                    Text("一覧表示").tag(false)
                }
                .pickerStyle(.segmented)
                .frame(width: 200)
            }

            if showCircleOfFifths {
                GeometryReader { geo in
                    let cx = geo.size.width / 2
                    let cy = geo.size.height / 2
                    let radius = min(cx, cy) - 46
                    let maxSec = max(stats.keyCoverage.map(\.totalActiveSeconds).max() ?? 1, 60)

                    ZStack {
                        Circle()
                            .stroke(theme.cardBorder, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                            .frame(width: radius * 2, height: radius * 2)
                            .position(x: cx, y: cy)

                        VStack(spacing: 2) {
                            Text("五度圏")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.secondaryText)
                            Text("\(stats.keyCoverage.filter(\.isPracticed).count) / 12 キー")
                                .font(.system(size: 18, weight: .heavy, design: .rounded))
                                .foregroundStyle(theme.accentMint)
                        }
                        .position(x: cx, y: cy)

                        ForEach(Array(stats.keyCoverage.enumerated()), id: \.element.id) { idx, entry in
                            let angle = (Double(idx) / 12.0) * 2.0 * Double.pi - Double.pi / 2.0
                            let x = cx + cos(angle) * radius
                            let y = cy + sin(angle) * radius
                            let fillOpacity = entry.isPracticed ? (0.22 + 0.58 * min(entry.totalActiveSeconds / maxSec, 1.0)) : 0.0
                            VStack(spacing: 1) {
                                Text(entry.key.displayName(preferFlat: entry.key.prefersFlats))
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundStyle(entry.isPracticed ? theme.primaryText : theme.secondaryText)
                                Text(entry.isPracticed ? String(format: "%.0fm (%d)", entry.totalActiveSeconds / 60.0, entry.sessionCount) : "未練習")
                                    .font(.system(size: 9, design: .monospaced))
                                    .foregroundStyle(entry.isPracticed ? theme.accentMint : theme.secondaryText.opacity(0.75))
                            }
                            .frame(width: 64, height: 48)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(entry.isPracticed ? theme.accentMint.opacity(fillOpacity) : theme.cardBackground)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(entry.isPracticed ? theme.accentMint : theme.cardBorder, lineWidth: entry.isPracticed ? 1.8 : 1))
                            )
                            .position(x: x, y: y)
                        }
                    }
                }
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(stats.keyCoverage) { entry in
                            HStack {
                                Text(entry.key.displayName(preferFlat: entry.key.prefersFlats))
                                    .font(.system(size: 15, weight: .black, design: .rounded))
                                    .frame(width: 34)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.isPracticed ? String(format: "%.1f分 ・ %d回", entry.totalActiveSeconds / 60.0, entry.sessionCount) : "未練習")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(entry.isPracticed ? theme.accentMint : theme.secondaryText)
                                    if let last = entry.lastPracticedAt {
                                        Text("最終: \(PracticeHistoryAnalytics.dayKey(for: last))")
                                            .font(.system(size: 9.5, design: .monospaced))
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                }
                                Spacer()
                            }
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: 7)
                                    .fill(theme.cardBackground)
                                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(entry.isPracticed ? theme.accentMint.opacity(0.6) : theme.cardBorder, lineWidth: 1))
                            )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Tab 4: Sessions List & Backup/Export

    private var sessionsAndBackupTabContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Button("CSVエクスポート") { exportCSVPanel() }
                    .buttonStyle(.bordered)
                Button("JSONバックアップ保存") { exportJSONPanel() }
                    .buttonStyle(.bordered)
                Button("バックアップから復元") { importJSONPanel() }
                    .buttonStyle(.bordered)
                Spacer()
                Button("全履歴を削除", role: .destructive) {
                    showDeleteAllConfirm = true
                }
                .disabled(state.practiceHistory.isEmpty)
            }
            .controlSize(.small)

            if filteredSessions.isEmpty {
                VStack(spacing: 8) {
                    Text("この期間の練習履歴はまだありません。")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.secondaryText)
                    Text("練習メニューを完了または途中終了すると自動的にローカル保存されます。")
                        .font(.system(size: 11))
                        .foregroundStyle(theme.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(filteredSessions) { s in
                            sessionRowCard(s)
                        }
                    }
                }
            }
        }
    }

    private func sessionRowCard(_ s: PracticeSessionRecord) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(PracticeHistoryAnalytics.dayKey(for: s.startedAt))
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(theme.accentMint)
                        Text("\(s.instrument.displayName) • \(s.practiceMode.displayName)")
                            .font(.system(size: 12, weight: .bold))
                        Text("Key \(s.key.displayName(preferFlat: s.key.prefersFlats)) \(s.scale.shortName)")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(theme.targetGold)
                        Text(s.completionStatus.displayName)
                            .font(.system(size: 9.5, weight: .semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(theme.elevatedBackground))
                    }
                    Text(String(format: "稼働 %.1f分 / 総経過 %.1f分 • %d→%d BPM • %@",
                                s.activeSessionSeconds / 60.0,
                                s.totalElapsedSeconds / 60.0,
                                s.startBPM, s.endBPM,
                                s.positionDescription))
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(theme.secondaryText)
                }
                Spacer()
                Button("この条件で再開") {
                    state.resumePracticeFromHistory(s)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button(role: .destructive) {
                    state.deleteHistorySession(id: s.id)
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            // F4-03: Inline Self-Rating (set/change/clear to nil) & Memo Editor persisted directly to JSON
            HStack(spacing: 8) {
                Text("自己評価:")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(theme.secondaryText)
                ForEach(1...5, id: \.self) { star in
                    Button {
                        let nextVal: Int? = (s.selfRating == star) ? nil : star
                        state.updateHistorySessionRating(id: s.id, rating: nextVal)
                    } label: {
                        Image(systemName: (s.selfRating ?? 0) >= star ? "star.fill" : "star")
                            .font(.system(size: 11))
                            .foregroundStyle(theme.targetGold)
                    }
                    .buttonStyle(.plain)
                }
                Text(s.selfRating.map { "\($0)/5" } ?? "未入力")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(s.selfRating == nil ? theme.secondaryText : theme.targetGold)

                Divider().frame(height: 12)

                if editingMemoSessionID == s.id {
                    TextField("メモを入力…", text: $editingMemoDraft)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 11))
                    Button("保存") {
                        state.updateHistorySessionMemo(id: s.id, memo: editingMemoDraft)
                        editingMemoSessionID = nil
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.mini)
                    Button("削除") {
                        state.updateHistorySessionMemo(id: s.id, memo: nil)
                        editingMemoSessionID = nil
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                } else {
                    Text(s.memo ?? "メモなし")
                        .font(.system(size: 10.5))
                        .foregroundStyle(s.memo == nil ? theme.secondaryText.opacity(0.7) : theme.primaryText)
                        .lineLimit(1)
                    Spacer()
                    Button(s.memo == nil ? "メモ追加" : "メモ編集") {
                        editingMemoDraft = s.memo ?? ""
                        editingMemoSessionID = s.id
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(theme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.cardBorder, lineWidth: 1))
        )
    }

    // MARK: - Native macOS Export / Import Panels

    private func exportCSVPanel() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "FretBox_History.csv"
        if panel.runModal() == .OK, let url = panel.url {
            let csv = state.historyStore.exportCSV()
            try? csv.write(to: url, atomically: true, encoding: .utf8)
            state.showToast("CSVを書き出しました: \(url.lastPathComponent)")
        }
    }

    private func exportJSONPanel() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "FretBox_History_Backup.json"
        if panel.runModal() == .OK, let url = panel.url, let data = try? state.historyStore.exportJSON() {
            try? data.write(to: url, options: .atomic)
            state.showToast("JSONバックアップを保存しました")
        }
    }

    private func importJSONPanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url, let data = try? Data(contentsOf: url) {
            if let restored = try? state.historyStore.importBackupJSON(data, merge: true) {
                state.practiceHistory = restored
                state.showToast("バックアップから履歴を復元しました（計\(restored.count)件）")
            } else {
                state.showToast("バックアップファイルの読み込みに失敗しました")
            }
        }
    }
}
