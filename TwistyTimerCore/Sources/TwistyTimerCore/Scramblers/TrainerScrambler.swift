import Foundation

/// Loads OLL/PLL setup algorithms from `trainer_scrambles.json` and generates random trainer scrambles.
public enum TrainerScrambler {
    private static let yRotations = ["", "y", "y2", "y'"]

    private static let scramblesByKey: [String: [String]] = {
        guard let url = Bundle.module.url(forResource: "trainer_scrambles", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let dict = try? JSONDecoder().decode([String: [String]].self, from: data) else {
            return [:]
        }
        return dict
    }()

    public static func storageKey(subset: TrainerSubset, category: String) -> String {
        "TRAINER_V2\(subset.rawValue)\(category)"
    }

    public static func setupAlgorithms(subset: TrainerSubset, caseName: String) -> [String] {
        let key: String
        switch subset {
        case .oll:
            key = caseName.replacingOccurrences(of: " ", with: "_").uppercased()
        case .pll:
            key = "PLL_\(caseName)"
        }
        return scramblesByKey[key] ?? []
    }

    public static func allCaseNames(subset: TrainerSubset) -> [String] {
        switch subset {
        case .oll: return DefaultAlgorithms.ollCaseOrder
        case .pll: return DefaultAlgorithms.pllCaseOrder
        }
    }

    public static func generateScramble(
        subset: TrainerSubset,
        selectedCases: Set<String>
    ) -> String? {
        var rng = SystemRandomNumberGenerator()
        return generateScramble(subset: subset, selectedCases: selectedCases, using: &rng)
    }

    public static func generateScramble<G: RandomNumberGenerator>(
        subset: TrainerSubset,
        selectedCases: Set<String>,
        using rng: inout G
    ) -> String? {
        guard !selectedCases.isEmpty else { return nil }
        let choices = Array(selectedCases).sorted()
        guard let picked = choices.randomElement(using: &rng) else { return nil }
        let algs = setupAlgorithms(subset: subset, caseName: picked)
        guard let setupAlg = algs.randomElement(using: &rng) else { return nil }

        let state = RubiksCubeState.solved.applying(scramble: setupAlg)
        let solvedMoves = KociembaSolver.solve(state)
        let scramble = solvedMoves.joined(separator: " ")
        let rotation = yRotations.randomElement(using: &rng) ?? ""
        return TimeFormatter.applyRotationForAlgorithm(scramble, rotation: rotation)
    }
}
