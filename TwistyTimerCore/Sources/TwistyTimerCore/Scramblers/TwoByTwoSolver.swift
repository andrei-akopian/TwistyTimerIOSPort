// Port of WCA TNoodle v0.12.0 `puzzle.TwoByTwoSolver` and `puzzle.TwoByTwoCubePuzzle` (GPL-3.0).
// Original authors: WCA TNoodle contributors.

import Foundation

public enum TwoByTwoSolver {
    private static let nPerm = 5040   // 7!
    private static let nOrient = 729  // 3^6
    private static let nMoves = 9
    private static let maxLength = 20
    private static let minScrambleLength = 11
    private static let wcaMinScrambleDistance = 4

    private static let moveToString = ["U", "U2", "U'", "R", "R2", "R'", "F", "F2", "F'"]
    private static let inverseMoveToString = ["U'", "U2", "U", "R'", "R2", "R", "F'", "F2", "F"]
    private static let fact = [1, 1, 2, 6, 24, 120, 720]

    // Grip-cost heuristic constants matching TNoodle TwoByTwoSolver.
    private static let costU = 8
    private static let costULow = 20
    private static let costU2 = 10
    private static let costU3 = 7
    private static let costR = 6
    private static let costR2 = 10
    private static let costR3 = 6
    private static let costF = 10
    private static let costF2 = 30
    private static let costF3 = 19
    private static let costRegrip = 20

    private final class Tables: @unchecked Sendable {
        let movePerm: [Int32]   // [nPerm * 9]
        let moveOrient: [Int32] // [nOrient * 9]
        let prunPerm: [Int8]    // [nPerm]
        let prunOrient: [Int8]  // [nOrient]

        init() {
            var mP = [Int32](repeating: 0, count: nPerm * nMoves)
            var mO = [Int32](repeating: 0, count: nOrient * nMoves)
            var c1 = [Int](repeating: 0, count: 7)
            var c2 = [Int](repeating: 0, count: 7)

            for perm in 0..<nPerm {
                Self.unpackPerm(perm, into: &c1)
                let base = perm * nMoves
                for move in 0..<nMoves {
                    c2 = c1
                    Self.moveCubies(&c2, move: move)
                    mP[base + move] = Int32(Self.packPerm(c2))
                }
            }

            for orient in 0..<nOrient {
                Self.unpackOrient(orient, into: &c1)
                let base = orient * nMoves
                for move in 0..<nMoves {
                    c2 = c1
                    Self.moveCubies(&c2, move: move)
                    mO[base + move] = Int32(Self.packOrient(c2))
                }
            }

            var pP = [Int8](repeating: -1, count: nPerm)
            pP[0] = 0
            var done = 1
            var length: Int8 = 0
            while done < nPerm {
                for perm in 0..<nPerm where pP[perm] == length {
                    let base = perm * nMoves
                    for move in 0..<nMoves {
                        let next = Int(mP[base + move])
                        if pP[next] == -1 {
                            pP[next] = length + 1
                            done += 1
                        }
                    }
                }
                length += 1
            }

            var pO = [Int8](repeating: -1, count: nOrient)
            pO[0] = 0
            done = 1
            length = 0
            while done < nOrient {
                for orient in 0..<nOrient where pO[orient] == length {
                    let base = orient * nMoves
                    for move in 0..<nMoves {
                        let next = Int(mO[base + move])
                        if pO[next] == -1 {
                            pO[next] = length + 1
                            done += 1
                        }
                    }
                }
                length += 1
            }

            self.movePerm = mP
            self.moveOrient = mO
            self.prunPerm = pP
            self.prunOrient = pO
        }

        private static func packPerm(_ cubies: [Int]) -> Int {
            var idx = 0
            var val: UInt64 = 0x6543210
            for i in 0..<6 {
                let v = UInt64(cubies[i] & 0x7) << 2
                idx = (7 - i) * idx + Int((val >> v) & 0x7)
                val &-= (0x1111110 as UInt64) << v
            }
            return idx
        }

        private static func unpackPerm(_ perm: Int, into cubies: inout [Int]) {
            var pRem = perm
            var val: UInt64 = 0x6543210
            for i in 0..<6 {
                let p = fact[6 - i]
                let vIdx = pRem / p
                pRem -= vIdx * p
                let shift = UInt64(vIdx << 2)
                cubies[i] = Int((val >> shift) & 0x7)
                let mask: UInt64 = (1 << shift) - 1
                val = (val & mask) + ((val >> 4) & ~mask)
            }
            cubies[6] = Int(val)
        }

        private static func packOrient(_ cubies: [Int]) -> Int {
            var ori = 0
            for i in 0..<6 {
                ori = 3 * ori + (cubies[i] >> 3)
            }
            return ori
        }

        private static func unpackOrient(_ ori: Int, into cubies: inout [Int]) {
            var oRem = ori
            var sumOri = 0
            for i in stride(from: 5, through: 0, by: -1) {
                let digit = oRem % 3
                cubies[i] = digit << 3
                sumOri += digit
                oRem /= 3
            }
            cubies[6] = ((42424242 - sumOri) % 3) << 3
        }

        private static func cycle(_ cubies: inout [Int], _ a: Int, _ b: Int, _ c: Int, _ d: Int, times: Int) {
            for _ in 0..<times {
                let temp = cubies[d]
                cubies[d] = cubies[c]
                cubies[c] = cubies[b]
                cubies[b] = cubies[a]
                cubies[a] = temp
            }
        }

        private static func cycleAndOrient(_ cubies: inout [Int], _ a: Int, _ b: Int, _ c: Int, _ d: Int, times: Int) {
            for _ in 0..<times {
                let temp = cubies[d]
                cubies[d] = (cubies[c] + 8) % 24
                cubies[c] = (cubies[b] + 16) % 24
                cubies[b] = (cubies[a] + 8) % 24
                cubies[a] = (temp + 16) % 24
            }
        }

        private static func moveCubies(_ cubies: inout [Int], move: Int) {
            let face = move / 3
            let times = (move % 3) + 1
            switch face {
            case 0: // U
                cycle(&cubies, 1, 3, 2, 0, times: times)
            case 1: // R
                cycleAndOrient(&cubies, 0, 2, 6, 4, times: times)
            case 2: // F
                cycleAndOrient(&cubies, 1, 0, 4, 5, times: times)
            default:
                break
            }
        }
    }

    private static let tables = Tables()

    public static func warmUp() {
        _ = tables
    }

    /// Generates a WCA-style random-state 2x2x2 scramble matching TNoodle v0.12.0 (`TwoByTwoCubePuzzle`).
    /// Always 11 moves in `<U, R, F>`, with optimal distance >= 4 from solved.
    public static func generateScramble<G: RandomNumberGenerator>(using rng: inout G) -> String {
        let t = tables
        while true {
            let perm = Int.random(in: 0..<nPerm, using: &rng)
            let orient = Int.random(in: 0..<nOrient, using: &rng)
            if solve(perm: perm, orient: orient, desiredLength: wcaMinScrambleDistance - 1, exactLength: false, inverse: false, tables: t) != nil {
                continue
            }
            if let scramble = solve(perm: perm, orient: orient, desiredLength: minScrambleLength, exactLength: true, inverse: true, tables: t) {
                return scramble
            }
        }
    }

    private static func solve(
        perm: Int,
        orient: Int,
        desiredLength: Int,
        exactLength: Bool,
        inverse: Bool,
        tables t: Tables
    ) -> String? {
        var solution = [Int](repeating: 0, count: maxLength)
        var bestSolution = [Int](repeating: 0, count: maxLength + 1)
        var found = false
        var length = exactLength ? desiredLength : 0

        while length <= desiredLength {
            bestSolution[length] = 42424242
            if search(
                perm: perm,
                orient: orient,
                depth: 0,
                length: length,
                lastMove: 42,
                solution: &solution,
                bestSolution: &bestSolution,
                tables: t
            ) {
                found = true
                break
            }
            length += 1
        }

        guard found else { return nil }
        if length == 0 { return "" }

        var parts: [String] = []
        parts.reserveCapacity(length)
        if inverse {
            for l in stride(from: length - 1, through: 0, by: -1) {
                parts.append(inverseMoveToString[bestSolution[l]])
            }
        } else {
            for l in 0..<length {
                parts.append(moveToString[bestSolution[l]])
            }
        }
        return parts.joined(separator: " ")
    }

    private static func search(
        perm: Int,
        orient: Int,
        depth: Int,
        length: Int,
        lastMove: Int,
        solution: inout [Int],
        bestSolution: inout [Int],
        tables t: Tables
    ) -> Bool {
        if length == 0 {
            if perm == 0 && orient == 0 {
                // Note: matches TNoodle's original call `computeCost(solution, depth, 0, 0)`.
                // Guard index so we compute cost cleanly without out-of-bounds.
                let cost = computeCost(solution, index: depth - 1, currentCost: 0, grip: 0)
                if cost < bestSolution[depth] {
                    for i in 0..<depth {
                        bestSolution[i] = solution[i]
                    }
                    bestSolution[depth] = cost
                }
                return true
            }
            return false
        }

        if Int(t.prunPerm[perm]) > length || Int(t.prunOrient[orient]) > length {
            return false
        }

        var found = false
        let permBase = perm * nMoves
        let orientBase = orient * nMoves
        for move in 0..<nMoves {
            if (move / 3) == (lastMove / 3) {
                continue
            }
            let newPerm = Int(t.movePerm[permBase + move])
            let newOrient = Int(t.moveOrient[orientBase + move])
            solution[depth] = move
            if search(
                perm: newPerm,
                orient: newOrient,
                depth: depth + 1,
                length: length - 1,
                lastMove: move,
                solution: &solution,
                bestSolution: &bestSolution,
                tables: t
            ) {
                found = true
            }
        }
        return found
    }

    private static func computeCost(_ solution: [Int], index: Int, currentCost: Int, grip: Int) -> Int {
        if index < 0 { return currentCost }
        switch solution[index] {
        case 0: // U'
            return computeCost(solution, index: index - 1, currentCost: currentCost + costU3, grip: grip)
        case 1: // U2
            return computeCost(solution, index: index - 1, currentCost: currentCost + costU2, grip: grip)
        case 2: // U
            if grip == 0 {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costU, grip: 0)
            } else if grip == -1 {
                return min(
                    computeCost(solution, index: index - 1, currentCost: currentCost + costRegrip + costU, grip: 0),
                    computeCost(solution, index: index - 1, currentCost: currentCost + costULow, grip: grip)
                )
            } else {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costRegrip + costU, grip: 0)
            }
        case 3: // R'
            if grip > -1 {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costR3, grip: grip - 1)
            } else {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costRegrip + costR3, grip: -1)
            }
        case 4: // R2
            if grip != 0 {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costR2, grip: -grip)
            } else {
                return min(
                    computeCost(solution, index: index - 1, currentCost: currentCost + costRegrip + costR2, grip: -1),
                    computeCost(solution, index: index - 1, currentCost: currentCost + costRegrip + costR2, grip: 1)
                )
            }
        case 5: // R
            if grip < 1 {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costR, grip: grip + 1)
            } else {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costRegrip + costR, grip: 1)
            }
        case 6: // F'
            if grip != 0 {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costF3, grip: grip)
            } else {
                return min(
                    computeCost(solution, index: index - 1, currentCost: currentCost + costRegrip + costF3, grip: -1),
                    computeCost(solution, index: index - 1, currentCost: currentCost + costRegrip + costF3, grip: 1)
                )
            }
        case 7: // F2
            if grip == -1 {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costF2, grip: -1)
            } else {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costRegrip + costF2, grip: -1)
            }
        case 8: // F
            if grip == -1 {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costF, grip: -1)
            } else {
                return computeCost(solution, index: index - 1, currentCost: currentCost + costRegrip + costF, grip: -1)
            }
        default:
            return currentCost
        }
    }
}
