import Foundation

public struct ImportSummary: Equatable, Sendable {
    public let successes: Int
    public let duplicates: Int
    public let parseErrors: Int

    public init(successes: Int, duplicates: Int, parseErrors: Int) {
        self.successes = successes
        self.duplicates = duplicates
        self.parseErrors = parseErrors
    }
}

public enum ExportImportService {
    private static let problemCharacters = CharacterSet(charactersIn: "?[]/\\=<>:;,'\"&$#*()|~`!{}%+\0")

    private static let isoWithFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let isoStandard: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    private static let fileTimestampFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd'_'HH-mm"
        return f
    }()

    public static func sanitizeFileName(_ name: String) -> String {
        String(name.unicodeScalars.map { problemCharacters.contains($0) ? Character("_") : Character($0) })
    }

    public static func backupFileName(date: Date = Date()) -> String {
        "Backup_\(fileTimestampFormatter.string(from: date)).txt"
    }

    public static func externalFileName(puzzle: String, category: String, date: Date = Date()) -> String {
        "Solves_\(puzzle)_\(sanitizeFileName(category))_\(fileTimestampFormatter.string(from: date)).txt"
    }

    // MARK: - Export

    public static func exportBackup(solves: [Solve]) -> String {
        var lines: [String] = ["Puzzle,Category,Time(millis),Date(millis),Scramble,Penalty,Comment"]
        lines.reserveCapacity(solves.count + 1)
        for solve in solves {
            let fields = [
                escapeCSV(solve.puzzle),
                escapeCSV(solve.subtype),
                "\(solve.time)",
                "\(solve.date)",
                escapeCSV(solve.scramble),
                "\(solve.penalty.rawValue)",
                escapeCSV(solve.comment)
            ]
            lines.append(fields.map { "\"\($0)\"" }.joined(separator: ";"))
        }
        return lines.joined(separator: "\n") + "\n"
    }

    public static func exportExternal(solves: [Solve]) -> String {
        var lines: [String] = []
        lines.reserveCapacity(solves.count)
        for solve in solves {
            let timeStr = TimeFormatter.convertTimeToString(solve.time, format: .default)
            let date = Date(timeIntervalSince1970: Double(solve.date) / 1000.0)
            let dateStr = isoWithFractional.string(from: date)
            var row = "\"\(escapeCSV(timeStr))\";\"\(escapeCSV(solve.scramble))\";\"\(dateStr)\""
            if solve.penalty == .dnf {
                row += ";\"DNF\""
            }
            lines.append(row)
        }
        return lines.isEmpty ? "" : lines.joined(separator: "\n") + "\n"
    }

    // MARK: - Import Parsing

    public static func parseBackup(text: String) -> (solves: [Solve], parseErrors: Int) {
        let rows = parseSemicolonCSV(text)
        guard !rows.isEmpty else { return ([], 0) }
        var solves: [Solve] = []
        var errors = 0

        // Skip header row if it looks like the header
        let startIndex = rows[0].first?.hasPrefix("Puzzle") == true ? 1 : 0

        for idx in startIndex..<rows.count {
            let line = rows[idx]
            if line.count == 1 && line[0].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                continue
            }
            guard line.count >= 7,
                  let time = Int(line[2].trimmingCharacters(in: .whitespaces)),
                  let date = Int64(line[3].trimmingCharacters(in: .whitespaces)),
                  let penaltyRaw = Int(line[5].trimmingCharacters(in: .whitespaces)) else {
                errors += 1
                continue
            }
            let penalty = Penalty(rawValue: penaltyRaw) ?? .none
            solves.append(Solve(
                time: time,
                puzzle: line[0],
                subtype: line[1],
                date: date,
                scramble: line[4],
                penalty: penalty,
                comment: line[6],
                isHistory: true
            ))
        }
        return (solves, errors)
    }

    public static func parseExternal(
        text: String,
        puzzle: String,
        category: String,
        defaultDateMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000.0)
    ) -> (solves: [Solve], parseErrors: Int) {
        let rows = parseSemicolonCSV(text)
        var solves: [Solve] = []
        var errors = 0

        for line in rows {
            if line.count == 1 && line[0].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                continue
            }
            guard line.count >= 1 && line.count <= 4 else {
                errors += 1
                continue
            }

            let isDNF = line.count >= 4 && line[3].trimmingCharacters(in: .whitespaces) == "DNF"
            let time = TimeFormatter.parseTime(line[0])
            guard time > 0 || isDNF else {
                errors += 1
                continue
            }

            let scramble = line.count >= 2 ? line[1] : ""
            var date = defaultDateMillis
            if line.count >= 3 {
                let rawDate = line[2].trimmingCharacters(in: .whitespaces)
                if let parsed = isoWithFractional.date(from: rawDate) ?? isoStandard.date(from: rawDate) {
                    date = Int64(parsed.timeIntervalSince1970 * 1000.0)
                }
            }
            solves.append(Solve(
                time: time,
                puzzle: puzzle,
                subtype: category,
                date: date,
                scramble: scramble,
                penalty: isDNF ? .dnf : .none,
                comment: "",
                isHistory: true
            ))
        }
        return (solves, errors)
    }

    public static func importIntoDatabase(
        database: DatabaseManager,
        format: ExportImportFormat,
        text: String,
        puzzle: String = PuzzleType.threeByThree.rawValue,
        category: String = "Normal",
        progress: ((Int, Int) -> Void)? = nil
    ) -> ImportSummary {
        let parsed: (solves: [Solve], parseErrors: Int)
        switch format {
        case .backup:
            parsed = parseBackup(text: text)
        case .external:
            parsed = parseExternal(text: text, puzzle: puzzle, category: category)
        }
        let successes = database.addSolves(format: format, solves: parsed.solves, progress: progress)
        let duplicates = parsed.solves.count - successes
        return ImportSummary(successes: successes, duplicates: duplicates, parseErrors: parsed.parseErrors)
    }

    // MARK: - Semicolon CSV Helpers

    private static func escapeCSV(_ value: String) -> String {
        value.replacingOccurrences(of: "\"", with: "\"\"")
    }

    /// Parses semicolon-delimited CSV with optional double quotes and escaped `""` quotes, supporting multiline fields.
    static func parseSemicolonCSV(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false

        let chars = Array(text)
        var i = 0
        while i < chars.count {
            let ch = chars[i]
            if inQuotes {
                if ch == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" {
                        field.append("\"")
                        i += 1
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.append(ch)
                }
            } else {
                if ch == "\"" {
                    inQuotes = true
                } else if ch == ";" {
                    row.append(field)
                    field = ""
                } else if ch == "\n" {
                    row.append(field)
                    field = ""
                    if !(row.count == 1 && row[0].isEmpty) {
                        rows.append(row)
                    }
                    row = []
                } else if ch == "\r" {
                    // ignore CR
                } else {
                    field.append(ch)
                }
            }
            i += 1
        }
        if !field.isEmpty || !row.isEmpty {
            row.append(field)
            if !(row.count == 1 && row[0].isEmpty) {
                rows.append(row)
            }
        }
        return rows
    }
}
