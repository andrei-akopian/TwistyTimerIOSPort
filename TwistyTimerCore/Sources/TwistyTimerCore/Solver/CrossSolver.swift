import Foundation

public enum CubeFace: String, CaseIterable, Codable, Identifiable, Sendable {
    case top = "U"
    case down = "D"
    case left = "L"
    case right = "R"
    case front = "F"
    case back = "B"

    public var id: String { rawValue }
    public var displayName: String {
        switch self {
        case .top: return "Top (U)"
        case .down: return "Down (D)"
        case .left: return "Left (L)"
        case .right: return "Right (R)"
        case .front: return "Front (F)"
        case .back: return "Back (B)"
        }
    }
}

/// Port of `RubiksCubeCrossSolver` + `RubiksCubeOptimalCross`.
public enum CrossSolver {
    private static let moveNames: [String] = [
        "U", "U2", "U'",
        "D", "D2", "D'",
        "L", "L2", "L'",
        "R", "R2", "R'",
        "F", "F2", "F'",
        "B", "B2", "B'",
    ]
    private static let sides: [Int] = [0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5]

    private static let nEComb = 495
    private static let nEPerm = 24
    private static let nEOrient = 16

    private final class Tables: @unchecked Sendable {
        let epMove: [Int32]
        let eoMove: [Int32]
        let epDist: [Int8]
        let eoDist: [Int8]
        let goalEP: Int
        let goalEO: Int

        init() {
            let moves = moveNames.map { RubiksCubeState.moves[$0]! }
            let gIdx = Self.stateToIndices(.solved)
            let gEP = gIdx.comb * nEPerm + gIdx.perm
            let gEO = gIdx.comb * nEOrient + gIdx.orient
            self.goalEP = gEP
            self.goalEO = gEO

            let totalEP = nEComb * nEPerm
            var epM = [Int32](repeating: 0, count: totalEP * 18)
            for i in 0..<nEComb {
                for j in 0..<nEPerm {
                    let s = Self.indicesToState(comb: i, perm: j, orient: 0)
                    let row = (i * nEPerm + j) * 18
                    for k in 0..<18 {
                        let res = Self.stateToIndices(s.multiplied(by: moves[k]))
                        epM[row + k] = Int32(res.comb * nEPerm + res.perm)
                    }
                }
            }

            let totalEO = nEComb * nEOrient
            var eoM = [Int32](repeating: 0, count: totalEO * 18)
            for i in 0..<nEComb {
                for j in 0..<nEOrient {
                    let s = Self.indicesToState(comb: i, perm: 0, orient: j)
                    let row = (i * nEOrient + j) * 18
                    for k in 0..<18 {
                        let res = Self.stateToIndices(s.multiplied(by: moves[k]))
                        eoM[row + k] = Int32(res.comb * nEOrient + res.orient)
                    }
                }
            }

            self.epMove = epM
            self.eoMove = eoM
            self.epDist = Self.bfs(total: totalEP, goal: gEP, moveTable: epM)
            self.eoDist = Self.bfs(total: totalEO, goal: gEO, moveTable: eoM)
        }

        private static func bfs(total: Int, goal: Int, moveTable: [Int32]) -> [Int8] {
            var dist = [Int8](repeating: -1, count: total)
            var queue = [Int32](repeating: 0, count: total)
            dist[goal] = 0
            queue[0] = Int32(goal)
            var head = 0
            var tail = 1
            while head < tail {
                let cur = Int(queue[head])
                head += 1
                let nd = dist[cur] + 1
                let row = cur * 18
                for k in 0..<18 {
                    let nxt = Int(moveTable[row + k])
                    if dist[nxt] < 0 {
                        dist[nxt] = nd
                        queue[tail] = Int32(nxt)
                        tail += 1
                    }
                }
            }
            return dist
        }

        static func stateToIndices(_ state: RubiksCubeState) -> (comb: Int, perm: Int, orient: Int) {
            var comb = [Bool](repeating: false, count: 12)
            var perm = [UInt8](repeating: 0, count: 4)
            var orient = [UInt8](repeating: 0, count: 4)
            var next = 0
            for i in 0..<12 {
                let e = state.edgesPermutation[i]
                if e >= 8 {
                    comb[i] = true
                    perm[next] = e - 8
                    orient[next] = state.edgesOrientation[i]
                    next += 1
                }
            }
            return (
                IndexMapping.combinationToIndex(comb, k: 4),
                IndexMapping.permutationToIndex(perm),
                IndexMapping.orientationToIndex(orient, nValues: 2)
            )
        }

        static func indicesToState(comb: Int, perm: Int, orient: Int) -> RubiksCubeState {
            let cArr = IndexMapping.indexToCombination(comb, k: 4, length: 12)
            let pArr = IndexMapping.indexToPermutation(perm, length: 4)
            let oArr = IndexMapping.indexToOrientation(orient, nValues: 2, length: 4)
            var ep = [UInt8](repeating: 0, count: 12)
            var eo = [UInt8](repeating: 0, count: 12)
            var sIdx = 0
            var oIdx = 0
            for i in 0..<12 {
                if cArr[i] {
                    ep[i] = 8 + pArr[sIdx]
                    eo[i] = oArr[sIdx]
                    sIdx += 1
                } else {
                    ep[i] = UInt8(oIdx)
                    eo[i] = 0
                    oIdx += 1
                }
            }
            return RubiksCubeState(
                cornersPermutation: RubiksCubeState.solved.cornersPermutation,
                cornersOrientation: RubiksCubeState.solved.cornersOrientation,
                edgesPermutation: ep,
                edgesOrientation: eo
            )
        }
    }

    private static let tables = Tables()

    public static func solve(state: RubiksCubeState, maxSolutions: Int = 3) -> [[String]] {
        let t = tables
        let idx = Tables.stateToIndices(state)
        let startEP = idx.comb * nEPerm + idx.perm
        let startEO = idx.comb * nEOrient + idx.orient
        var solutions: [[String]] = []

        func search(ep: Int, eo: Int, depth: Int, lastSide: Int, path: inout [Int]) {
            if solutions.count >= maxSolutions { return }
            if depth == 0 {
                if ep == t.goalEP && eo == t.goalEO {
                    solutions.append(path.map { moveNames[$0] })
                }
                return
            }
            if Int(t.epDist[ep]) > depth || Int(t.eoDist[eo]) > depth {
                return
            }
            for i in 0..<18 {
                if sides[i] == lastSide { continue }
                path.append(i)
                search(
                    ep: Int(t.epMove[ep * 18 + i]),
                    eo: Int(t.eoMove[eo * 18 + i]),
                    depth: depth - 1,
                    lastSide: sides[i],
                    path: &path
                )
                path.removeLast()
                if solutions.count >= maxSolutions { return }
            }
        }

        for depth in 0...8 {
            var path: [Int] = []
            path.reserveCapacity(depth)
            search(ep: startEP, eo: startEO, depth: depth, lastSide: -1, path: &path)
            if !solutions.isEmpty {
                return solutions
            }
        }
        return solutions
    }

    public static func optimalCrossTip(
        scramble: String,
        enabledFaces: Set<CubeFace> = [.top]
    ) -> String {
        let state = RubiksCubeState.solved.applying(scramble: scramble)
        let x = RubiksCubeState.rotX
        let z = RubiksCubeState.rotZ
        var sections: [String] = []

        let orderedFaces: [(CubeFace, RubiksCubeState, String)] = [
            (.top, x.multiplied(by: x).multiplied(by: state).multiplied(by: x).multiplied(by: x), "x2 "),
            (.down, state, ""),
            (.left, z.multiplied(by: state).multiplied(by: z).multiplied(by: z).multiplied(by: z), "z' "),
            (.right, z.multiplied(by: z).multiplied(by: z).multiplied(by: state).multiplied(by: z), "z "),
            (.front, x.multiplied(by: state).multiplied(by: x).multiplied(by: x).multiplied(by: x), "x' "),
            (.back, x.multiplied(by: x).multiplied(by: x).multiplied(by: state).multiplied(by: x), "x "),
        ]

        for (face, rotated, prefix) in orderedFaces where enabledFaces.contains(face) {
            var lines = ["Optimal Cross (\(face.rawValue)):"]
            for sol in solve(state: rotated, maxSolutions: 3) {
                lines.append("  \(prefix)\(sol.joined(separator: " "))")
            }
            sections.append(lines.joined(separator: "\n"))
        }
        return sections.joined(separator: "\n\n")
    }
}
