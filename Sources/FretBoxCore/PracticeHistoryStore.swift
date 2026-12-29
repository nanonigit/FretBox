import Foundation

// MARK: - Wave F01: Local Practice History Data Model, Crash-Safe Persistence, Analytics & Export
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
        completionStatus: SessionCompletionStatus = .completed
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
    }
}

public struct PracticeHistoryEnvelope: Codable, Equatable, Sendable {
    public static let currentSchemaVersion: Int = 1
    public var schemaVersion: Int
    public var exportedAt: Date
    public var sessions: [PracticeSessionRecord]

    public init(schemaVersion: Int = currentSchemaVersion, exportedAt: Date = Date(), sessions: [PracticeSessionRecord]) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.sessions = sessions
    }
}

// MARK: - Crash-Safe Atomic Local Store (Injectable Directory for Isolated Testing)

public final class PracticeHistoryStore: @unchecked Sendable {
    public let directoryURL: URL
    private var historyFileURL: URL { directoryURL.appendingPathComponent("practice_history.json") }
    private var checkpointFileURL: URL { directoryURL.appendingPathComponent("active_session_checkpoint.json") }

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

    /// Loads all persisted sessions with schema migration support.
    public func loadSessions() -> [PracticeSessionRecord] {
        guard let data = try? Data(contentsOf: historyFileURL) else { return [] }
        if let env = try? decoder.decode(PracticeHistoryEnvelope.self, from: data) {
            return env.sessions.sorted { $0.startedAt > $1.startedAt }
        }
        // Fallback migration: bare array [PracticeSessionRecord]
        if let legacy = try? decoder.decode([PracticeSessionRecord].self, from: data) {
            return legacy.sorted { $0.startedAt > $1.startedAt }
        }
        return []
    }

    /// Idempotent save: prevents duplicate entries by matching `session.id`. Atomic write guarantees crash safety.
    @discardableResult
    public func saveOrUpdate(_ session: PracticeSessionRecord) throws -> [PracticeSessionRecord] {
        var all = loadSessions()
        if let idx = all.firstIndex(where: { $0.id == session.id }) {
            all[idx] = session
        } else {
            all.append(session)
        }
        all.sort { $0.startedAt > $1.startedAt }
        try writeAll(all)
        return all
    }

    /// Periodic checkpoint write during an active session (crash recovery).
    public func saveCheckpoint(_ session: PracticeSessionRecord) throws {
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let data = try encoder.encode(session)
        try data.write(to: checkpointFileURL, options: .atomic)
    }

    public func clearCheckpoint() {
        try? FileManager.default.removeItem(at: checkpointFileURL)
    }

    /// Recovers an unfinished session checkpoint left behind by an abnormal termination.
    @discardableResult
    public func recoverCheckpointIfNeeded() -> PracticeSessionRecord? {
        guard let data = try? Data(contentsOf: checkpointFileURL),
              var recovered = try? decoder.decode(PracticeSessionRecord.self, from: data) else {
            return nil
        }
        recovered.completionStatus = .recoveredFromCrash
        _ = try? saveOrUpdate(recovered)
        clearCheckpoint()
        return recovered
    }

    @discardableResult
    public func deleteSession(id: UUID) throws -> [PracticeSessionRecord] {
        var all = loadSessions()
        all.removeAll { $0.id == id }
        try writeAll(all)
        return all
    }

    public func deleteAllSessions() throws {
        try writeAll([])
        clearCheckpoint()
    }

    // MARK: - Backup, Restore & Export (CSV / JSON)

    public func exportJSON() throws -> Data {
        let env = PracticeHistoryEnvelope(sessions: loadSessions())
        return try encoder.encode(env)
    }

    /// Restores from a backup JSON. When `merge == true`, deduplicates by `session.id` without destroying existing records.
    @discardableResult
    public func importBackupJSON(_ data: Data, merge: Bool = true) throws -> [PracticeSessionRecord] {
        let incoming: [PracticeSessionRecord]
        if let env = try? decoder.decode(PracticeHistoryEnvelope.self, from: data) {
            incoming = env.sessions
        } else {
            incoming = try decoder.decode([PracticeSessionRecord].self, from: data)
        }
        var result = merge ? loadSessions() : []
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

    public func exportCSV() -> String {
        let iso = ISO8601DateFormatter()
        let header = [
            "id", "startedAt", "endedAt", "timeZone", "instrument", "practiceMode", "routineName",
            "key", "scale", "progression", "startBPM", "endBPM", "position", "targetRule", "hintLevel",
            "taskTitle", "loopCount", "totalElapsedSeconds", "activeSessionSeconds",
            "listenSeconds", "playOpportunitySeconds", "restSeconds", "countInSeconds", "pausedSeconds",
            "selfRating", "memo", "completionStatus"
        ].joined(separator: ",")

        func esc(_ s: String) -> String {
            if s.contains(",") || s.contains("\"") || s.contains("\n") {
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
                esc(s.routineName ?? ""),
                s.key.displayName(preferFlat: s.key.prefersFlats),
                s.scale.rawValue,
                s.progression.rawValue,
                "\(s.startBPM)",
                "\(s.endBPM)",
                esc(s.positionDescription),
                s.targetRule.rawValue,
                "\(s.hintLevel.rawValue)",
                esc(s.taskTitle),
                "\(s.loopCount)",
                String(format: "%.2f", s.totalElapsedSeconds),
                String(format: "%.2f", s.activeSessionSeconds),
                String(format: "%.2f", s.listenSeconds),
                String(format: "%.2f", s.playOpportunitySeconds),
                String(format: "%.2f", s.restSeconds),
                String(format: "%.2f", s.countInSeconds),
                String(format: "%.2f", s.pausedSeconds),
                s.selfRating.map(String.init) ?? "",
                esc(s.memo ?? ""),
                s.completionStatus.rawValue
            ].joined(separator: ",")
        }
        return ([header] + rows).joined(separator: "\n")
    }

    private func writeAll(_ sessions: [PracticeSessionRecord]) throws {
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let env = PracticeHistoryEnvelope(sessions: sessions)
        let data = try encoder.encode(env)
        try data.write(to: historyFileURL, options: .atomic)
    }
}

// MARK: - Analytics, Calendar Heatmap & 12-Key Coverage Engine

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

    public var isPracticed: Bool { sessionCount > 0 }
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
            modeSec[s.practiceMode, default: 0] += s.activeSessionSeconds
            scaleSec[s.scale, default: 0] += s.activeSessionSeconds
            keySec[s.key, default: 0] += s.activeSessionSeconds
            keyCount[s.key, default: 0] += 1
            if let prev = keyLast[s.key] {
                if s.startedAt > prev { keyLast[s.key] = s.startedAt }
            } else {
                keyLast[s.key] = s.startedAt
            }
            dayKeys.insert(dayKey(for: s.startedAt, calendar: calendar))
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
        let grouped = Dictionary(grouping: sessions) { dayKey(for: $0.startedAt, calendar: calendar) }
        let todayStart = calendar.startOfDay(for: now)
        var result: [DailyPracticeBucket] = []
        for offset in stride(from: -(max(days, 1) - 1), through: 0, by: 1) {
            guard let day = calendar.date(byAdding: .day, value: offset, to: todayStart) else { continue }
            let key = dayKey(for: day, calendar: calendar)
            let daySessions = grouped[key] ?? []
            let sec = daySessions.reduce(0.0) { $0 + $1.activeSessionSeconds }
            result.append(DailyPracticeBucket(
                id: key,
                date: day,
                totalActiveSeconds: sec,
                sessionCount: daySessions.count,
                sessions: daySessions.sorted { $0.startedAt > $1.startedAt }
            ))
        }
        return result
    }

    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
