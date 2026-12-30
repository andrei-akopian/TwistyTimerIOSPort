import Foundation
import SQLite3

private let sqliteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

public enum SolveSortKey: String, CaseIterable, Codable, Sendable {
    case date
    case time
}

public enum ExportImportFormat: String, Codable, Sendable {
    case backup
    case external
}

public final class DatabaseManager: @unchecked Sendable {
    public enum DatabaseError: Error, LocalizedError {
        case openFailed(String)
        case executeFailed(String)
        case prepareFailed(String)

        public var errorDescription: String? {
            switch self {
            case .openFailed(let msg): return "Database open failed: \(msg)"
            case .executeFailed(let msg): return "Database execute failed: \(msg)"
            case .prepareFailed(let msg): return "Database prepare failed: \(msg)"
            }
        }
    }

    private var db: OpaquePointer?
    private let queue = DispatchQueue(label: "com.twistytimer.database", qos: .userInitiated)

    public init(path: String = ":memory:") throws {
        var handle: OpaquePointer?
        let flags = SQLITE_OPEN_CREATE | SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX
        let status = sqlite3_open_v2(path, &handle, flags, nil)
        guard status == SQLITE_OK, let handle else {
            let msg = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "Unknown error"
            if let handle { sqlite3_close(handle) }
            throw DatabaseError.openFailed(msg)
        }
        self.db = handle
        try createTablesAndSeedIfNeeded()
    }

    public static func defaultDatabaseURL() throws -> URL {
        let fm = FileManager.default
        let appSupport = try fm.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dir = appSupport.appendingPathComponent("TwistyTimer", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("twistytimer.sqlite")
    }

    deinit {
        if let db {
            sqlite3_close(db)
        }
    }

    // MARK: - Schema & Seeding

    private func createTablesAndSeedIfNeeded() throws {
        try queue.sync {
            try exec("""
                CREATE TABLE IF NOT EXISTS times (
                    _id INTEGER PRIMARY KEY AUTOINCREMENT,
                    type TEXT,
                    subtype TEXT,
                    time INTEGER,
                    date INTEGER NOT NULL DEFAULT (strftime('%s', 'now') * 1000),
                    scramble TEXT,
                    penalty INTEGER,
                    comment TEXT,
                    history INTEGER DEFAULT 0
                );
            """)
            try exec("""
                CREATE TABLE IF NOT EXISTS algs (
                    _id INTEGER PRIMARY KEY AUTOINCREMENT,
                    subset TEXT,
                    name TEXT,
                    state TEXT,
                    algs TEXT,
                    progress INTEGER DEFAULT 0
                );
            """)
            try exec("CREATE INDEX IF NOT EXISTS idx_times_type_subtype ON times(type, subtype);")

            let algCount = try querySingleInt64("SELECT COUNT(*) FROM algs;")
            if algCount == 0 {
                try exec("BEGIN TRANSACTION;")
                do {
                    for alg in DefaultAlgorithms.initialAlgorithms {
                        let sql = "INSERT INTO algs (subset, name, state, algs, progress) VALUES (?, ?, ?, ?, ?);"
                        var stmt: OpaquePointer?
                        defer { sqlite3_finalize(stmt) }
                        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
                            throw DatabaseError.prepareFailed(lastError())
                        }
                        bindText(stmt, 1, alg.subset.rawValue)
                        bindText(stmt, 2, alg.name)
                        bindText(stmt, 3, alg.state)
                        bindText(stmt, 4, alg.algs)
                        sqlite3_bind_int(stmt, 5, Int32(alg.progress))
                        guard sqlite3_step(stmt) == SQLITE_DONE else {
                            throw DatabaseError.executeFailed(lastError())
                        }
                    }
                    try exec("COMMIT;")
                } catch {
                    try? exec("ROLLBACK;")
                    throw error
                }
            }
        }
    }

    // MARK: - Solves CRUD

    @discardableResult
    public func addSolve(_ solve: Solve) -> Int64 {
        queue.sync {
            addSolveInternal(solve)
        }
    }

    private func addSolveInternal(_ solve: Solve) -> Int64 {
        let truncated = solve.truncatedTimeMillis
        let sql = """
            INSERT INTO times (type, subtype, time, date, scramble, penalty, comment, history)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return -1 }
        bindText(stmt, 1, solve.puzzle)
        bindText(stmt, 2, solve.subtype)
        sqlite3_bind_int64(stmt, 3, Int64(truncated))
        sqlite3_bind_int64(stmt, 4, solve.date)
        bindText(stmt, 5, solve.scramble)
        sqlite3_bind_int(stmt, 6, Int32(solve.penalty.rawValue))
        bindText(stmt, 7, solve.comment)
        sqlite3_bind_int(stmt, 8, solve.isHistory ? 1 : 0)
        guard sqlite3_step(stmt) == SQLITE_DONE else { return -1 }
        return sqlite3_last_insert_rowid(db)
    }

    public func addSolves(
        format: ExportImportFormat,
        solves: [Solve],
        progress: ((Int, Int) -> Void)? = nil
    ) -> Int {
        queue.sync {
            let total = solves.count
            var processed = 0
            var inserted = 0
            progress?(0, total)
            guard total > 0 else { return 0 }

            try? exec("BEGIN TRANSACTION;")
            for solve in solves {
                if format == .external || !solveExistsInternal(solve) {
                    if addSolveInternal(solve) > 0 {
                        inserted += 1
                    }
                }
                processed += 1
                if processed % 50 == 0 || processed == total {
                    progress?(processed, total)
                }
            }
            try? exec("COMMIT;")
            return inserted
        }
    }

    public func updateSolve(_ solve: Solve) {
        queue.sync {
            let sql = """
                UPDATE times
                SET type = ?, subtype = ?, time = ?, date = ?, scramble = ?, penalty = ?, comment = ?, history = ?
                WHERE _id = ?;
            """
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            bindText(stmt, 1, solve.puzzle)
            bindText(stmt, 2, solve.subtype)
            sqlite3_bind_int64(stmt, 3, Int64(solve.time))
            sqlite3_bind_int64(stmt, 4, solve.date)
            bindText(stmt, 5, solve.scramble)
            sqlite3_bind_int(stmt, 6, Int32(solve.penalty.rawValue))
            bindText(stmt, 7, solve.comment)
            sqlite3_bind_int(stmt, 8, solve.isHistory ? 1 : 0)
            sqlite3_bind_int64(stmt, 9, solve.id)
            sqlite3_step(stmt)
        }
    }

    public func getSolve(id: Int64) -> Solve? {
        queue.sync {
            let sql = """
                SELECT _id, time, type, subtype, date, scramble, penalty, comment, history
                FROM times WHERE _id = ?;
            """
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
            sqlite3_bind_int64(stmt, 1, id)
            guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
            return readSolve(stmt)
        }
    }

    @discardableResult
    public func deleteSolve(id: Int64) -> Int {
        queue.sync {
            deleteSolveInternal(id: id)
        }
    }

    private func deleteSolveInternal(id: Int64) -> Int {
        let sql = "DELETE FROM times WHERE _id = ?;"
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
        sqlite3_bind_int64(stmt, 1, id)
        guard sqlite3_step(stmt) == SQLITE_DONE else { return 0 }
        return Int(sqlite3_changes(db))
    }

    @discardableResult
    public func deleteSolves(ids: [Int64]) -> Int {
        queue.sync {
            guard !ids.isEmpty else { return 0 }
            var deleted = 0
            try? exec("BEGIN TRANSACTION;")
            for id in ids {
                deleted += deleteSolveInternal(id: id)
            }
            try? exec("COMMIT;")
            return deleted
        }
    }

    public func solveExists(_ solve: Solve) -> Bool {
        queue.sync {
            solveExistsInternal(solve)
        }
    }

    private func solveExistsInternal(_ solve: Solve) -> Bool {
        let sql = """
            SELECT COUNT(*) FROM times
            WHERE type = ? AND subtype = ? AND time = ? AND scramble = ? AND date = ?;
        """
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
        bindText(stmt, 1, solve.puzzle)
        bindText(stmt, 2, solve.subtype)
        sqlite3_bind_int64(stmt, 3, Int64(solve.truncatedTimeMillis))
        bindText(stmt, 4, solve.scramble)
        sqlite3_bind_int64(stmt, 5, solve.date)
        guard sqlite3_step(stmt) == SQLITE_ROW else { return false }
        return sqlite3_column_int64(stmt, 0) > 0
    }

    public func fetchSolves(
        puzzle: String,
        subtype: String,
        history: Bool,
        searchComment: String = "",
        sortBy: SolveSortKey = .date,
        sortAscending: Bool = false
    ) -> [Solve] {
        queue.sync {
            let orderColumn = sortBy == .time ? "time" : "date"
            let direction = sortAscending ? "ASC" : "DESC"
            let trimmedSearch = searchComment.trimmingCharacters(in: .whitespacesAndNewlines)

            var sql = """
                SELECT _id, time, type, subtype, date, scramble, penalty, comment, history
                FROM times
                WHERE type = ? AND subtype = ? AND penalty != ? AND history = ?
            """
            if !trimmedSearch.isEmpty {
                sql += " AND comment LIKE ?"
            }
            sql += " ORDER BY \(orderColumn) \(direction), _id \(direction);"

            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
            bindText(stmt, 1, puzzle)
            bindText(stmt, 2, subtype)
            sqlite3_bind_int(stmt, 3, Int32(Penalty.hideTime.rawValue))
            sqlite3_bind_int(stmt, 4, history ? 1 : 0)
            if !trimmedSearch.isEmpty {
                bindText(stmt, 5, "%\(trimmedSearch)%")
            }

            var results: [Solve] = []
            while sqlite3_step(stmt) == SQLITE_ROW {
                results.append(readSolve(stmt))
            }
            return results
        }
    }

    public func fetchAllSolves() -> [Solve] {
        queue.sync {
            let sql = """
                SELECT _id, time, type, subtype, date, scramble, penalty, comment, history
                FROM times
                WHERE penalty != ?
                ORDER BY date ASC, _id ASC;
            """
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
            sqlite3_bind_int(stmt, 1, Int32(Penalty.hideTime.rawValue))
            var results: [Solve] = []
            while sqlite3_step(stmt) == SQLITE_ROW {
                results.append(readSolve(stmt))
            }
            return results
        }
    }

    public func fetchAllSolves(puzzle: String, subtype: String) -> [Solve] {
        queue.sync {
            let sql = """
                SELECT _id, time, type, subtype, date, scramble, penalty, comment, history
                FROM times
                WHERE type = ? AND subtype = ? AND penalty != ?
                ORDER BY date ASC, _id ASC;
            """
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
            bindText(stmt, 1, puzzle)
            bindText(stmt, 2, subtype)
            sqlite3_bind_int(stmt, 3, Int32(Penalty.hideTime.rawValue))
            var results: [Solve] = []
            while sqlite3_step(stmt) == SQLITE_ROW {
                results.append(readSolve(stmt))
            }
            return results
        }
    }

    // MARK: - History & Session Management

    @discardableResult
    public func moveAllSolvesToHistory(puzzle: String, subtype: String) -> Int {
        queue.sync {
            let sql = "UPDATE times SET history = 1 WHERE type = ? AND subtype = ?;"
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
            bindText(stmt, 1, puzzle)
            bindText(stmt, 2, subtype)
            guard sqlite3_step(stmt) == SQLITE_DONE else { return 0 }
            return Int(sqlite3_changes(db))
        }
    }

    @discardableResult
    public func unarchiveSolves(puzzle: String, subtype: String, count: Int) -> Int {
        queue.sync {
            guard count > 0 else { return 0 }
            let sql = """
                UPDATE times SET history = 0
                WHERE _id IN (
                    SELECT _id FROM times
                    WHERE penalty != ? AND history = 1 AND type = ? AND subtype = ?
                    ORDER BY date DESC, _id DESC
                    LIMIT ?
                );
            """
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
            sqlite3_bind_int(stmt, 1, Int32(Penalty.hideTime.rawValue))
            bindText(stmt, 2, puzzle)
            bindText(stmt, 3, subtype)
            sqlite3_bind_int(stmt, 4, Int32(count))
            guard sqlite3_step(stmt) == SQLITE_DONE else { return 0 }
            return Int(sqlite3_changes(db))
        }
    }

    public func countArchivedSolves(puzzle: String, subtype: String) -> Int {
        queue.sync {
            let sql = """
                SELECT COUNT(*) FROM times
                WHERE penalty != ? AND type = ? AND subtype = ? AND history = 1;
            """
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
            sqlite3_bind_int(stmt, 1, Int32(Penalty.hideTime.rawValue))
            bindText(stmt, 2, puzzle)
            bindText(stmt, 3, subtype)
            guard sqlite3_step(stmt) == SQLITE_ROW else { return 0 }
            return Int(sqlite3_column_int64(stmt, 0))
        }
    }

    @discardableResult
    public func deleteAllFromSession(puzzle: String, subtype: String) -> Int {
        queue.sync {
            let sql = "DELETE FROM times WHERE type = ? AND subtype = ? AND history = 0 AND penalty != ?;"
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
            bindText(stmt, 1, puzzle)
            bindText(stmt, 2, subtype)
            sqlite3_bind_int(stmt, 3, Int32(Penalty.hideTime.rawValue))
            guard sqlite3_step(stmt) == SQLITE_DONE else { return 0 }
            return Int(sqlite3_changes(db))
        }
    }

    // MARK: - Subtypes (Categories)

    public func getAllSubtypes(for puzzle: String) -> [String] {
        queue.sync {
            let sql = "SELECT DISTINCT subtype FROM times WHERE type = ? ORDER BY subtype ASC;"
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
            bindText(stmt, 1, puzzle)
            var subtypes: [String] = []
            while sqlite3_step(stmt) == SQLITE_ROW {
                subtypes.append(readText(stmt, 0))
            }
            return subtypes
        }
    }

    public func ensureSubtypeExists(puzzle: String, subtype: String) {
        queue.sync {
            let sql = "SELECT COUNT(*) FROM times WHERE type = ? AND subtype = ?;"
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            bindText(stmt, 1, puzzle)
            bindText(stmt, 2, subtype)
            guard sqlite3_step(stmt) == SQLITE_ROW else { return }
            if sqlite3_column_int64(stmt, 0) == 0 {
                let marker = Solve(
                    time: 10,
                    puzzle: puzzle,
                    subtype: subtype,
                    date: 0,
                    scramble: "",
                    penalty: .hideTime,
                    comment: "",
                    isHistory: true
                )
                _ = addSolveInternal(marker)
            }
        }
    }

    @discardableResult
    public func renameSubtype(puzzle: String, oldName: String, newName: String) -> Int {
        queue.sync {
            let sql = "UPDATE times SET subtype = ? WHERE type = ? AND subtype = ?;"
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
            bindText(stmt, 1, newName)
            bindText(stmt, 2, puzzle)
            bindText(stmt, 3, oldName)
            guard sqlite3_step(stmt) == SQLITE_DONE else { return 0 }
            return Int(sqlite3_changes(db))
        }
    }

    @discardableResult
    public func deleteSubtype(puzzle: String, subtype: String) -> Int {
        queue.sync {
            let sql = "DELETE FROM times WHERE type = ? AND subtype = ?;"
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
            bindText(stmt, 1, puzzle)
            bindText(stmt, 2, subtype)
            guard sqlite3_step(stmt) == SQLITE_DONE else { return 0 }
            return Int(sqlite3_changes(db))
        }
    }

    // MARK: - Statistics & Charts

    public func computeStatistics(puzzle: String, subtype: String, trimPercent: Int = 5) -> Statistics {
        queue.sync {
            let stats = Statistics.newAllTimeStatistics(trimPercent: trimPercent)
            let sql = """
                SELECT time, penalty, history FROM times
                WHERE type = ? AND subtype = ? AND penalty != ?
                ORDER BY date ASC, _id ASC;
            """
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return stats }
            bindText(stmt, 1, puzzle)
            bindText(stmt, 2, subtype)
            sqlite3_bind_int(stmt, 3, Int32(Penalty.hideTime.rawValue))

            while sqlite3_step(stmt) == SQLITE_ROW {
                let time = sqlite3_column_int64(stmt, 0)
                let penalty = Int(sqlite3_column_int(stmt, 1))
                let isCurrentSession = sqlite3_column_int(stmt, 2) == 0
                if penalty == Penalty.dnf.rawValue {
                    stats.addDNF(isForCurrentSession: isCurrentSession)
                } else {
                    stats.addTime(time, isForCurrentSession: isCurrentSession)
                }
            }
            return stats
        }
    }

    public func computeChartData(
        puzzle: String,
        subtype: String,
        sessionOnly: Bool,
        trimPercent: Int = 5
    ) -> ChartData {
        queue.sync {
            let builder = ChartDataBuilder(sessionOnly: sessionOnly, trimPercent: trimPercent)
            var sql = """
                SELECT time, penalty FROM times
                WHERE type = ? AND subtype = ? AND penalty != ?
            """
            if sessionOnly {
                sql += " AND history = 0"
            }
            sql += " ORDER BY date ASC, _id ASC;"

            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return .empty }
            bindText(stmt, 1, puzzle)
            bindText(stmt, 2, subtype)
            sqlite3_bind_int(stmt, 3, Int32(Penalty.hideTime.rawValue))

            while sqlite3_step(stmt) == SQLITE_ROW {
                let time = sqlite3_column_int64(stmt, 0)
                let penalty = Int(sqlite3_column_int(stmt, 1))
                if penalty == Penalty.dnf.rawValue {
                    builder.addDNF()
                } else {
                    builder.addTime(time)
                }
            }
            return builder.build()
        }
    }

    // MARK: - Algorithms CRUD

    public func fetchAlgorithms(subset: AlgSubset) -> [AlgorithmItem] {
        queue.sync {
            let sql = "SELECT _id, subset, name, state, algs, progress FROM algs WHERE subset = ? ORDER BY _id ASC;"
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
            bindText(stmt, 1, subset.rawValue)
            var items: [AlgorithmItem] = []
            while sqlite3_step(stmt) == SQLITE_ROW {
                items.append(readAlgorithm(stmt))
            }
            return items
        }
    }

    public func getAlgorithm(id: Int64) -> AlgorithmItem? {
        queue.sync {
            let sql = "SELECT _id, subset, name, state, algs, progress FROM algs WHERE _id = ?;"
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
            sqlite3_bind_int64(stmt, 1, id)
            guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
            return readAlgorithm(stmt)
        }
    }

    public func updateAlgorithmAlgs(id: Int64, algs: String) {
        queue.sync {
            let sql = "UPDATE algs SET algs = ? WHERE _id = ?;"
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            bindText(stmt, 1, algs)
            sqlite3_bind_int64(stmt, 2, id)
            sqlite3_step(stmt)
        }
    }

    public func updateAlgorithmProgress(id: Int64, progress: Int) {
        queue.sync {
            let clamped = max(0, min(100, progress))
            let sql = "UPDATE algs SET progress = ? WHERE _id = ?;"
            var stmt: OpaquePointer?
            defer { sqlite3_finalize(stmt) }
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            sqlite3_bind_int(stmt, 1, Int32(clamped))
            sqlite3_bind_int64(stmt, 2, id)
            sqlite3_step(stmt)
        }
    }

    // MARK: - Helpers

    private func exec(_ sql: String) throws {
        var errMsg: UnsafeMutablePointer<CChar>?
        if sqlite3_exec(db, sql, nil, nil, &errMsg) != SQLITE_OK {
            let msg = errMsg.map { String(cString: $0) } ?? lastError()
            sqlite3_free(errMsg)
            throw DatabaseError.executeFailed(msg)
        }
    }

    private func querySingleInt64(_ sql: String) throws -> Int64 {
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.prepareFailed(lastError())
        }
        guard sqlite3_step(stmt) == SQLITE_ROW else { return 0 }
        return sqlite3_column_int64(stmt, 0)
    }

    private func lastError() -> String {
        db.map { String(cString: sqlite3_errmsg($0)) } ?? "Unknown SQLite error"
    }

    private func bindText(_ stmt: OpaquePointer?, _ index: Int32, _ text: String) {
        sqlite3_bind_text(stmt, index, text, -1, sqliteTransient)
    }

    private func readText(_ stmt: OpaquePointer?, _ index: Int32) -> String {
        guard let cStr = sqlite3_column_text(stmt, index) else { return "" }
        return String(cString: cStr)
    }

    private func readSolve(_ stmt: OpaquePointer?) -> Solve {
        let id = sqlite3_column_int64(stmt, 0)
        let time = Int(sqlite3_column_int64(stmt, 1))
        let puzzle = readText(stmt, 2)
        let subtype = readText(stmt, 3)
        let date = sqlite3_column_int64(stmt, 4)
        let scramble = readText(stmt, 5)
        let penaltyRaw = Int(sqlite3_column_int(stmt, 6))
        let penalty = Penalty(rawValue: penaltyRaw) ?? .none
        let comment = readText(stmt, 7)
        let isHistory = sqlite3_column_int(stmt, 8) != 0
        return Solve(
            id: id,
            time: time,
            puzzle: puzzle,
            subtype: subtype,
            date: date,
            scramble: scramble,
            penalty: penalty,
            comment: comment,
            isHistory: isHistory
        )
    }

    private func readAlgorithm(_ stmt: OpaquePointer?) -> AlgorithmItem {
        let id = sqlite3_column_int64(stmt, 0)
        let subsetStr = readText(stmt, 1)
        let subset = AlgSubset(rawValue: subsetStr) ?? .oll
        let name = readText(stmt, 2)
        let state = readText(stmt, 3)
        let algs = readText(stmt, 4)
        let progress = Int(sqlite3_column_int(stmt, 5))
        return AlgorithmItem(id: id, subset: subset, name: name, state: state, algs: algs, progress: progress)
    }
}
