// Port of WCA TNoodle v0.12.0 `puzzle.SkewbSolver` and `puzzle.SkewbPuzzle` (GPL-3.0).
// Original authors: WCA TNoodle contributors.

import Foundation

public enum SkewbSolver {
    private static let nPerm = 4320
    private static let nTwist = 2187
    private static let nMoves = 4
    private static let maxSolutionLength = 12
    private static let minScrambleLength = 11
    private static let wcaMinScrambleDistance = 7

    private static let fact = [1, 1, 1, 3, 12, 60, 360] // fact[x] = x!/2
    private static let cornerPermMove: [[Int]] = [
        [6, 5, 10, 1], [9, 7, 4, 2], [3, 11, 8, 0], [10, 1, 6, 5],
        [0, 8, 11, 3], [7, 9, 2, 4], [4, 2, 9, 7], [11, 3, 0, 8],
        [1, 10, 5, 6], [8, 0, 3, 11], [2, 4, 7, 9], [5, 6, 1, 10],
    ]
    private static let ori: [Int] = [0, 1, 2, 0, 2, 1, 1, 2, 0, 2, 1, 0]

    private final class Tables: @unchecked Sendable {
        let permMv: [UInt16]  // [4320 * 4]
        let twstMv: [UInt16]  // [2187 * 4]
        let permPrun: [Int8]  // [4320]
        let twstPrun: [Int8]  // [2187]

        init() {
            var pM = [UInt16](repeating: 0, count: nPerm * nMoves)
            var tM = [UInt16](repeating: 0, count: nTwist * nMoves)
            var pP = [Int8](repeating: -1, count: nPerm)
            var tP = [Int8](repeating: -1, count: nTwist)

            for i in 0..<nPerm {
                let base = i * nMoves
                for j in 0..<nMoves {
                    pM[base + j] = UInt16(Self.getPermMove(idx: i, move: j))
                }
            }
            for i in 0..<nTwist {
                let base = i * nMoves
                for j in 0..<nMoves {
                    tM[base + j] = UInt16(Self.getTwistMove(idx: i, move: j))
                }
            }

            pP[0] = 0
            for l: Int8 in 0..<6 {
                for p in 0..<nPerm where pP[p] == l {
                    let base = p * nMoves
                    for m in 0..<nMoves {
                        var q = p
                        for _ in 0..<2 {
                            q = Int(pM[q * nMoves + m])
                            if pP[q] == -1 {
                                pP[q] = l + 1
                            }
                        }
                        _ = base
                    }
                }
            }

            tP[0] = 0
            for l: Int8 in 0..<6 {
                for p in 0..<nTwist where tP[p] == l {
                    for m in 0..<nMoves {
                        var q = p
                        for _ in 0..<2 {
                            q = Int(tM[q * nMoves + m])
                            if tP[q] == -1 {
                                tP[q] = l + 1
                            }
                        }
                    }
                }
            }

            self.permMv = pM
            self.twstMv = tM
            self.permPrun = pP
            self.twstPrun = tP
        }

        private static func getPermMove(idx: Int, move: Int) -> Int {
            var centerIndex = idx / 12
            let cornerIndex = idx % 12
            var val: UInt64 = 0x543210
            var parity = 0
            var centerPerm = [Int](repeating: 0, count: 6)

            for i in 0..<5 {
                let p = fact[5 - i]
                let vIdx = centerIndex / p
                centerIndex -= vIdx * p
                parity ^= vIdx
                let shift = UInt64(vIdx << 2)
                centerPerm[i] = Int((val >> shift) & 0xF)
                let m: UInt64 = (1 << shift) - 1
                val = (val & m) + ((val >> 4) & ~m)
            }
            if (parity & 1) == 0 {
                centerPerm[5] = Int(val)
            } else {
                centerPerm[5] = centerPerm[4]
                centerPerm[4] = Int(val)
            }

            let t: Int
            switch move {
            case 0:
                t = centerPerm[0]; centerPerm[0] = centerPerm[1]; centerPerm[1] = centerPerm[3]; centerPerm[3] = t
            case 1:
                t = centerPerm[0]; centerPerm[0] = centerPerm[4]; centerPerm[4] = centerPerm[2]; centerPerm[2] = t
            case 2:
                t = centerPerm[1]; centerPerm[1] = centerPerm[2]; centerPerm[2] = centerPerm[5]; centerPerm[5] = t
            case 3:
                t = centerPerm[3]; centerPerm[3] = centerPerm[5]; centerPerm[5] = centerPerm[4]; centerPerm[4] = t
            default:
                break
            }

            val = 0x543210
            var newCenterIndex = 0
            for i in 0..<4 {
                let shift = UInt64(centerPerm[i] << 2)
                newCenterIndex *= 6 - i
                newCenterIndex += Int((val >> shift) & 0xF)
                val &-= (0x111110 as UInt64) << shift
            }
            return newCenterIndex * 12 + cornerPermMove[cornerIndex][move]
        }

        private static func getTwistMove(idx: Int, move: Int) -> Int {
            var rem = idx
            var fixedTwst = [Int](repeating: 0, count: 4)
            var twst = [Int](repeating: 0, count: 4)

            for i in 0..<4 {
                fixedTwst[i] = rem % 3
                rem /= 3
            }
            for i in 0..<3 {
                twst[i] = rem % 3
                rem /= 3
            }
            twst[3] = (6 - twst[0] - twst[1] - twst[2]) % 3
            fixedTwst[move] = (fixedTwst[move] + 1) % 3

            let t: Int
            switch move {
            case 0:
                t = twst[0]; twst[0] = twst[2] + 2; twst[2] = twst[1] + 2; twst[1] = t + 2
            case 1:
                t = twst[0]; twst[0] = twst[1] + 2; twst[1] = twst[3] + 2; twst[3] = t + 2
            case 2:
                t = twst[0]; twst[0] = twst[3] + 2; twst[3] = twst[2] + 2; twst[2] = t + 2
            case 3:
                t = twst[1]; twst[1] = twst[2] + 2; twst[2] = twst[3] + 2; twst[3] = t + 2
            default:
                break
            }

            var outIdx = 0
            for i in stride(from: 2, through: 0, by: -1) {
                outIdx = outIdx * 3 + (twst[i] % 3)
            }
            for i in stride(from: 3, through: 0, by: -1) {
                outIdx = outIdx * 3 + fixedTwst[i]
            }
            return outIdx
        }
    }

    private static let tables = Tables()

    public static func warmUp() {
        _ = tables
    }

    private static func isSolvable(perm: Int, twst: Int) -> Bool {
        ori[perm % 12] == (twst + twst / 3 + twst / 9 + twst / 27) % 3
    }

    /// Generates a WCA-style random-state Skewb scramble matching TNoodle v0.12.0 (`SkewbPuzzle`).
    /// Always 11 moves in FCN `<U, L, R, B>`, with optimal distance >= 7 from solved.
    public static func generateScramble<G: RandomNumberGenerator>(using rng: inout G) -> String {
        let t = tables
        var sol = [Int](repeating: 0, count: maxSolutionLength)

        while true {
            let perm = Int.random(in: 0..<nPerm, using: &rng)
            var twst = 0
            repeat {
                twst = Int.random(in: 0..<nTwist, using: &rng)
            } while !isSolvable(perm: perm, twst: twst)

            // Reject states solvable in <= wcaMinScrambleDistance - 1 (6) moves.
            var solLen = -1
            if search(depth: 0, perm: perm, twst: twst, maxl: wcaMinScrambleDistance - 1, lastMove: -1, sol: &sol, solLen: &solLen, tables: t, rng: &rng) {
                continue
            }

            solLen = -1
            if search(depth: 0, perm: perm, twst: twst, maxl: minScrambleLength, lastMove: -1, sol: &sol, solLen: &solLen, tables: t, rng: &rng) {
                return formatFCN(sol, length: solLen)
            }
        }
    }

    private static func search<G: RandomNumberGenerator>(
        depth: Int,
        perm: Int,
        twst: Int,
        maxl: Int,
        lastMove: Int,
        sol: inout [Int],
        solLen: inout Int,
        tables t: Tables,
        rng: inout G
    ) -> Bool {
        if maxl == 0 {
            solLen = depth
            return perm == 0 && twst == 0
        }
        solLen = -1
        if Int(t.permPrun[perm]) > maxl || Int(t.twstPrun[twst]) > maxl {
            return false
        }
        let randomOffset = Int.random(in: 0..<nMoves, using: &rng)
        for m in 0..<nMoves {
            let randomMove = (m + randomOffset) % nMoves
            if randomMove != lastMove {
                var p = perm
                var s = twst
                for a in 0..<2 {
                    p = Int(t.permMv[p * nMoves + randomMove])
                    s = Int(t.twstMv[s * nMoves + randomMove])
                    if search(depth: depth + 1, perm: p, twst: s, maxl: maxl - 1, lastMove: randomMove, sol: &sol, solLen: &solLen, tables: t, rng: &rng) {
                        sol[depth] = randomMove * 2 + a
                        return true
                    }
                }
            }
        }
        return false
    }

    /// Converts Jaap's notation to Fixed Corner Notation (FCN) `<U, L, R, B>` matching `SkewbSolver.getSolution`.
    private static func formatFCN(_ sol: [Int], length: Int) -> String {
        var move2str = ["L", "R", "B", "U"]
        var parts: [String] = []
        parts.reserveCapacity(length)
        for i in 0..<length {
            let axis = sol[i] >> 1
            let pow = sol[i] & 1
            if axis == 2 {
                for _ in 0...pow {
                    let temp = move2str[0]
                    move2str[0] = move2str[1]
                    move2str[1] = move2str[3]
                    move2str[3] = temp
                }
            }
            parts.append(move2str[axis] + (pow == 1 ? "'" : ""))
        }
        return parts.joined(separator: " ")
    }
}
