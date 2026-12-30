import Foundation

/// A sorted multiset of `Int64` solve times tracking non-DNF sum, minimum, and maximum.
/// Replaces Android's `AverageComponent` + `RedBlackTree<Long>`.
public struct SortedMultiset: Sendable {
    private var values: [Int64] = []
    public private(set) var sum: Int64 = AverageCalculator.unknown

    public init() {}

    public var count: Int { values.count }
    public var isEmpty: Bool { values.isEmpty }

    public var least: Int64 {
        values.first ?? AverageCalculator.unknown
    }

    public var greatest: Int64 {
        values.last ?? AverageCalculator.unknown
    }

    public mutating func insert(_ value: Int64) {
        let idx = insertionIndex(for: value)
        values.insert(value, at: idx)
        if value != AverageCalculator.dnf {
            sum = (sum == AverageCalculator.unknown ? 0 : sum) + value
        }
    }

    public mutating func remove(_ value: Int64) {
        let idx = insertionIndex(for: value)
        if idx < values.count && values[idx] == value {
            values.remove(at: idx)
            if value != AverageCalculator.dnf && sum != AverageCalculator.unknown && sum != 0 {
                sum -= value
            }
        }
    }

    private func insertionIndex(for value: Int64) -> Int {
        var low = 0
        var high = values.count
        while low < high {
            let mid = (low + high) / 2
            if values[mid] < value {
                low = mid + 1
            } else {
                high = mid
            }
        }
        return low
    }
}

/// Exact port of Android's `AverageCalculator.java`.
public final class AverageCalculator {
    public static let dnf: Int64 = Int64(Int32.max)
    public static let unknown: Int64 = -666
    private static let minNToAllowOneDNF = 5

    public enum Error: Swift.Error {
        case invalidN(Int)
    }

    public struct AverageOfN: Equatable, Sendable {
        public let times: [Int64]?
        public let average: Int64
        public let bestTimeIndex: Int
        public let worstTimeIndex: Int
        public let lowerTrimSum: Int64
        public let middleTrimSum: Int64
        public let upperTrimSum: Int64
    }

    public let n: Int
    private let disqualifyDNFs: Bool = true
    private var times: [Int64]

    public private(set) var upperTrim = SortedMultiset()
    public private(set) var middleTrim = SortedMultiset()
    public private(set) var lowerTrim = SortedMultiset()

    private let lowerTrimBound: Int
    private let upperTrimBound: Int
    private let trimSize: Int
    private let numAcceptableDNFs: Int

    private var nextIndex: Int = 0
    public private(set) var numSolves: Int = 0
    private var numCurrentDNFs: Int = 0
    public private(set) var numDNFSolves: Int = 0

    // Welford online variance
    private var mean: Double = 0
    private var varianceM2: Double = 0
    private var variance: Int64 = AverageCalculator.unknown

    private var currentSum: Int64 = AverageCalculator.unknown
    public private(set) var totalTime: Int64 = AverageCalculator.unknown
    private var currentBestTime: Int64 = AverageCalculator.unknown
    private var currentWorstTime: Int64 = AverageCalculator.unknown
    public private(set) var currentAverage: Int64 = AverageCalculator.unknown
    public private(set) var bestTime: Int64 = AverageCalculator.unknown
    public private(set) var worstTime: Int64 = AverageCalculator.unknown
    public private(set) var bestAverage: Int64 = AverageCalculator.unknown

    public init(n: Int, trimPercent: Int) {
        precondition(n > 0, "Number of solves must be > 0: \(n)")
        self.n = n
        self.times = Array(repeating: 0, count: n)
        self.trimSize = Int(ceil(Double(n) * (Double(trimPercent) / 100.0)))
        self.numAcceptableDNFs = self.trimSize
        self.lowerTrimBound = self.trimSize
        self.upperTrimBound = n - self.trimSize
        reset()
    }

    /// Safe throwing initializer mirroring Java's `IllegalArgumentException`.
    public convenience init(validatingN n: Int, trimPercent: Int) throws {
        guard n > 0 else {
            throw Error.invalidN(n)
        }
        self.init(n: n, trimPercent: trimPercent)
    }

    public func reset() {
        times = Array(repeating: 0, count: n)
        nextIndex = 0
        numSolves = 0
        numCurrentDNFs = 0
        numDNFSolves = 0

        mean = 0
        varianceM2 = 0
        variance = Self.unknown

        middleTrim = SortedMultiset()
        lowerTrim = SortedMultiset()
        upperTrim = SortedMultiset()

        currentSum = Self.unknown
        totalTime = Self.unknown
        currentBestTime = Self.unknown
        currentWorstTime = Self.unknown
        currentAverage = Self.unknown
        bestTime = Self.unknown
        worstTime = Self.unknown
        bestAverage = Self.unknown
    }

    public var meanTime: Int64 {
        let truncated = Int64(mean)
        return truncated != 0 ? truncated : Self.unknown
    }

    public var standardDeviation: Int64 {
        variance != Self.unknown ? Int64(sqrt(Double(variance))) : Self.unknown
    }

    public func addTime(_ time: Int64) {
        guard time > 0 || time == Self.dnf else {
            return
        }

        numSolves += 1
        let ejectedTime: Int64

        if numSolves >= n {
            if nextIndex == n {
                nextIndex = 0
            }
            ejectedTime = times[nextIndex]

            if numSolves == n {
                times[nextIndex] = time
                let sorted = times.sorted()
                for (count, solve) in sorted.enumerated() {
                    if count < lowerTrimBound {
                        lowerTrim.insert(solve)
                    } else if count >= upperTrimBound {
                        upperTrim.insert(solve)
                    } else {
                        middleTrim.insert(solve)
                    }
                }
            }
        } else {
            ejectedTime = Self.unknown
        }

        times[nextIndex] = time
        nextIndex += 1

        updateDNFCounts(added: time, ejected: ejectedTime)
        updateCurrentBestAndWorstTimes(added: time, ejected: ejectedTime)
        updateSums(added: time, ejected: ejectedTime)
        updateCurrentTrims(added: time, ejected: ejectedTime)
        updateVariance(added: time)
        updateCurrentAverage()
        updateAllTimeBestAndWorstTimes()
        updateAllTimeBestAverage()
    }

    public func addTimes(_ values: [Int64]) {
        for value in values {
            addTime(value)
        }
    }

    public func addTimes(_ values: Int64...) {
        for value in values {
            addTime(value)
        }
    }

    private func updateDNFCounts(added: Int64, ejected: Int64) {
        if added == Self.dnf {
            numCurrentDNFs += 1
            numDNFSolves += 1
        }
        if ejected == Self.dnf {
            numCurrentDNFs -= 1
        }
    }

    private func updateCurrentBestAndWorstTimes(added: Int64, ejected: Int64) {
        if added == Self.dnf {
            if ejected == currentBestTime || ejected == currentWorstTime {
                currentBestTime = Self.unknown
                currentWorstTime = Self.unknown
            }
        } else {
            if currentBestTime == Self.unknown || added <= currentBestTime {
                currentBestTime = added
            } else if ejected == currentBestTime {
                currentBestTime = Self.unknown
            }

            if currentWorstTime == Self.unknown || added >= currentWorstTime {
                currentWorstTime = added
            } else if ejected == currentWorstTime {
                currentWorstTime = Self.unknown
            }
        }

        let numCurrentSolves = min(numSolves, n)
        if numCurrentDNFs != numCurrentSolves && (currentBestTime == Self.unknown || currentWorstTime == Self.unknown) {
            currentBestTime = Int64.max
            currentWorstTime = 0
            for i in 0..<numCurrentSolves {
                let t = times[i]
                if t != Self.dnf {
                    currentBestTime = min(currentBestTime, t)
                    currentWorstTime = max(currentWorstTime, t)
                }
            }
        }
    }

    private func updateCurrentTrims(added: Int64, ejected: Int64) {
        if numSolves > n && lowerTrimBound > 0 {
            if ejected <= lowerTrim.greatest {
                lowerTrim.remove(ejected)
                if added <= middleTrim.least {
                    lowerTrim.insert(added)
                } else if added >= upperTrim.least {
                    let midLeast = middleTrim.least
                    lowerTrim.insert(midLeast)
                    middleTrim.remove(midLeast)
                    let upLeast = upperTrim.least
                    middleTrim.insert(upLeast)
                    upperTrim.remove(upLeast)
                    upperTrim.insert(added)
                } else {
                    let midLeast = middleTrim.least
                    lowerTrim.insert(midLeast)
                    middleTrim.remove(midLeast)
                    middleTrim.insert(added)
                }
            } else if ejected >= upperTrim.least {
                upperTrim.remove(ejected)
                if added >= middleTrim.greatest {
                    upperTrim.insert(added)
                } else if added <= lowerTrim.greatest {
                    let midGreatest = middleTrim.greatest
                    upperTrim.insert(midGreatest)
                    middleTrim.remove(midGreatest)
                    let lowGreatest = lowerTrim.greatest
                    middleTrim.insert(lowGreatest)
                    lowerTrim.remove(lowGreatest)
                    lowerTrim.insert(added)
                } else {
                    let midGreatest = middleTrim.greatest
                    upperTrim.insert(midGreatest)
                    middleTrim.remove(midGreatest)
                    middleTrim.insert(added)
                }
            } else {
                middleTrim.remove(ejected)
                if added >= upperTrim.least {
                    let upLeast = upperTrim.least
                    middleTrim.insert(upLeast)
                    upperTrim.remove(upLeast)
                    upperTrim.insert(added)
                } else if added <= lowerTrim.greatest {
                    let lowGreatest = lowerTrim.greatest
                    middleTrim.insert(lowGreatest)
                    lowerTrim.remove(lowGreatest)
                    lowerTrim.insert(added)
                } else {
                    middleTrim.insert(added)
                }
            }
        } else if numSolves > n {
            middleTrim.remove(ejected)
            middleTrim.insert(added)
        }
    }

    private func updateSums(added: Int64, ejected: Int64) {
        if added != Self.dnf {
            currentSum = added + (currentSum == Self.unknown ? 0 : currentSum)
            totalTime = added + (totalTime == Self.unknown ? 0 : totalTime)
        }
        if ejected != Self.dnf && ejected != Self.unknown {
            currentSum -= ejected
        }
        if currentSum == 0 {
            currentSum = Self.unknown
        }
    }

    private func updateVariance(added: Int64) {
        let totalValidSolves = Int64(numSolves - numDNFSolves)
        if added != Self.dnf {
            let delta = Double(added) - mean
            mean += delta / Double(totalValidSolves)
            let delta2 = Double(added) - mean
            varianceM2 += delta * delta2
        }
        if totalValidSolves > 2 {
            variance = Int64(varianceM2 / Double(totalValidSolves - 1))
        }
    }

    private func updateCurrentAverage() {
        if numSolves < n {
            currentAverage = Self.unknown
        } else if numCurrentDNFs == n {
            currentAverage = Self.dnf
        } else if !disqualifyDNFs && numCurrentDNFs == n - 1 {
            currentAverage = currentBestTime
        } else if n >= Self.minNToAllowOneDNF {
            if disqualifyDNFs && numCurrentDNFs > numAcceptableDNFs {
                currentAverage = Self.dnf
            } else {
                let denominator = Int64(n - (trimSize * 2) - (numCurrentDNFs > 1 ? numCurrentDNFs - 1 : 0))
                if denominator > 0 && middleTrim.sum != Self.unknown {
                    currentAverage = middleTrim.sum / denominator
                } else {
                    currentAverage = Self.dnf
                }
            }
        } else {
            if disqualifyDNFs && numCurrentDNFs > 0 {
                currentAverage = Self.dnf
            } else {
                currentAverage = currentSum / Int64(n - numCurrentDNFs)
            }
        }
    }

    private func updateAllTimeBestAndWorstTimes() {
        if bestTime == Self.unknown {
            bestTime = currentBestTime
        } else if currentBestTime != Self.unknown {
            bestTime = min(bestTime, currentBestTime)
        }

        if worstTime == Self.unknown {
            worstTime = currentWorstTime
        } else if currentWorstTime != Self.unknown {
            worstTime = max(worstTime, currentWorstTime)
        }
    }

    private func updateAllTimeBestAverage() {
        if bestAverage == Self.unknown || bestAverage == Self.dnf {
            bestAverage = currentAverage
        } else if currentAverage != Self.dnf && currentAverage != Self.unknown {
            bestAverage = min(bestAverage, currentAverage)
        }
    }

    public func averageOfN() -> AverageOfN {
        let lowerSum = lowerTrim.sum
        let middleSum = middleTrim.sum
        let upperSum = upperTrim.sum

        guard currentAverage != Self.unknown && numSolves >= n else {
            return AverageOfN(
                times: nil,
                average: currentAverage,
                bestTimeIndex: -1,
                worstTimeIndex: -1,
                lowerTrimSum: lowerSum,
                middleTrimSum: middleSum,
                upperTrimSum: upperSum
            )
        }

        let oldestIndex = nextIndex == n ? 0 : nextIndex
        var ordered: [Int64] = []
        ordered.reserveCapacity(n)
        ordered.append(contentsOf: times[oldestIndex..<n])
        if oldestIndex > 0 {
            ordered.append(contentsOf: times[0..<oldestIndex])
        }

        var bestIdx = -1
        var worstIdx = -1

        if n >= Self.minNToAllowOneDNF && n > numCurrentDNFs {
            let bestTarget = (n - numCurrentDNFs > 1) ? currentBestTime : Self.unknown
            let worstTarget = numCurrentDNFs == 0 ? currentWorstTime : Self.dnf

            for i in 0..<n {
                if bestIdx != -1 && worstIdx != -1 {
                    break
                }
                if bestIdx == -1 && ordered[i] == bestTarget {
                    bestIdx = i
                } else if worstIdx == -1 && ordered[i] == worstTarget {
                    worstIdx = i
                }
            }
        }

        return AverageOfN(
            times: ordered,
            average: currentAverage,
            bestTimeIndex: bestIdx,
            worstTimeIndex: worstIdx,
            lowerTrimSum: lowerSum,
            middleTrimSum: middleSum,
            upperTrimSum: upperSum
        )
    }

    /// Translates `AverageCalculator.unknown` -> `0`, `AverageCalculator.dnf` -> `TimeFormatter.timeDNF`.
    public static func translate(_ time: Int64) -> Int64 {
        if time == unknown { return 0 }
        if time == dnf { return TimeFormatter.timeDNF }
        return time
    }
}
