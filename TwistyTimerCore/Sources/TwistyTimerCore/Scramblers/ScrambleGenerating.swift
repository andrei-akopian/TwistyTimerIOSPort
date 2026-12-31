import Foundation

/// A replaceable boundary for generating scrambles for WCA puzzle events.
///
/// The seeded requirement lets benchmark and test harnesses compare implementations
/// with the same random-number source. The default convenience method uses system
/// randomness for normal app use.
public protocol PuzzleScrambleGenerating: Sendable {
    func generateScramble<G: RandomNumberGenerator>(
        for puzzle: PuzzleType,
        using rng: inout G
    ) -> String
}

public extension PuzzleScrambleGenerating {
    func generateScramble(for puzzle: PuzzleType) -> String {
        var rng = SystemRandomNumberGenerator()
        return generateScramble(for: puzzle, using: &rng)
    }
}

/// A replaceable boundary for OLL/PLL trainer scramble generation.
public protocol TrainerScrambleGenerating: Sendable {
    func generateScramble<G: RandomNumberGenerator>(
        subset: TrainerSubset,
        selectedCases: Set<String>,
        using rng: inout G
    ) -> String?
}

public extension TrainerScrambleGenerating {
    func generateScramble(subset: TrainerSubset, selectedCases: Set<String>) -> String? {
        var rng = SystemRandomNumberGenerator()
        return generateScramble(subset: subset, selectedCases: selectedCases, using: &rng)
    }
}

/// Adapter for the current pure-Swift practice scramble implementation.
public struct DefaultPuzzleScrambleGenerator: PuzzleScrambleGenerating {
    public init() {}

    public func generateScramble<G: RandomNumberGenerator>(
        for puzzle: PuzzleType,
        using rng: inout G
    ) -> String {
        ScrambleEngine.generateScramble(for: puzzle, using: &rng)
    }
}

/// Adapter for the current OLL/PLL trainer scramble implementation.
public struct DefaultTrainerScrambleGenerator: TrainerScrambleGenerating {
    public init() {}

    public func generateScramble<G: RandomNumberGenerator>(
        subset: TrainerSubset,
        selectedCases: Set<String>,
        using rng: inout G
    ) -> String? {
        TrainerScrambler.generateScramble(subset: subset, selectedCases: selectedCases, using: &rng)
    }
}
