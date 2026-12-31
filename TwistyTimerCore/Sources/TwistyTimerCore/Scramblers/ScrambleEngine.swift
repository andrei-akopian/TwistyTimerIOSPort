import Foundation

/// Scramble engine matching WCA TNoodle v0.12.0 puzzle implementations used by Android Twisty Timer.
///
/// - 2×2×2: Random-state `<U, R, F>` solver (`TwoByTwoSolver`, length 11, min distance 4)
/// - 3×3×3: Symmetry-reduced two-phase Kociemba (`Min2PhaseSolver`, <= 21 moves, min distance 2)
/// - 4×4×4: Three-phase reduction + `Min2PhaseSolver` (`FourByFourSolver`, min distance 2)
/// - 5×5×5 / 6×6×6 / 7×7×7: Random turns matching `CubePuzzle` (60 / 80 / 100 moves)
/// - Skewb: Random-state FCN `<U, L, R, B>` solver (`SkewbSolver`, length 11, min distance 7)
/// - Megaminx: Pochmann 7×10 + coupled `U`/`U'` matching `MegaminxPuzzle`
/// - Pyraminx: Random-state `<U, L, R, B>` + tips solver (`PyraminxSolver`, 11 body moves + tips, min distance 6)
/// - Square-1: Random-state two-phase unfiltered solver (`SquareOneSolver`, matching `SquareOneUnfilteredPuzzle`)
/// - Clock: Random-state WCA pin/dial notation matching `ClockPuzzle`
public enum ScrambleEngine {
    public static func generateScramble(for puzzle: PuzzleType) -> String {
        var rng = SystemRandomNumberGenerator()
        return generateScramble(for: puzzle, using: &rng)
    }

    public static func generateScramble<G: RandomNumberGenerator>(for puzzle: PuzzleType, using rng: inout G) -> String {
        switch puzzle {
        case .twoByTwo:
            return TwoByTwoSolver.generateScramble(using: &rng)
        case .threeByThree:
            return Min2PhaseSolver.generateRandomScramble(using: &rng)
        case .fourByFour:
            return FourByFourSolver.generateScramble(using: &rng)
        case .fiveByFive:
            return generateBigCube(size: 5, length: 60, using: &rng)
        case .sixBySix:
            return generateBigCube(size: 6, length: 80, using: &rng)
        case .sevenBySeven:
            return generateBigCube(size: 7, length: 100, using: &rng)
        case .skewb:
            return SkewbSolver.generateScramble(using: &rng)
        case .megaminx:
            return generateMegaminx(using: &rng)
        case .pyraminx:
            return PyraminxSolver.generateScramble(using: &rng)
        case .square1:
            return SquareOneSolver.generateScramble(using: &rng)
        case .clock:
            return generateClock(using: &rng)
        }
    }

    // MARK: - Big Cubes (5x5 - 7x7, matching TNoodle CubePuzzle.getScrambleSuccessors)

    private struct MoveOption {
        let face: String
        let axis: Int  // 0 = U/D, 1 = L/R, 2 = F/B
        let sliceKey: String
    }

    private static func generateBigCube<G: RandomNumberGenerator>(size: Int, length: Int, using rng: inout G) -> String {
        // Matches CubePuzzle.getSuccessorsWithinSlice((size / 2) - 1, false):
        // - 5x5 (maxSlice 1): U,D,L,R,F,B + Uw,Dw,Lw,Rw,Fw,Bw (12 descriptors)
        // - 6x6 (maxSlice 2): 5x5 + 3Uw,3Rw,3Fw (15 descriptors, skips opposite half of even cube)
        // - 7x7 (maxSlice 2): 6x6 + 3Dw,3Lw,3Bw (18 descriptors)
        var options: [MoveOption] = [
            MoveOption(face: "U", axis: 0, sliceKey: "U0"),
            MoveOption(face: "D", axis: 0, sliceKey: "D0"),
            MoveOption(face: "L", axis: 1, sliceKey: "L0"),
            MoveOption(face: "R", axis: 1, sliceKey: "R0"),
            MoveOption(face: "F", axis: 2, sliceKey: "F0"),
            MoveOption(face: "B", axis: 2, sliceKey: "B0"),
            MoveOption(face: "Uw", axis: 0, sliceKey: "U1"),
            MoveOption(face: "Rw", axis: 1, sliceKey: "R1"),
            MoveOption(face: "Fw", axis: 2, sliceKey: "F1"),
        ]
        if size >= 5 {
            options.append(contentsOf: [
                MoveOption(face: "Dw", axis: 0, sliceKey: "D1"),
                MoveOption(face: "Lw", axis: 1, sliceKey: "L1"),
                MoveOption(face: "Bw", axis: 2, sliceKey: "B1"),
            ])
        }
        if size >= 6 {
            options.append(contentsOf: [
                MoveOption(face: "3Uw", axis: 0, sliceKey: "U2"),
                MoveOption(face: "3Rw", axis: 1, sliceKey: "R2"),
                MoveOption(face: "3Fw", axis: 2, sliceKey: "F2"),
            ])
        }
        if size >= 7 {
            options.append(contentsOf: [
                MoveOption(face: "3Dw", axis: 0, sliceKey: "D2"),
                MoveOption(face: "3Lw", axis: 1, sliceKey: "L2"),
                MoveOption(face: "3Bw", axis: 2, sliceKey: "B2"),
            ])
        }

        let suffixes = ["", "'", "2"]
        let solved = CubeNetState(size: size)
        while true {
            var moves: [String] = []
            moves.reserveCapacity(length)
            var lastAxis = -1
            var usedOnAxis: Set<String> = []

            while moves.count < length {
                let opt = options[Int.random(in: 0..<options.count, using: &rng)]
                if opt.axis == lastAxis && usedOnAxis.contains(opt.sliceKey) {
                    continue
                }
                if opt.axis != lastAxis {
                    lastAxis = opt.axis
                    usedOnAxis.removeAll(keepingCapacity: true)
                }
                usedOnAxis.insert(opt.sliceKey)
                let suffix = suffixes[Int.random(in: 0..<suffixes.count, using: &rng)]
                moves.append(opt.face + suffix)
            }

            let scramble = moves.joined(separator: " ")
            var test = solved
            test.apply(scramble: scramble)
            if test != solved {
                return scramble
            }
        }
    }

    // MARK: - Megaminx (WCA Pochmann 7x10 + coupled U/U', matching MegaminxPuzzle.java)

    private static func generateMegaminx<G: RandomNumberGenerator>(using rng: inout G) -> String {
        var lines: [String] = []
        lines.reserveCapacity(7)
        for _ in 0..<7 {
            var tokens: [String] = []
            tokens.reserveCapacity(11)
            var lastDir = 0
            for j in 0..<10 {
                let axis = (j % 2 == 0) ? "R" : "D"
                lastDir = Int.random(in: 0..<2, using: &rng)
                tokens.append(axis + (lastDir == 0 ? "++" : "--"))
            }
            // In TNoodle MegaminxPuzzle.java: lastDir == 0 (D++) -> U, lastDir == 1 (D--) -> U'
            tokens.append(lastDir == 0 ? "U" : "U'")
            lines.append(tokens.joined(separator: " "))
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Clock (WCA notation matching ClockPuzzle.java)

    private static func generateClock<G: RandomNumberGenerator>(using rng: inout G) -> String {
        let frontMoves = ["UR", "DR", "DL", "UL", "U", "R", "D", "L", "ALL"]
        let backMoves = ["U", "R", "D", "L", "ALL"]
        let pins = ["UR", "DR", "DL", "UL"]

        func dialMove() -> String {
            let val = Int.random(in: -5...6, using: &rng)
            if val < 0 { return "\(abs(val))-" }
            return "\(val)+"
        }

        let solved = ClockState()
        while true {
            var tokens: [String] = []
            tokens.reserveCapacity(19)
            for m in frontMoves {
                tokens.append(m + dialMove())
            }
            tokens.append("y2")
            for m in backMoves {
                tokens.append(m + dialMove())
            }
            for p in pins where Bool.random(using: &rng) {
                tokens.append(p)
            }
            let scramble = tokens.joined(separator: " ")
            var test = solved
            test.apply(scramble: scramble)
            if test.front != solved.front || test.back != solved.back {
                return scramble
            }
        }
    }
}
