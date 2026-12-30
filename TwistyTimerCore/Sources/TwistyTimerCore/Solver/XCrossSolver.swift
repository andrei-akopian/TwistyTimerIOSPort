import Foundation

/// Port of `RubiksCubeXCrossSolver` + `RubiksCubeOptimalXCross`.
public enum XCrossSolver {
    private static let moveNames: [String] = [
        "U", "U2", "U'",
        "D", "D2", "D'",
        "L", "L2", "L'",
        "R", "R2", "R'",
        "F", "F2", "F'",
        "B", "B2", "B'",
    ]
    private static let sides: [Int] = [0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5]

    private static let nCComb = 8
    private static let nCOrient = 3
    private static let nEComb = 792
    private static let nEPerm = 120
    private static let nEOrient = 32

    private final class Tables: @unchecked Sendable {
        let cpMove: [Int32]
        let coMove: [Int32]
        let epMove: [Int32]
        let eoMove: [Int32]
        let epDist: [Int8]
        let eoDist: [Int8]
        let goalCP: Int
        let goalCO: Int
        let goalEP: Int
        let goalEO: Int

        init() {
            let moves = moveNames.map { RubiksCubeState.moves[$0]! }
            let g = Self.stateToIndices(.solved)
            self.goalCP = g.cComb
            self.goalCO = g.cComb * nCOrient + g.cOrient
            self.goalEP = g.eComb * nEPerm + g.ePerm
            self.goalEO = g.eComb * nEOrient + g.eOrient

            var cpM = [Int32](repeating: 0, count: nCComb * 18)
            var coM = [Int32](repeating: 0, count: nCComb * nCOrient * 18)
            for i in 0..<nCComb {
                let s = Self.indicesToState(cComb: i, cOrient: 0, eComb: 0, ePerm: 0, eOrient: 0)
                for k in 0..<18 {
                    let res = Self.stateToIndices(s.multiplied(by: moves[k]))
                    cpM[i * 18 + k] = Int32(res.cComb)
                }
                for j in 0..<nCOrient {
                    let s2 = Self.indicesToState(cComb: i, cOrient: j, eComb: 0, ePerm: 0, eOrient: 0)
                    let row = (i * nCOrient + j) * 18
                    for k in 0..<18 {
                        let res = Self.stateToIndices(s2.multiplied(by: moves[k]))
                        coM[row + k] = Int32(res.cComb * nCOrient + res.cOrient)
                    }
                }
            }

            let totalEP = nEComb * nEPerm
            var epM = [Int32](repeating: 0, count: totalEP * 18)
            for i in 0..<nEComb {
                for j in 0..<nEPerm {
                    let s = Self.indicesToState(cComb: 0, cOrient: 0, eComb: i, ePerm: j, eOrient: 0)
                    let row = (i * nEPerm + j) * 18
                    for k in 0..<18 {
                        let res = Self.stateToIndices(s.multiplied(by: moves[k]))
                        epM[row + k] = Int32(res.eComb * nEPerm + res.ePerm)
                    }
                }
            }

            let totalEO = nEComb * nEOrient
            var eoM = [Int32](repeating: 0, count: totalEO * 18)
            for i in 0..<nEComb {
                for j in 0..<nEOrient {
                    let s = Self.indicesToState(cComb: 0, cOrient: 0, eComb: i, ePerm: 0, eOrient: j)
                    let row = (i * nEOrient + j) * 18
                    for k in 0..<18 {
                        let res = Self.stateToIndices(s.multiplied(by: moves[k]))
                        eoM[row + k] = Int32(res.eComb * nEOrient + res.eOrient)
                    }
                }
            }

            self.cpMove = cpM
            self.coMove = coM
            self.epMove = epM
            self.eoMove = eoM
            self.epDist = Self.bfs(total: totalEP, goal: g.eComb * nEPerm + g.ePerm, moveTable: epM)
            self.eoDist = Self.bfs(total: totalEO, goal: g.eComb * nEOrient + g.eOrient, moveTable: eoM)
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

        static func stateToIndices(_ state: RubiksCubeState) -> (cComb: Int, cOrient: Int, eComb: Int, ePerm: Int, eOrient: Int) {
            var cCombIdx = 0
            var cOrientIdx = 0
            for i in 0..<8 {
                if state.cornersPermutation[i] == 4 {
                    cCombIdx = i
                    cOrientIdx = Int(state.cornersOrientation[i])
                    break
                }
            }

            var eComb = [Bool](repeating: false, count: 12)
            var ePerm = [UInt8](repeating: 0, count: 5)
            var eOrient = [UInt8](repeating: 0, count: 5)
            var next = 0
            for i in 0..<12 {
                let e = state.edgesPermutation[i]
                if e == 0 || e >= 8 {
                    eComb[i] = true
                    ePerm[next] = e == 0 ? 0 : (e - 7) // 0->0, 8->1, 9->2, 10->3, 11->4
                    eOrient[next] = state.edgesOrientation[i]
                    next += 1
                }
            }
            return (
                cCombIdx,
                cOrientIdx,
                IndexMapping.combinationToIndex(eComb, k: 5),
                IndexMapping.permutationToIndex(ePerm),
                IndexMapping.orientationToIndex(eOrient, nValues: 2)
            )
        }

        static func indicesToState(cComb: Int, cOrient: Int, eComb: Int, ePerm: Int, eOrient: Int) -> RubiksCubeState {
            var cp = [UInt8](repeating: 0, count: 8)
            var co = [UInt8](repeating: 0, count: 8)
            let otherCorners: [UInt8] = [0, 1, 2, 3, 5, 6, 7]
            var ocIdx = 0
            for i in 0..<8 {
                if i == cComb {
                    cp[i] = 4
                    co[i] = UInt8(cOrient)
                } else {
                    cp[i] = otherCorners[ocIdx]
                    co[i] = 0
                    ocIdx += 1
                }
            }

            let eCArr = IndexMapping.indexToCombination(eComb, k: 5, length: 12)
            let ePArr = IndexMapping.indexToPermutation(ePerm, length: 5)
            let eOArr = IndexMapping.indexToOrientation(eOrient, nValues: 2, length: 5)
            let selectedEdges: [UInt8] = [0, 8, 9, 10, 11]
            let otherEdges: [UInt8] = [1, 2, 3, 4, 5, 6, 7]
            var ep = [UInt8](repeating: 0, count: 12)
            var eo = [UInt8](repeating: 0, count: 12)
            var sIdx = 0
            var oIdx = 0
            for i in 0..<12 {
                if eCArr[i] {
                    ep[i] = selectedEdges[Int(ePArr[sIdx])]
                    eo[i] = eOArr[sIdx]
                    sIdx += 1
                } else {
                    ep[i] = otherEdges[oIdx]
                    eo[i] = 0
                    oIdx += 1
                }
            }
            return RubiksCubeState(cornersPermutation: cp, cornersOrientation: co, edgesPermutation: ep, edgesOrientation: eo)
        }
    }

    private static let tables = Tables()

    public static func solve(state: RubiksCubeState, maxSolutions: Int = 2, maxDepth: Int = 10) -> [[String]] {
        let t = tables
        let idx = Tables.stateToIndices(state)
        let startCP = idx.cComb
        let startCO = idx.cComb * nCOrient + idx.cOrient
        let startEP = idx.eComb * nEPerm + idx.ePerm
        let startEO = idx.eComb * nEOrient + idx.eOrient
        var solutions: [[String]] = []

        func search(cp: Int, co: Int, ep: Int, eo: Int, depth: Int, lastSide: Int, path: inout [Int]) {
            if solutions.count >= maxSolutions { return }
            if depth == 0 {
                if cp == t.goalCP && co == t.goalCO && ep == t.goalEP && eo == t.goalEO {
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
                    cp: Int(t.cpMove[cp * 18 + i]),
                    co: Int(t.coMove[co * 18 + i]),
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

        for depth in 0...maxDepth {
            var path: [Int] = []
            path.reserveCapacity(depth)
            search(cp: startCP, co: startCO, ep: startEP, eo: startEO, depth: depth, lastSide: -1, path: &path)
            if !solutions.isEmpty {
                return solutions
            }
        }
        return solutions
    }

    public static func optimalXCrossTip(
        scramble: String,
        enabledFaces: Set<CubeFace> = [.top]
    ) -> String {
        let state = RubiksCubeState.solved.applying(scramble: scramble)
        let x = RubiksCubeState.rotX
        let y = RubiksCubeState.rotY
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
            var candidates: [(String, [String])] = []
            let yRotations: [(String, RubiksCubeState)] = [
                ("", rotated),
                ("y ", y.multiplied(by: y).multiplied(by: y).multiplied(by: rotated).multiplied(by: y)),
                ("y2 ", y.multiplied(by: y).multiplied(by: rotated).multiplied(by: y).multiplied(by: y)),
                ("y' ", y.multiplied(by: rotated).multiplied(by: y).multiplied(by: y).multiplied(by: y)),
            ]
            for (yPrefix, yState) in yRotations {
                for sol in solve(state: yState, maxSolutions: 2) {
                    candidates.append((prefix + yPrefix, sol))
                }
            }
            let minLen = candidates.map { $0.1.count }.min() ?? 0
            var lines = ["Optimal X-Cross (\(face.rawValue)):"]
            for (p, sol) in candidates where sol.count == minLen {
                lines.append("  \(p)\(sol.joined(separator: " "))")
            }
            sections.append(lines.joined(separator: "\n"))
        }
        return sections.joined(separator: "\n\n")
    }
}
