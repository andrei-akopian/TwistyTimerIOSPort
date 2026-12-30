import Foundation

/// Exact port of Android's `Statistics.java`.
public final class Statistics {
    private var allTimeACs: [Int: AverageCalculator] = [:]
    private var sessionACs: [Int: AverageCalculator] = [:]
    private var allTimeTimeFreqs: [Int64: Int] = [:]
    private var sessionTimeFreqs: [Int64: Int] = [:]

    private var oneAllTimeAC: AverageCalculator?
    private var oneSessionAC: AverageCalculator?

    public let trimPercent: Int

    public init(trimPercent: Int = 5) {
        self.trimPercent = trimPercent
    }

    public static func newAllTimeStatistics(trimPercent: Int = 5) -> Statistics {
        let stats = Statistics(trimPercent: trimPercent)
        let clampedTrim = max(0, min(49, trimPercent))

        // All sessions
        stats.addAverageOf(3, trimPercent: 0, isForCurrentSessionOnly: false)
        stats.addAverageOf(5, trimPercent: 5, isForCurrentSessionOnly: false)
        stats.addAverageOf(12, trimPercent: 5, isForCurrentSessionOnly: false)
        stats.addAverageOf(50, trimPercent: clampedTrim, isForCurrentSessionOnly: false)
        stats.addAverageOf(100, trimPercent: clampedTrim, isForCurrentSessionOnly: false)
        stats.addAverageOf(1000, trimPercent: clampedTrim, isForCurrentSessionOnly: false)

        // Current session only
        stats.addAverageOf(3, trimPercent: 0, isForCurrentSessionOnly: true)
        stats.addAverageOf(5, trimPercent: 5, isForCurrentSessionOnly: true)
        stats.addAverageOf(12, trimPercent: 5, isForCurrentSessionOnly: true)
        stats.addAverageOf(50, trimPercent: clampedTrim, isForCurrentSessionOnly: true)
        stats.addAverageOf(100, trimPercent: clampedTrim, isForCurrentSessionOnly: true)
        stats.addAverageOf(1000, trimPercent: clampedTrim, isForCurrentSessionOnly: true)

        return stats
    }

    public static func newAllTimeChartStatistics(trimPercent: Int = 5) -> Statistics {
        let stats = Statistics(trimPercent: trimPercent)
        let clampedTrim = max(0, min(49, trimPercent))
        stats.addAverageOf(50, trimPercent: clampedTrim, isForCurrentSessionOnly: true)
        stats.addAverageOf(100, trimPercent: clampedTrim, isForCurrentSessionOnly: true)
        return stats
    }

    public static func newCurrentSessionChartStatistics(trimPercent: Int = 5) -> Statistics {
        let stats = Statistics(trimPercent: trimPercent)
        stats.addAverageOf(5, trimPercent: 5, isForCurrentSessionOnly: true)
        stats.addAverageOf(12, trimPercent: 5, isForCurrentSessionOnly: true)
        return stats
    }

    public var isForCurrentSessionOnly: Bool {
        oneAllTimeAC == nil
    }

    public var averageNs: [Int] {
        Set(allTimeACs.keys).union(sessionACs.keys).sorted()
    }

    private func addAverageOf(_ n: Int, trimPercent: Int, isForCurrentSessionOnly: Bool) {
        let ac = AverageCalculator(n: n, trimPercent: trimPercent)
        if isForCurrentSessionOnly {
            sessionACs[n] = ac
            if oneSessionAC == nil { oneSessionAC = ac }
        } else {
            allTimeACs[n] = ac
            if oneAllTimeAC == nil { oneAllTimeAC = ac }
        }
    }

    public func averageOf(_ n: Int, isForCurrentSessionOnly: Bool) -> AverageCalculator? {
        isForCurrentSessionOnly ? sessionACs[n] : allTimeACs[n]
    }

    public func reset() {
        allTimeACs.values.forEach { $0.reset() }
        sessionACs.values.forEach { $0.reset() }
        allTimeTimeFreqs.removeAll()
        sessionTimeFreqs.removeAll()
    }

    public func addTime(_ time: Int64, isForCurrentSession: Bool) {
        for ac in allTimeACs.values {
            ac.addTime(time)
        }
        if isForCurrentSession {
            for ac in sessionACs.values {
                ac.addTime(time)
            }
        }

        let bucket: Int64 = time == AverageCalculator.dnf ? AverageCalculator.dnf : (time - (time % 1000))
        allTimeTimeFreqs[bucket, default: 0] += 1
        if isForCurrentSession {
            sessionTimeFreqs[bucket, default: 0] += 1
        }
    }

    public func addDNF(isForCurrentSession: Bool) {
        addTime(AverageCalculator.dnf, isForCurrentSession: isForCurrentSession)
    }

    // Session stats
    public var sessionBestTime: Int64 { oneSessionAC?.bestTime ?? AverageCalculator.unknown }
    public var sessionWorstTime: Int64 { oneSessionAC?.worstTime ?? AverageCalculator.unknown }
    public var sessionNumSolves: Int { oneSessionAC?.numSolves ?? 0 }
    public var sessionNumDNFSolves: Int { oneSessionAC?.numDNFSolves ?? 0 }
    public var sessionMeanTime: Int64 { oneSessionAC?.meanTime ?? AverageCalculator.unknown }
    public var sessionTotalTime: Int64 { oneSessionAC?.totalTime ?? AverageCalculator.unknown }
    public var sessionStdDeviation: Int64 { oneSessionAC?.standardDeviation ?? AverageCalculator.unknown }
    public var sessionTimeFrequencies: [(time: Int64, count: Int)] {
        sessionTimeFreqs.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    // All-time stats
    public var allTimeBestTime: Int64 { oneAllTimeAC?.bestTime ?? AverageCalculator.unknown }
    public var allTimeWorstTime: Int64 { oneAllTimeAC?.worstTime ?? AverageCalculator.unknown }
    public var allTimeNumSolves: Int { oneAllTimeAC?.numSolves ?? 0 }
    public var allTimeNumDNFSolves: Int { oneAllTimeAC?.numDNFSolves ?? 0 }
    public var allTimeMeanTime: Int64 { oneAllTimeAC?.meanTime ?? AverageCalculator.unknown }
    public var allTimeTotalTime: Int64 { oneAllTimeAC?.totalTime ?? AverageCalculator.unknown }
    public var allTimeStdDeviation: Int64 { oneAllTimeAC?.standardDeviation ?? AverageCalculator.unknown }
    public var allTimeTimeFrequencies: [(time: Int64, count: Int)] {
        allTimeTimeFreqs.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    // Sharing helpers matching `PuzzleUtils.formatAverageOfN` and `createHistogramOf`.
    public func formatAverageOfN(_ n: Int, puzzleName: String? = nil) -> String? {
        guard let ac = averageOf(n, isForCurrentSessionOnly: true) else { return nil }
        let aoN = ac.averageOfN()
        guard aoN.average != AverageCalculator.unknown, let times = aoN.times else { return nil }

        let avgStr = TimeFormatter.convertTimeToString(AverageCalculator.translate(aoN.average))
        var parts: [String] = []
        for i in 0..<n {
            let tStr = TimeFormatter.convertTimeToString(AverageCalculator.translate(times[i]))
            if i == aoN.bestTimeIndex || i == aoN.worstTimeIndex {
                parts.append("(\(tStr))")
            } else {
                parts.append(tStr)
            }
        }
        let body = "\(avgStr) = \(parts.joined(separator: ", "))"
        if let name = puzzleName {
            return "\(name): \(body)"
        }
        return body
    }

    public func createHistogram(puzzleName: String? = nil) -> String {
        var lines: [String] = []
        if let name = puzzleName {
            lines.append("\(name) (\(sessionNumSolves) solves):")
        }
        // DNF first (matching Java's sorted TreeMap order where DNF is negative or large)
        let freqs = sessionTimeFrequencies
        let dnfs = freqs.filter { $0.time == AverageCalculator.dnf }
        let normals = freqs.filter { $0.time != AverageCalculator.dnf }
        for entry in dnfs + normals {
            let label = TimeFormatter.convertTimeToString(AverageCalculator.translate(entry.time), format: .noMilli)
            let bars = String(repeating: "█", count: entry.count)
            lines.append("\(label): \(bars)")
        }
        return lines.joined(separator: "\n")
    }
}
