import Foundation

/// Represents a 3x3x3 Rubik's Cube permutation & orientation state matching `RubiksCubeSolver.State`.
public struct RubiksCubeState: Equatable, Sendable {
    public var cornersPermutation: [UInt8]
    public var cornersOrientation: [UInt8]
    public var edgesPermutation: [UInt8]
    public var edgesOrientation: [UInt8]

    public init(
        cornersPermutation: [UInt8],
        cornersOrientation: [UInt8],
        edgesPermutation: [UInt8],
        edgesOrientation: [UInt8]
    ) {
        self.cornersPermutation = cornersPermutation
        self.cornersOrientation = cornersOrientation
        self.edgesPermutation = edgesPermutation
        self.edgesOrientation = edgesOrientation
    }

    public static let solved = RubiksCubeState(
        cornersPermutation: IndexMapping.indexToPermutation(0, length: 8),
        cornersOrientation: IndexMapping.indexToOrientation(0, nValues: 3, length: 8),
        edgesPermutation: IndexMapping.indexToPermutation(0, length: 12),
        edgesOrientation: IndexMapping.indexToOrientation(0, nValues: 2, length: 12)
    )

    public static let rotX = RubiksCubeState(
        cornersPermutation: [3, 2, 6, 7, 0, 1, 5, 4],
        cornersOrientation: [2, 1, 2, 1, 1, 2, 1, 2],
        edgesPermutation: [7, 5, 9, 11, 6, 2, 10, 3, 4, 1, 8, 0],
        edgesOrientation: [0, 0, 0, 0, 1, 0, 1, 0, 1, 0, 1, 0]
    )

    public static let rotY = RubiksCubeState(
        cornersPermutation: [3, 0, 1, 2, 7, 4, 5, 6],
        cornersOrientation: [0, 0, 0, 0, 0, 0, 0, 0],
        edgesPermutation: [3, 0, 1, 2, 7, 4, 5, 6, 11, 8, 9, 10],
        edgesOrientation: [1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0]
    )

    public static let rotZ = RubiksCubeState(
        cornersPermutation: [4, 0, 3, 7, 5, 1, 2, 6],
        cornersOrientation: [1, 2, 1, 2, 2, 1, 2, 1],
        edgesPermutation: [8, 4, 6, 10, 0, 7, 3, 11, 1, 5, 2, 9],
        edgesOrientation: [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
    )

    public static let moves: [String: RubiksCubeState] = {
        let moveU = RubiksCubeState(
            cornersPermutation: [3, 0, 1, 2, 4, 5, 6, 7],
            cornersOrientation: [0, 0, 0, 0, 0, 0, 0, 0],
            edgesPermutation: [0, 1, 2, 3, 7, 4, 5, 6, 8, 9, 10, 11],
            edgesOrientation: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        )
        let moveD = RubiksCubeState(
            cornersPermutation: [0, 1, 2, 3, 5, 6, 7, 4],
            cornersOrientation: [0, 0, 0, 0, 0, 0, 0, 0],
            edgesPermutation: [0, 1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 8],
            edgesOrientation: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        )
        let moveL = RubiksCubeState(
            cornersPermutation: [4, 1, 2, 0, 7, 5, 6, 3],
            cornersOrientation: [2, 0, 0, 1, 1, 0, 0, 2],
            edgesPermutation: [11, 1, 2, 7, 4, 5, 6, 0, 8, 9, 10, 3],
            edgesOrientation: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        )
        let moveR = RubiksCubeState(
            cornersPermutation: [0, 2, 6, 3, 4, 1, 5, 7],
            cornersOrientation: [0, 1, 2, 0, 0, 2, 1, 0],
            edgesPermutation: [0, 5, 9, 3, 4, 2, 6, 7, 8, 1, 10, 11],
            edgesOrientation: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        )
        let moveF = RubiksCubeState(
            cornersPermutation: [0, 1, 3, 7, 4, 5, 2, 6],
            cornersOrientation: [0, 0, 1, 2, 0, 0, 2, 1],
            edgesPermutation: [0, 1, 6, 10, 4, 5, 3, 7, 8, 9, 2, 11],
            edgesOrientation: [0, 0, 1, 1, 0, 0, 1, 0, 0, 0, 1, 0]
        )
        let moveB = RubiksCubeState(
            cornersPermutation: [1, 5, 2, 3, 0, 4, 6, 7],
            cornersOrientation: [1, 2, 0, 0, 2, 1, 0, 0],
            edgesPermutation: [4, 8, 2, 3, 1, 5, 6, 7, 0, 9, 10, 11],
            edgesOrientation: [1, 1, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]
        )

        var dict: [String: RubiksCubeState] = [:]
        for (name, m) in [("U", moveU), ("D", moveD), ("L", moveL), ("R", moveR), ("F", moveF), ("B", moveB)] {
            let m2 = m.multiplied(by: m)
            let m3 = m2.multiplied(by: m)
            dict[name] = m
            dict["\(name)2"] = m2
            dict["\(name)'"] = m3
        }
        return dict
    }()

    public func multiplied(by move: RubiksCubeState) -> RubiksCubeState {
        var cp = [UInt8](repeating: 0, count: 8)
        var co = [UInt8](repeating: 0, count: 8)
        for i in 0..<8 {
            let idx = Int(move.cornersPermutation[i])
            cp[i] = cornersPermutation[idx]
            co[i] = (cornersOrientation[idx] + move.cornersOrientation[i]) % 3
        }

        var ep = [UInt8](repeating: 0, count: 12)
        var eo = [UInt8](repeating: 0, count: 12)
        for i in 0..<12 {
            let idx = Int(move.edgesPermutation[i])
            ep[i] = edgesPermutation[idx]
            eo[i] = (edgesOrientation[idx] + move.edgesOrientation[i]) % 2
        }

        return RubiksCubeState(
            cornersPermutation: cp,
            cornersOrientation: co,
            edgesPermutation: ep,
            edgesOrientation: eo
        )
    }

    /// Safely applies a move sequence; ignores empty/unknown tokens instead of crashing.
    public func applying(sequence: [String]) -> RubiksCubeState {
        var state = self
        for token in sequence {
            let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, let move = Self.moves[trimmed] else { continue }
            state = state.multiplied(by: move)
        }
        return state
    }

    public func applying(scramble: String) -> RubiksCubeState {
        applying(sequence: scramble.split(separator: " ").map(String.init))
    }

    /// Generates a uniformly random valid 3x3x3 cube state (matching parity and zero-sum orientations).
    public static func randomState<G: RandomNumberGenerator>(using generator: inout G) -> RubiksCubeState {
        while true {
            var cp = Array<UInt8>(0..<8)
            cp.shuffle(using: &generator)
            var ep = Array<UInt8>(0..<12)
            ep.shuffle(using: &generator)

            if permutationParity(cp) != permutationParity(ep) {
                continue
            }

            var co = [UInt8](repeating: 0, count: 8)
            var coSum = 0
            for i in 0..<7 {
                let v = Int.random(in: 0..<3, using: &generator)
                co[i] = UInt8(v)
                coSum += v
            }
            co[7] = UInt8((3 - (coSum % 3)) % 3)

            var eo = [UInt8](repeating: 0, count: 12)
            var eoSum = 0
            for i in 0..<11 {
                let v = Int.random(in: 0..<2, using: &generator)
                eo[i] = UInt8(v)
                eoSum += v
            }
            eo[11] = UInt8((2 - (eoSum % 2)) % 2)

            return RubiksCubeState(
                cornersPermutation: cp,
                cornersOrientation: co,
                edgesPermutation: ep,
                edgesOrientation: eo
            )
        }
    }

    private static func permutationParity(_ perm: [UInt8]) -> Int {
        var inversions = 0
        for i in 0..<perm.count {
            for j in (i + 1)..<perm.count {
                if perm[i] > perm[j] {
                    inversions += 1
                }
            }
        }
        return inversions % 2
    }

    public static func invertSequence(_ sequence: [String]) -> [String] {
        sequence.reversed().map { move in
            if move.hasSuffix("2") {
                return move
            } else if move.hasSuffix("'") {
                return String(move.dropLast())
            } else {
                return move + "'"
            }
        }
    }
}
