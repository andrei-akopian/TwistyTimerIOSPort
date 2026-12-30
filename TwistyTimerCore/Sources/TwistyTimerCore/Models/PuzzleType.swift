import Foundation

public enum PuzzleType: String, CaseIterable, Codable, Identifiable, Sendable {
    case twoByTwo = "222"
    case threeByThree = "333"
    case fourByFour = "444"
    case fiveByFive = "555"
    case sixBySix = "666"
    case sevenBySeven = "777"
    case skewb = "skewb"
    case megaminx = "mega"
    case pyraminx = "pyra"
    case square1 = "sq1"
    case clock = "clock"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .twoByTwo: return "2x2x2 Cube"
        case .threeByThree: return "3x3x3 Cube"
        case .fourByFour: return "4x4x4 Cube"
        case .fiveByFive: return "5x5x5 Cube"
        case .sixBySix: return "6x6x6 Cube"
        case .sevenBySeven: return "7x7x7 Cube"
        case .skewb: return "Skewb"
        case .megaminx: return "Megaminx"
        case .pyraminx: return "Pyraminx"
        case .square1: return "Square-1"
        case .clock: return "Clock"
        }
    }

    public var informalName: String {
        switch self {
        case .twoByTwo: return "2x2x2"
        case .threeByThree: return "3x3x3"
        case .fourByFour: return "4x4x4"
        case .fiveByFive: return "5x5x5"
        case .sixBySix: return "6x6x6"
        case .sevenBySeven: return "7x7x7"
        case .skewb: return "Skewb"
        case .megaminx: return "Megaminx"
        case .pyraminx: return "Pyraminx"
        case .square1: return "Square-1"
        case .clock: return "Clock"
        }
    }

    /// Width / height ratio matching Android `calculateScrambleImageHeightMultiplier`.
    public var previewAspectRatio: Double {
        switch self {
        case .twoByTwo, .threeByThree, .fourByFour, .fiveByFive, .sixBySix, .sevenBySeven, .skewb:
            return 4.0 / 3.0
        case .clock, .megaminx:
            return 2.0
        case .pyraminx:
            return sqrt(1.25)
        case .square1:
            return 1.0
        }
    }

    public var cubeSize: Int? {
        switch self {
        case .twoByTwo: return 2
        case .threeByThree: return 3
        case .fourByFour: return 4
        case .fiveByFive: return 5
        case .sixBySix: return 6
        case .sevenBySeven: return 7
        default: return nil
        }
    }

    public var sfSymbolName: String {
        switch self {
        case .twoByTwo, .threeByThree, .fourByFour, .fiveByFive, .sixBySix, .sevenBySeven:
            return "cube.fill"
        case .skewb:
            return "diamond.fill"
        case .megaminx:
            return "pentagon.fill"
        case .pyraminx:
            return "triangle.fill"
        case .square1:
            return "square.split.diagonal.2x2"
        case .clock:
            return "clock.fill"
        }
    }
}

public enum TrainerSubset: String, CaseIterable, Codable, Identifiable, Sendable {
    case oll = "OLL"
    case pll = "PLL"

    public var id: String { rawValue }
    public var displayName: String { "\(rawValue) Trainer" }
}

public enum TimerMode: String, Codable, Sendable {
    case timer
    case trainer
}
