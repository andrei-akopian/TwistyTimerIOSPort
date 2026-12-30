import Foundation

public enum Penalty: Int, Codable, CaseIterable, Identifiable, Sendable {
    case none = 0
    case plusTwo = 1
    case dnf = 2
    case hideTime = 10

    public var id: Int { rawValue }

    public var displayName: String {
        switch self {
        case .none: return "No penalty"
        case .plusTwo: return "+2"
        case .dnf: return "DNF"
        case .hideTime: return "Hidden"
        }
    }

    public static var userSelectableCases: [Penalty] {
        [.none, .plusTwo, .dnf]
    }
}

public struct Solve: Identifiable, Equatable, Codable, Sendable {
    public var id: Int64
    /// Elapsed solve time in milliseconds. When penalty is `.plusTwo`, this includes the +2000ms penalty.
    public var time: Int
    public var puzzle: String
    public var subtype: String
    /// Unix timestamp in milliseconds.
    public var date: Int64
    public var scramble: String
    public var penalty: Penalty
    public var comment: String
    public var isHistory: Bool

    public init(
        id: Int64 = 0,
        time: Int,
        puzzle: String,
        subtype: String,
        date: Int64,
        scramble: String,
        penalty: Penalty = .none,
        comment: String = "",
        isHistory: Bool = false
    ) {
        self.id = id
        self.time = time
        self.puzzle = puzzle
        self.subtype = subtype
        self.date = date
        self.scramble = scramble
        self.penalty = penalty
        self.comment = comment
        self.isHistory = isHistory
    }

    /// Matches `PuzzleUtils.applyPenalty(Solve, int)`:
    /// - Switching from `.plusTwo` to `.none` or `.dnf` subtracts 2000ms.
    /// - Switching to `.plusTwo` from anything else adds 2000ms.
    public func applyingPenalty(_ newPenalty: Penalty) -> Solve {
        var copy = self
        switch newPenalty {
        case .dnf:
            if copy.penalty == .plusTwo {
                copy.time -= 2000
            }
            copy.penalty = .dnf
        case .plusTwo:
            if copy.penalty != .plusTwo {
                copy.time += 2000
            }
            copy.penalty = .plusTwo
        case .none:
            if copy.penalty == .plusTwo {
                copy.time -= 2000
            }
            copy.penalty = .none
        case .hideTime:
            copy.penalty = .hideTime
        }
        return copy
    }

    /// Returns the time rounded down to 10ms, matching `DatabaseHandler.addSolveInternal`.
    public var truncatedTimeMillis: Int {
        time - (time % 10)
    }
}
