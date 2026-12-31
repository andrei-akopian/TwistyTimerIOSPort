import XCTest
@testable import TwistyTimerCore

final class ScramblerAndSolverTests: XCTestCase {
    func testKociembaSolvesScrambledCube() {
        let scrambles = [
            "R U R' U'",
            "D2 L' F2 U R2 B2 D' L F' R U2",
            "F R U' R' U' R U R' F' R U R' U' R' F R F'",
        ]
        for scr in scrambles {
            let scrambled = RubiksCubeState.solved.applying(scramble: scr)
            let solution = KociembaSolver.solve(scrambled)
            XCTAssertFalse(solution.isEmpty, "Empty solution for \(scr)")
            let backToSolved = scrambled.applying(sequence: solution)
            XCTAssertEqual(RubiksCubeState.solved, backToSolved, "Failed to solve \(scr)")
        }
    }

    func testCrossSolverProducesValidCross() {
        let scramble = "R U2 F' L D2 B R' U' F2 L2"
        let state = RubiksCubeState.solved.applying(scramble: scramble)
        let solutions = CrossSolver.solve(state: state, maxSolutions: 3)
        XCTAssertFalse(solutions.isEmpty)
        for sol in solutions {
            let after = state.applying(sequence: sol)
            for edgeIdx in 8..<12 {
                XCTAssertEqual(UInt8(edgeIdx), after.edgesPermutation[edgeIdx])
                XCTAssertEqual(0, after.edgesOrientation[edgeIdx])
            }
        }
    }

    func testXCrossSolverProducesValidXCross() {
        let scramble = "R U R' U' F' U' F D R' U R"
        let state = RubiksCubeState.solved.applying(scramble: scramble)
        let solutions = XCrossSolver.solve(state: state, maxSolutions: 2)
        XCTAssertFalse(solutions.isEmpty)
        for sol in solutions {
            let after = state.applying(sequence: sol)
            for edgeIdx in 8..<12 {
                XCTAssertEqual(UInt8(edgeIdx), after.edgesPermutation[edgeIdx])
                XCTAssertEqual(0, after.edgesOrientation[edgeIdx])
            }
            XCTAssertEqual(4, after.cornersPermutation[4])
            XCTAssertEqual(0, after.cornersOrientation[4])
            XCTAssertEqual(0, after.edgesPermutation[0])
            XCTAssertEqual(0, after.edgesOrientation[0])
        }
    }

    func testAllElevenScramblersAndSimulators() {
        for puzzle in PuzzleType.allCases {
            let scramble = ScrambleEngine.generateScramble(for: puzzle)
            XCTAssertFalse(scramble.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty scramble for \(puzzle)")
            let visual = PuzzleVisualState.simulate(puzzle: puzzle, scramble: scramble)
            switch (puzzle, visual) {
            case (.twoByTwo, .cube(let c)): XCTAssertEqual(2, c.size)
            case (.threeByThree, .cube(let c)): XCTAssertEqual(3, c.size)
            case (.fourByFour, .cube(let c)): XCTAssertEqual(4, c.size)
            case (.fiveByFive, .cube(let c)): XCTAssertEqual(5, c.size)
            case (.sixBySix, .cube(let c)): XCTAssertEqual(6, c.size)
            case (.sevenBySeven, .cube(let c)): XCTAssertEqual(7, c.size)
            case (.pyraminx, .pyraminx): break
            case (.skewb, .skewb): break
            case (.megaminx, .megaminx): break
            case (.square1, .square1): break
            case (.clock, .clock): break
            default: XCTFail("Mismatched visual state for \(puzzle)")
            }
        }
    }

    func testTrainerScramblerOLLAndPLL() {
        XCTAssertNil(TrainerScrambler.generateScramble(subset: .oll, selectedCases: []))
        let ollScr = TrainerScrambler.generateScramble(subset: .oll, selectedCases: ["OLL 01", "OLL 27"])
        XCTAssertNotNil(ollScr)
        XCTAssertFalse(ollScr!.isEmpty)

        let pllScr = TrainerScrambler.generateScramble(subset: .pll, selectedCases: ["T", "Ua"])
        XCTAssertNotNil(pllScr)
        XCTAssertFalse(pllScr!.isEmpty)
    }

    func testPuzzleScrambleGeneratorSupportsSeededBenchmarking() {
        let generator: any PuzzleScrambleGenerating = DefaultPuzzleScrambleGenerator()
        for puzzle in PuzzleType.allCases {
            var firstRNG = SeededTestRandomNumberGenerator(seed: 42)
            var secondRNG = SeededTestRandomNumberGenerator(seed: 42)
            let first = generator.generateScramble(for: puzzle, using: &firstRNG)
            let second = generator.generateScramble(for: puzzle, using: &secondRNG)
            XCTAssertEqual(first, second, "Seeded scramble not deterministic for \(puzzle)")
        }
    }

    func testTNoodleMoveCountsAndFormats() {
        var rng = SeededTestRandomNumberGenerator(seed: 123)

        // 2x2: exactly 11 moves in <U, R, F>
        let s2 = ScrambleEngine.generateScramble(for: .twoByTwo, using: &rng)
        let t2 = s2.split(separator: " ").map(String.init)
        XCTAssertEqual(t2.count, 11, "2x2 scramble: \(s2)")
        XCTAssertTrue(t2.allSatisfy { Set(["U","U2","U'","R","R2","R'","F","F2","F'"]).contains($0) })

        // 3x3: <= 21 moves, solves back to identity
        let s3 = ScrambleEngine.generateScramble(for: .threeByThree, using: &rng)
        let t3 = s3.split(separator: " ").map(String.init)
        XCTAssertTrue((2...21).contains(t3.count), "3x3 scramble length \(t3.count): \(s3)")
        let st3 = RubiksCubeState.solved.applying(scramble: s3)
        let sol3 = KociembaSolver.solve(st3)
        XCTAssertEqual(RubiksCubeState.solved, st3.applying(sequence: sol3))

        // 4x4: valid <U,D,L,R,F,B,Uw,Rw,Fw>
        let s4 = ScrambleEngine.generateScramble(for: .fourByFour, using: &rng)
        let t4 = s4.split(separator: " ").map(String.init)
        let allowed4 = Set(["U","U2","U'","D","D2","D'","L","L2","L'","R","R2","R'","F","F2","F'","B","B2","B'","Uw","Uw2","Uw'","Rw","Rw2","Rw'","Fw","Fw2","Fw'"])
        XCTAssertTrue(t4.count >= 30 && t4.allSatisfy { allowed4.contains($0) }, "4x4 scramble: \(s4)")

        // 5x5 / 6x6 / 7x7 exact lengths
        XCTAssertEqual(ScrambleEngine.generateScramble(for: .fiveByFive, using: &rng).split(separator: " ").count, 60)
        XCTAssertEqual(ScrambleEngine.generateScramble(for: .sixBySix, using: &rng).split(separator: " ").count, 80)
        XCTAssertEqual(ScrambleEngine.generateScramble(for: .sevenBySeven, using: &rng).split(separator: " ").count, 100)

        // Skewb: exactly 11 moves in <U, L, R, B>
        let sSkewb = ScrambleEngine.generateScramble(for: .skewb, using: &rng)
        let tSkewb = sSkewb.split(separator: " ").map(String.init)
        XCTAssertEqual(tSkewb.count, 11, "Skewb scramble: \(sSkewb)")
        XCTAssertTrue(tSkewb.allSatisfy { Set(["U","U'","L","L'","R","R'","B","B'"]).contains($0) })

        // Megaminx: 7 rows, 11 tokens each, D++ -> U and D-- -> U'
        let sMega = ScrambleEngine.generateScramble(for: .megaminx, using: &rng)
        let lines = sMega.split(separator: "\n").map(String.init)
        XCTAssertEqual(lines.count, 7)
        for line in lines {
            let toks = line.split(separator: " ").map(String.init)
            XCTAssertEqual(toks.count, 11)
            XCTAssertEqual(toks[10], toks[9] == "D++" ? "U" : "U'")
        }

        // Pyraminx: 11 body moves + 0..4 tips
        let sPyra = ScrambleEngine.generateScramble(for: .pyraminx, using: &rng)
        let tPyra = sPyra.split(separator: " ").map(String.init)
        let body = tPyra.filter { $0.first?.isUppercase == true }
        let tips = tPyra.filter { $0.first?.isLowercase == true }
        XCTAssertEqual(body.count, 11, "Pyra scramble: \(sPyra)")
        XCTAssertTrue((0...4).contains(tips.count), "Pyra tips: \(sPyra)")

        // Square-1: parses legally
        let sSq1 = ScrambleEngine.generateScramble(for: .square1, using: &rng)
        XCTAssertTrue(sSq1.contains("/") && sSq1.contains("("), "Sq1 scramble: \(sSq1)")

        // Clock: contains y2 and 14 dial moves + 0..4 pins
        let sClk = ScrambleEngine.generateScramble(for: .clock, using: &rng)
        let tClk = sClk.split(separator: " ").map(String.init)
        XCTAssertTrue(tClk.contains("y2"))
        XCTAssertTrue((15...19).contains(tClk.count), "Clock scramble: \(sClk)")
    }

    func testMin2PhaseCubieCubeMappingMatchesAllBaseMoves() {
        for (name, rcsMove) in RubiksCubeState.moves {
            let cc = Min2PhaseSolver.toCubieCube(rcsMove)
            XCTAssertEqual(cc.verify(), 0, "Invalid cubie cube for move \(name)")
            let sol = Min2PhaseSolver.solve(state: rcsMove)
            XCTAssertEqual(sol.count, 1, "Expected 1-move solution for \(name), got \(sol)")
            XCTAssertEqual(RubiksCubeState.solved, rcsMove.applying(sequence: sol), "Solution \(sol) failed for \(name)")
        }
    }

    func testSimulatorGroupIdentities() {
        // 3x3: R^4 == identity, R R' == identity
        var cube = CubeNetState(size: 3)
        let solvedCube = cube
        cube.apply(scramble: "R R R R")
        XCTAssertEqual(solvedCube, cube)
        cube.apply(scramble: "F U R' U' F' F U R U' F'")
        XCTAssertEqual(solvedCube, cube)

        // 4x4 wide turn order 4
        var cube4 = CubeNetState(size: 4)
        let solved4 = cube4
        cube4.apply(scramble: "Rw Rw Rw Rw")
        XCTAssertEqual(solved4, cube4)

        // Pyraminx move order 3
        var pyra = PyraminxState()
        let solvedPyra = pyra
        pyra.apply(scramble: "U U U L L L R R R B B B")
        XCTAssertEqual(solvedPyra, pyra)

        // Skewb move order 3
        var skewb = SkewbState()
        let solvedSkewb = skewb
        skewb.apply(scramble: "U U U L L L R R R B B B")
        XCTAssertEqual(solvedSkewb, skewb)

        // Megaminx R++ * 5 == identity, D++ * 5 == identity, R++ R-- == identity
        var mega = MegaminxState()
        let solvedMega = mega
        mega.apply(scramble: "R++ R++ R++ R++ R++")
        XCTAssertEqual(solvedMega, mega)
        mega.apply(scramble: "D++ D++ D++ D++ D++")
        XCTAssertEqual(solvedMega, mega)
        mega.apply(scramble: "R++ R-- D++ D--")
        XCTAssertEqual(solvedMega, mega)

        // Square-1 / / == identity and (6,0) / is a 3-cycle on (topL, topR, botR) toggling middleFlipped
        var sq1 = Square1State()
        let solvedSq1 = sq1
        sq1.apply(scramble: "/ /")
        XCTAssertEqual(solvedSq1, sq1)
        sq1.apply(scramble: "(6,0) / (6,0) / (6,0) / (6,0) / (6,0) / (6,0) /")
        XCTAssertEqual(solvedSq1, sq1)

        // Clock ALL12+ == identity
        var clk = ClockState()
        let solvedClk = clk
        clk.apply(scramble: "ALL12+")
        XCTAssertEqual(solvedClk.front, clk.front)
        XCTAssertEqual(solvedClk.back, clk.back)
    }
}

private struct SeededTestRandomNumberGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed
    }

    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1
        return state
    }
}
