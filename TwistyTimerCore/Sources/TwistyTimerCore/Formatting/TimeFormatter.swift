import Foundation

public enum TimeFormatStyle: Sendable {
    /// e.g. `12.34`, `1:23.45`, `1h 02:03.45`
    case `default`
    /// e.g. `12`, `1:23`, `1h 02:03`
    case noMilli
    /// e.g. `5m`, `1h 23m`
    case large
}

public enum TimeFormatter {
    public static let timeDNF: Int64 = -1

    /// Exact port of `PuzzleUtils.convertTimeToString(long time, int format)`.
    public static func convertTimeToString(_ time: Int64, format: TimeFormatStyle = .default) -> String {
        if time == timeDNF {
            return "DNF"
        }
        if time == 0 {
            return "--"
        }

        let totalSeconds = time / 1000
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60

        var result = ""
        if format == .large {
            if hours > 0 {
                result += "\(hours)h "
            }
            result += "\(minutes)m"
            return result
        }

        if hours > 0 {
            result += String(format: "%dh %02d:", hours, minutes)
        } else if minutes > 0 {
            result += "\(minutes):"
        }

        if time < 10_000 {
            result += "\(seconds)"
        } else {
            result += String(format: "%02d", seconds)
        }

        if format == .default {
            let centis = (time % 1000) / 10
            result += String(format: ".%02d", centis)
        }

        return result
    }

    public static func convertTimeToString(_ time: Int, format: TimeFormatStyle = .default) -> String {
        convertTimeToString(Int64(time), format: format)
    }

    /// Splits a formatted time into main seconds/minutes part and optional `.cc` fraction for typography.
    public static func splitComponents(_ time: Int64, showCentiseconds: Bool = true) -> (main: String, fraction: String?) {
        if time == timeDNF {
            return ("DNF", nil)
        }
        if time == 0 {
            return ("0", showCentiseconds ? ".00" : nil)
        }
        let full = convertTimeToString(time, format: showCentiseconds ? .default : .noMilli)
        if showCentiseconds, let dotIndex = full.lastIndex(of: ".") {
            return (String(full[..<dotIndex]), String(full[dotIndex...]))
        }
        return (full, nil)
    }

    /// Exact port of `PuzzleUtils.parseTime(String time)`.
    /// Rounds to nearest multiple of 10ms. Returns 0 if invalid.
    public static func parseTime(_ raw: String) -> Int {
        let timeStr = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !timeStr.isEmpty else { return 0 }

        let milliseconds: Double
        if let colonIndex = timeStr.firstIndex(of: ":") {
            let minPart = timeStr[..<colonIndex]
            let secPart = timeStr[timeStr.index(after: colonIndex)...]
            guard !minPart.isEmpty, !secPart.isEmpty,
                  let minutes = Int(minPart), minutes >= 0,
                  let seconds = Double(secPart), seconds.isFinite, seconds >= 0, seconds < 60 else {
                return 0
            }
            milliseconds = Double(minutes) * 60_000 + (seconds * 1000.0).rounded()
        } else {
            guard let seconds = Double(timeStr), seconds.isFinite, seconds > 0 else {
                return 0
            }
            milliseconds = (seconds * 1000.0).rounded()
        }

        // Keep conversion and the final +5 rounding step inside Int's representable range.
        guard milliseconds.isFinite,
              milliseconds > 0,
              milliseconds < Double(Int.max - 10) else {
            return 0
        }
        let parsedTime = Int(milliseconds)
        return 10 * ((parsedTime + 5) / 10)
    }

    /// Exact port of `PuzzleUtils.parseAddedTime(String time)` for `hh'h'mm:ss.SS`.
    public static func parseAddedTime(_ time: String) -> Int {
        let parts = time.split { $0 == "h" || $0 == ":" || $0 == "." }.compactMap { Int($0) }
        switch parts.count {
        case 2: // ss.SS
            return parts[0] * 1_000 + parts[1] * 10
        case 3: // mm:ss.SS
            return parts[0] * 60_000 + parts[1] * 1_000 + parts[2] * 10
        case 4: // hh'h'mm:ss.SS
            return parts[0] * 3_600_000 + parts[1] * 60_000 + parts[2] * 1_000 + parts[3] * 10
        default:
            return 0
        }
    }

    /// Exact port of `SolveTimeNumberTextWatcher`.
    /// Formats raw digits from right to left: `12` -> `0.12`, `1234` -> `12.34`, `12345` -> `1:23.45`.
    public static func formatManualEntryDigits(_ input: String) -> String {
        let digitsOnly = input.filter { $0.isNumber }
        var trimmed = digitsOnly
        while trimmed.first == "0" {
            trimmed.removeFirst()
        }
        // Cap at 8 digits (HHhMM:SS.cc)
        if trimmed.count > 8 {
            trimmed = String(trimmed.prefix(8))
        }
        var chars = Array(trimmed)
        let len = chars.count
        if len == 0 {
            return ""
        } else if len == 1 {
            return "0.0" + trimmed
        } else if len == 2 {
            return "0." + trimmed
        } else if len == 3 {
            chars.insert(".", at: 1)
        } else if len == 4 {
            chars.insert(".", at: 2)
        } else if len == 5 {
            chars.insert(":", at: 1)
            chars.insert(".", at: 4)
        } else if len == 6 {
            chars.insert(":", at: 2)
            chars.insert(".", at: 5)
        } else if len == 7 {
            chars.insert("h", at: 1)
            chars.insert(":", at: 4)
            chars.insert(".", at: 7)
        } else if len == 8 {
            chars.insert("h", at: 2)
            chars.insert(":", at: 5)
            chars.insert(".", at: 8)
        }
        return String(chars)
    }

    /// Exact port of `PuzzleUtils.applyRotationForAlgorithm(String alg, String rot)`.
    public static func applyRotationForAlgorithm(_ alg: String, rotation: String) -> String {
        let map: [Character: Character]
        switch rotation {
        case "y":
            map = ["R": "F", "F": "L", "L": "B", "B": "R"]
        case "y'":
            map = ["R": "B", "B": "L", "L": "F", "F": "R"]
        case "y2":
            map = ["R": "L", "L": "R", "B": "F", "F": "B"]
        default:
            return alg
        }

        let tokens = alg.split(separator: " ").filter { !$0.isEmpty }
        var rotated: [String] = []
        rotated.reserveCapacity(tokens.count)
        for token in tokens {
            let chars = Array(token)
            if let first = chars.first, let mapped = map[first] {
                if chars.count > 1 {
                    rotated.append(String(mapped) + String(chars[1...]))
                } else {
                    rotated.append(String(mapped))
                }
            } else {
                rotated.append(String(token))
            }
        }
        return rotated.joined(separator: " ")
    }
}
