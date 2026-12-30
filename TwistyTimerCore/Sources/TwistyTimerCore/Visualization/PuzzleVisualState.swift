import Foundation

/// Pure-Swift 2D puzzle state simulators powering `ScramblePreviewView`.
/// Each simulator uses face letters `U, L, F, R, B, D` mapped through `ColorSchemeConfig`.
public enum PuzzleVisualState: Equatable, Sendable {
    case cube(CubeNetState)
    case pyraminx(PyraminxState)
    case skewb(SkewbState)
    case megaminx(MegaminxState)
    case square1(Square1State)
    case clock(ClockState)

    public static func simulate(puzzle: PuzzleType, scramble: String) -> PuzzleVisualState {
        switch puzzle {
        case .twoByTwo, .threeByThree, .fourByFour, .fiveByFive, .sixBySix, .sevenBySeven:
            var state = CubeNetState(size: puzzle.cubeSize ?? 3)
            state.apply(scramble: scramble)
            return .cube(state)
        case .pyraminx:
            var state = PyraminxState()
            state.apply(scramble: scramble)
            return .pyraminx(state)
        case .skewb:
            var state = SkewbState()
            state.apply(scramble: scramble)
            return .skewb(state)
        case .megaminx:
            var state = MegaminxState()
            state.apply(scramble: scramble)
            return .megaminx(state)
        case .square1:
            var state = Square1State()
            state.apply(scramble: scramble)
            return .square1(state)
        case .clock:
            var state = ClockState()
            state.apply(scramble: scramble)
            return .clock(state)
        }
    }
}

// MARK: - NxN Cube Net Simulator (2x2 - 7x7)

public struct CubeNetState: Equatable, Sendable {
    public let size: Int
    /// Faces indexed by 0=U, 1=L, 2=F, 3=R, 4=B, 5=D; each face is `size*size` row-major stickers.
    public var faces: [[Character]]

    public static let faceLetters: [Character] = ["U", "L", "F", "R", "B", "D"]
    private static let U = 0, L = 1, F = 2, R = 3, B = 4, D = 5

    public init(size: Int) {
        let clamped = max(2, min(7, size))
        self.size = clamped
        self.faces = Self.faceLetters.map { Array(repeating: $0, count: clamped * clamped) }
    }

    public mutating func apply(scramble: String) {
        for raw in scramble.split(whereSeparator: { $0.isWhitespace }) {
            applyMove(String(raw))
        }
    }

    public mutating func applyMove(_ token: String) {
        let s = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return }

        // Parse optional prefix digit (e.g. "3Rw2"), face char, optional 'w', optional suffix (' or 2)
        var chars = Array(s)
        var count = 1
        if let first = chars.first, first.isNumber {
            count = Int(String(first)) ?? 2
            chars.removeFirst()
        }
        guard let faceChar = chars.first else { return }
        chars.removeFirst()

        var wide = false
        if chars.first == "w" {
            wide = true
            chars.removeFirst()
        }
        let isLower = faceChar.isLowercase
        if isLower && ["u", "d", "l", "r", "f", "b"].contains(faceChar) {
            wide = true
        }
        let base = Character(faceChar.uppercased())
        let turns: Int
        if chars.contains("2") {
            turns = 2
        } else if chars.contains("'") {
            turns = 3
        } else {
            turns = 1
        }

        let layers: Int
        if wide {
            layers = min(size, max(2, count))
        } else {
            layers = 1
        }

        for _ in 0..<turns {
            switch base {
            case "U":
                rotateFaceCW(Self.U)
                for layer in 0..<layers { cycleU(layer: layer) }
                if layers == size { rotateFaceCCW(Self.D) }
            case "D":
                rotateFaceCW(Self.D)
                for layer in 0..<layers { cycleD(layer: layer) }
                if layers == size { rotateFaceCCW(Self.U) }
            case "R":
                rotateFaceCW(Self.R)
                for layer in 0..<layers { cycleR(layer: layer) }
                if layers == size { rotateFaceCCW(Self.L) }
            case "L":
                rotateFaceCW(Self.L)
                for layer in 0..<layers { cycleL(layer: layer) }
                if layers == size { rotateFaceCCW(Self.R) }
            case "F":
                rotateFaceCW(Self.F)
                for layer in 0..<layers { cycleF(layer: layer) }
                if layers == size { rotateFaceCCW(Self.B) }
            case "B":
                rotateFaceCW(Self.B)
                for layer in 0..<layers { cycleB(layer: layer) }
                if layers == size { rotateFaceCCW(Self.F) }
            case "X":
                rotateFaceCW(Self.R); rotateFaceCCW(Self.L)
                for layer in 0..<size { cycleR(layer: layer) }
            case "Y":
                rotateFaceCW(Self.U); rotateFaceCCW(Self.D)
                for layer in 0..<size { cycleU(layer: layer) }
            case "Z":
                rotateFaceCW(Self.F); rotateFaceCCW(Self.B)
                for layer in 0..<size { cycleF(layer: layer) }
            case "M":
                if size >= 3 { cycleL(layer: size / 2) }
            case "E":
                if size >= 3 { cycleD(layer: size / 2) }
            case "S":
                if size >= 3 { cycleF(layer: size / 2) }
            default:
                break
            }
        }
    }

    private func idx(_ r: Int, _ c: Int) -> Int { r * size + c }

    private mutating func rotateFaceCW(_ f: Int) {
        let old = faces[f]
        let n = size
        for r in 0..<n {
            for c in 0..<n {
                faces[f][c * n + (n - 1 - r)] = old[r * n + c]
            }
        }
    }

    private mutating func rotateFaceCCW(_ f: Int) {
        let old = faces[f]
        let n = size
        for r in 0..<n {
            for c in 0..<n {
                faces[f][(n - 1 - c) * n + r] = old[r * n + c]
            }
        }
    }

    private mutating func cycleU(layer k: Int) {
        let n = size
        let temp = (0..<n).map { faces[Self.F][idx(k, $0)] }
        for i in 0..<n {
            faces[Self.F][idx(k, i)] = faces[Self.R][idx(k, i)]
            faces[Self.R][idx(k, i)] = faces[Self.B][idx(k, i)]
            faces[Self.B][idx(k, i)] = faces[Self.L][idx(k, i)]
            faces[Self.L][idx(k, i)] = temp[i]
        }
    }

    private mutating func cycleD(layer k: Int) {
        let n = size
        let row = n - 1 - k
        let temp = (0..<n).map { faces[Self.F][idx(row, $0)] }
        for i in 0..<n {
            faces[Self.F][idx(row, i)] = faces[Self.L][idx(row, i)]
            faces[Self.L][idx(row, i)] = faces[Self.B][idx(row, i)]
            faces[Self.B][idx(row, i)] = faces[Self.R][idx(row, i)]
            faces[Self.R][idx(row, i)] = temp[i]
        }
    }

    private mutating func cycleR(layer k: Int) {
        let n = size
        let col = n - 1 - k
        let temp = (0..<n).map { faces[Self.U][idx($0, col)] }
        for i in 0..<n {
            faces[Self.U][idx(i, col)] = faces[Self.F][idx(i, col)]
            faces[Self.F][idx(i, col)] = faces[Self.D][idx(i, col)]
            faces[Self.D][idx(i, col)] = faces[Self.B][idx(n - 1 - i, k)]
            faces[Self.B][idx(n - 1 - i, k)] = temp[i]
        }
    }

    private mutating func cycleL(layer k: Int) {
        let n = size
        let bCol = n - 1 - k
        let temp = (0..<n).map { faces[Self.U][idx($0, k)] }
        for i in 0..<n {
            faces[Self.U][idx(i, k)] = faces[Self.B][idx(n - 1 - i, bCol)]
            faces[Self.B][idx(n - 1 - i, bCol)] = faces[Self.D][idx(i, k)]
            faces[Self.D][idx(i, k)] = faces[Self.F][idx(i, k)]
            faces[Self.F][idx(i, k)] = temp[i]
        }
    }

    private mutating func cycleF(layer k: Int) {
        let n = size
        let uRow = n - 1 - k
        let rCol = k
        let dRow = k
        let lCol = n - 1 - k
        let temp = (0..<n).map { faces[Self.U][idx(uRow, $0)] }
        for i in 0..<n {
            faces[Self.U][idx(uRow, i)] = faces[Self.L][idx(n - 1 - i, lCol)]
            faces[Self.L][idx(n - 1 - i, lCol)] = faces[Self.D][idx(dRow, n - 1 - i)]
            faces[Self.D][idx(dRow, n - 1 - i)] = faces[Self.R][idx(i, rCol)]
            faces[Self.R][idx(i, rCol)] = temp[i]
        }
    }

    private mutating func cycleB(layer k: Int) {
        let n = size
        let dRow = n - 1 - k
        let rCol = n - 1 - k
        let temp = (0..<n).map { faces[Self.U][idx(k, $0)] }
        for i in 0..<n {
            faces[Self.U][idx(k, i)] = faces[Self.R][idx(i, rCol)]
            faces[Self.R][idx(i, rCol)] = faces[Self.D][idx(dRow, n - 1 - i)]
            faces[Self.D][idx(dRow, n - 1 - i)] = faces[Self.L][idx(n - 1 - i, k)]
            faces[Self.L][idx(n - 1 - i, k)] = temp[i]
        }
    }
}

// MARK: - Pyraminx Simulator (4 faces × 9 triangles)

public struct PyraminxState: Equatable, Sendable {
    /// Faces: 0=F (Green), 1=L (Orange), 2=R (Red), 3=D (Yellow)
    /// Each face has 9 triangles indexed by rows:
    /// row 0: [0]
    /// row 1: [1, 2, 3]
    /// row 2: [4, 5, 6, 7, 8]
    public var faces: [[Character]]

    public init() {
        self.faces = [
            Array(repeating: "F", count: 9),
            Array(repeating: "L", count: 9),
            Array(repeating: "R", count: 9),
            Array(repeating: "D", count: 9),
        ]
    }

    public mutating func apply(scramble: String) {
        for raw in scramble.split(whereSeparator: { $0.isWhitespace }) {
            let s = String(raw)
            let turns = s.hasSuffix("'") ? 2 : 1
            let ch = s.first ?? " "
            for _ in 0..<turns {
                switch ch {
                case "u": cycleTip(a: (0, 0), b: (1, 0), c: (2, 0))
                case "l": cycleTip(a: (0, 4), b: (3, 4), c: (1, 8))
                case "r": cycleTip(a: (0, 8), b: (2, 4), c: (3, 8))
                case "b": cycleTip(a: (1, 4), b: (3, 0), c: (2, 8))
                case "U":
                    cycleTip(a: (0, 0), b: (1, 0), c: (2, 0))
                    cycle3((0, 1), (1, 1), (2, 1))
                    cycle3((0, 2), (1, 2), (2, 2))
                    cycle3((0, 3), (1, 3), (2, 3))
                case "L":
                    cycleTip(a: (0, 4), b: (3, 4), c: (1, 8))
                    cycle3((0, 1), (3, 1), (1, 7))
                    cycle3((0, 5), (3, 5), (1, 6))
                    cycle3((0, 6), (3, 6), (1, 3))
                case "R":
                    cycleTip(a: (0, 8), b: (2, 4), c: (3, 8))
                    cycle3((0, 3), (2, 1), (3, 7))
                    cycle3((0, 7), (2, 5), (3, 6))
                    cycle3((0, 6), (2, 6), (3, 3))
                case "B":
                    cycleTip(a: (1, 4), b: (3, 0), c: (2, 8))
                    cycle3((1, 1), (3, 1), (2, 7))
                    cycle3((1, 5), (3, 2), (2, 6))
                    cycle3((1, 6), (3, 3), (2, 3))
                default:
                    break
                }
            }
        }
    }

    private mutating func cycleTip(a: (Int, Int), b: (Int, Int), c: (Int, Int)) {
        cycle3(a, b, c)
    }

    private mutating func cycle3(_ a: (Int, Int), _ b: (Int, Int), _ c: (Int, Int)) {
        let tmp = faces[a.0][a.1]
        faces[a.0][a.1] = faces[c.0][c.1]
        faces[c.0][c.1] = faces[b.0][b.1]
        faces[b.0][b.1] = tmp
    }
}

// MARK: - Skewb Simulator (6 faces × 5 stickers: 0=center, 1=TL, 2=TR, 3=BR, 4=BL)

public struct SkewbState: Equatable, Sendable {
    public var faces: [[Character]]
    private static let U = 0, L = 1, F = 2, R = 3, B = 4, D = 5

    public init() {
        let letters: [Character] = ["U", "L", "F", "R", "B", "D"]
        self.faces = letters.map { Array(repeating: $0, count: 5) }
    }

    public mutating func apply(scramble: String) {
        for raw in scramble.split(whereSeparator: { $0.isWhitespace }) {
            let s = String(raw)
            let turns = s.hasSuffix("'") ? 2 : 1
            let ch = s.first ?? " "
            for _ in 0..<turns {
                switch ch {
                case "U":
                    // Fixed corner UBL: cycles centers (U, B, L) and adjacent corners
                    cycle3((Self.U, 0), (Self.B, 0), (Self.L, 0))
                    cycle3((Self.U, 1), (Self.B, 2), (Self.L, 1))
                    cycle3((Self.U, 2), (Self.B, 3), (Self.L, 4))
                    cycle3((Self.U, 4), (Self.B, 1), (Self.L, 2))
                    cycle3((Self.F, 1), (Self.R, 2), (Self.D, 4))
                case "R":
                    // DBR corner
                    cycle3((Self.R, 0), (Self.D, 0), (Self.B, 0))
                    cycle3((Self.R, 3), (Self.D, 3), (Self.B, 4))
                    cycle3((Self.R, 2), (Self.D, 2), (Self.B, 3))
                    cycle3((Self.R, 4), (Self.D, 4), (Self.B, 1))
                    cycle3((Self.F, 3), (Self.L, 4), (Self.U, 2))
                case "L":
                    // DFL corner
                    cycle3((Self.L, 0), (Self.F, 0), (Self.D, 0))
                    cycle3((Self.L, 3), (Self.F, 4), (Self.D, 1))
                    cycle3((Self.L, 2), (Self.F, 1), (Self.D, 2))
                    cycle3((Self.L, 4), (Self.F, 3), (Self.D, 4))
                    cycle3((Self.U, 4), (Self.R, 4), (Self.B, 3))
                case "B":
                    // DBL corner
                    cycle3((Self.B, 0), (Self.D, 0), (Self.L, 0))
                    cycle3((Self.B, 3), (Self.D, 4), (Self.L, 4))
                    cycle3((Self.B, 2), (Self.D, 3), (Self.L, 3))
                    cycle3((Self.B, 4), (Self.D, 1), (Self.L, 1))
                    cycle3((Self.U, 1), (Self.R, 3), (Self.F, 4))
                default:
                    break
                }
            }
        }
    }

    private mutating func cycle3(_ a: (Int, Int), _ b: (Int, Int), _ c: (Int, Int)) {
        let tmp = faces[a.0][a.1]
        faces[a.0][a.1] = faces[c.0][c.1]
        faces[c.0][c.1] = faces[b.0][b.1]
        faces[b.0][b.1] = tmp
    }
}

// MARK: - Megaminx Simulator (12 pentagon faces × 11 stickers)

public struct MegaminxState: Equatable, Sendable {
    /// 12 faces, each with 11 sticker hex codes (indices 0..9 perimeter, 10 center).
    public var faces: [[String]]

    public static let defaultFaceHexes: [String] = [
        "FFFFFF", // 0 U (white)
        "02D040", // 1 F (green)
        "EC0000", // 2 R (red)
        "304FFE", // 3 BR (blue)
        "FDD835", // 4 BL (yellow)
        "9C27B0", // 5 L (purple)
        "80D8FF", // 6 D (light blue)
        "FF8B24", // 7 DL (orange)
        "F48FB1", // 8 DR (pink)
        "A5D6A7", // 9 B (light green)
        "9E9E9E", // 10 DB (grey)
        "FFF59D", // 11 D2 (cream)
    ]

    public init() {
        self.faces = Self.defaultFaceHexes.map { Array(repeating: $0, count: 11) }
    }

    public mutating func apply(scramble: String) {
        let tokens = scramble.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        for token in tokens {
            switch token {
            case "U":
                rotateFace(0, by: 1)
                cycleRing([1, 2, 3, 4, 5], stickers: [0, 1, 2])
            case "U'":
                rotateFace(0, by: 4)
                cycleRing([5, 4, 3, 2, 1], stickers: [0, 1, 2])
            case "R++":
                applyPochmannR(clockwise: true)
            case "R--":
                applyPochmannR(clockwise: false)
            case "D++":
                applyPochmannD(clockwise: true)
            case "D--":
                applyPochmannD(clockwise: false)
            default:
                break
            }
        }
    }

    private mutating func rotateFace(_ f: Int, by steps: Int) {
        let s = ((steps % 5) + 5) % 5 * 2
        let ring = Array(faces[f][0..<10])
        for i in 0..<10 {
            faces[f][(i + s) % 10] = ring[i]
        }
    }

    private mutating func cycleRing(_ faceIndices: [Int], stickers: [Int]) {
        guard let lastFace = faceIndices.last else { return }
        let saved = stickers.map { faces[lastFace][$0] }
        for i in stride(from: faceIndices.count - 1, to: 0, by: -1) {
            let dst = faceIndices[i]
            let src = faceIndices[i - 1]
            for s in stickers {
                faces[dst][s] = faces[src][s]
            }
        }
        let first = faceIndices[0]
        for (idx, s) in stickers.enumerated() {
            faces[first][s] = saved[idx]
        }
    }

    private mutating func applyPochmannR(clockwise: Bool) {
        // Disjoint 5-cycles on right hemisphere: ++ is +2, -- is +3 (== -2 mod 5)
        let steps = clockwise ? 2 : 3
        rotateFace(2, by: steps)
        for _ in 0..<steps {
            cycleRing([0, 1, 7, 10, 3], stickers: [2, 3, 4, 5, 6])
            cycleRing([4, 5, 6, 8, 11], stickers: [7, 8, 9])
        }
    }

    private mutating func applyPochmannD(clockwise: Bool) {
        // Order-5 Pochmann bottom hemisphere rotation: ++ is +2, -- is +3 (== -2 mod 5)
        let steps = clockwise ? 2 : 3
        rotateFace(6, by: steps)
        for _ in 0..<steps {
            cycleRing([1, 5, 4, 3, 2], stickers: [4, 5, 6, 7, 8])
            cycleRing([7, 11, 10, 9, 8], stickers: [0, 1, 2, 3, 4])
        }
    }
}

// MARK: - Square-1 Simulator

public struct Square1State: Equatable, Sendable {
    public struct Sector: Equatable, Sendable {
        public let isCorner: Bool
        public let topColor: Character
        public let sideColor: Character
    }

    /// 12-unit rings for top and bottom layers.
    public var top: [Sector]
    public var bottom: [Sector]
    public var middleFlipped: Bool = false

    public init() {
        let c: (Character, Character) -> Sector = { Sector(isCorner: true, topColor: $0, sideColor: $1) }
        let e: (Character, Character) -> Sector = { Sector(isCorner: false, topColor: $0, sideColor: $1) }
        self.top = [
            c("U", "L"), c("U", "L"), e("U", "F"),
            c("U", "F"), c("U", "F"), e("U", "R"),
            c("U", "R"), c("U", "R"), e("U", "B"),
            c("U", "B"), c("U", "B"), e("U", "L"),
        ]
        self.bottom = [
            e("D", "L"), c("D", "F"), c("D", "F"),
            e("D", "F"), c("D", "R"), c("D", "R"),
            e("D", "R"), c("D", "B"), c("D", "B"),
            e("D", "B"), c("D", "L"), c("D", "L"),
        ]
    }

    public mutating func apply(scramble: String) {
        let pattern = #"\(\s*(-?\d+)\s*,\s*(-?\d+)\s*\)|/"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
        let ns = scramble as NSString
        let matches = regex.matches(in: scramble, range: NSRange(location: 0, length: ns.length))
        for m in matches {
            let token = ns.substring(with: m.range)
            if token == "/" {
                let topRight = Array(top[6..<12])
                let botRight = Array(bottom[6..<12])
                top.replaceSubrange(6..<12, with: botRight)
                bottom.replaceSubrange(6..<12, with: topRight)
                middleFlipped.toggle()
            } else if m.numberOfRanges >= 3 {
                let t = Int(ns.substring(with: m.range(at: 1))) ?? 0
                let b = Int(ns.substring(with: m.range(at: 2))) ?? 0
                top = rotate(top, by: t)
                bottom = rotate(bottom, by: b)
            }
        }
    }

    private func rotate(_ ring: [Sector], by steps: Int) -> [Sector] {
        let n = ring.count
        let s = ((steps % n) + n) % n
        if s == 0 { return ring }
        return Array(ring[(n - s)..<n]) + Array(ring[0..<(n - s)])
    }
}

// MARK: - Clock Simulator

public struct ClockState: Equatable, Sendable {
    /// Front 9 dials (0..11, 0 = 12 o'clock), row-major: UL, U, UR, L, C, R, DL, D, DR.
    public var front: [Int] = Array(repeating: 0, count: 9)
    /// Back 9 dials (0..11).
    public var back: [Int] = Array(repeating: 0, count: 9)
    /// Pin states: [UL, UR, DL, DR] — true = UP (front), false = DOWN (back).
    public var pinsUp: [Bool] = [false, false, false, false]

    public init() {}

    public mutating func apply(scramble: String) {
        var onBack = false
        var finalPins: Set<String> = []
        let tokens = scramble.split(whereSeparator: { $0.isWhitespace }).map(String.init)

        for tok in tokens {
            if tok == "y2" {
                onBack = true
                continue
            }
            if ["UR", "DR", "DL", "UL"].contains(tok) {
                finalPins.insert(tok)
                continue
            }
            guard let match = parseClockMove(tok) else { continue }
            let delta = match.amount
            switch match.name {
            case "UR":
                setPins(ul: false, ur: true, dl: false, dr: false)
                turnActive(onBack: onBack, delta: delta, corner: 2)
            case "DR":
                setPins(ul: false, ur: false, dl: false, dr: true)
                turnActive(onBack: onBack, delta: delta, corner: 8)
            case "DL":
                setPins(ul: false, ur: false, dl: true, dr: false)
                turnActive(onBack: onBack, delta: delta, corner: 6)
            case "UL":
                setPins(ul: true, ur: false, dl: false, dr: false)
                turnActive(onBack: onBack, delta: delta, corner: 0)
            case "U":
                setPins(ul: true, ur: true, dl: false, dr: false)
                turnGroup(onBack: onBack, delta: delta, frontIdx: [0, 1, 2, 3, 4, 5], backIdx: [6, 8])
            case "R":
                setPins(ul: false, ur: true, dl: false, dr: true)
                turnGroup(onBack: onBack, delta: delta, frontIdx: [1, 2, 4, 5, 7, 8], backIdx: [0, 6])
            case "D":
                setPins(ul: false, ur: false, dl: true, dr: true)
                turnGroup(onBack: onBack, delta: delta, frontIdx: [3, 4, 5, 6, 7, 8], backIdx: [0, 2])
            case "L":
                setPins(ul: true, ur: false, dl: true, dr: false)
                turnGroup(onBack: onBack, delta: delta, frontIdx: [0, 1, 3, 4, 6, 7], backIdx: [2, 8])
            case "ALL":
                setPins(ul: true, ur: true, dl: true, dr: true)
                for i in 0..<9 {
                    if onBack { back[i] = mod12(back[i] + delta) }
                    else { front[i] = mod12(front[i] + delta) }
                }
            default:
                break
            }
        }

        pinsUp = [
            finalPins.contains("UL"),
            finalPins.contains("UR"),
            finalPins.contains("DL"),
            finalPins.contains("DR"),
        ]
    }

    private mutating func setPins(ul: Bool, ur: Bool, dl: Bool, dr: Bool) {
        pinsUp = [ul, ur, dl, dr]
    }

    private mutating func turnActive(onBack: Bool, delta: Int, corner: Int) {
        let affected: [Int]
        switch corner {
        case 0: affected = [0, 1, 3, 4]
        case 2: affected = [1, 2, 4, 5]
        case 6: affected = [3, 4, 6, 7]
        default: affected = [4, 5, 7, 8]
        }
        for i in affected {
            if onBack { back[i] = mod12(back[i] + delta) }
            else { front[i] = mod12(front[i] + delta) }
        }
        // Adjacent non-up back corners rotate opposite
        let allCorners = [0, 2, 6, 8]
        for c in allCorners where c != corner {
            let mirror = c == 0 ? 2 : c == 2 ? 0 : c == 6 ? 8 : 6
            if onBack { front[mirror] = mod12(front[mirror] - delta) }
            else { back[mirror] = mod12(back[mirror] - delta) }
        }
    }

    private mutating func turnGroup(onBack: Bool, delta: Int, frontIdx: [Int], backIdx: [Int]) {
        for i in frontIdx {
            if onBack { back[i] = mod12(back[i] + delta) }
            else { front[i] = mod12(front[i] + delta) }
        }
        for i in backIdx {
            if onBack { front[i] = mod12(front[i] - delta) }
            else { back[i] = mod12(back[i] - delta) }
        }
    }

    private func mod12(_ v: Int) -> Int {
        ((v % 12) + 12) % 12
    }

    private func parseClockMove(_ token: String) -> (name: String, amount: Int)? {
        guard let sign = token.last, sign == "+" || sign == "-" else { return nil }
        let body = String(token.dropLast())
        var splitIdx = body.endIndex
        for idx in body.indices.reversed() {
            if body[idx].isNumber {
                splitIdx = idx
            } else {
                break
            }
        }
        let name = String(body[..<splitIdx])
        guard let mag = Int(body[splitIdx...]) else { return nil }
        return (name, sign == "+" ? mag : -mag)
    }
}
