import Foundation

/// Thread-safe port of Kociemba's two-phase solver from Android's `RubiksCubeSolver.java`.
/// Uses flat contiguous arrays for fast table initialization and cache-friendly search.
public enum KociembaSolver {
    private static let nCO = 2187
    private static let nEO = 2048
    private static let nEComb = 495
    private static let nCP = 40320
    private static let nUDEP = 40320
    private static let nEEP = 24

    private static let maxSolutionLength = 23
    private static let maxPhase2SolutionLength = 12

    private static let moveNames1: [String] = [
        "U", "U2", "U'",
        "D", "D2", "D'",
        "L", "L2", "L'",
        "R", "R2", "R'",
        "F", "F2", "F'",
        "B", "B2", "B'",
    ]
    private static let sides1: [Int] = [0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5]
    private static let axes1: [Int]  = [0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2]

    private static let moveNames2: [String] = [
        "U", "U2", "U'",
        "D", "D2", "D'",
        "L2", "R2", "F2", "B2",
    ]
    private static let sides2: [Int] = [0, 0, 0, 1, 1, 1, 2, 3, 4, 5]
    private static let axes2: [Int]  = [0, 0, 0, 0, 0, 0, 1, 1, 2, 2]

    private final class Tables: @unchecked Sendable {
        let moves1: [RubiksCubeState]
        let moves2: [RubiksCubeState]

        // Flat move tables: row-major [state * nMoves + move]
        let coMove: [Int32]
        let eoMove: [Int32]
        let eCombMove: [Int32]
        let cpMove: [Int32]
        let udEPMove: [Int32]
        let eEPMove: [Int32]

        // Flat pruning tables
        let coDist: [Int8]
        let eoDist: [Int8]
        let cpDist: [Int8]
        let udEPDist: [Int8]

        init() {
            let m1 = moveNames1.map { RubiksCubeState.moves[$0]! }
            let m2 = moveNames2.map { RubiksCubeState.moves[$0]! }
            self.moves1 = m1
            self.moves2 = m2

            // Phase 1 move tables
            var coM = [Int32](repeating: 0, count: nCO * 18)
            let empty8 = [UInt8](repeating: 0, count: 8)
            let empty12 = [UInt8](repeating: 0, count: 12)
            for i in 0..<nCO {
                let s = RubiksCubeState(
                    cornersPermutation: empty8,
                    cornersOrientation: IndexMapping.indexToZeroSumOrientation(i, nValues: 3, length: 8),
                    edgesPermutation: empty12,
                    edgesOrientation: empty12
                )
                for j in 0..<18 {
                    coM[i * 18 + j] = Int32(IndexMapping.zeroSumOrientationToIndex(s.multiplied(by: m1[j]).cornersOrientation, nValues: 3))
                }
            }

            var eoM = [Int32](repeating: 0, count: nEO * 18)
            for i in 0..<nEO {
                let s = RubiksCubeState(
                    cornersPermutation: empty8,
                    cornersOrientation: empty8,
                    edgesPermutation: empty12,
                    edgesOrientation: IndexMapping.indexToZeroSumOrientation(i, nValues: 2, length: 12)
                )
                for j in 0..<18 {
                    eoM[i * 18 + j] = Int32(IndexMapping.zeroSumOrientationToIndex(s.multiplied(by: m1[j]).edgesOrientation, nValues: 2))
                }
            }

            var eCombM = [Int32](repeating: 0, count: nEComb * 18)
            for i in 0..<nEComb {
                let comb = IndexMapping.indexToCombination(i, k: 4, length: 12)
                var edges = [UInt8](repeating: 0, count: 12)
                var nextE: UInt8 = 0
                var nextUD: UInt8 = 4
                for j in 0..<12 {
                    if comb[j] {
                        edges[j] = nextE
                        nextE += 1
                    } else {
                        edges[j] = nextUD
                        nextUD += 1
                    }
                }
                let s = RubiksCubeState(cornersPermutation: empty8, cornersOrientation: empty8, edgesPermutation: edges, edgesOrientation: empty12)
                for j in 0..<18 {
                    let res = s.multiplied(by: m1[j])
                    var isE = [Bool](repeating: false, count: 12)
                    for k in 0..<12 { isE[k] = res.edgesPermutation[k] < 4 }
                    eCombM[i * 18 + j] = Int32(IndexMapping.combinationToIndex(isE, k: 4))
                }
            }

            // Phase 2 move tables
            var cpM = [Int32](repeating: 0, count: nCP * 10)
            for i in 0..<nCP {
                let s = RubiksCubeState(
                    cornersPermutation: IndexMapping.indexToPermutation(i, length: 8),
                    cornersOrientation: empty8,
                    edgesPermutation: empty12,
                    edgesOrientation: empty12
                )
                for j in 0..<10 {
                    cpM[i * 10 + j] = Int32(IndexMapping.permutationToIndex(s.multiplied(by: m2[j]).cornersPermutation))
                }
            }

            var udM = [Int32](repeating: 0, count: nUDEP * 10)
            var udBuf = [UInt8](repeating: 0, count: 8)
            for i in 0..<nUDEP {
                let perm = IndexMapping.indexToPermutation(i, length: 8)
                var edges = [UInt8](repeating: 0, count: 12)
                for j in 0..<12 {
                    edges[j] = j >= 4 ? (perm[j - 4] + 4) : UInt8(j)
                }
                let s = RubiksCubeState(cornersPermutation: empty8, cornersOrientation: empty8, edgesPermutation: edges, edgesOrientation: empty12)
                for j in 0..<10 {
                    let res = s.multiplied(by: m2[j])
                    for k in 0..<8 { udBuf[k] = res.edgesPermutation[k + 4] &- 4 }
                    udM[i * 10 + j] = Int32(IndexMapping.permutationToIndex(udBuf))
                }
            }

            var eEPM = [Int32](repeating: 0, count: nEEP * 10)
            for i in 0..<nEEP {
                let perm = IndexMapping.indexToPermutation(i, length: 4)
                var edges = [UInt8](repeating: 0, count: 12)
                for j in 0..<12 {
                    edges[j] = j >= 4 ? UInt8(j) : perm[j]
                }
                let s = RubiksCubeState(cornersPermutation: empty8, cornersOrientation: empty8, edgesPermutation: edges, edgesOrientation: empty12)
                for j in 0..<10 {
                    let res = s.multiplied(by: m2[j])
                    let eSlice = Array(res.edgesPermutation[0..<4])
                    eEPM[i * 10 + j] = Int32(IndexMapping.permutationToIndex(eSlice))
                }
            }

            self.coMove = coM
            self.eoMove = eoM
            self.eCombMove = eCombM
            self.cpMove = cpM
            self.udEPMove = udM
            self.eEPMove = eEPM

            // Build pruning tables via BFS queue (much faster than full-table scans)
            self.coDist = Self.buildDistanceTable(
                dim1: nCO, dim2: nEComb, nMoves: 18, move1: coM, move2: eCombM
            )
            self.eoDist = Self.buildDistanceTable(
                dim1: nEO, dim2: nEComb, nMoves: 18, move1: eoM, move2: eCombM
            )
            self.cpDist = Self.buildDistanceTable(
                dim1: nCP, dim2: nEEP, nMoves: 10, move1: cpM, move2: eEPM
            )
            self.udEPDist = Self.buildDistanceTable(
                dim1: nUDEP, dim2: nEEP, nMoves: 10, move1: udM, move2: eEPM
            )
        }

        private static func buildDistanceTable(
            dim1: Int, dim2: Int, nMoves: Int, move1: [Int32], move2: [Int32]
        ) -> [Int8] {
            let total = dim1 * dim2
            var dist = [Int8](repeating: -1, count: total)
            var queue = [Int32](repeating: 0, count: total)
            var head = 0
            var tail = 1
            dist[0] = 0
            queue[0] = 0

            while head < tail {
                let cur = Int(queue[head])
                head += 1
                let i = cur / dim2
                let j = cur % dim2
                let nextDist = dist[cur] + 1
                let base1 = i * nMoves
                let base2 = j * nMoves
                for k in 0..<nMoves {
                    let ni = Int(move1[base1 + k])
                    let nj = Int(move2[base2 + k])
                    let nextIdx = ni * dim2 + nj
                    if dist[nextIdx] < 0 {
                        dist[nextIdx] = nextDist
                        queue[tail] = Int32(nextIdx)
                        tail += 1
                    }
                }
            }
            return dist
        }
    }

    private static let tables = Tables()

    /// Pre-warms Kociemba lookup tables off the main thread.
    public static func warmUp() {
        _ = tables
    }

    /// Solves the given 3x3x3 state, returning a sequence of HTM moves bringing `state` to solved.
    public static func solve(_ state: RubiksCubeState) -> [String] {
        let t = tables
        let co = IndexMapping.zeroSumOrientationToIndex(state.cornersOrientation, nValues: 3)
        let eo = IndexMapping.zeroSumOrientationToIndex(state.edgesOrientation, nValues: 2)
        var isE = [Bool](repeating: false, count: 12)
        for i in 0..<12 { isE[i] = state.edgesPermutation[i] < 4 }
        let eComb = IndexMapping.combinationToIndex(isE, k: 4)

        var sol1: [Int] = []
        sol1.reserveCapacity(maxSolutionLength)
        var sol2: [Int] = []
        sol2.reserveCapacity(maxPhase2SolutionLength)

        func search2(cp: Int, udEP: Int, eEP: Int, depth: Int) -> Bool {
            if depth == 0 {
                return cp == 0 && udEP == 0 && eEP == 0
            }
            if Int(t.cpDist[cp * nEEP + eEP]) > depth || Int(t.udEPDist[udEP * nEEP + eEP]) > depth {
                return false
            }
            let lastSide = sol2.last.map { sides2[$0] } ?? -1
            let lastPhase1Axis = (sol2.isEmpty ? sol1.last.map { axes1[$0] } : nil) ?? -1
            for i in 0..<10 {
                if sol2.isEmpty && lastPhase1Axis >= 0 && axes2[i] == lastPhase1Axis {
                    continue
                }
                if sides2[i] == lastSide {
                    continue
                }
                sol2.append(i)
                if search2(
                    cp: Int(t.cpMove[cp * 10 + i]),
                    udEP: Int(t.udEPMove[udEP * 10 + i]),
                    eEP: Int(t.eEPMove[eEP * 10 + i]),
                    depth: depth - 1
                ) {
                    return true
                }
                sol2.removeLast()
            }
            return false
        }

        func solution2(phase2State: RubiksCubeState, maxDepth: Int) -> Bool {
            if let lastMove = sol1.last {
                let lastName = moveNames1[lastMove]
                if moveNames2.contains(lastName) {
                    return false
                }
            }
            let cp = IndexMapping.permutationToIndex(phase2State.cornersPermutation)
            var udEdges = [UInt8](repeating: 0, count: 8)
            for i in 0..<8 { udEdges[i] = phase2State.edgesPermutation[i + 4] &- 4 }
            let udEP = IndexMapping.permutationToIndex(udEdges)
            let eEP = IndexMapping.permutationToIndex(Array(phase2State.edgesPermutation[0..<4]))

            let limit = min(maxPhase2SolutionLength, maxDepth)
            for depth in 0..<max(1, limit) {
                sol2.removeAll(keepingCapacity: true)
                if search2(cp: cp, udEP: udEP, eEP: eEP, depth: depth) {
                    return true
                }
            }
            return false
        }

        func search1(co: Int, eo: Int, eComb: Int, depth: Int) -> Bool {
            if depth == 0 {
                if co == 0 && eo == 0 && eComb == 0 {
                    var s = state
                    for moveIdx in sol1 {
                        s = s.multiplied(by: t.moves1[moveIdx])
                    }
                    return solution2(phase2State: s, maxDepth: maxSolutionLength - sol1.count)
                }
                return false
            }
            if Int(t.coDist[co * nEComb + eComb]) > depth || Int(t.eoDist[eo * nEComb + eComb]) > depth {
                return false
            }
            let last0 = sol1.count >= 1 ? sol1[sol1.count - 1] : -1
            let last1 = sol1.count >= 2 ? sol1[sol1.count - 2] : -1
            for i in 0..<18 {
                if last0 >= 0 && sides1[i] == sides1[last0] {
                    continue
                }
                if last0 >= 0 && last1 >= 0 && axes1[i] == axes1[last0] && axes1[i] == axes1[last1] {
                    continue
                }
                sol1.append(i)
                if search1(
                    co: Int(t.coMove[co * 18 + i]),
                    eo: Int(t.eoMove[eo * 18 + i]),
                    eComb: Int(t.eCombMove[eComb * 18 + i]),
                    depth: depth - 1
                ) {
                    return true
                }
                sol1.removeLast()
            }
            return false
        }

        for depth in 0...maxSolutionLength {
            sol1.removeAll(keepingCapacity: true)
            if search1(co: co, eo: eo, eComb: eComb, depth: depth) {
                return sol1.map { moveNames1[$0] } + sol2.map { moveNames2[$0] }
            }
        }
        return []
    }

    /// Returns a scramble sequence that brings a solved cube to `state` (inverse of `solve(state)`).
    public static func generateScramble(for state: RubiksCubeState) -> [String] {
        RubiksCubeState.invertSequence(solve(state))
    }
}
