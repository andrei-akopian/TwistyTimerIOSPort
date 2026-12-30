import Foundation

public struct ChartPoint: Identifiable, Equatable, Sendable {
    public let id: Int
    public let x: Int
    /// Time in seconds.
    public let y: Double

    public init(x: Int, y: Double) {
        self.id = x
        self.x = x
        self.y = y
    }
}

public struct ChartAverageSeries: Identifiable, Equatable, Sendable {
    public var id: Int { n }
    public let n: Int
    public let label: String
    public let points: [ChartPoint]
    public let bestPoint: ChartPoint?

    public init(n: Int, label: String, points: [ChartPoint], bestPoint: ChartPoint?) {
        self.n = n
        self.label = label
        self.points = points
        self.bestPoint = bestPoint
    }
}

public struct ChartData: Equatable, Sendable {
    public let isSessionOnly: Bool
    public let allTimes: [ChartPoint]
    public let bestTimes: [ChartPoint]
    public let averages: [ChartAverageSeries]
    public let meanTimeMillis: Int64

    public init(
        isSessionOnly: Bool,
        allTimes: [ChartPoint],
        bestTimes: [ChartPoint],
        averages: [ChartAverageSeries],
        meanTimeMillis: Int64
    ) {
        self.isSessionOnly = isSessionOnly
        self.allTimes = allTimes
        self.bestTimes = bestTimes
        self.averages = averages
        self.meanTimeMillis = meanTimeMillis
    }

    public static let empty = ChartData(
        isSessionOnly: true,
        allTimes: [],
        bestTimes: [],
        averages: [],
        meanTimeMillis: AverageCalculator.unknown
    )
}

public final class ChartDataBuilder {
    private let stats: Statistics
    private let ns: [Int]
    private let isSessionOnly: Bool

    private var xIndex: Int = 0
    private var bestTime: Int64 = Int64.max
    private var allTimes: [ChartPoint] = []
    private var bestTimes: [ChartPoint] = []
    private var averagePoints: [[ChartPoint]]
    private var bestAveragePoints: [ChartPoint?]

    public init(sessionOnly: Bool, trimPercent: Int = 5) {
        self.isSessionOnly = sessionOnly
        self.stats = sessionOnly
            ? Statistics.newCurrentSessionChartStatistics(trimPercent: trimPercent)
            : Statistics.newAllTimeChartStatistics(trimPercent: trimPercent)
        self.ns = self.stats.averageNs
        self.averagePoints = Array(repeating: [], count: self.ns.count)
        self.bestAveragePoints = Array(repeating: nil, count: self.ns.count)
    }

    public func addTime(_ timeMillis: Int64) {
        var added = false
        stats.addTime(timeMillis, isForCurrentSession: true)

        if timeMillis != AverageCalculator.dnf {
            allTimes.append(ChartPoint(x: xIndex, y: Double(timeMillis) / 1000.0))
            added = true

            if timeMillis < bestTime {
                bestTime = timeMillis
                bestTimes.append(ChartPoint(x: xIndex, y: Double(bestTime) / 1000.0))
            }
        }

        for (idx, n) in ns.enumerated() {
            guard let ac = stats.averageOf(n, isForCurrentSessionOnly: true) else { continue }
            let avg = ac.currentAverage
            if avg != AverageCalculator.dnf && avg != AverageCalculator.unknown {
                let yVal = Double(avg) / 1000.0
                let point = ChartPoint(x: xIndex, y: yVal)
                averagePoints[idx].append(point)
                added = true

                if let existing = bestAveragePoints[idx] {
                    if yVal < existing.y {
                        bestAveragePoints[idx] = point
                    }
                } else {
                    bestAveragePoints[idx] = point
                }
            }
        }

        if added {
            xIndex += 1
        }
    }

    public func addDNF() {
        addTime(AverageCalculator.dnf)
    }

    public func build() -> ChartData {
        let series = ns.enumerated().map { idx, n in
            ChartAverageSeries(
                n: n,
                label: "Ao\(n)",
                points: averagePoints[idx],
                bestPoint: bestAveragePoints[idx]
            )
        }
        return ChartData(
            isSessionOnly: isSessionOnly,
            allTimes: allTimes,
            bestTimes: bestTimes,
            averages: series,
            meanTimeMillis: stats.sessionMeanTime
        )
    }
}
