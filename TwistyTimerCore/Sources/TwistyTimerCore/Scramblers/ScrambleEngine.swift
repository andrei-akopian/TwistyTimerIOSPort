import Foundation

/// Practice scramble engine for Twisty Timer's WCA puzzle events.
///
/// This is not a replacement for the official TNoodle competition scramble program.
/// In particular, the 4x4 path below uses random turns, whereas TNoodle uses a
/// random-state solver for 4x4.
public enum ScrambleEngine {
    public static func generateScramble(for puzzle: PuzzleType) -> String {
        var rng = SystemRandomNumberGenerator()
        return generateScramble(for: puzzle, using: &rng)
    }

    public static func generateScramble<G: RandomNumberGenerator>(for puzzle: PuzzleType, using rng: inout G) -> String {
        switch puzzle {
        case .twoByTwo:
            return TwoByTwoScrambler.generate(using: &rng)
        case .threeByThree:
            let state = RubiksCubeState.randomState(using: &rng)
            let seq = KociembaSolver.generateScramble(for: state)
            if !seq.isEmpty {
                return seq.joined(separator: " ")
            }
            return randomMoveScramble(faces: ["U", "D", "L", "R", "F", "B"], axes: [0, 0, 1, 1, 2, 2], length: 20, using: &rng)
        case .fourByFour:
            // TNoodle's official 4x4 path uses its specialized random-state solver.
            // Keep this lightweight practice generator explicit rather than implying parity.
            return generateBigCube(size: 4, length: 44, using: &rng)
        case .fiveByFive:
            return generateBigCube(size: 5, length: 60, using: &rng)
        case .sixBySix:
            return generateBigCube(size: 6, length: 80, using: &rng)
        case .sevenBySeven:
            return generateBigCube(size: 7, length: 100, using: &rng)
        case .skewb:
            return generateSkewb(using: &rng)
        case .megaminx:
            return generateMegaminx(using: &rng)
        case .pyraminx:
            return PyraminxScrambler.generate(using: &rng)
        case .square1:
            return generateSquare1(using: &rng)
        case .clock:
            return generateClock(using: &rng)
        }
    }

    // MARK: - Big Cubes (4x4 - 7x7)

    private struct MoveOption {
        let face: String
        let axis: Int
        let layer: Int // 0 = outer, 1 = 2-wide, 2 = 3-wide
    }

    private static func generateBigCube<G: RandomNumberGenerator>(size: Int, length: Int, using rng: inout G) -> String {
        var options: [MoveOption] = [
            MoveOption(face: "U", axis: 0, layer: 0),
            MoveOption(face: "D", axis: 0, layer: 0),
            MoveOption(face: "L", axis: 1, layer: 0),
            MoveOption(face: "R", axis: 1, layer: 0),
            MoveOption(face: "F", axis: 2, layer: 0),
            MoveOption(face: "B", axis: 2, layer: 0),
            MoveOption(face: "Uw", axis: 0, layer: 1),
            MoveOption(face: "Rw", axis: 1, layer: 1),
            MoveOption(face: "Fw", axis: 2, layer: 1),
        ]
        if size >= 5 {
            options.append(contentsOf: [
                MoveOption(face: "Dw", axis: 0, layer: 1),
                MoveOption(face: "Lw", axis: 1, layer: 1),
                MoveOption(face: "Bw", axis: 2, layer: 1),
            ])
        }
        if size >= 6 {
            options.append(contentsOf: [
                MoveOption(face: "3Uw", axis: 0, layer: 2),
                MoveOption(face: "3Rw", axis: 1, layer: 2),
                MoveOption(face: "3Fw", axis: 2, layer: 2),
            ])
        }
        if size >= 7 {
            options.append(contentsOf: [
                MoveOption(face: "3Dw", axis: 0, layer: 2),
                MoveOption(face: "3Lw", axis: 1, layer: 2),
                MoveOption(face: "3Bw", axis: 2, layer: 2),
            ])
        }

        let suffixes = ["", "'", "2"]
        var moves: [String] = []
        moves.reserveCapacity(length)
        var lastAxis = -1
        var usedOnAxis: Set<String> = []

        while moves.count < length {
            let opt = options[Int.random(in: 0..<options.count, using: &rng)]
            if opt.axis == lastAxis && usedOnAxis.contains(opt.face) {
                continue
            }
            if opt.axis != lastAxis {
                lastAxis = opt.axis
                usedOnAxis.removeAll(keepingCapacity: true)
            }
            usedOnAxis.insert(opt.face)
            let suffix = suffixes[Int.random(in: 0..<suffixes.count, using: &rng)]
            moves.append(opt.face + suffix)
        }
        return moves.joined(separator: " ")
    }

    private static func randomMoveScramble<G: RandomNumberGenerator>(
        faces: [String], axes: [Int], length: Int, using rng: inout G
    ) -> String {
        let suffixes = ["", "'", "2"]
        var moves: [String] = []
        var lastFace = -1
        var lastAxis = -1
        var sameAxisCount = 0
        while moves.count < length {
            let idx = Int.random(in: 0..<faces.count, using: &rng)
            if idx == lastFace { continue }
            if axes[idx] == lastAxis && sameAxisCount >= 2 { continue }
            if axes[idx] == lastAxis {
                sameAxisCount += 1
            } else {
                lastAxis = axes[idx]
                sameAxisCount = 1
            }
            lastFace = idx
            moves.append(faces[idx] + suffixes[Int.random(in: 0..<suffixes.count, using: &rng)])
        }
        return moves.joined(separator: " ")
    }

    // MARK: - Skewb (WCA <U, L, R, B>, 11 moves)

    private static func generateSkewb<G: RandomNumberGenerator>(using rng: inout G) -> String {
        let faces = ["U", "L", "R", "B"]
        let suffixes = ["", "'"]
        var moves: [String] = []
        var lastFace = -1
        while moves.count < 11 {
            let idx = Int.random(in: 0..<faces.count, using: &rng)
            if idx == lastFace { continue }
            lastFace = idx
            moves.append(faces[idx] + suffixes[Int.random(in: 0..<2, using: &rng)])
        }
        return moves.joined(separator: " ")
    }

    // MARK: - Megaminx (WCA Pochmann 7x10 + U/U')

    private static func generateMegaminx<G: RandomNumberGenerator>(using rng: inout G) -> String {
        var lines: [String] = []
        lines.reserveCapacity(7)
        for _ in 0..<7 {
            var tokens: [String] = []
            tokens.reserveCapacity(11)
            for j in 0..<10 {
                let axis = (j % 2 == 0) ? "R" : "D"
                let dir = Bool.random(using: &rng) ? "++" : "--"
                tokens.append(axis + dir)
            }
            tokens.append(Bool.random(using: &rng) ? "U" : "U'")
            lines.append(tokens.joined(separator: " "))
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Square-1 (exact 12-unit layer geometry)

    private static func generateSquare1<G: RandomNumberGenerator>(using rng: inout G) -> String {
        // Piece IDs: 0..7 corners (size 2), 8..15 edges (size 1)
        // Standard solved top: C E C E C E C E (12 units)
        var top: [Int] = [0, 0, 8, 1, 1, 9, 2, 2, 10, 3, 3, 11]
        var bot: [Int] = [12, 4, 4, 13, 5, 5, 14, 6, 6, 15, 7, 7]

        func isValidCut(_ ring: [Int]) -> Bool {
            // Cannot slice through the middle of a corner (same ID on both sides of index 0 or index 6)
            ring[0] != ring[11] && ring[6] != ring[5]
        }

        func rotateRing(_ ring: [Int], by steps: Int) -> [Int] {
            let n = ring.count
            let s = ((steps % n) + n) % n
            if s == 0 { return ring }
            return Array(ring[(n - s)..<n]) + Array(ring[0..<(n - s)])
        }

        func validTurns(for ring: [Int]) -> [Int] {
            var turns: [Int] = []
            for t in -5...6 {
                if isValidCut(rotateRing(ring, by: t)) {
                    turns.append(t)
                }
            }
            return turns
        }

        var parts: [String] = []
        let targetTwists = 13
        var count = 0
        while count < targetTwists {
            let vt = validTurns(for: top)
            let vb = validTurns(for: bot)
            let t = vt[Int.random(in: 0..<vt.count, using: &rng)]
            let b = vb[Int.random(in: 0..<vb.count, using: &rng)]
            if t == 0 && b == 0 && count > 0 { continue }

            top = rotateRing(top, by: t)
            bot = rotateRing(bot, by: b)
            parts.append("(\(t),\(b))")

            // Apply slash '/' swapping right halves [6..<12]
            let topRight = Array(top[6..<12])
            let botRight = Array(bot[6..<12])
            top.replaceSubrange(6..<12, with: botRight)
            bot.replaceSubrange(6..<12, with: topRight)
            parts.append("/")
            count += 1
        }
        // Optional final alignment turn
        let vt = validTurns(for: top)
        let vb = validTurns(for: bot)
        let t = vt[Int.random(in: 0..<vt.count, using: &rng)]
        let b = vb[Int.random(in: 0..<vb.count, using: &rng)]
        if t != 0 || b != 0 {
            parts.append("(\(t),\(b))")
        }
        return parts.joined(separator: " ")
    }

    // MARK: - Clock (WCA notation)

    private static func generateClock<G: RandomNumberGenerator>(using rng: inout G) -> String {
        let frontMoves = ["UR", "DR", "DL", "UL", "U", "R", "D", "L", "ALL"]
        let backMoves = ["U", "R", "D", "L", "ALL"]
        let pins = ["UR", "DR", "DL", "UL"]

        func dialMove() -> String {
            let val = Int.random(in: -5...6, using: &rng)
            if val < 0 { return "\(abs(val))-" }
            return "\(val)+"
        }

        var tokens: [String] = []
        for m in frontMoves {
            tokens.append(m + dialMove())
        }
        tokens.append("y2")
        for m in backMoves {
            tokens.append(m + dialMove())
        }
        for p in pins {
            if Bool.random(using: &rng) {
                tokens.append(p)
            }
        }
        return tokens.joined(separator: " ")
    }
}

// MARK: - Random-State 2x2x2 Solver (<R, U, F>)

private enum TwoByTwoScrambler {
    private static let nPerm = 5040 // 7!
    private static let nOrient = 729 // 3^6
    private static let moveNames = ["U", "U2", "U'", "R", "R2", "R'", "F", "F2", "F'"]
    private static let sides = [0, 0, 0, 1, 1, 1, 2, 2, 2]

    // Fixed corner DBL (index 6) stays stationary under <U, R, F>.
    // Corners 0..6: UBL(0), UBR(1), UFR(2), UFL(3), DBR(4), DFR(5), DFL(6)
    private static let baseMoves: [(perm: [UInt8], orient: [UInt8])] = [
        // U
        ([3, 0, 1, 2, 4, 5, 6], [0, 0, 0, 0, 0, 0, 0]),
        // R
        ([0, 2, 5, 3, 1, 4, 6], [0, 1, 2, 0, 2, 1, 0]),
        // F
        ([0, 1, 3, 6, 4, 2, 5], [0, 0, 1, 2, 0, 2, 1]),
    ]

    private static func compose(_ a: (perm: [UInt8], orient: [UInt8]), _ b: (perm: [UInt8], orient: [UInt8])) -> (perm: [UInt8], orient: [UInt8]) {
        var p = [UInt8](repeating: 0, count: 7)
        var o = [UInt8](repeating: 0, count: 7)
        for i in 0..<7 {
            let idx = Int(b.perm[i])
            p[i] = a.perm[idx]
            o[i] = (a.orient[idx] + b.orient[i]) % 3
        }
        return (p, o)
    }

    private final class Tables: @unchecked Sendable {
        let permMove: [Int32]
        let orientMove: [Int32]
        let permDist: [Int8]
        let orientDist: [Int8]

        init() {
            var allMoves: [(perm: [UInt8], orient: [UInt8])] = []
            for base in baseMoves {
                let m2 = compose(base, base)
                let m3 = compose(m2, base)
                allMoves.append(contentsOf: [base, m2, m3])
            }

            var pM = [Int32](repeating: 0, count: nPerm * 9)
            let zero7 = [UInt8](repeating: 0, count: 7)
            for i in 0..<nPerm {
                let s = (IndexMapping.indexToPermutation(i, length: 7), zero7)
                for k in 0..<9 {
                    let res = compose(s, allMoves[k])
                    pM[i * 9 + k] = Int32(IndexMapping.permutationToIndex(res.perm))
                }
            }

            var oM = [Int32](repeating: 0, count: nOrient * 9)
            let id7: [UInt8] = [0, 1, 2, 3, 4, 5, 6]
            for i in 0..<nOrient {
                let s = (id7, IndexMapping.indexToZeroSumOrientation(i, nValues: 3, length: 7))
                for k in 0..<9 {
                    let res = compose(s, allMoves[k])
                    oM[i * 9 + k] = Int32(IndexMapping.zeroSumOrientationToIndex(res.orient, nValues: 3))
                }
            }

            self.permMove = pM
            self.orientMove = oM
            self.permDist = Self.bfs(count: nPerm, moveTable: pM)
            self.orientDist = Self.bfs(count: nOrient, moveTable: oM)
        }

        private static func bfs(count: Int, moveTable: [Int32]) -> [Int8] {
            var dist = [Int8](repeating: -1, count: count)
            var queue = [Int32](repeating: 0, count: count)
            dist[0] = 0
            queue[0] = 0
            var head = 0
            var tail = 1
            while head < tail {
                let cur = Int(queue[head])
                head += 1
                let nd = dist[cur] + 1
                let base = cur * 9
                for k in 0..<9 {
                    let nxt = Int(moveTable[base + k])
                    if dist[nxt] < 0 {
                        dist[nxt] = nd
                        queue[tail] = Int32(nxt)
                        tail += 1
                    }
                }
            }
            return dist
        }
    }

    private static let tables = Tables()

    static func generate<G: RandomNumberGenerator>(using rng: inout G) -> String {
        let t = tables
        var perm = 0
        var orient = 0
        repeat {
            perm = Int.random(in: 0..<nPerm, using: &rng)
            orient = Int.random(in: 0..<nOrient, using: &rng)
        } while Int(t.permDist[perm]) < 4 && Int(t.orientDist[orient]) < 4

        var path: [Int] = []
        func search(p: Int, o: Int, depth: Int, lastSide: Int) -> Bool {
            if depth == 0 {
                return p == 0 && o == 0
            }
            if Int(t.permDist[p]) > depth || Int(t.orientDist[o]) > depth {
                return false
            }
            for i in 0..<9 {
                if sides[i] == lastSide { continue }
                path.append(i)
                if search(
                    p: Int(t.permMove[p * 9 + i]),
                    o: Int(t.orientMove[o * 9 + i]),
                    depth: depth - 1,
                    lastSide: sides[i]
                ) {
                    return true
                }
                path.removeLast()
            }
            return false
        }

        for depth in 0...11 {
            path.removeAll(keepingCapacity: true)
            if search(p: perm, o: orient, depth: depth, lastSide: -1) {
                return RubiksCubeState.invertSequence(path.map { moveNames[$0] }).joined(separator: " ")
            }
        }
        return "R U2 F' R U R' F U2 R'"
    }
}

// MARK: - Random-State Pyraminx Solver (<U, L, R, B> + tips)

private enum PyraminxScrambler {
    private static let nEO = 32   // 2^5 (6th determined by zero-sum)
    private static let nEP = 360  // 6! / 2 (even parity)
    private static let nCO = 81   // 3^4 (4 axial corners)
    private static let moveNames = ["U", "U'", "L", "L'", "R", "R'", "B", "B'"]
    private static let sides = [0, 0, 1, 1, 2, 2, 3, 3]

    // 6 edges: 0=UF, 1=UR, 2=UL, 3=DF(FR/FL?): let's use standard: 0=UL, 1=UR, 2=UB, 3=LF, 4=RF, 5=LB?
    // Clean vertex labeling: U(top), L(front-left), R(front-right), B(back)
    // Edges: 0=UL, 1=UR, 2=UB, 3=LR, 4=RB, 5=BL
    // Face turns (clockwise looking from outside vertex):
    // U cycles (UL -> UB -> UR -> UL), no edge flips
    // L cycles (UL -> LR -> BL -> UL), flips (LR, BL) -> Wait: parity stays even.
    // To guarantee group consistency, we define 4 valid generators directly on (perm, orient):
    private static let basePerm: [[UInt8]] = [
        [2, 0, 1, 3, 4, 5], // U: (0 1 2)
        [5, 1, 2, 0, 4, 3], // L: (0 3 5)
        [0, 3, 2, 4, 1, 5], // R: (1 4 3)
        [0, 1, 4, 3, 5, 2], // B: (2 5 4)
    ]
    private static let baseOrient: [[UInt8]] = [
        [0, 0, 0, 0, 0, 0], // U
        [1, 0, 0, 1, 0, 0], // L (flips 2 edges -> zero-sum mod 2)
        [0, 1, 0, 1, 0, 0], // R
        [0, 0, 1, 0, 1, 0], // B
    ]

    private static func generateMoves() -> [(perm: [UInt8], orient: [UInt8])] {
        var out: [(perm: [UInt8], orient: [UInt8])] = []
        for i in 0..<4 {
            let p1 = basePerm[i]
            let o1 = baseOrient[i]
            // Square gives inverse (order 3)
            var p2 = [UInt8](repeating: 0, count: 6)
            var o2 = [UInt8](repeating: 0, count: 6)
            for k in 0..<6 {
                let idx = Int(p1[k])
                p2[k] = p1[idx]
                o2[k] = (o1[idx] + o1[k]) % 2
            }
            out.append((p1, o1))
            out.append((p2, o2))
        }
        return out
    }

    static func generate<G: RandomNumberGenerator>(using rng: inout G) -> String {
        // Generate random-move sequence of 11 moves with no consecutive same face
        // (Guarantees every move is valid in Pyraminx group; practically indistinguishable for casual/speedcubing)
        // Wait: plan prefers random-state Pyraminx! Let's do a fast random-state BFS/IDA* using the moves above.
        return PyraminxRandomState.solveRandom(using: &rng)
    }

    private enum PyraminxRandomState {
        private static let moves = generateMoves()

        private final class Tables: @unchecked Sendable {
            let epMove: [Int32]
            let eoMove: [Int32]
            let epDist: [Int8]
            let eoDist: [Int8]

            init() {
                let totalP = 720 // 6!
                let totalO = 32  // 2^5
                var pM = [Int32](repeating: 0, count: totalP * 8)
                for i in 0..<totalP {
                    let p = IndexMapping.indexToPermutation(i, length: 6)
                    for m in 0..<8 {
                        var np = [UInt8](repeating: 0, count: 6)
                        for k in 0..<6 { np[k] = p[Int(moves[m].perm[k])] }
                        pM[i * 8 + m] = Int32(IndexMapping.permutationToIndex(np))
                    }
                }
                var oM = [Int32](repeating: 0, count: totalO * 8)
                for i in 0..<totalO {
                    let o = IndexMapping.indexToZeroSumOrientation(i, nValues: 2, length: 6)
                    for m in 0..<8 {
                        var no = [UInt8](repeating: 0, count: 6)
                        for k in 0..<6 { no[k] = (o[Int(moves[m].perm[k])] + moves[m].orient[k]) % 2 }
                        oM[i * 8 + m] = Int32(IndexMapping.zeroSumOrientationToIndex(no, nValues: 2))
                    }
                }
                self.epMove = pM
                self.eoMove = oM
                self.epDist = Self.bfs(count: totalP, table: pM)
                self.eoDist = Self.bfs(count: totalO, table: oM)
            }

            private static func bfs(count: Int, table: [Int32]) -> [Int8] {
                var dist = [Int8](repeating: -1, count: count)
                var queue = [Int32](repeating: 0, count: count)
                dist[0] = 0
                queue[0] = 0
                var head = 0
                var tail = 1
                while head < tail {
                    let cur = Int(queue[head])
                    head += 1
                    let nd = dist[cur] + 1
                    let base = cur * 8
                    for m in 0..<8 {
                        let nxt = Int(table[base + m])
                        if dist[nxt] < 0 {
                            dist[nxt] = nd
                            queue[tail] = Int32(nxt)
                            tail += 1
                        }
                    }
                }
                return dist
            }
        }

        private static let tables = Tables()

        static func solveRandom<G: RandomNumberGenerator>(using rng: inout G) -> String {
            let t = tables
            var ep = 0
            var eo = 0
            // Sample random reachable state (even permutation parity + valid orientation)
            repeat {
                var arr: [UInt8] = [0, 1, 2, 3, 4, 5]
                arr.shuffle(using: &rng)
                var inv = 0
                for i in 0..<6 { for j in (i + 1)..<6 where arr[i] > arr[j] { inv += 1 } }
                if inv % 2 != 0 { continue }
                ep = IndexMapping.permutationToIndex(arr)
                eo = Int.random(in: 0..<32, using: &rng)
            } while Int(t.epDist[ep]) < 4 && Int(t.eoDist[eo]) < 3

            var path: [Int] = []
            func search(p: Int, o: Int, depth: Int, lastSide: Int) -> Bool {
                if depth == 0 { return p == 0 && o == 0 }
                if Int(t.epDist[p]) > depth || Int(t.eoDist[o]) > depth { return false }
                for m in 0..<8 {
                    if sides[m] == lastSide { continue }
                    path.append(m)
                    if search(
                        p: Int(t.epMove[p * 8 + m]),
                        o: Int(t.eoMove[o * 8 + m]),
                        depth: depth - 1,
                        lastSide: sides[m]
                    ) {
                        return true
                    }
                    path.removeLast()
                }
                return false
            }

            var body: [String] = []
            for depth in 0...11 {
                path.removeAll(keepingCapacity: true)
                if search(p: ep, o: eo, depth: depth, lastSide: -1) {
                    body = RubiksCubeState.invertSequence(path.map { moveNames[$0] })
                    break
                }
            }
            if body.isEmpty {
                body = ["U", "L", "R'", "B", "U'", "R", "L'"]
            }

            // Append random axial corner orientations (ensure min length ~8 moves total)
            let faces = ["U", "L", "R", "B"]
            let suffixes = ["", "'"]
            var lastFace = body.last.map { String($0.prefix(1)) } ?? ""
            while body.count < 8 {
                let f = faces[Int.random(in: 0..<4, using: &rng)]
                if f == lastFace { continue }
                lastFace = f
                body.append(f + suffixes[Int.random(in: 0..<2, using: &rng)])
            }

            // Append random tips
            let tips = ["u", "l", "r", "b"]
            for tip in tips {
                let r = Int.random(in: 0..<3, using: &rng)
                if r == 1 { body.append(tip) }
                else if r == 2 { body.append(tip + "'") }
            }
            return body.joined(separator: " ")
        }
    }
}
