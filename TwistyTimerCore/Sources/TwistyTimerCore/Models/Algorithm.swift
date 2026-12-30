import Foundation

public enum AlgSubset: String, CaseIterable, Codable, Identifiable, Sendable {
    case oll = "OLL"
    case pll = "PLL"

    public var id: String { rawValue }
}

public struct AlgorithmItem: Identifiable, Equatable, Codable, Sendable {
    public var id: Int64
    public var subset: AlgSubset
    public var name: String
    public var state: String
    public var algs: String
    /// Progress from 0 to 100.
    public var progress: Int

    public init(
        id: Int64 = 0,
        subset: AlgSubset,
        name: String,
        state: String,
        algs: String,
        progress: Int = 0
    ) {
        self.id = id
        self.subset = subset
        self.name = name
        self.state = state
        self.algs = algs
        self.progress = progress
    }

    public var pllArrowImageName: String? {
        guard subset == .pll else { return nil }
        return "pll_\(name.lowercased())_perm"
    }

    public var algLines: [String] {
        algs
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}
