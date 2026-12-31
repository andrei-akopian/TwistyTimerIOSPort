import Foundation

/// Thread-safe 3x3x3 two-phase solver delegating to the symmetry-reduced `Min2PhaseSolver`
/// (ported from WCA TNoodle v0.12.0 `cs.min2phase`, GPL-3.0).
public enum KociembaSolver {
    /// Pre-warms solver lookup tables off the main thread.
    public static func warmUp() {
        Min2PhaseSolver.warmUp()
    }

    /// Solves the given 3x3x3 state, returning a sequence of HTM moves bringing `state` to solved.
    public static func solve(_ state: RubiksCubeState) -> [String] {
        Min2PhaseSolver.solve(state: state)
    }

    /// Returns a scramble sequence that brings a solved cube to `state` (inverse of `solve(state)`).
    public static func generateScramble(for state: RubiksCubeState) -> [String] {
        Min2PhaseSolver.generateScramble(for: state)
    }
}
