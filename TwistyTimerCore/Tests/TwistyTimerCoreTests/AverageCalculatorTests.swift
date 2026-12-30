import XCTest
@testable import TwistyTimerCore

final class AverageCalculatorTests: XCTestCase {
    private let dnf = AverageCalculator.dnf
    private let unknown = AverageCalculator.unknown

    func testCreateOne() {
        let ac = AverageCalculator(n: 1, trimPercent: 10)
        XCTAssertEqual(1, ac.n)
        XCTAssertEqual(0, ac.numSolves)
        XCTAssertEqual(0, ac.numDNFSolves)
        XCTAssertEqual(unknown, ac.currentAverage)
        XCTAssertEqual(unknown, ac.bestAverage)
        XCTAssertEqual(unknown, ac.bestTime)
        XCTAssertEqual(unknown, ac.worstTime)
        XCTAssertEqual(unknown, ac.totalTime)
        XCTAssertEqual(unknown, ac.meanTime)
        XCTAssertEqual(unknown, ac.standardDeviation)
    }

    func testCreateThree() {
        let ac = AverageCalculator(n: 3, trimPercent: 0)
        XCTAssertEqual(3, ac.n)
        XCTAssertEqual(unknown, ac.currentAverage)
    }

    func testCreateFailure() {
        XCTAssertThrowsError(try AverageCalculator(validatingN: 0, trimPercent: 0))
        XCTAssertThrowsError(try AverageCalculator(validatingN: -1, trimPercent: 0))
    }

    func testAddTime() {
        let ac = AverageCalculator(n: 5, trimPercent: 20)
        ac.addTime(dnf)
        XCTAssertEqual(1, ac.numSolves)
        XCTAssertEqual(1, ac.numDNFSolves)
        XCTAssertEqual(unknown, ac.bestTime)
        XCTAssertEqual(unknown, ac.standardDeviation)

        ac.addTime(500)
        XCTAssertEqual(2, ac.numSolves)
        XCTAssertEqual(500, ac.bestTime)
        XCTAssertEqual(500, ac.worstTime)
        XCTAssertEqual(500, ac.totalTime)
        XCTAssertEqual(500, ac.meanTime)
        XCTAssertEqual(unknown, ac.standardDeviation)

        ac.addTime(300)
        XCTAssertEqual(300, ac.bestTime)
        XCTAssertEqual(500, ac.worstTime)
        XCTAssertEqual(800, ac.totalTime)
        XCTAssertEqual(400, ac.meanTime)
        XCTAssertEqual(unknown, ac.standardDeviation)

        ac.addTime(1000)
        XCTAssertEqual(1800, ac.totalTime)
        XCTAssertEqual(600, ac.meanTime)
        XCTAssertEqual(360, ac.standardDeviation)

        ac.addTime(dnf)
        XCTAssertEqual(5, ac.numSolves)
        XCTAssertEqual(300, ac.bestTime)
        XCTAssertEqual(1000, ac.worstTime)
        XCTAssertEqual(600, ac.meanTime)
        XCTAssertEqual(360, ac.standardDeviation)
    }

    func testAddTimes() {
        let ac = AverageCalculator(n: 5, trimPercent: 20)
        ac.addTimes([])
        XCTAssertEqual(0, ac.numSolves)
        ac.addTimes(dnf, 500, 300, dnf)
        XCTAssertEqual(4, ac.numSolves)
        XCTAssertEqual(2, ac.numDNFSolves)
        XCTAssertEqual(300, ac.bestTime)
        XCTAssertEqual(500, ac.worstTime)
        XCTAssertEqual(800, ac.totalTime)
        XCTAssertEqual(400, ac.meanTime)
    }

    func testAverageOfOne() {
        let ac = AverageCalculator(n: 1, trimPercent: 0)
        ac.addTime(500)
        XCTAssertEqual(500, ac.currentAverage)
        XCTAssertEqual(500, ac.bestAverage)
        ac.addTime(300)
        XCTAssertEqual(300, ac.currentAverage)
        XCTAssertEqual(300, ac.bestAverage)
        ac.addTime(dnf)
        XCTAssertEqual(dnf, ac.currentAverage)
        XCTAssertEqual(300, ac.bestAverage)
        ac.addTime(1000)
        XCTAssertEqual(1000, ac.currentAverage)
        XCTAssertEqual(300, ac.bestAverage)
    }

    func testAverageOfThreeDisqualifyDNFs() {
        let ac = AverageCalculator(n: 3, trimPercent: 0)
        ac.addTimes(500, 250, 150)
        XCTAssertEqual(300, ac.currentAverage)
        XCTAssertEqual(300, ac.bestAverage)
        XCTAssertEqual(180, ac.standardDeviation)

        ac.addTimes(dnf, 800)
        XCTAssertEqual(dnf, ac.currentAverage)
        XCTAssertEqual(425, ac.meanTime)
        XCTAssertEqual(290, ac.standardDeviation)

        ac.addTimes(100)
        XCTAssertEqual(dnf, ac.currentAverage)
        XCTAssertEqual(360, ac.meanTime)

        ac.addTimes(900)
        XCTAssertEqual(600, ac.currentAverage)
        XCTAssertEqual(300, ac.bestAverage)
        XCTAssertEqual(450, ac.meanTime)
        XCTAssertEqual(340, ac.standardDeviation)

        ac.addTimes(90, 210, 300)
        XCTAssertEqual(200, ac.currentAverage)
        XCTAssertEqual(200, ac.bestAverage)
        XCTAssertEqual(366, ac.meanTime)
        XCTAssertEqual(301, ac.standardDeviation)
    }

    func testAverageOfFiveDisqualifyDNFs() {
        let ac = AverageCalculator(n: 5, trimPercent: 20)
        ac.addTimes(500, 250, 150, 400, 200)
        XCTAssertEqual(283, ac.currentAverage)
        XCTAssertEqual(283, ac.bestAverage)

        ac.addTimes(dnf, 800)
        XCTAssertEqual(466, ac.currentAverage)
        XCTAssertEqual(283, ac.bestAverage)

        ac.addTimes(300)
        XCTAssertEqual(500, ac.currentAverage)

        ac.addTimes(dnf)
        XCTAssertEqual(dnf, ac.currentAverage)
        XCTAssertEqual(283, ac.bestAverage)

        ac.reset()
        XCTAssertEqual(5, ac.n)
        XCTAssertEqual(0, ac.numSolves)
        XCTAssertEqual(unknown, ac.currentAverage)
    }

    func testAverageOfNDetailsForFive() {
        let ac = AverageCalculator(n: 5, trimPercent: 20)
        ac.addTimes(500, 150, 250, 600)
        XCTAssertNil(ac.averageOfN().times)
        XCTAssertEqual(-1, ac.averageOfN().bestTimeIndex)

        ac.addTime(350)
        var aoN = ac.averageOfN()
        XCTAssertEqual([500, 150, 250, 600, 350], aoN.times)
        XCTAssertEqual(366, aoN.average)
        XCTAssertEqual(1, aoN.bestTimeIndex)
        XCTAssertEqual(3, aoN.worstTimeIndex)

        ac.addTime(dnf)
        aoN = ac.averageOfN()
        XCTAssertEqual([150, 250, 600, 350, dnf], aoN.times)
        XCTAssertEqual(400, aoN.average)
        XCTAssertEqual(0, aoN.bestTimeIndex)
        XCTAssertEqual(4, aoN.worstTimeIndex)

        ac.addTime(dnf)
        aoN = ac.averageOfN()
        XCTAssertEqual(dnf, aoN.average)
        XCTAssertEqual(0, aoN.bestTimeIndex)
        XCTAssertEqual(3, aoN.worstTimeIndex)

        ac.addTimes(dnf, dnf)
        aoN = ac.averageOfN()
        XCTAssertEqual(-1, aoN.bestTimeIndex)
        XCTAssertEqual(1, aoN.worstTimeIndex)

        ac.addTime(dnf)
        aoN = ac.averageOfN()
        XCTAssertEqual(-1, aoN.bestTimeIndex)
        XCTAssertEqual(-1, aoN.worstTimeIndex)

        ac.addTimes(100, 100, 100, 100, 100)
        aoN = ac.averageOfN()
        XCTAssertEqual(100, aoN.average)
        XCTAssertEqual(0, aoN.bestTimeIndex)
        XCTAssertEqual(1, aoN.worstTimeIndex)
    }

    func testAssortedAverageOfHundred() {
        let ac = AverageCalculator(n: 100, trimPercent: 10)
        let first99: [Int64] = [
            4106, 6118, 7594, 5829, 4544, 8091, 3661, 7461, 9127, 4649,
            6289, 5559, 4911, 2778, 3690, 7496, 6042, 4077, 6107, 9062,
            8412, 7027, 2096, 8129, 7225, 7774, 9106, 8608, 2910, 3268,
            6670, 9233, 5427, 4260, 2510, 4902, 2842, 1386, 9144, 2883,
            6522, 1609, 3463, 7368, 2041, 8208, 5573, 2489, 3846, 9254,
            4228, 6624, 6334, 2105, 7787, 2415, 7456, 8613, 3591, 7811,
            2873, 4597, 7600, 3831, 1202, 8955, 3150, 1163, 7869, 4891,
            3445, 4593, 1901, 8897, 9896, 8528, 4485, 9777, 5749, 8382,
            3508, 1614, 6138, 2029, 4201, 4872, 7465, 8650, 8114, 6320,
            7545, 9130, 3409, 1914, 7372, 4515, 5001, 3146, 7509
        ]
        ac.addTimes(first99)
        XCTAssertEqual(unknown, ac.averageOfN().average)

        ac.addTime(1007)
        XCTAssertEqual(5562, ac.averageOfN().average)

        ac.addTime(9874)
        var aoN = ac.averageOfN()
        XCTAssertEqual(15866, aoN.lowerTrimSum)
        XCTAssertEqual(93603, aoN.upperTrimSum)
        XCTAssertEqual(559351 - (aoN.lowerTrimSum + aoN.upperTrimSum), aoN.middleTrimSum)
        XCTAssertEqual(5623, aoN.average)

        ac.addTimes(1678, 6298, 6)
        aoN = ac.averageOfN()
        XCTAssertEqual(13480, aoN.lowerTrimSum)
        XCTAssertEqual(93603, aoN.upperTrimSum)
        XCTAssertEqual(547792 - (aoN.lowerTrimSum + aoN.upperTrimSum), aoN.middleTrimSum)
        XCTAssertEqual(5508, aoN.average)
    }

    func testTreeSwap() {
        let ac = AverageCalculator(n: 12, trimPercent: 20)
        ac.addTimes(10000, 20000, 30000, 40000, 50000, 60000, 70000, 80000, 90000, 100000, 110000, 120000)
        XCTAssertEqual(65000, ac.averageOfN().average)
        ac.addTime(10000)
        XCTAssertEqual(65000, ac.averageOfN().average)
        ac.addTime(60000)
        XCTAssertEqual(68333, ac.averageOfN().average)
        ac.addTime(120000)
        XCTAssertEqual(76666, ac.averageOfN().average)

        let ac2 = AverageCalculator(n: 12, trimPercent: 20)
        ac2.addTimes(120000, 110000, 100000, 90000, 80000, 70000, 60000, 50000, 40000, 30000, 20000, 10000)
        XCTAssertEqual(65000, ac2.averageOfN().average)
        ac2.addTime(10000)
        XCTAssertEqual(55000, ac2.averageOfN().average)
        ac2.addTime(60000)
        XCTAssertEqual(51666, ac2.averageOfN().average)
        ac2.addTime(120000)
        XCTAssertEqual(51666, ac2.averageOfN().average)

        let ac3 = AverageCalculator(n: 12, trimPercent: 20)
        ac3.addTimes(90000, 80000, 70000, 60000, 50000, 40000, 30000, 20000, 10000, 120000, 110000, 100000)
        XCTAssertEqual(65000, ac3.averageOfN().average)
        ac3.addTime(10000)
        XCTAssertEqual(55000, ac3.averageOfN().average)
        ac3.addTime(60000)
        XCTAssertEqual(51666, ac3.averageOfN().average)
        ac3.addTime(120000)
        XCTAssertEqual(56666, ac3.averageOfN().average)
    }

    func testLargeAverageDNFThreshold() {
        let ac = AverageCalculator(n: 50, trimPercent: 5)
        let values: [Int64] = (1...50).map { Int64($0 * 1000) }
        ac.addTimes(values)
        XCTAssertEqual(25500, ac.currentAverage)

        // trimSize = ceil(50 * 0.05) = 3 -> up to 3 DNFs allowed
        ac.addTimes(dnf, dnf, dnf)
        XCTAssertNotEqual(dnf, ac.currentAverage)
        ac.addTime(dnf)
        XCTAssertEqual(dnf, ac.currentAverage)
    }
}
