// Port of WCA TNoodle v0.12.0 `puzzle.PyraminxSolver` and `puzzle.PyraminxPuzzle` (GPL-3.0).
// Original authors: WCA TNoodle contributors.

import Foundation

public enum PyraminxSolver {
    private static let nEdgePerm = 720     // 6! (360 even-parity reachable)
    private static let nEdgeOrient = 32    // 2^5
    private static let nCornerOrient = 81  // 3^4
    private static let nOrient = nEdgeOrient * nCornerOrient // 2592
    private static let nTips = 81          // 3^4
    private static let nMoves = 8
    private static let maxLength = 20
    private static let minScrambleLength = 11
    private static let wcaMinScrambleDistance = 6

    private static let moveToString = ["U", "U'", "L", "L'", "R", "R'", "B", "B'"]
    private static let inverseMoveToString = ["U'", "U", "L'", "L", "R'", "R", "B'", "B"]
    private static let tipToString = ["u", "u'", "l", "l'", "r", "r'", "b", "b'"]
    private static let inverseTipToString = ["u'", "u", "l'", "l", "r'", "r", "b'", "b"]
    private static let fact = [1, 1, 2, 6, 24, 120, 720]

    private final class Tables: @unchecked Sendable {
        let moveEdgePerm: [Int16]     // [720 * 8]
        let moveEdgeOrient: [UInt8]   // [32 * 8]
        let moveCornerOrient: [UInt8] // [81 * 8]
        let prunPerm: [Int8]          // [720]
        let prunOrient: [Int8]        // [2592]

        init() {
            var mEP = [Int16](repeating: 0, count: nEdgePerm * nMoves)
            var mEO = [UInt8](repeating: 0, count: nEdgeOrient * nMoves)
            var mCO = [UInt8](repeating: 0, count: nCornerOrient * nMoves)
            var e1 = [Int](repeating: 0, count: 6)
            var e2 = [Int](repeating: 0, count: 6)
            var c1 = [Int](repeating: 0, count: 4)
            var c2 = [Int](repeating: 0, count: 4)

            for perm in 0..<nEdgePerm {
                Self.unpackEdgePerm(perm, into: &e1)
                let base = perm * nMoves
                for move in 0..<nMoves {
                    e2 = e1
                    Self.moveEdges(&e2, move: move)
                    mEP[base + move] = Int16(Self.packEdgePerm(e2))
                }
            }

            for orient in 0..<nEdgeOrient {
                Self.unpackEdgeOrient(orient, into: &e1)
                let base = orient * nMoves
                for move in 0..<nMoves {
                    e2 = e1
                    Self.moveEdges(&e2, move: move)
                    mEO[base + move] = UInt8(Self.packEdgeOrient(e2))
                }
            }

            for orient in 0..<nCornerOrient {
                Self.unpackCornerOrient(orient, into: &c1)
                let base = orient * nMoves
                for move in 0..<nMoves {
                    c2 = c1
                    Self.moveCorners(&c2, move: move)
                    mCO[base + move] = UInt8(Self.packCornerOrient(c2))
                }
            }

            var pP = [Int8](repeating: -1, count: nEdgePerm)
            pP[0] = 0
            var done = 1
            var length: Int8 = 0
            while done < nEdgePerm / 2 {
                for perm in 0..<nEdgePerm where pP[perm] == length {
                    let base = perm * nMoves
                    for move in 0..<nMoves {
                        let next = Int(mEP[base + move])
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
                    let eo = orient % nEdgeOrient
                    let co = orient / nEdgeOrient
                    for move in 0..<nMoves {
                        let newEO = Int(mEO[eo * nMoves + move])
                        let newCO = Int(mCO[co * nMoves + move])
                        let next = newCO * nEdgeOrient + newEO
                        if pO[next] == -1 {
                            pO[next] = length + 1
                            done += 1
                        }
                    }
                }
                length += 1
            }

            self.moveEdgePerm = mEP
            self.moveEdgeOrient = mEO
            self.moveCornerOrient = mCO
            self.prunPerm = pP
            self.prunOrient = pO
        }

        private static func packEdgePerm(_ edges: [Int]) -> Int {
            var idx = 0
            var val: UInt64 = 0x543210
            for i in 0..<5 {
                let v = UInt64(edges[i] & 0x7) << 2
                idx = (6 - i) * idx + Int((val >> v) & 0x7)
                val &-= (0x111110 as UInt64) << v
            }
            return idx
        }

        private static func unpackEdgePerm(_ perm: Int, into edges: inout [Int]) {
            var pRem = perm
            var val: UInt64 = 0x543210
            for i in 0..<5 {
                let p = fact[5 - i]
                let vIdx = pRem / p
                pRem -= vIdx * p
                let shift = UInt64(vIdx << 2)
                edges[i] = Int((val >> shift) & 0x7)
                let mask: UInt64 = (1 << shift) - 1
                val = (val & mask) + ((val >> 4) & ~mask)
            }
            edges[5] = Int(val)
        }

        private static func packEdgeOrient(_ edges: [Int]) -> Int {
            var ori = 0
            for i in 0..<5 {
                ori = 2 * ori + (edges[i] >> 3)
            }
            return ori
        }

        private static func unpackEdgeOrient(_ ori: Int, into edges: inout [Int]) {
            var oRem = ori
            var sumOri = 0
            for i in stride(from: 4, through: 0, by: -1) {
                let bit = oRem & 1
                edges[i] = bit << 3
                sumOri ^= bit
                oRem >>= 1
            }
            edges[5] = sumOri << 3
        }

        private static func packCornerOrient(_ corners: [Int]) -> Int {
            var ori = 0
            for i in 0..<4 {
                ori = 3 * ori + corners[i]
            }
            return ori
        }

        static func unpackCornerOrient(_ ori: Int, into corners: inout [Int]) {
            var oRem = ori
            for i in stride(from: 3, through: 0, by: -1) {
                corners[i] = oRem % 3
                oRem /= 3
            }
        }

        private static func cycleAndOrient(_ edges: inout [Int], _ a: Int, _ b: Int, _ c: Int, times: Int) {
            for _ in 0..<times {
                let temp = edges[c]
                edges[c] = (edges[b] + 8) % 16
                edges[b] = (edges[a] + 8) % 16
                edges[a] = temp
            }
        }

        private static func moveEdges(_ edges: inout [Int], move: Int) {
            let face = move / 2
            let times = (move % 2) + 1
            switch face {
            case 0: // U
                cycleAndOrient(&edges, 5, 3, 1, times: times)
            case 1: // L
                cycleAndOrient(&edges, 2, 1, 0, times: times)
            case 2: // R
                cycleAndOrient(&edges, 0, 3, 4, times: times)
            case 3: // B
                cycleAndOrient(&edges, 2, 4, 5, times: times)
            default:
                break
            }
        }

        private static func moveCorners(_ corners: inout [Int], move: Int) {
            let face = move / 2
            let times = (move % 2) + 1
            corners[face] = (corners[face] + times) % 3
        }
    }

    private static let tables = Tables()

    public static func warmUp() {
        _ = tables
    }

    private static func unsolvedTipsCount(_ tips: Int) -> Int {
        var count = 0
        var temp = tips
        while temp != 0 {
            if (temp % 3) > 0 { count += 1 }
            temp /= 3
        }
        return count
    }

    /// Generates a WCA-style random-state Pyraminx scramble matching TNoodle v0.12.0 (`PyraminxPuzzle`).
    /// Always 11 body moves `<U, L, R, B>` + 0–4 tip moves `<u, l, r, b>`, with optimal distance >= 6 (including tips).
    public static func generateScramble<G: RandomNumberGenerator>(using rng: inout G) -> String {
        let t = tables
        while true {
            var ep = 0
            repeat {
                ep = Int.random(in: 0..<nEdgePerm, using: &rng)
            } while t.prunPerm[ep] == -1
            let eo = Int.random(in: 0..<nEdgeOrient, using: &rng)
            let co = Int.random(in: 0..<nCornerOrient, using: &rng)
            let tips = Int.random(in: 0..<nTips, using: &rng)

            if solve(ep: ep, eo: eo, co: co, tips: tips, desiredLength: wcaMinScrambleDistance - 1, exactLength: false, inverse: false, includingTips: true, tables: t, rng: &rng) != nil {
                continue
            }
            if let scramble = solve(ep: ep, eo: eo, co: co, tips: tips, desiredLength: minScrambleLength, exactLength: true, inverse: true, includingTips: false, tables: t, rng: &rng) {
                return scramble
            }
        }
    }

    private static func solve<G: RandomNumberGenerator>(
        ep: Int,
        eo: Int,
        co: Int,
        tips: Int,
        desiredLength: Int,
        exactLength: Bool,
        inverse: Bool,
        includingTips: Bool,
        tables t: Tables,
        rng: inout G
    ) -> String? {
        var solution = [Int](repeating: 0, count: maxLength)
        var target = desiredLength
        if includingTips {
            target -= unsolvedTipsCount(tips)
        }
        if target < 0 { return nil }

        var found = false
        var length = exactLength ? target : 0
        while length <= target {
            if search(ep: ep, eo: eo, co: co, depth: 0, length: length, lastMove: 42, solution: &solution, tables: t, rng: &rng) {
                found = true
                break
            }
            length += 1
        }
        guard found else { return nil }

        var parts: [String] = []
        parts.reserveCapacity(length + 4)
        if inverse {
            for i in stride(from: length - 1, through: 0, by: -1) {
                parts.append(inverseMoveToString[solution[i]])
            }
        } else {
            for i in 0..<length {
                parts.append(moveToString[solution[i]])
            }
        }

        var arrayTips = [Int](repeating: 0, count: 4)
        Tables.unpackCornerOrient(tips, into: &arrayTips)
        for tip in 0..<4 {
            let dir = arrayTips[tip]
            if dir > 0 {
                let idx = tip * 2 + dir - 1
                parts.append(inverse ? tipToString[idx] : inverseTipToString[idx])
            }
        }
        return parts.joined(separator: " ")
    }

    private static func search<G: RandomNumberGenerator>(
        ep: Int,
        eo: Int,
        co: Int,
        depth: Int,
        length: Int,
        lastMove: Int,
        solution: inout [Int],
        tables t: Tables,
        rng: inout G
    ) -> Bool {
        if length == 0 {
            return ep == 0 && eo == 0 && co == 0
        }
        if Int(t.prunPerm[ep]) > length || Int(t.prunOrient[co * nEdgeOrient + eo]) > length {
            return false
        }
        let randomOffset = Int.random(in: 0..<nMoves, using: &rng)
        for move in 0..<nMoves {
            let randomMove = (move + randomOffset) % nMoves
            if (randomMove / 2) == (lastMove / 2) {
                continue
            }
            let newEP = Int(t.moveEdgePerm[ep * nMoves + randomMove])
            let newEO = Int(t.moveEdgeOrient[eo * nMoves + randomMove])
            let newCO = Int(t.moveCornerOrient[co * nMoves + randomMove])
            if search(ep: newEP, eo: newEO, co: newCO, depth: depth + 1, length: length - 1, lastMove: randomMove, solution: &solution, tables: t, rng: &rng) {
                solution[depth] = randomMove
                return true
            }
        }
        return false
    }
}
