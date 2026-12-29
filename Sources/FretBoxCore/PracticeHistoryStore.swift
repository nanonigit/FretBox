import Foundation

// MARK: - Wave F01 / F.4: Local Practice History Data Model, Crash-Safe Persistence, Segment Analytics & Export
// Strictly tracks practice logs ONLY — never fabricates accuracy %, mistouch counts, notes played, or skill ratings.

public enum SessionCompletionStatus: String, Codable, Equatable, Sendable, CaseIterable {
    case completed
    case endedEarly
    case recoveredFromCrash

    public var displayName: String {
        switch self {
        case .completed: return "完了"
        case .endedEarly: return "途中終了"
        case .recoveredFromCrash: return "異常終了から復旧"
        }
    }
}

/// F4-04: Segment-level practice record so multi-mode / multi-key sessions aggregate accurately per segment.
public struct PracticeSegment: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var startedAt: Date
    public var endedAt: Date
    public var activeSeconds: Double
    public var instrument: Instrument
    public var practiceMode: PracticeMode
    public var key: PitchClass
    public var scale: ScaleType
    public var progression: ProgressionType
    public var bpm: Int
    public var positionDescription: String
    public var hintLevel: MemoryHintLevel
    public var targetRule: TargetSelectionRule

    public init(
        id: UUID = UUID(),
        startedAt: Date,
        endedAt: Date,
        activeSeconds: Double,
        instrument: Instrument,
        practiceMode: PracticeMode,
        key: PitchClass,
        scale: ScaleType,
        progression: ProgressionType,
        bpm: Int,
        positionDescription: String,
        hintLevel: MemoryHintLevel,
        targetRule: TargetSelectionRule
    ) {
        self.id = id
        self.startedAt = startedAt
        self.endedAt = max(endedAt, startedAt)
        self.activeSeconds = max(0, activeSeconds)
        self.instrument = instrument
        self.practiceMode = practiceMode
        self.key = key
        self.scale = scale
        self.progression = progression
        self.bpm = bpm
        self.positionDescription = positionDescription
        self.hintLevel = hintLevel
        self.targetRule = targetRule
    }
}

/// F4-06: Structured snapshot enabling exact 13-parameter restoration from history without parsing display text.
public struct PracticeResumeSnapshot: Codable, Equatable, Sendable {
    public var positionBoxes: [PositionBox]
    public var selectedBoxIndex: Int? // nil = allPositions, -1 = allBoxes, 0..N = specific box index
    public var loopBarLower: Int?
    public var loopBarUpper: Int?
    public var activeConstraints: [ImprovConstraint]
    public var callAndResponseConfig: CallAndResponseConfig

    public var loopBarRange: ClosedRange<Int>? {
        guard let lo = loopBarLower, let hi = loopBarUpper, lo <= hi else { return nil }
        return lo...hi
    }

    public init(
        positionBoxes: [PositionBox] = [],
        selectedBoxIndex: Int? = nil,
        loopBarRange: ClosedRange<Int>? = nil,
        activeConstraints: [ImprovConstraint] = [],
        callAndResponseConfig: CallAndResponseConfig = CallAndResponseConfig()
    ) {
        self.positionBoxes = positionBoxes
        self.selectedBoxIndex = selectedBoxIndex
        self.loopBarLower = loopBarRange?.lowerBound
        self.loopBarUpper = loopBarRange?.upperBound
        self.activeConstraints = activeConstraints
        self.callAndResponseConfig = callAndResponseConfig
    }
}

public struct PracticeSessionRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var startedAt: Date
    public var endedAt: Date
    public var timeZoneIdentifier: String
    public var instrument: Instrument
    public var practiceMode: PracticeMode
    public var routineName: String?
    public var key: PitchClass
    public var scale: ScaleType
    public var progression: ProgressionType
    public var startBPM: Int
    public var endBPM: Int
    public var positionDescription: String
    public var targetRule: TargetSelectionRule
    public var hintLevel: MemoryHintLevel
    public var taskTitle: String
    public var loopCount: Int
    public var totalElapsedSeconds: Double
    public var activeSessionSeconds: Double
    public var listenSeconds: Double
    public var playOpportunitySeconds: Double
    public var restSeconds: Double
    public var countInSeconds: Double
    public var pausedSeconds: Double
    public var selfRating: Int? // nil = 未入力 (never auto-populated)
    public var memo: String?
    public var completionStatus: SessionCompletionStatus
    // F4-04 & F4-06 (optional for seamless backward compatibility with v1 records; never fabricated for old logs)
    public var segments: [PracticeSegment]?
    public var resumeSnapshot: PracticeResumeSnapshot?

    public init(
        id: UUID = UUID(),
        startedAt: Date,
        endedAt: Date,
        timeZoneIdentifier: String = TimeZone.current.identifier,
        instrument: Instrument,
        practiceMode: PracticeMode,
        routineName: String? = nil,
        key: PitchClass,
        scale: ScaleType,
        progression: ProgressionType,
        startBPM: Int,
        endBPM: Int,
        positionDescription: String,
        targetRule: TargetSelectionRule,
        hintLevel: MemoryHintLevel,
        taskTitle: String,
        loopCount: Int = 0,
        totalElapsedSeconds: Double,
        activeSessionSeconds: Double,
        listenSeconds: Double = 0,
        playOpportunitySeconds: Double = 0,
        restSeconds: Double = 0,
        countInSeconds: Double = 0,
        pausedSeconds: Double = 0,
        selfRating: Int? = nil,
        memo: String? = nil,
        completionStatus: SessionCompletionStatus = .completed,
        segments: [PracticeSegment]? = nil,
        resumeSnapshot: PracticeResumeSnapshot? = nil
    ) {
        self.id = id
        self.startedAt = startedAt
        self.endedAt = max(endedAt, startedAt)
        self.timeZoneIdentifier = timeZoneIdentifier
        self.instrument = instrument
        self.practiceMode = practiceMode
        self.routineName = routineName
        self.key = key
        self.scale = scale
        self.progression = progression
        self.startBPM = startBPM
        self.endBPM = endBPM
        self.positionDescription = positionDescription
        self.targetRule = targetRule
        self.hintLevel = hintLevel
        self.taskTitle = taskTitle
        self.loopCount = max(0, loopCount)
        self.totalElapsedSeconds = max(0, totalElapsedSeconds)
        self.activeSessionSeconds = max(0, activeSessionSeconds)
        self.listenSeconds = max(0, listenSeconds)
        self.playOpportunitySeconds = max(0, playOpportunitySeconds)
        self.restSeconds = max(0, restSeconds)
        self.countInSeconds = max(0, countInSeconds)
        self.pausedSeconds = max(0, pausedSeconds)
        self.selfRating = selfRating.map { min(max($0, 1), 5) }
        self.memo = memo
        self.completionStatus = completionStatus
        self.segments = segments
        self.resumeSnapshot = resumeSnapshot
    }
}

public struct PracticeHistoryEnvelope: Codable, Equatable, Sendable {
    public static let currentSchemaVersion: Int = 2
    public var schemaVersion: Int
    public var exportedAt: Date
    public var sessions: [PracticeSessionRecord]

    public init(schemaVersion: Int = currentSchemaVersion, exportedAt: Date = Date(), sessions: [PracticeSessionRecord]) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.sessions = sessions
    }
}

// MARK: - F4-01 & F4-02: Explicit Load States & Error Handling (Zero Silent Data Loss)

public enum HistoryLoadResult: Equatable, Sendable {
    case firstLaunchMissingFile
    case validEmpty
    case valid([PracticeSessionRecord])
    case readFailed(String)
    case corruptedJSON(String)
    case unsupportedSchema(Int)
    case migrationFailed(String)

    public var sessions: [PracticeSessionRecord]? {
        switch self {
        case .firstLaunchMissingFile, .validEmpty: return []
        case .valid(let list): return list
        case .readFailed, .corruptedJSON, .unsupportedSchema, .migrationFailed: return nil
        }
    }

    public var errorMessage: String? {
        switch self {
        case .firstLaunchMissingFile, .validEmpty, .valid: return nil
        case .readFailed(let msg): return "履歴ファイルの読み込みに失敗しました: \(msg)"
        case .corruptedJSON(let msg): return "履歴JSONが破損しています（既存ファイルは保護されました）: \(msg)"
        case .unsupportedSchema(let v): return "非対応の履歴スキーマバージョン(v\(v))です（上書きを防止しました）"
        case .migrationFailed(let msg): return "履歴マイグレーションに失敗しました: \(msg)"
        }
    }
}

public enum HistoryStoreError: LocalizedError, Equatable, Sendable {
    case readFailed(String)
    case corruptedJSON(String)
    case unsupportedSchema(Int)
    case migrationFailed(String)
    case writeFailed(String)
    case verificationFailed(String)
    case invalidBackup(String)

    public var errorDescription: String? {
        switch self {
        case .readFailed(let m): return "履歴読み込みエラー: \(m)"
        case .corruptedJSON(let m): return "履歴JSON破損: \(m)"
        case .unsupportedSchema(let v): return "非対応スキーマバージョン v\(v)"
        case .migrationFailed(let m): return "マイグレーション失敗: \(m)"
        case .writeFailed(let m): return "履歴保存エラー: \(m)"
        case .verificationFailed(let m): return "保存後照合エラー: \(m)"
        case .invalidBackup(let m): return "バックアップファイル不正: \(m)"
        }
    }
}

// MARK: - Crash-Safe Atomic Local Store (F4-01 / F4-02 / F4-07 / F4-11)

public final class PracticeHistoryStore: @unchecked Sendable {
    public let directoryURL: URL
    public var historyFileURL: URL { directoryURL.appendingPathComponent("practice_history.json") }
    public var checkpointFileURL: URL { directoryURL.appendingPathComponent("active_session_checkpoint.json") }
    public var backupDirectoryURL: URL { directoryURL.appendingPathComponent("backups", isDirectory: true) }

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    public init(directoryURL: URL? = nil) {
        if let custom = directoryURL {
            self.directoryURL = custom
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.directoryURL = appSupport.appendingPathComponent("FretBox/history", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: self.directoryURL, withIntermediateDirectories: true)
    }

    public var hasCheckpointFile: Bool {
        FileManager.default.fileExists(atPath: checkpointFileURL.path)
    }

    /// F4-01: Explicitly distinguishes all 7 load states and NEVER masks read/decode/schema errors as empty history.
    public func loadSessionsChecked() -> HistoryLoadResult {
        guard FileManager.default.fileExists(atPath: historyFileURL.path) else {
            return .firstLaunchMissingFile
        }
        let data: Data
        do {
            data = try Data(contentsOf: historyFileURL)
        } catch {
            return .readFailed(error.localizedDescription)
        }
        return decodeHistoryData(data)
    }

    private func decodeHistoryData(_ data: Data) -> HistoryLoadResult {
        guard !data.isEmpty else {
            return .corruptedJSON("空ファイル（0バイト）")
        }
        // Inspect raw JSON root first to distinguish unsupported schema vs corrupted JSON
        guard let rawObj = try? JSONSerialization.jsonObject(with: data) else {
            return .corruptedJSON("JSON構文エラーまたは途中切断")
        }

        if let dict = rawObj as? [String: Any] {
            guard let version = dict["schemaVersion"] as? Int else {
                return .migrationFailed("schemaVersion フィールド欠落")
            }
            if version > PracticeHistoryEnvelope.currentSchemaVersion {
                return .unsupportedSchema(version)
            }
            if version < 1 {
                return .migrationFailed("不正なスキーマバージョン v\(version)")
            }
            do {
                let env = try decoder.decode(PracticeHistoryEnvelope.self, from: data)
                let sorted = env.sessions.sorted { $0.startedAt > $1.startedAt }
                return sorted.isEmpty ? .validEmpty : .valid(sorted)
            } catch {
                return .corruptedJSON(error.localizedDescription)
            }
        }

        // Legacy bare array migration (v0 -> v2)
        if rawObj is [Any] {
            do {
                let legacy = try decoder.decode([PracticeSessionRecord].self, from: data)
                let sorted = legacy.sorted { $0.startedAt > $1.startedAt }
                return sorted.isEmpty ? .validEmpty : .valid(sorted)
            } catch {
                return .migrationFailed(error.localizedDescription)
            }
        }

        return .corruptedJSON("未知のJSONルート構造")
    }

    /// Convenience non-throwing accessor (UI should always inspect `loadSessionsChecked()` to show errors).
    public func loadSessions() -> [PracticeSessionRecord] {
        loadSessionsChecked().sessions ?? []
    }

    private func loadWritableSessionsOrThrow() throws -> [PracticeSessionRecord] {
        switch loadSessionsChecked() {
        case .firstLaunchMissingFile, .validEmpty:
            return []
        case .valid(let list):
            return list
        case .readFailed(let m):
            throw HistoryStoreError.readFailed(m)
        case .corruptedJSON(let m):
            throw HistoryStoreError.corruptedJSON(m)
        case .unsupportedSchema(let v):
            throw HistoryStoreError.unsupportedSchema(v)
        case .migrationFailed(let m):
            throw HistoryStoreError.migrationFailed(m)
        }
    }

    /// F4-01: Creates generational backup of valid existing history before overwriting (retains latest 5).
    private func createGenerationalBackupIfValid() {
        guard FileManager.default.fileExists(atPath: historyFileURL.path),
              case .valid = loadSessionsChecked() else { return }
        try? FileManager.default.createDirectory(at: backupDirectoryURL, withIntermediateDirectories: true)
        let ts = Int(Date().timeIntervalSince1970 * 1000)
        let bakURL = backupDirectoryURL.appendingPathComponent("practice_history_\(ts).bak.json")
        try? FileManager.default.copyItem(at: historyFileURL, to: bakURL)

        // Trim older backups beyond 5 generations
        let backups = listGenerationalBackups()
        if backups.count > 5 {
            for old in backups.dropFirst(5) {
                try? FileManager.default.removeItem(at: old)
            }
        }
    }

    public func listGenerationalBackups() -> [URL] {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: backupDirectoryURL,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        return urls
            .filter { $0.pathExtension == "json" }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    /// Idempotent save: refuses to overwrite unreadable/corrupted/unsupported files (F4-01).
    @discardableResult
    public func saveOrUpdate(_ session: PracticeSessionRecord) throws -> [PracticeSessionRecord] {
        var all = try loadWritableSessionsOrThrow()
        if let idx = all.firstIndex(where: { $0.id == session.id }) {
            all[idx] = session
        } else {
            all.append(session)
        }
        all.sort { $0.startedAt > $1.startedAt }
        try writeAll(all)
        return all
    }

    /// F4-02: Strict 5-step checkpoint commit protocol:
    /// 1. Validate -> 2. Atomic Persist -> 3. Reload & Verify Match -> 4. Confirm -> 5. Delete Checkpoint.
    /// If ANY step fails, checkpoint is PRESERVED and error is thrown (zero silent swallowing).
    @discardableResult
    public func finalizeWithCheckpointVerification(_ session: PracticeSessionRecord) throws -> [PracticeSessionRecord] {
        // Step 1: Validate
        guard session.activeSessionSeconds >= 0, session.totalElapsedSeconds >= 0 else {
            throw HistoryStoreError.verificationFailed("負の練習時間は保存できません")
        }
        // Step 2: Persist atomically (refuses to overwrite corrupt/unsupported store)
        let savedList = try saveOrUpdate(session)
        // Step 3: Reload from disk and verify saved record matches
        let reloadedResult = loadSessionsChecked()
        guard let reloaded = reloadedResult.sessions,
              let matched = reloaded.first(where: { $0.id == session.id }),
              matched.id == session.id,
              abs(matched.activeSessionSeconds - session.activeSessionSeconds) < 0.01,
              matched.selfRating == session.selfRating,
              matched.memo == session.memo,
              matched.completionStatus == session.completionStatus else {
            throw HistoryStoreError.verificationFailed("再読込後のレコード照合に失敗しました（チェックポイントを保持）")
        }
        // Step 4 & 5: Confirmed -> safely delete checkpoint
        clearCheckpoint()
        return savedList
    }

    /// Periodic checkpoint write during an active session (crash recovery).
    public func saveCheckpoint(_ session: PracticeSessionRecord) throws {
        do {
            try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
            let data = try encoder.encode(session)
            try data.write(to: checkpointFileURL, options: .atomic)
        } catch {
            throw HistoryStoreError.writeFailed(error.localizedDescription)
        }
    }

    public func clearCheckpoint() {
        try? FileManager.default.removeItem(at: checkpointFileURL)
    }

    /// F4-02: Throwing checkpoint recovery — NEVER deletes checkpoint if persistence fails!
    @discardableResult
    public func recoverCheckpointIfNeededChecked() throws -> PracticeSessionRecord? {
        guard FileManager.default.fileExists(atPath: checkpointFileURL.path) else {
            return nil
        }
        let data: Data
        do {
            data = try Data(contentsOf: checkpointFileURL)
        } catch {
            throw HistoryStoreError.readFailed("チェックポイント読込失敗: \(error.localizedDescription)")
        }
        var recovered: PracticeSessionRecord
        do {
            recovered = try decoder.decode(PracticeSessionRecord.self, from: data)
        } catch {
            throw HistoryStoreError.corruptedJSON("チェックポイント破損: \(error.localizedDescription)")
        }
        recovered.completionStatus = .recoveredFromCrash
        _ = try finalizeWithCheckpointVerification(recovered)
        return recovered
    }

    /// Convenience wrapper kept for backward compatibility (prefer `recoverCheckpointIfNeededChecked()`).
    @discardableResult
    public func recoverCheckpointIfNeeded() -> PracticeSessionRecord? {
        try? recoverCheckpointIfNeededChecked()
    }

    @discardableResult
    public func deleteSession(id: UUID) throws -> [PracticeSessionRecord] {
        var all = try loadWritableSessionsOrThrow()
        all.removeAll { $0.id == id }
        try writeAll(all)
        return all
    }

    public func deleteAllSessions() throws {
        createGenerationalBackupIfValid()
        try writeAll([])
        clearCheckpoint()
    }

    // MARK: - Backup, Restore & Export (CSV / JSON) (F4-07)

    public func exportJSON() throws -> Data {
        let sessions = try loadWritableSessionsOrThrow()
        let env = PracticeHistoryEnvelope(sessions: sessions)
        return try encoder.encode(env)
    }

    /// F4-07: Rollback-safe restore. Validates incoming JSON BEFORE touching existing disk data.
    @discardableResult
    public func importBackupJSON(_ data: Data, merge: Bool = true) throws -> [PracticeSessionRecord] {
        let decoded = decodeHistoryData(data)
        guard let incoming = decoded.sessions else {
            throw HistoryStoreError.invalidBackup(decoded.errorMessage ?? "バックアップをデコードできません")
        }

        var result: [PracticeSessionRecord]
        if merge {
            result = try loadWritableSessionsOrThrow()
        } else {
            result = []
        }

        for rec in incoming {
            if let idx = result.firstIndex(where: { $0.id == rec.id }) {
                result[idx] = rec
            } else {
                result.append(rec)
            }
        }
        result.sort { $0.startedAt > $1.startedAt }
        try writeAll(result)
        return result
    }

    /// F4-07: RFC 4180 compliant CSV export with spreadsheet formula-injection neutralization.
    public func exportCSV() -> String {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let header = [
            "id", "startedAt", "endedAt", "timeZone", "instrument", "practiceMode", "routineName",
            "key", "scale", "progression", "startBPM", "endBPM", "position", "targetRule", "hintLevel",
            "taskTitle", "loopCount", "totalElapsedSeconds", "activeSessionSeconds",
            "listenSeconds", "playOpportunitySeconds", "restSeconds", "countInSeconds", "pausedSeconds",
            "selfRating", "memo", "completionStatus"
        ].joined(separator: ",")

        func esc(_ raw: String, guardFormula: Bool = false) -> String {
            var s = raw
            if guardFormula, let first = s.first, ["=", "+", "-", "@"].contains(first) {
                s = "'" + s
            }
            if s.contains(",") || s.contains("\"") || s.contains("\n") || s.contains("\r") {
                return "\"\(s.replacingOccurrences(of: "\"", with: "\"\""))\""
            }
            return s
        }

        let rows = loadSessions().map { s in
            [
                s.id.uuidString,
                iso.string(from: s.startedAt),
                iso.string(from: s.endedAt),
                esc(s.timeZoneIdentifier),
                s.instrument.rawValue,
                s.practiceMode.rawValue,
                esc(s.routineName ?? "", guardFormula: true),
                s.key.displayName(preferFlat: s.key.prefersFlats),
                s.scale.rawValue,
                s.progression.rawValue,
                "\(s.startBPM)",
                "\(s.endBPM)",
                esc(s.positionDescription),
                s.targetRule.rawValue,
                "\(s.hintLevel.rawValue)",
                esc(s.taskTitle, guardFormula: true),
                "\(s.loopCount)",
                String(format: "%.2f", s.totalElapsedSeconds),
                String(format: "%.2f", s.activeSessionSeconds),
                String(format: "%.2f", s.listenSeconds),
                String(format: "%.2f", s.playOpportunitySeconds),
                String(format: "%.2f", s.restSeconds),
                String(format: "%.2f", s.countInSeconds),
                String(format: "%.2f", s.pausedSeconds),
                s.selfRating.map(String.init) ?? "",
                esc(s.memo ?? "", guardFormula: true),
                s.completionStatus.rawValue
            ].joined(separator: ",")
        }
        return ([header] + rows).joined(separator: "\n")
    }

    private func writeAll(_ sessions: [PracticeSessionRecord]) throws {
        createGenerationalBackupIfValid()
        do {
            try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
            let env = PracticeHistoryEnvelope(sessions: sessions)
            let data = try encoder.encode(env)
            try data.write(to: historyFileURL, options: .atomic)
        } catch {
            throw HistoryStoreError.writeFailed(error.localizedDescription)
        }
    }
}

// MARK: - Analytics, Calendar Heatmap & 12-Key Coverage Engine (F4-04 Segment-Aware & Midnight-Splitting)

public enum HistoryPeriodFilter: Equatable, Sendable {
    case today
    case thisWeek
    case thisMonth
    case last7Days
    case last30Days
    case custom(start: Date, end: Date)

    public var displayName: String {
        switch self {
        case .today: return "今日"
        case .thisWeek: return "今週"
        case .thisMonth: return "今月"
        case .last7Days: return "過去7日"
        case .last30Days: return "過去30日"
        case .custom: return "任意期間"
        }
    }
}

public struct KeyCoverageEntry: Identifiable, Equatable, Sendable {
    public var id: Int { key.rawValue }
    public let key: PitchClass
    public let totalActiveSeconds: Double
    public let sessionCount: Int
    public let lastPracticedAt: Date?

    public var isPracticed: Bool { sessionCount > 0 || totalActiveSeconds > 0 }
}

public struct DailyPracticeBucket: Identifiable, Equatable, Sendable {
    public let id: String // YYYY-MM-DD in reference calendar
    public let date: Date
    public let totalActiveSeconds: Double
    public let sessionCount: Int
    public let sessions: [PracticeSessionRecord]
}

public struct HistoryTrendPoint: Identifiable, Equatable, Sendable {
    public let id: Int
    public let date: Date
    public let value: Int
}

public struct PracticeHistorySummaryStats: Equatable, Sendable {
    public let totalActiveSeconds: Double
    public let totalElapsedSeconds: Double
    public let sessionCount: Int
    public let practiceDayCount: Int
    public let secondsByMode: [PracticeMode: Double]
    public let secondsByScale: [ScaleType: Double]
    public let keyCoverage: [KeyCoverageEntry] // Always all 12 keys in Circle-of-5ths order
    public let bpmTrend: [HistoryTrendPoint]
    public let hintTrend: [HistoryTrendPoint]
    public let ratingTrend: [HistoryTrendPoint] // Excludes nil (unset) ratings!
}

public enum PracticeHistoryAnalytics {
    /// Circle of Fifths order for 12-key coverage display (C, G, D, A, E, B, F#, Db, Ab, Eb, Bb, F).
    public static let circleOfFifthsKeys: [PitchClass] = [
        .c, .g, .d, .a, .e, .b, .fSharp, .cSharp, .aFlat, .eFlat, .bFlat, .f
    ]

    public static func filter(
        sessions: [PracticeSessionRecord],
        period: HistoryPeriodFilter,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [PracticeSessionRecord] {
        let range: (Date, Date)
        switch period {
        case .today:
            let start = calendar.startOfDay(for: now)
            let end = calendar.date(byAdding: .day, value: 1, to: start) ?? now
            range = (start, end)
        case .thisWeek:
            let comps = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)
            let start = calendar.date(from: comps) ?? calendar.startOfDay(for: now)
            let end = calendar.date(byAdding: .day, value: 7, to: start) ?? now
            range = (start, end)
        case .thisMonth:
            let comps = calendar.dateComponents([.year, .month], from: now)
            let start = calendar.date(from: comps) ?? calendar.startOfDay(for: now)
            let end = calendar.date(byAdding: .month, value: 1, to: start) ?? now
            range = (start, end)
        case .last7Days:
            let start = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)) ?? now
            let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
            range = (start, end)
        case .last30Days:
            let start = calendar.date(byAdding: .day, value: -29, to: calendar.startOfDay(for: now)) ?? now
            let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
            range = (start, end)
        case .custom(let s, let e):
            range = (min(s, e), max(s, e))
        }
        return sessions.filter { $0.startedAt >= range.0 && $0.startedAt < range.1 }
    }

    /// F4-04: Splits a time interval across midnight boundaries proportionally so cross-day sessions credit each calendar day accurately.
    public static func splitAcrossMidnight(
        startedAt: Date,
        endedAt: Date,
        activeSeconds: Double,
        calendar: Calendar = .current
    ) -> [(dayKey: String, seconds: Double)] {
        guard activeSeconds > 0 else { return [] }
        let startDay = calendar.startOfDay(for: startedAt)
        let endDay = calendar.startOfDay(for: endedAt)
        if startDay == endDay || endedAt <= startedAt {
            return [(dayKey(for: startedAt, calendar: calendar), activeSeconds)]
        }

        let totalSpan = endedAt.timeIntervalSince(startedAt)
        guard totalSpan > 0 else {
            return [(dayKey(for: startedAt, calendar: calendar), activeSeconds)]
        }

        var slices: [(String, Double)] = []
        var cursor = startedAt
        while cursor < endedAt {
            let curDayStart = calendar.startOfDay(for: cursor)
            let nextDayStart = calendar.date(byAdding: .day, value: 1, to: curDayStart) ?? endedAt
            let sliceEnd = min(endedAt, nextDayStart)
            let fraction = sliceEnd.timeIntervalSince(cursor) / totalSpan
            slices.append((dayKey(for: cursor, calendar: calendar), activeSeconds * fraction))
            cursor = sliceEnd
        }
        return slices
    }

    /// F4-04: Aggregates accurately by `PracticeSegment` when present, falling back to session-level fields ONLY for legacy records without segments.
    public static func summarize(
        sessions: [PracticeSessionRecord],
        calendar: Calendar = .current
    ) -> PracticeHistorySummaryStats {
        let sortedAsc = sessions.sorted { $0.startedAt < $1.startedAt }
        var totalActive = 0.0
        var totalElapsed = 0.0
        var modeSec: [PracticeMode: Double] = [:]
        var scaleSec: [ScaleType: Double] = [:]
        var keySec: [PitchClass: Double] = [:]
        var keyCount: [PitchClass: Int] = [:]
        var keyLast: [PitchClass: Date] = [:]
        var dayKeys = Set<String>()
        var bpmTrend: [HistoryTrendPoint] = []
        var hintTrend: [HistoryTrendPoint] = []
        var ratingTrend: [HistoryTrendPoint] = []

        for (idx, s) in sortedAsc.enumerated() {
            totalActive += s.activeSessionSeconds
            totalElapsed += s.totalElapsedSeconds

            if let segs = s.segments, !segs.isEmpty {
                var keysTouchedInSession = Set<PitchClass>()
                for seg in segs {
                    modeSec[seg.practiceMode, default: 0] += seg.activeSeconds
                    scaleSec[seg.scale, default: 0] += seg.activeSeconds
                    keySec[seg.key, default: 0] += seg.activeSeconds
                    keysTouchedInSession.insert(seg.key)
                    if let prev = keyLast[seg.key] {
                        if seg.endedAt > prev { keyLast[seg.key] = seg.endedAt }
                    } else {
                        keyLast[seg.key] = seg.endedAt
                    }
                    for slice in splitAcrossMidnight(startedAt: seg.startedAt, endedAt: seg.endedAt, activeSeconds: seg.activeSeconds, calendar: calendar) {
                        dayKeys.insert(slice.dayKey)
                    }
                }
                for k in keysTouchedInSession {
                    keyCount[k, default: 0] += 1
                }
            } else {
                // Legacy v1 compatibility without fabricating segments
                modeSec[s.practiceMode, default: 0] += s.activeSessionSeconds
                scaleSec[s.scale, default: 0] += s.activeSessionSeconds
                keySec[s.key, default: 0] += s.activeSessionSeconds
                keyCount[s.key, default: 0] += 1
                if let prev = keyLast[s.key] {
                    if s.startedAt > prev { keyLast[s.key] = s.startedAt }
                } else {
                    keyLast[s.key] = s.startedAt
                }
                for slice in splitAcrossMidnight(startedAt: s.startedAt, endedAt: s.endedAt, activeSeconds: s.activeSessionSeconds, calendar: calendar) {
                    dayKeys.insert(slice.dayKey)
                }
            }

            bpmTrend.append(HistoryTrendPoint(id: idx, date: s.startedAt, value: s.endBPM))
            hintTrend.append(HistoryTrendPoint(id: idx, date: s.startedAt, value: s.hintLevel.rawValue))
            if let r = s.selfRating {
                ratingTrend.append(HistoryTrendPoint(id: idx, date: s.startedAt, value: r))
            }
        }

        let coverage = circleOfFifthsKeys.map { k in
            KeyCoverageEntry(
                key: k,
                totalActiveSeconds: keySec[k, default: 0],
                sessionCount: keyCount[k, default: 0],
                lastPracticedAt: keyLast[k]
            )
        }

        return PracticeHistorySummaryStats(
            totalActiveSeconds: totalActive,
            totalElapsedSeconds: totalElapsed,
            sessionCount: sessions.count,
            practiceDayCount: dayKeys.count,
            secondsByMode: modeSec,
            secondsByScale: scaleSec,
            keyCoverage: coverage,
            bpmTrend: bpmTrend,
            hintTrend: hintTrend,
            ratingTrend: ratingTrend
        )
    }

    public static func dailyBuckets(
        sessions: [PracticeSessionRecord],
        days: Int = 35,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [DailyPracticeBucket] {
        var secondsByDay: [String: Double] = [:]
        var sessionsByDay: [String: [PracticeSessionRecord]] = [:]

        for s in sessions {
            if let segs = s.segments, !segs.isEmpty {
                var touchedDays = Set<String>()
                for seg in segs {
                    for slice in splitAcrossMidnight(startedAt: seg.startedAt, endedAt: seg.endedAt, activeSeconds: seg.activeSeconds, calendar: calendar) {
                        secondsByDay[slice.dayKey, default: 0] += slice.seconds
                        touchedDays.insert(slice.dayKey)
                    }
                }
                for dk in touchedDays {
                    sessionsByDay[dk, default: []].append(s)
                }
            } else {
                var touchedDays = Set<String>()
                for slice in splitAcrossMidnight(startedAt: s.startedAt, endedAt: s.endedAt, activeSeconds: s.activeSessionSeconds, calendar: calendar) {
                    secondsByDay[slice.dayKey, default: 0] += slice.seconds
                    touchedDays.insert(slice.dayKey)
                }
                for dk in touchedDays {
                    sessionsByDay[dk, default: []].append(s)
                }
            }
        }

        let todayStart = calendar.startOfDay(for: now)
        var result: [DailyPracticeBucket] = []
        for offset in stride(from: -(max(days, 1) - 1), through: 0, by: 1) {
            guard let day = calendar.date(byAdding: .day, value: offset, to: todayStart) else { continue }
            let key = dayKey(for: day, calendar: calendar)
            let daySessions = (sessionsByDay[key] ?? []).sorted { $0.startedAt > $1.startedAt }
            result.append(DailyPracticeBucket(
                id: key,
                date: day,
                totalActiveSeconds: secondsByDay[key, default: 0],
                sessionCount: daySessions.count,
                sessions: daySessions
            ))
        }
        return result
    }

    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
