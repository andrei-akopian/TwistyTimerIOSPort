import XCTest
@testable import TwistyTimerCore

final class DatabaseAndExportImportTests: XCTestCase {
    func testAlgorithmsSeeded() throws {
        let db = try DatabaseManager(path: ":memory:")
        let oll = db.fetchAlgorithms(subset: .oll)
        let pll = db.fetchAlgorithms(subset: .pll)
        XCTAssertEqual(57, oll.count)
        XCTAssertEqual(21, pll.count)
        XCTAssertEqual("OLL 01", oll[0].name)
        XCTAssertEqual(25, oll[0].state.count)
        XCTAssertEqual("H", pll[0].name)

        db.updateAlgorithmProgress(id: oll[0].id, progress: 75)
        XCTAssertEqual(75, db.getAlgorithm(id: oll[0].id)?.progress)

        db.updateAlgorithmAlgs(id: pll[0].id, algs: "M2 U M2 U2 M2 U M2")
        XCTAssertEqual("M2 U M2 U2 M2 U M2", db.getAlgorithm(id: pll[0].id)?.algs)
    }

    func testSolveCRUDAndHistoryAndSubtypes() throws {
        let db = try DatabaseManager(path: ":memory:")
        let id1 = db.addSolve(Solve(time: 12349, puzzle: "333", subtype: "Normal", date: 1000, scramble: "R U R'", penalty: .none, comment: "nice"))
        let id2 = db.addSolve(Solve(time: 15000, puzzle: "333", subtype: "Normal", date: 2000, scramble: "F U F'", penalty: .none, comment: "slow"))
        let id3 = db.addSolve(Solve(time: 10000, puzzle: "333", subtype: "Normal", date: 3000, scramble: "U R U'", penalty: .dnf, comment: ""))

        // Rounded down to 10ms
        XCTAssertEqual(12340, db.getSolve(id: id1)?.time)
        XCTAssertEqual(3, db.fetchSolves(puzzle: "333", subtype: "Normal", history: false).count)
        XCTAssertEqual(1, db.fetchSolves(puzzle: "333", subtype: "Normal", history: false, searchComment: "nice").count)

        // Penalty application
        var s2 = db.getSolve(id: id2)!
        s2 = s2.applyingPenalty(.plusTwo)
        XCTAssertEqual(17000, s2.time)
        s2 = s2.applyingPenalty(.none)
        XCTAssertEqual(15000, s2.time)
        db.updateSolve(s2)

        // Stats
        let stats = db.computeStatistics(puzzle: "333", subtype: "Normal")
        XCTAssertEqual(3, stats.sessionNumSolves)
        XCTAssertEqual(1, stats.sessionNumDNFSolves)
        XCTAssertEqual(12340, stats.sessionBestTime)

        // Archive / Unarchive
        db.moveAllSolvesToHistory(puzzle: "333", subtype: "Normal")
        XCTAssertEqual(0, db.fetchSolves(puzzle: "333", subtype: "Normal", history: false).count)
        XCTAssertEqual(3, db.countArchivedSolves(puzzle: "333", subtype: "Normal"))

        db.unarchiveSolves(puzzle: "333", subtype: "Normal", count: 2)
        XCTAssertEqual(2, db.fetchSolves(puzzle: "333", subtype: "Normal", history: false).count)
        XCTAssertEqual(1, db.countArchivedSolves(puzzle: "333", subtype: "Normal"))

        // Subtype rename / delete
        db.renameSubtype(puzzle: "333", oldName: "Normal", newName: "OH")
        XCTAssertEqual(["OH"], db.getAllSubtypes(for: "333"))
        db.deleteSolves(ids: [id3])
        XCTAssertEqual(2, db.fetchAllSolves(puzzle: "333", subtype: "OH").count)
        db.deleteSubtype(puzzle: "333", subtype: "OH")
        XCTAssertTrue(db.getAllSubtypes(for: "333").isEmpty)
    }

    func testBackupRoundTripSkipsDuplicates() throws {
        let db1 = try DatabaseManager(path: ":memory:")
        db1.addSolve(Solve(time: 11110, puzzle: "333", subtype: "Normal", date: 1000, scramble: "R U R'", penalty: .none, comment: "quote \"test\""))
        db1.addSolve(Solve(time: 22220, puzzle: "444", subtype: "Speed", date: 2000, scramble: "Rw U2", penalty: .plusTwo, comment: "line1\nline2"))
        let exported = ExportImportService.exportBackup(solves: db1.fetchAllSolves())

        let db2 = try DatabaseManager(path: ":memory:")
        let first = ExportImportService.importIntoDatabase(database: db2, format: .backup, text: exported)
        XCTAssertEqual(2, first.successes)
        XCTAssertEqual(0, first.duplicates)
        XCTAssertEqual(0, first.parseErrors)

        let second = ExportImportService.importIntoDatabase(database: db2, format: .backup, text: exported)
        XCTAssertEqual(0, second.successes)
        XCTAssertEqual(2, second.duplicates)
        XCTAssertEqual(0, second.parseErrors)
    }

    func testRealSampleExternalImport() throws {
        let repositoryRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let sampleURL = repositoryRoot.appendingPathComponent("android_reference/Solves_333_Sample.txt")
        guard FileManager.default.fileExists(atPath: sampleURL.path) else {
            throw XCTSkip("Sample file not found")
        }
        let text = try String(contentsOf: sampleURL, encoding: .utf8)
        let db = try DatabaseManager(path: ":memory:")
        let summary = ExportImportService.importIntoDatabase(
            database: db,
            format: .external,
            text: text,
            puzzle: "333",
            category: "Sample"
        )
        XCTAssertGreaterThan(summary.successes, 1000)
        XCTAssertEqual(0, summary.parseErrors)

        let chart = db.computeChartData(puzzle: "333", subtype: "Sample", sessionOnly: false)
        XCTAssertGreaterThan(chart.allTimes.count, 1000)
        XCTAssertEqual(2, chart.averages.count) // Ao50, Ao100
        XCTAssertFalse(chart.bestTimes.isEmpty)
    }

    func testExternalImportCountsInvalidTimesAsParseErrors() {
        let parsed = ExportImportService.parseExternal(
            text: """
            "not a time";"R U";"2025-01-01T00:00:00Z"
            "DNF";"F R";"2025-01-02T00:00:00Z";"DNF"
            "12.34";"U R";"2025-01-03T00:00:00Z"
            """,
            puzzle: "333",
            category: "Import"
        )

        XCTAssertEqual(1, parsed.parseErrors)
        XCTAssertEqual(2, parsed.solves.count)
        XCTAssertEqual(.dnf, parsed.solves[0].penalty)
        XCTAssertEqual(0, parsed.solves[0].time)
        XCTAssertEqual(12_340, parsed.solves[1].time)
    }
}
