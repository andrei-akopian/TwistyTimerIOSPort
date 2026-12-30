import Foundation

public struct ColorSchemeConfig: Equatable, Codable, Sendable {
    /// 6-character uppercase hex strings without leading `#`.
    public var top: String
    public var left: String
    public var front: String
    public var right: String
    public var back: String
    public var down: String

    public init(
        top: String = "FFFFFF",
        left: String = "FF8B24",
        front: String = "02D040",
        right: String = "EC0000",
        back: String = "304FFE",
        down: String = "FDD835"
    ) {
        self.top = top
        self.left = left
        self.front = front
        self.right = right
        self.back = back
        self.down = down
    }

    public static let `default` = ColorSchemeConfig()

    public static let resetDefaults = ColorSchemeConfig(
        top: "FFFFFF",
        left: "EF6C00",
        front: "02D040",
        right: "EC0000",
        back: "304FFE",
        down: "FDD835"
    )

    public func hex(forFaceLetter letter: Character) -> String {
        switch letter {
        case "W", "U": return top
        case "O", "L": return left
        case "G", "F": return front
        case "R": return right
        case "B": return back
        case "Y", "D": return down
        case "N": return "A7A7A7"
        default: return "00000000"
        }
    }

    public static func normalizedHex(_ raw: String) -> String {
        let stripped = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
            .uppercased()
        if stripped.count == 6 {
            return stripped
        }
        return "FFFFFF"
    }
}
