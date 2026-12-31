// Port of WCA TNoodle v0.12.0 `cs.threephase` (`Moves`, `Util`, `CenterCube`, `CornerCube`,
// `EdgeCube`, `FullCube`, `Center1`, `Center2`, `Center3`, `Edge3`, `Search`)
// and `puzzle.FourByFourCubePuzzle` (GPL-3.0).
// Original author: Chen Shuang (cs0x7f).

import Foundation

public enum FourByFourSolver {
    // Move constants matching cs.threephase.Moves (lowercase wide/inner-slice turns!)
    private static let ux1 = 18, fx1 = 24, dx1 = 27, dx3 = 29, bx3 = 35

    private static let move2str: [String] = [
        "U", "U2", "U'", "R", "R2", "R'", "F", "F2", "F'",
        "D", "D2", "D'", "L", "L2", "L'", "B", "B2", "B'",
        "Uw", "Uw2", "Uw'", "Rw", "Rw2", "Rw'", "Fw", "Fw2", "Fw'",
        "Dw", "Dw2", "Dw'", "Lw", "Lw2", "Lw'", "Bw", "Bw2", "Bw'",
    ]
    private static let move2std: [Int] = [
        0, 1, 2, 3, 4, 5, 6, 7, 8,
        9, 10, 11, 12, 13, 14, 15, 16, 17,
        19, 21, 22, 23, 25, 28, 30, 31, 32, 34, 36,
    ]
    private static let move3std: [Int] = [
        0, 1, 2, 4, 6, 7, 8, 9, 10, 11, 13, 15, 16, 17,
        19, 22, 25, 28, 31, 34, 36,
    ]
    private static let move2rot: [Int] = [35, 1, 34, 2, 4, 6, 22, 5, 19]
    private static let colorMap4to3: [Character] = ["U", "D", "F", "B", "R", "L"]
    private static let urfdlbChars: [Character] = Array("URFDLB")
    private static let center333Map = [0, 4, 2, 1, 5, 3]
    private static let cornerFacelet: [[Int]] = [
        [8, 9, 20], [6, 18, 38], [0, 36, 47], [2, 45, 11],
        [29, 26, 15], [27, 44, 24], [33, 53, 42], [35, 17, 51],
    ]
    private static let edgeColor: [[Int]] = [
        [2, 0], [5, 0], [3, 0], [4, 0], [3, 1], [5, 1],
        [2, 1], [4, 1], [2, 5], [3, 5], [3, 4], [2, 4],
    ]
    private static let edgeMap: [Int] = [
        19, 37, 46, 10, 52, 43, 25, 16, 21, 50, 48, 23,
        7, 3, 1, 5, 34, 30, 28, 32, 41, 39, 14, 12,
    ]
    private static let fullEdgeMap = [0, 2, 4, 6, 1, 3, 7, 5, 8, 9, 10, 11]
    private static let rl2std = [0, 9, 14, 23, 27, 28, 41, 42, 46, 55, 60, 69]
    private static let symInvE3 = [0, 1, 6, 3, 4, 5, 2, 7]
    private static let c2pmv: [Int] = [
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 0, 0,
    ]
    private static let c3pmove: [Int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1]

    private static let nE3Sym = 1538
    private static let nE3Raw = 20160
    private static let nE3Prun = nE3Sym * nE3Raw // 31,006,080
    private static let e3MaxDepth = 10

    // MARK: - Helpers

    @inline(__always)
    private static func swap4(_ arr: inout [Int], _ a: Int, _ b: Int, _ c: Int, _ d: Int, _ key: Int) {
        var temp: Int
        switch key {
        case 0:
            temp = arr[d]; arr[d] = arr[c]; arr[c] = arr[b]; arr[b] = arr[a]; arr[a] = temp
        case 1:
            temp = arr[a]; arr[a] = arr[c]; arr[c] = temp
            temp = arr[b]; arr[b] = arr[d]; arr[d] = temp
        default:
            temp = arr[a]; arr[a] = arr[b]; arr[b] = arr[c]; arr[c] = arr[d]; arr[d] = temp
        }
    }

    @inline(__always)
    private static func swap4U8(_ arr: inout [UInt8], _ a: Int, _ b: Int, _ c: Int, _ d: Int, _ key: Int) {
        var temp: UInt8
        switch key {
        case 0:
            temp = arr[d]; arr[d] = arr[c]; arr[c] = arr[b]; arr[b] = arr[a]; arr[a] = temp
        case 1:
            temp = arr[a]; arr[a] = arr[c]; arr[c] = temp
            temp = arr[b]; arr[b] = arr[d]; arr[d] = temp
        default:
            temp = arr[a]; arr[a] = arr[b]; arr[b] = arr[c]; arr[c] = arr[d]; arr[d] = temp
        }
    }

    @inline(__always)
    private static func circle4(_ arr: inout [Int], _ a: Int, _ b: Int, _ c: Int, _ d: Int) {
        let temp = arr[d]; arr[d] = arr[c]; arr[c] = arr[b]; arr[b] = arr[a]; arr[a] = temp
    }

    @inline(__always)
    private static func swap4x(_ arr: inout [Int], _ a: Int, _ b: Int, _ c: Int, _ d: Int) {
        var t = arr[a]; arr[a] = arr[c]; arr[c] = t
        t = arr[b]; arr[b] = arr[d]; arr[d] = t
    }

    @inline(__always)
    private static func set8Perm(_ arr: inout [Int], idx raw: Int, fact: [Int]) {
        var idx = raw
        var val: UInt64 = 0x76543210
        for i in 0..<7 {
            let p = fact[7 - i]
            let v = idx / p
            idx -= v * p
            let shift = UInt64(v << 2)
            arr[i] = Int((val >> shift) & 0xF)
            let m: UInt64 = (1 << shift) - 1
            val = (val & m) + ((val >> 4) & ~m)
        }
        arr[7] = Int(val)
    }

    @inline(__always)
    private static func parity(_ arr: [UInt8]) -> Int {
        var p = 0
        let n = arr.count
        for i in 0..<n {
            let ai = arr[i]
            for j in i..<n where ai > arr[j] {
                p ^= 1
            }
        }
        return p
    }

    @inline(__always)
    private static func parityInt(_ arr: [Int]) -> Int {
        var p = 0
        let n = arr.count
        for i in 0..<n {
            let ai = arr[i]
            for j in i..<n where ai > arr[j] {
                p ^= 1
            }
        }
        return p
    }

    // MARK: - Immutable Lookup Tables

    private final class Tables: @unchecked Sendable {
        let cnk: [Int]              // [25 * 25]
        let fact: [Int]             // [13]
        let factX: [Int]            // [13]

        let ckmv2: [Bool]           // [29 * 28]
        let ckmv3: [Bool]           // [21 * 20]
        let skipAxis2: [Int]        // [28]
        let skipAxis3: [Int]        // [20]

        let cornerMoveCube: [(cp: [Int], co: [Int])] // [18]

        // Center1
        let c1SymMult: [Int]        // [48 * 48]
        let c1SymMove: [Int]        // [48 * 36]
        let c1SymInv: [Int]         // [48]
        let c1Finish: [Int]         // [48]
        let c1Sym2Raw: [Int32]      // [15582]
        let c1Ctsmv: [Int32]        // [15582 * 36]
        let c1Csprun: [Int8]        // [15582]

        // Center2
        let c2Rlmv: [Int16]         // [70 * 28]
        let c2Ctmv: [UInt16]        // [6435 * 28]
        let c2Ctprun: [Int8]        // [6435 * 70]

        // Center3
        let c3Std2RL: [Int]         // [70]
        let c3Ctmove: [UInt16]      // [29400 * 20]
        let c3Prun: [Int8]          // [29400]

        // Edge3
        let e3Mvrot: [Int8]         // [160 * 12]
        let e3Mvroto: [Int8]        // [160 * 12]
        let e3Sym2Raw: [Int16]      // [1538]
        let e3SymState: [UInt8]     // [1538]
        let e3Raw2Sym: [UInt16]     // [11880]
        let e3Prun: [UInt32]        // [nE3Prun / 16]

        init() {
            // Combinatorics
            var cnkT = [Int](repeating: 0, count: 25 * 25)
            for i in 0..<25 {
                cnkT[i * 25 + i] = 1
                cnkT[i * 25 + 0] = 1
                if i > 1 {
                    for j in 1..<i {
                        cnkT[i * 25 + j] = cnkT[(i - 1) * 25 + j] + cnkT[(i - 1) * 25 + j - 1]
                    }
                }
            }
            var fT = [Int](repeating: 1, count: 13)
            for i in 1...12 { fT[i] = fT[i - 1] * i }
            let fX: [Int] = [1, 1, 1, 3, 12, 60, 360, 2520, 20160, 181440, 1814400, 19958400, 239500800]
            self.cnk = cnkT
            self.fact = fT
            self.factX = fX

            // Moves tables
            var ckmv = [Bool](repeating: false, count: 37 * 36)
            for i in 0..<36 {
                for j in 0..<36 {
                    ckmv[i * 36 + j] = (i / 3 == j / 3) || ((i / 3 % 3 == j / 3 % 3) && (i > j))
                }
            }
            var ck2 = [Bool](repeating: false, count: 29 * 28)
            for i in 0..<29 {
                for j in 0..<28 {
                    ck2[i * 28 + j] = ckmv[move2std[i] * 36 + move2std[j]]
                }
            }
            var ck3 = [Bool](repeating: false, count: 21 * 20)
            for i in 0..<21 {
                for j in 0..<20 {
                    ck3[i * 20 + j] = ckmv[move3std[i] * 36 + move3std[j]]
                }
            }
            var sk2 = [Int](repeating: 28, count: 28)
            for i in 0..<28 {
                for j in i..<28 where !ck2[i * 28 + j] {
                    sk2[i] = j - 1
                    break
                }
            }
            var sk3 = [Int](repeating: 20, count: 20)
            for i in 0..<20 {
                for j in i..<20 where !ck3[i * 20 + j] {
                    sk3[i] = j - 1
                    break
                }
            }
            self.ckmv2 = ck2
            self.ckmv3 = ck3
            self.skipAxis2 = sk2
            self.skipAxis3 = sk3

            // CornerCube moveCube[18]
            func makeCorner(_ cpIdx: Int, _ twist: Int) -> (cp: [Int], co: [Int]) {
                var cp = [Int](repeating: 0, count: 8)
                var co = [Int](repeating: 0, count: 8)
                FourByFourSolver.set8Perm(&cp, idx: cpIdx, fact: fT)
                var idx = twist
                var twst = 0
                for i in stride(from: 6, through: 0, by: -1) {
                    let d = idx % 3
                    co[i] = d
                    twst += d
                    idx /= 3
                }
                co[7] = (15 - twst) % 3
                return (cp, co)
            }
            var cmc = [(cp: [Int], co: [Int])](repeating: ([0,1,2,3,4,5,6,7], [0,0,0,0,0,0,0,0]), count: 18)
            cmc[0] = makeCorner(15120, 0)
            cmc[3] = makeCorner(21021, 1494)
            cmc[6] = makeCorner(8064, 1236)
            cmc[9] = makeCorner(9, 0)
            cmc[12] = makeCorner(1230, 412)
            cmc[15] = makeCorner(224, 137)
            for a in stride(from: 0, to: 18, by: 3) {
                for p in 0..<2 {
                    let prev = cmc[a + p]
                    let base = cmc[a]
                    var cp = [Int](repeating: 0, count: 8)
                    var co = [Int](repeating: 0, count: 8)
                    for corn in 0..<8 {
                        let bc = base.cp[corn]
                        cp[corn] = prev.cp[bc]
                        let oriA = prev.co[bc]
                        let oriB = base.co[corn]
                        var ori = oriA + (oriA < 3 ? oriB : 6 - oriB)
                        ori %= 3
                        if (oriA >= 3) != (oriB >= 3) { ori += 3 }
                        co[corn] = ori
                    }
                    cmc[a + p + 1] = (cp, co)
                }
            }
            self.cornerMoveCube = cmc

            // === Center1 ===
            var sMult = [Int](repeating: 0, count: 48 * 48)
            var sInv = [Int](repeating: 0, count: 48)
            var sMove = [Int](repeating: 0, count: 48 * 36)
            var fin = [Int](repeating: 0, count: 48)

            var c = Array<UInt8>(0..<24)
            var d = c
            let e = c
            var f = c

            for i in 0..<48 {
                for j in 0..<48 {
                    for k in 0..<48 {
                        if c == d {
                            sMult[i * 48 + j] = k
                            if k == 0 { sInv[i] = j }
                        }
                        Self.c1Rot(&d, 0)
                        if k % 2 == 1 { Self.c1Rot(&d, 1) }
                        if k % 8 == 7 { Self.c1Rot(&d, 2) }
                        if k % 16 == 15 { Self.c1Rot(&d, 3) }
                    }
                    Self.c1Rot(&c, 0)
                    if j % 2 == 1 { Self.c1Rot(&c, 1) }
                    if j % 8 == 7 { Self.c1Rot(&c, 2) }
                    if j % 16 == 15 { Self.c1Rot(&c, 3) }
                }
                Self.c1Rot(&c, 0)
                if i % 2 == 1 { Self.c1Rot(&c, 1) }
                if i % 8 == 7 { Self.c1Rot(&c, 2) }
                if i % 16 == 15 { Self.c1Rot(&c, 3) }
            }

            for i in 0..<48 {
                c = e
                Self.c1Rotate(&c, sInv[i])
                for j in 0..<36 {
                    d = c
                    Self.c1Move(&d, j)
                    Self.c1Rotate(&d, i)
                    for k in 0..<36 {
                        f = e
                        Self.c1Move(&f, k)
                        if f == d {
                            sMove[i * 36 + j] = k
                            break
                        }
                    }
                }
            }

            var c1Arr = [UInt8](repeating: 0, count: 24)
            Self.c1Set(&c1Arr, 0, cnk: cnkT)
            for i in 0..<48 {
                fin[sInv[i]] = Self.c1Get(c1Arr, cnk: cnkT)
                Self.c1Rot(&c1Arr, 0)
                if i % 2 == 1 { Self.c1Rot(&c1Arr, 1) }
                if i % 8 == 7 { Self.c1Rot(&c1Arr, 2) }
                if i % 16 == 15 { Self.c1Rot(&c1Arr, 3) }
            }
            self.c1SymMult = sMult
            self.c1SymInv = sInv
            self.c1SymMove = sMove
            self.c1Finish = fin

            var raw2sym = [Int32](repeating: 0, count: 735471)
            var occ = [UInt32](repeating: 0, count: 735471 / 32 + 1)
            var s2r = [Int32](repeating: 0, count: 15582)
            var count = 0
            for i in 0..<735471 where (occ[i >> 5] & (1 << (i & 31))) == 0 {
                Self.c1Set(&c1Arr, i, cnk: cnkT)
                for j in 0..<48 {
                    let idx = Self.c1Get(c1Arr, cnk: cnkT)
                    occ[idx >> 5] |= 1 << (idx & 31)
                    raw2sym[idx] = Int32((count << 6) | sInv[j])
                    Self.c1Rot(&c1Arr, 0)
                    if j % 2 == 1 { Self.c1Rot(&c1Arr, 1) }
                    if j % 8 == 7 { Self.c1Rot(&c1Arr, 2) }
                    if j % 16 == 15 { Self.c1Rot(&c1Arr, 3) }
                }
                s2r[count] = Int32(i)
                count += 1
            }
            self.c1Sym2Raw = s2r

            var ctsmv = [Int32](repeating: 0, count: 15582 * 36)
            var tmpC1 = [UInt8](repeating: 0, count: 24)
            for i in 0..<15582 {
                Self.c1Set(&c1Arr, Int(s2r[i]), cnk: cnkT)
                for m in 0..<36 {
                    tmpC1 = c1Arr
                    Self.c1Move(&tmpC1, m)
                    ctsmv[i * 36 + m] = raw2sym[Self.c1Get(tmpC1, cnk: cnkT)]
                }
            }
            self.c1Ctsmv = ctsmv
            raw2sym.removeAll(keepingCapacity: false)

            var csprun = [Int8](repeating: -1, count: 15582)
            csprun[0] = 0
            var depth: Int8 = 0
            var done = 1
            while done != 15582 {
                let inv = depth > 4
                let select: Int8 = inv ? -1 : depth
                let check: Int8 = inv ? depth : -1
                depth += 1
                for i in 0..<15582 where csprun[i] == select {
                    let base = i * 36
                    for m in 0..<27 {
                        let idx = Int(UInt32(bitPattern: ctsmv[base + m]) >> 6)
                        if csprun[idx] == check {
                            done += 1
                            if inv {
                                csprun[i] = depth
                                break
                            } else {
                                csprun[idx] = depth
                            }
                        }
                    }
                }
            }
            self.c1Csprun = csprun

            // === Center2 ===
            var rlmv = [Int16](repeating: 0, count: 70 * 28)
            var ctmv = [UInt16](repeating: 0, count: 6435 * 28)
            var c2rl = [Int](repeating: 0, count: 8)
            var c2ct = [Int](repeating: 0, count: 16)
            var c2par = 0
            for i in 0..<70 {
                for m in 0..<28 {
                    Self.c2SetRL(&c2rl, &c2par, i, cnk: cnkT)
                    Self.c2Move(&c2ct, &c2rl, &c2par, move2std[m])
                    rlmv[i * 28 + m] = Int16(Self.c2GetRL(c2rl, c2par, cnk: cnkT))
                }
            }
            for i in 0..<6435 {
                for m in 0..<28 {
                    Self.c2SetCT(&c2ct, i, cnk: cnkT)
                    Self.c2Move(&c2ct, &c2rl, &c2par, move2std[m])
                    ctmv[i * 28 + m] = UInt16(Self.c2GetCT(c2ct, cnk: cnkT))
                }
            }
            var ctprun = [Int8](repeating: -1, count: 6435 * 70)
            ctprun[0] = 0; ctprun[18] = 0; ctprun[28] = 0; ctprun[46] = 0; ctprun[54] = 0; ctprun[56] = 0
            depth = 0
            done = 6
            while done != 6435 * 70 {
                for i in 0..<(6435 * 70) where ctprun[i] == depth {
                    let ct = i / 70
                    let rl = i % 70
                    let ctBase = ct * 28
                    let rlBase = rl * 28
                    for m in 0..<23 {
                        let idx = Int(ctmv[ctBase + m]) * 70 + Int(rlmv[rlBase + m])
                        if ctprun[idx] == -1 {
                            ctprun[idx] = depth + 1
                            done += 1
                        }
                    }
                }
                depth += 1
            }
            self.c2Rlmv = rlmv
            self.c2Ctmv = ctmv
            self.c2Ctprun = ctprun

            // === Center3 ===
            var std2rl = [Int](repeating: 0, count: 70)
            for i in 0..<12 { std2rl[rl2std[i]] = i }
            self.c3Std2RL = std2rl

            var ctmove = [UInt16](repeating: 0, count: 29400 * 20)
            var c3ud = [Int](repeating: 0, count: 8)
            var c3rl = [Int](repeating: 0, count: 8)
            var c3fb = [Int](repeating: 0, count: 8)
            var c3par = 0
            for i in 0..<29400 {
                for m in 0..<20 {
                    Self.c3Set(&c3ud, &c3rl, &c3fb, &c3par, i, cnk: cnkT)
                    Self.c3Move(&c3ud, &c3rl, &c3fb, &c3par, m)
                    ctmove[i * 20 + m] = UInt16(Self.c3Get(c3ud, c3rl, c3fb, c3par, cnk: cnkT, std2rl: std2rl))
                }
            }
            var c3prun = [Int8](repeating: -1, count: 29400)
            c3prun[0] = 0
            depth = 0
            done = 1
            while done != 29400 {
                for i in 0..<29400 where c3prun[i] == depth {
                    let base = i * 20
                    for m in 0..<17 {
                        let nxt = Int(ctmove[base + m])
                        if c3prun[nxt] == -1 {
                            c3prun[nxt] = depth + 1
                            done += 1
                        }
                    }
                }
                depth += 1
            }
            self.c3Ctmove = ctmove
            self.c3Prun = c3prun

            // === Edge3 ===
            var mvrot = [Int8](repeating: 0, count: 20 * 8 * 12)
            var mvroto = [Int8](repeating: 0, count: 20 * 8 * 12)
            var e3 = Edge3()
            for m in 0..<20 {
                for r in 0..<8 {
                    e3.set(0, factX: fX)
                    e3.move(m)
                    e3.rotate(r)
                    let base = ((m << 3) | r) * 12
                    for i in 0..<12 { mvrot[base + i] = Int8(e3.edge[i]) }
                    e3.std()
                    for i in 0..<12 { mvroto[base + i] = Int8(e3.temp[i]) }
                }
            }
            self.e3Mvrot = mvrot
            self.e3Mvroto = mvroto

            var occE = [UInt8](repeating: 0, count: 11880 / 8)
            var eSym2Raw = [Int16](repeating: 0, count: nE3Sym)
            var eSymState = [UInt8](repeating: 0, count: nE3Sym)
            var eRaw2Sym = [UInt16](repeating: 0, count: 11880)
            count = 0
            for i in 0..<11880 where (occE[i >> 3] & (1 << (i & 7))) == 0 {
                e3.set(i * fX[8], factX: fX)
                for j in 0..<8 {
                    let idx = e3.get(4)
                    if idx == i {
                        eSymState[count] |= UInt8(1 << j)
                    }
                    occE[idx >> 3] |= UInt8(1 << (idx & 7))
                    eRaw2Sym[idx] = UInt16((count << 3) | symInvE3[j])
                    e3.rot(0)
                    if j % 2 == 1 {
                        e3.rot(1)
                        e3.rot(2)
                    }
                }
                eSym2Raw[count] = Int16(i)
                count += 1
            }
            self.e3Sym2Raw = eSym2Raw
            self.e3SymState = eSymState
            self.e3Raw2Sym = eRaw2Sym

            // Edge3 pruning table (~7.7 MB, 2 bits per entry, max depth 10)
            var eprun = [UInt32](repeating: UInt32.max, count: nE3Prun / 16)
            Self.e3SetPrun(&eprun, 0, 0)
            var eDepth = 0
            var eDone = 1
            var ef = Edge3()
            var eg = Edge3()
            while eDone != nE3Prun && eDepth < e3MaxDepth - 1 {
                let depm3 = eDepth % 3
                let dep1m3 = (eDepth + 1) % 3
                var iBase = 0
                while iBase < nE3Prun {
                    var val = eprun[iBase >> 4]
                    if val == UInt32.max {
                        iBase += 16
                        continue
                    }
                    var i = iBase
                    let end = iBase + 16
                    while i < end {
                        if Int(val & 0x3) == depm3 {
                            let symcord1 = i / nE3Raw
                            let cord1 = Int(eSym2Raw[symcord1])
                            let cord2 = i % nE3Raw
                            e3.set(cord1 * nE3Raw + cord2, factX: fX)
                            for m in 0..<17 {
                                let cord1x = Self.e3GetMvRot(e3.edge, mrIdx: m << 3, end: 4, mvrot: mvrot, mvroto: mvroto)
                                let rawSym = Int(eRaw2Sym[cord1x])
                                let symx = rawSym & 0x7
                                let symcord1x = rawSym >> 3
                                let cord2x = Self.e3GetMvRot(e3.edge, mrIdx: (m << 3) | symx, end: 10, mvrot: mvrot, mvroto: mvroto) % nE3Raw
                                let idx = symcord1x * nE3Raw + cord2x
                                if Self.e3GetPrun(eprun, idx) == 0x3 {
                                    Self.e3SetPrun(&eprun, idx, dep1m3)
                                    eDone += 1
                                    var ss = eSymState[symcord1x]
                                    if ss != 1 {
                                        ef.copy(from: e3)
                                        ef.move(m)
                                        ef.rotate(symx)
                                        var j = 1
                                        ss >>= 1
                                        while ss != 0 {
                                            if (ss & 1) == 1 {
                                                eg.copy(from: ef)
                                                eg.rotate(j)
                                                let idxx = symcord1x * nE3Raw + (eg.get(10) % nE3Raw)
                                                if Self.e3GetPrun(eprun, idxx) == 0x3 {
                                                    Self.e3SetPrun(&eprun, idxx, dep1m3)
                                                    eDone += 1
                                                }
                                            }
                                            j += 1
                                            ss >>= 1
                                        }
                                    }
                                }
                            }
                        }
                        i += 1
                        val >>= 2
                    }
                    iBase += 16
                }
                eDepth += 1
            }
            self.e3Prun = eprun
        }

        // MARK: Center1 static helpers
        static func c1Move(_ ct: inout [UInt8], _ mRaw: Int) {
            let key = mRaw % 3
            switch mRaw / 3 {
            case 0: swap4U8(&ct, 0, 1, 2, 3, key)
            case 1: swap4U8(&ct, 16, 17, 18, 19, key)
            case 2: swap4U8(&ct, 8, 9, 10, 11, key)
            case 3: swap4U8(&ct, 4, 5, 6, 7, key)
            case 4: swap4U8(&ct, 20, 21, 22, 23, key)
            case 5: swap4U8(&ct, 12, 13, 14, 15, key)
            case 6:
                swap4U8(&ct, 0, 1, 2, 3, key)
                swap4U8(&ct, 8, 20, 12, 16, key)
                swap4U8(&ct, 9, 21, 13, 17, key)
            case 7:
                swap4U8(&ct, 16, 17, 18, 19, key)
                swap4U8(&ct, 1, 15, 5, 9, key)
                swap4U8(&ct, 2, 12, 6, 10, key)
            case 8:
                swap4U8(&ct, 8, 9, 10, 11, key)
                swap4U8(&ct, 2, 19, 4, 21, key)
                swap4U8(&ct, 3, 16, 5, 22, key)
            case 9:
                swap4U8(&ct, 4, 5, 6, 7, key)
                swap4U8(&ct, 10, 18, 14, 22, key)
                swap4U8(&ct, 11, 19, 15, 23, key)
            case 10:
                swap4U8(&ct, 20, 21, 22, 23, key)
                swap4U8(&ct, 0, 8, 4, 14, key)
                swap4U8(&ct, 3, 11, 7, 13, key)
            case 11:
                swap4U8(&ct, 12, 13, 14, 15, key)
                swap4U8(&ct, 1, 20, 7, 18, key)
                swap4U8(&ct, 0, 23, 6, 17, key)
            default: break
            }
        }

        static func c1Rot(_ ct: inout [UInt8], _ r: Int) {
            switch r {
            case 0: c1Move(&ct, 19); c1Move(&ct, 28)
            case 1: c1Move(&ct, 21); c1Move(&ct, 32)
            case 2:
                swap4U8(&ct, 0, 3, 1, 2, 1)
                swap4U8(&ct, 8, 11, 9, 10, 1)
                swap4U8(&ct, 4, 7, 5, 6, 1)
                swap4U8(&ct, 12, 15, 13, 14, 1)
                swap4U8(&ct, 16, 19, 21, 22, 1)
                swap4U8(&ct, 17, 18, 20, 23, 1)
            case 3:
                c1Move(&ct, 18); c1Move(&ct, 29); c1Move(&ct, 24); c1Move(&ct, 35)
            default: break
            }
        }

        static func c1Rotate(_ ct: inout [UInt8], _ r: Int) {
            for j in 0..<r {
                c1Rot(&ct, 0)
                if j % 2 == 1 { c1Rot(&ct, 1) }
                if j % 8 == 7 { c1Rot(&ct, 2) }
                if j % 16 == 15 { c1Rot(&ct, 3) }
            }
        }

        static func c1Set(_ ct: inout [UInt8], _ rawIdx: Int, cnk: [Int]) {
            var idx = rawIdx
            var r = 8
            for i in stride(from: 23, through: 0, by: -1) {
                let cVal = cnk[i * 25 + r]
                if idx >= cVal {
                    idx -= cVal
                    r -= 1
                    ct[i] = 1
                } else {
                    ct[i] = 0
                }
            }
        }

        static func c1Get(_ ct: [UInt8], cnk: [Int]) -> Int {
            var idx = 0
            var r = 8
            for i in stride(from: 23, through: 0, by: -1) where ct[i] == 1 {
                idx += cnk[i * 25 + r]
                r -= 1
            }
            return idx
        }

        func c1GetSym(_ ctInput: [UInt8]) -> Int {
            var ct = ctInput
            for j in 0..<48 {
                let key = Int32(Self.c1Get(ct, cnk: cnk))
                let m = Self.binarySearchI32(c1Sym2Raw, key)
                if m >= 0 {
                    return (m << 6) | j
                }
                Self.c1Rot(&ct, 0)
                if j % 2 == 1 { Self.c1Rot(&ct, 1) }
                if j % 8 == 7 { Self.c1Rot(&ct, 2) }
                if j % 16 == 15 { Self.c1Rot(&ct, 3) }
            }
            return -1
        }

        static func c1GetSolvedSym(_ centerCT: [UInt8]) -> Int {
            var c = centerCT
            for j in 0..<48 {
                var ok = true
                for i in 0..<24 where Int(c[i]) != i / 4 {
                    ok = false
                    break
                }
                if ok { return j }
                c1Rot(&c, 0)
                if j % 2 == 1 { c1Rot(&c, 1) }
                if j % 8 == 7 { c1Rot(&c, 2) }
                if j % 16 == 15 { c1Rot(&c, 3) }
            }
            return -1
        }

        private static func binarySearchI32(_ arr: [Int32], _ key: Int32) -> Int {
            var lo = 0
            var hi = arr.count - 1
            while lo <= hi {
                let mid = (lo + hi) >> 1
                let val = arr[mid]
                if val < key { lo = mid + 1 }
                else if val > key { hi = mid - 1 }
                else { return mid }
            }
            return -1
        }

        // MARK: Center2 static helpers
        static func c2Move(_ ct: inout [Int], _ rl: inout [Int], _ parity: inout Int, _ mRaw: Int) {
            parity ^= c2pmv[mRaw]
            let key = mRaw % 3
            switch mRaw / 3 {
            case 0: swap4(&ct, 0, 1, 2, 3, key)
            case 1: swap4(&rl, 0, 1, 2, 3, key)
            case 2: swap4(&ct, 8, 9, 10, 11, key)
            case 3: swap4(&ct, 4, 5, 6, 7, key)
            case 4: swap4(&rl, 4, 5, 6, 7, key)
            case 5: swap4(&ct, 12, 13, 14, 15, key)
            case 6:
                swap4(&ct, 0, 1, 2, 3, key)
                swap4(&rl, 0, 5, 4, 1, key)
                swap4(&ct, 8, 9, 12, 13, key)
            case 7:
                swap4(&rl, 0, 1, 2, 3, key)
                swap4(&ct, 1, 15, 5, 9, key)
                swap4(&ct, 2, 12, 6, 10, key)
            case 8:
                swap4(&ct, 8, 9, 10, 11, key)
                swap4(&rl, 0, 3, 6, 5, key)
                swap4(&ct, 3, 2, 5, 4, key)
            case 9:
                swap4(&ct, 4, 5, 6, 7, key)
                swap4(&rl, 3, 2, 7, 6, key)
                swap4(&ct, 11, 10, 15, 14, key)
            case 10:
                swap4(&rl, 4, 5, 6, 7, key)
                swap4(&ct, 0, 8, 4, 14, key)
                swap4(&ct, 3, 11, 7, 13, key)
            case 11:
                swap4(&ct, 12, 13, 14, 15, key)
                swap4(&rl, 1, 4, 7, 2, key)
                swap4(&ct, 1, 0, 7, 6, key)
            default: break
            }
        }

        static func c2GetRL(_ rl: [Int], _ parity: Int, cnk: [Int]) -> Int {
            var idx = 0
            var r = 4
            let target = rl[7]
            for i in stride(from: 6, through: 0, by: -1) where rl[i] != target {
                idx += cnk[i * 25 + r]
                r -= 1
            }
            return idx * 2 + parity
        }

        static func c2SetRL(_ rl: inout [Int], _ parity: inout Int, _ rawIdx: Int, cnk: [Int]) {
            parity = rawIdx & 1
            var idx = rawIdx >> 1
            var r = 4
            rl[7] = 0
            for i in stride(from: 6, through: 0, by: -1) {
                let cVal = cnk[i * 25 + r]
                if idx >= cVal {
                    idx -= cVal
                    r -= 1
                    rl[i] = 1
                } else {
                    rl[i] = 0
                }
            }
        }

        static func c2GetCT(_ ct: [Int], cnk: [Int]) -> Int {
            var idx = 0
            var r = 8
            let target = ct[15]
            for i in stride(from: 14, through: 0, by: -1) where ct[i] != target {
                idx += cnk[i * 25 + r]
                r -= 1
            }
            return idx
        }

        static func c2SetCT(_ ct: inout [Int], _ rawIdx: Int, cnk: [Int]) {
            var idx = rawIdx
            var r = 8
            ct[15] = 0
            for i in stride(from: 14, through: 0, by: -1) {
                let cVal = cnk[i * 25 + r]
                if idx >= cVal {
                    idx -= cVal
                    r -= 1
                    ct[i] = 1
                } else {
                    ct[i] = 0
                }
            }
        }

        // MARK: Center3 static helpers
        static func c3Get(_ ud: [Int], _ rl: [Int], _ fb: [Int], _ parity: Int, cnk: [Int], std2rl: [Int]) -> Int {
            var idx = 0
            var r = 4
            for i in stride(from: 6, through: 0, by: -1) where ud[i] != ud[7] {
                idx += cnk[i * 25 + r]; r -= 1
            }
            idx *= 35
            r = 4
            for i in stride(from: 6, through: 0, by: -1) where fb[i] != fb[7] {
                idx += cnk[i * 25 + r]; r -= 1
            }
            idx *= 12
            let check = fb[7] ^ ud[7]
            var idxrl = 0
            r = 4
            for i in stride(from: 7, through: 0, by: -1) where rl[i] != check {
                idxrl += cnk[i * 25 + r]; r -= 1
            }
            return parity + 2 * (idx + std2rl[idxrl])
        }

        static func c3Set(_ ud: inout [Int], _ rl: inout [Int], _ fb: inout [Int], _ parity: inout Int, _ rawIdx: Int, cnk: [Int]) {
            parity = rawIdx & 1
            var idx = rawIdx >> 1
            var idxrl = rl2std[idx % 12]
            idx /= 12
            var r = 4
            for i in stride(from: 7, through: 0, by: -1) {
                let cVal = cnk[i * 25 + r]
                if idxrl >= cVal { idxrl -= cVal; r -= 1; rl[i] = 1 }
                else { rl[i] = 0 }
            }
            var idxfb = idx % 35
            idx /= 35
            r = 4
            fb[7] = 0
            for i in stride(from: 6, through: 0, by: -1) {
                let cVal = cnk[i * 25 + r]
                if idxfb >= cVal { idxfb -= cVal; r -= 1; fb[i] = 1 }
                else { fb[i] = 0 }
            }
            r = 4
            ud[7] = 0
            for i in stride(from: 6, through: 0, by: -1) {
                let cVal = cnk[i * 25 + r]
                if idx >= cVal { idx -= cVal; r -= 1; ud[i] = 1 }
                else { ud[i] = 0 }
            }
        }

        static func c3Move(_ ud: inout [Int], _ rl: inout [Int], _ fb: inout [Int], _ parity: inout Int, _ i: Int) {
            parity ^= c3pmove[i]
            switch i {
            case 0, 1, 2: swap4(&ud, 0, 1, 2, 3, i % 3)
            case 3: swap4(&rl, 0, 1, 2, 3, 1)
            case 4, 5, 6: swap4(&fb, 0, 1, 2, 3, (i - 1) % 3)
            case 7, 8, 9: swap4(&ud, 4, 5, 6, 7, (i - 1) % 3)
            case 10: swap4(&rl, 4, 5, 6, 7, 1)
            case 11, 12, 13: swap4(&fb, 4, 5, 6, 7, (i + 1) % 3)
            case 14:
                swap4(&ud, 0, 1, 2, 3, 1); swap4(&rl, 0, 5, 4, 1, 1); swap4(&fb, 0, 5, 4, 1, 1)
            case 15:
                swap4(&rl, 0, 1, 2, 3, 1); swap4(&fb, 1, 4, 7, 2, 1); swap4(&ud, 1, 6, 5, 2, 1)
            case 16:
                swap4(&fb, 0, 1, 2, 3, 1); swap4(&ud, 3, 2, 5, 4, 1); swap4(&rl, 0, 3, 6, 5, 1)
            case 17:
                swap4(&ud, 4, 5, 6, 7, 1); swap4(&rl, 3, 2, 7, 6, 1); swap4(&fb, 3, 2, 7, 6, 1)
            case 18:
                swap4(&rl, 4, 5, 6, 7, 1); swap4(&fb, 0, 3, 6, 5, 1); swap4(&ud, 0, 3, 4, 7, 1)
            case 19:
                swap4(&fb, 4, 5, 6, 7, 1); swap4(&ud, 0, 7, 6, 1, 1); swap4(&rl, 1, 4, 7, 2, 1)
            default: break
            }
        }

        // MARK: Edge3 pruning helpers
        @inline(__always)
        static func e3SetPrun(_ table: inout [UInt32], _ index: Int, _ value: Int) {
            table[index >> 4] ^= UInt32(0x3 ^ value) << ((index & 0xF) << 1)
        }

        @inline(__always)
        static func e3GetPrun(_ table: [UInt32], _ index: Int) -> Int {
            Int((table[index >> 4] >> ((index & 0xF) << 1)) & 0x3)
        }

        func e3GetPrunDist(_ edge: Int, hint prun: Int) -> Int {
            let depm3 = Self.e3GetPrun(e3Prun, edge)
            if depm3 == 0x3 { return e3MaxDepth }
            return (depm3 - prun + 16) % 3 + prun - 1
        }

        func e3GetPrunDist(_ edgeStart: Int) -> Int {
            var edge = edgeStart
            var depth = 0
            var depm3 = Self.e3GetPrun(e3Prun, edge)
            if depm3 == 0x3 { return e3MaxDepth }
            var e = Edge3()
            while edge != 0 {
                depm3 = depm3 == 0 ? 2 : depm3 - 1
                let symcord1 = edge / nE3Raw
                let cord1 = Int(e3Sym2Raw[symcord1])
                let cord2 = edge % nE3Raw
                e.set(cord1 * nE3Raw + cord2, factX: factX)
                for m in 0..<17 {
                    let cord1x = Self.e3GetMvRot(e.edge, mrIdx: m << 3, end: 4, mvrot: e3Mvrot, mvroto: e3Mvroto)
                    let rawSym = Int(e3Raw2Sym[cord1x])
                    let symx = rawSym & 0x7
                    let symcord1x = rawSym >> 3
                    let cord2x = Self.e3GetMvRot(e.edge, mrIdx: (m << 3) | symx, end: 10, mvrot: e3Mvrot, mvroto: e3Mvroto) % nE3Raw
                    let idx = symcord1x * nE3Raw + cord2x
                    if Self.e3GetPrun(e3Prun, idx) == depm3 {
                        depth += 1
                        edge = idx
                        break
                    }
                }
            }
            return depth
        }

        @inline(__always)
        static func e3GetMvRot(_ ep: [Int], mrIdx: Int, end: Int, mvrot: [Int8], mvroto: [Int8]) -> Int {
            let base = mrIdx * 12
            var idx = 0
            var val: UInt64 = 0xBA9876543210
            for i in 0..<end {
                let p = ep[Int(mvrot[base + i])]
                let v = UInt64(Int(mvroto[base + p]) << 2)
                idx *= 12 - i
                idx += Int((val >> v) & 0xF)
                val &-= (0x111111111110 as UInt64) << v
            }
            return idx
        }
    }

    // MARK: - Edge3 Helper Struct

    private struct Edge3 {
        var edge = [Int](repeating: 0, count: 12)
        var edgeo = [Int](repeating: 0, count: 12)
        var temp = [Int](repeating: 0, count: 12)
        var isStd = true

        mutating func copy(from other: Edge3) {
            self.edge = other.edge
            self.edgeo = other.edgeo
            self.isStd = other.isStd
        }

        mutating func set(_ ep24: [UInt8]) -> Int {
            for i in 0..<12 {
                temp[i] = i
                edge[i] = Int(ep24[fullEdgeMap[i] + 12]) % 12
            }
            var par = 1
            for i in 0..<12 {
                while edge[i] != i {
                    let t = edge[i]
                    edge[i] = edge[t]
                    edge[t] = t
                    let s = temp[i]
                    temp[i] = temp[t]
                    temp[t] = s
                    par ^= 1
                }
            }
            for i in 0..<12 {
                edge[i] = temp[Int(ep24[fullEdgeMap[i]]) % 12]
            }
            isStd = true
            return par
        }

        mutating func set(_ rawIdx: Int, factX: [Int]) {
            var idx = rawIdx
            var val: UInt64 = 0xBA9876543210
            var par = 0
            for i in 0..<11 {
                let p = factX[11 - i]
                let vIdx = idx / p
                idx %= p
                par ^= vIdx
                let v = UInt64(vIdx << 2)
                edge[i] = Int((val >> v) & 0xF)
                let m: UInt64 = (1 << v) - 1
                val = (val & m) + ((val >> 4) & ~m)
            }
            if (par & 1) == 0 {
                edge[11] = Int(val)
            } else {
                edge[11] = edge[10]
                edge[10] = Int(val)
            }
            for i in 0..<12 { edgeo[i] = i }
            isStd = true
        }

        mutating func std() {
            for i in 0..<12 { temp[edgeo[i]] = i }
            for i in 0..<12 {
                edge[i] = temp[edge[i]]
                edgeo[i] = i
            }
            isStd = true
        }

        mutating func get(_ end: Int) -> Int {
            if !isStd { std() }
            var idx = 0
            var val: UInt64 = 0xBA9876543210
            for i in 0..<end {
                let v = UInt64(edge[i] << 2)
                idx *= 12 - i
                idx += Int((val >> v) & 0xF)
                val &-= (0x111111111110 as UInt64) << v
            }
            return idx
        }

        mutating func getSym(raw2sym: [UInt16]) -> Int {
            let cord1x = get(4)
            let rawSym = Int(raw2sym[cord1x])
            let symx = rawSym & 0x7
            let symcord1x = rawSym >> 3
            rotate(symx)
            let cord2x = get(10) % nE3Raw
            return symcord1x * nE3Raw + cord2x
        }

        mutating func move(_ i: Int) {
            isStd = false
            switch i {
            case 0: circle4(&edge, 0, 4, 1, 5); circle4(&edgeo, 0, 4, 1, 5)
            case 1: swap4x(&edge, 0, 4, 1, 5); swap4x(&edgeo, 0, 4, 1, 5)
            case 2: circle4(&edge, 0, 5, 1, 4); circle4(&edgeo, 0, 5, 1, 4)
            case 3: swap4x(&edge, 5, 10, 6, 11); swap4x(&edgeo, 5, 10, 6, 11)
            case 4: circle4(&edge, 0, 11, 3, 8); circle4(&edgeo, 0, 11, 3, 8)
            case 5: swap4x(&edge, 0, 11, 3, 8); swap4x(&edgeo, 0, 11, 3, 8)
            case 6: circle4(&edge, 0, 8, 3, 11); circle4(&edgeo, 0, 8, 3, 11)
            case 7: circle4(&edge, 2, 7, 3, 6); circle4(&edgeo, 2, 7, 3, 6)
            case 8: swap4x(&edge, 2, 7, 3, 6); swap4x(&edgeo, 2, 7, 3, 6)
            case 9: circle4(&edge, 2, 6, 3, 7); circle4(&edgeo, 2, 6, 3, 7)
            case 10: swap4x(&edge, 4, 8, 7, 9); swap4x(&edgeo, 4, 8, 7, 9)
            case 11: circle4(&edge, 1, 9, 2, 10); circle4(&edgeo, 1, 9, 2, 10)
            case 12: swap4x(&edge, 1, 9, 2, 10); swap4x(&edgeo, 1, 9, 2, 10)
            case 13: circle4(&edge, 1, 10, 2, 9); circle4(&edgeo, 1, 10, 2, 9)
            case 14:
                swap4x(&edge, 0, 4, 1, 5); swap4x(&edgeo, 0, 4, 1, 5)
                edge.swapAt(9, 11); edgeo.swapAt(8, 10)
            case 15:
                swap4x(&edge, 5, 10, 6, 11); swap4x(&edgeo, 5, 10, 6, 11)
                edge.swapAt(1, 3); edgeo.swapAt(0, 2)
            case 16:
                swap4x(&edge, 0, 11, 3, 8); swap4x(&edgeo, 0, 11, 3, 8)
                edge.swapAt(5, 7); edgeo.swapAt(4, 6)
            case 17:
                swap4x(&edge, 2, 7, 3, 6); swap4x(&edgeo, 2, 7, 3, 6)
                edge.swapAt(8, 10); edgeo.swapAt(9, 11)
            case 18:
                swap4x(&edge, 4, 8, 7, 9); swap4x(&edgeo, 4, 8, 7, 9)
                edge.swapAt(0, 2); edgeo.swapAt(1, 3)
            case 19:
                swap4x(&edge, 1, 9, 2, 10); swap4x(&edgeo, 1, 9, 2, 10)
                edge.swapAt(4, 6); edgeo.swapAt(5, 7)
            default: break
            }
        }

        mutating func rot(_ r: Int) {
            isStd = false
            switch r {
            case 0: move(14); move(17)
            case 1:
                circlex(11, 5, 10, 6); circlex(5, 10, 6, 11); circlex(1, 2, 3, 0)
                circlex(4, 9, 7, 8); circlex(8, 4, 9, 7); circlex(0, 1, 2, 3)
            case 2:
                swapx(4, 5); swapx(5, 4); swapx(11, 8); swapx(8, 11)
                swapx(7, 6); swapx(6, 7); swapx(9, 10); swapx(10, 9)
                swapx(1, 1); swapx(0, 0); swapx(3, 3); swapx(2, 2)
            default: break
            }
        }

        mutating func rotate(_ raw: Int) {
            var r = raw
            while r >= 2 { r -= 2; rot(1); rot(2) }
            if r != 0 { rot(0) }
        }

        private mutating func swapx(_ x: Int, _ y: Int) {
            let t = edge[x]; edge[x] = edgeo[y]; edgeo[y] = t
        }

        private mutating func circlex(_ a: Int, _ b: Int, _ c: Int, _ d: Int) {
            let t = edgeo[d]; edgeo[d] = edge[c]; edge[c] = edgeo[b]; edgeo[b] = edge[a]; edge[a] = t
        }
    }

    // MARK: - FullCube

    private struct FullCube {
        var ep: [UInt8]
        var ct: [UInt8]
        var cp: [Int]
        var co: [Int]

        var value = 0
        var add1 = false
        var length1 = 0
        var length2 = 0
        var length3 = 0
        var sym = 0

        var moveBuffer = [UInt8](repeating: 0, count: 60)
        var moveLength = 0
        var edgeAvail = 0
        var centerAvail = 0
        var cornerAvail = 0

        init<G: RandomNumberGenerator>(randomUsing rng: inout G, fact: [Int]) {
            var e = Array<UInt8>(0..<24)
            for i in 0..<23 {
                let t = i + Int.random(in: 0..<(24 - i), using: &rng)
                if t != i { e.swapAt(i, t) }
            }
            self.ep = e

            var c = [UInt8](repeating: 0, count: 24)
            for i in 0..<24 { c[i] = UInt8(i / 4) }
            for i in 0..<23 {
                let t = i + Int.random(in: 0..<(24 - i), using: &rng)
                if c[t] != c[i] { c.swapAt(i, t) }
            }
            self.ct = c

            var cpArr = [Int](repeating: 0, count: 8)
            FourByFourSolver.set8Perm(&cpArr, idx: Int.random(in: 0..<40320, using: &rng), fact: fact)
            var coArr = [Int](repeating: 0, count: 8)
            var twist = Int.random(in: 0..<2187, using: &rng)
            var twst = 0
            for i in stride(from: 6, through: 0, by: -1) {
                let d = twist % 3
                coArr[i] = d
                twst += d
                twist /= 3
            }
            coArr[7] = (15 - twst) % 3
            self.cp = cpArr
            self.co = coArr
        }

        mutating func move(_ m: Int) {
            moveBuffer[moveLength] = UInt8(m)
            moveLength += 1
        }

        mutating func syncEdge() {
            while edgeAvail < moveLength {
                Self.edgeMove(&ep, Int(moveBuffer[edgeAvail]))
                edgeAvail += 1
            }
        }

        mutating func syncCenter() {
            while centerAvail < moveLength {
                Self.centerMove(&ct, Int(moveBuffer[centerAvail]))
                centerAvail += 1
            }
        }

        mutating func syncCorner(moveCube: [(cp: [Int], co: [Int])]) {
            while cornerAvail < moveLength {
                let m = Int(moveBuffer[cornerAvail]) % 18
                let mc = moveCube[m]
                var ncp = [Int](repeating: 0, count: 8)
                var nco = [Int](repeating: 0, count: 8)
                for corn in 0..<8 {
                    let bc = mc.cp[corn]
                    ncp[corn] = cp[bc]
                    let oriA = co[bc]
                    let oriB = mc.co[corn]
                    var ori = oriA + (oriA < 3 ? oriB : 6 - oriB)
                    ori %= 3
                    if (oriA >= 3) != (oriB >= 3) { ori += 3 }
                    nco[corn] = ori
                }
                cp = ncp
                co = nco
                cornerAvail += 1
            }
        }

        mutating func checkEdge() -> Bool {
            syncEdge()
            var ck = 0
            var par = false
            for i in 0..<12 {
                ck |= 1 << ep[i]
                par = par != (ep[i] >= 12)
            }
            ck &= ck >> 12
            return ck == 0 && !par
        }

        mutating func to333Facelet(moveCube: [(cp: [Int], co: [Int])]) -> String {
            syncEdge()
            syncCenter()
            syncCorner(moveCube: moveCube)
            var ret = [Character](repeating: "U", count: 54)
            for i in 0..<24 {
                let p = Int(ep[i])
                ret[edgeMap[i]] = colorMap4to3[edgeColor[p % 12][p / 12]]
            }
            for i in 0..<6 {
                let idx = center333Map[i] << 2
                ret[4 + i * 9] = colorMap4to3[Int(ct[idx])]
            }
            for corn in 0..<8 {
                let j = cp[corn]
                let ori = co[corn]
                for n in 0..<3 {
                    ret[cornerFacelet[corn][(n + ori) % 3]] = urfdlbChars[cornerFacelet[j][n] / 9]
                }
            }
            return String(ret)
        }

        mutating func getMoveString(tables t: Tables) -> String {
            syncCenter()
            var fixedMoves: [Int] = []
            fixedMoves.reserveCapacity(moveLength)
            for i in 0..<length1 {
                fixedMoves.append(Int(moveBuffer[i]))
            }
            var curSym = self.sym
            let p2Start = length1 + (add1 ? 2 : 0)
            for i in p2Start..<moveLength {
                let mv = t.c1SymMove[curSym * 36 + Int(moveBuffer[i])]
                if mv >= dx1 {
                    fixedMoves.append(mv - 9)
                    let rot = move2rot[mv - dx1]
                    curSym = t.c1SymMult[curSym * 48 + rot]
                } else {
                    fixedMoves.append(mv)
                }
            }
            let solvedSym = Tables.c1GetSolvedSym(ct)
            var invSym = t.c1SymMult[t.c1SymInv[curSym] * 48 + solvedSym]
            var parts: [String] = []
            parts.reserveCapacity(fixedMoves.count)
            for i in stride(from: fixedMoves.count - 1, through: 0, by: -1) {
                var mv = fixedMoves[i]
                mv = (mv / 3) * 3 + (2 - (mv % 3))
                let mapped = t.c1SymMove[invSym * 36 + mv]
                if mapped >= dx1 {
                    parts.append(move2str[mapped - 9])
                    let rot = move2rot[mapped - dx1]
                    invSym = t.c1SymMult[invSym * 48 + rot]
                } else {
                    parts.append(move2str[mapped])
                }
            }
            return Self.canonicalize(parts)
        }

        /// Merges consecutive turns on the same face/slice to match TNoodle's `AlgorithmBuilder(CANONICALIZE_MOVES)`.
        private static func canonicalize(_ rawMoves: [String]) -> String {
            var out: [(face: String, turns: Int)] = []
            for token in rawMoves {
                let (face, turns): (String, Int)
                if token.hasSuffix("2") {
                    face = String(token.dropLast()); turns = 2
                } else if token.hasSuffix("'") {
                    face = String(token.dropLast()); turns = 3
                } else {
                    face = token; turns = 1
                }
                if let last = out.last, last.face == face {
                    let merged = (last.turns + turns) % 4
                    out.removeLast()
                    if merged != 0 { out.append((face, merged)) }
                } else {
                    out.append((face, turns))
                }
            }
            return out.map { item in
                switch item.turns {
                case 1: return item.face
                case 2: return item.face + "2"
                default: return item.face + "'"
                }
            }.joined(separator: " ")
        }

        static func centerMove(_ ct: inout [UInt8], _ m: Int) {
            Tables.c1Move(&ct, m)
        }

        static func edgeMove(_ ep: inout [UInt8], _ mRaw: Int) {
            let key = mRaw % 3
            switch mRaw / 3 {
            case 0:
                swap4U8(&ep, 0, 1, 2, 3, key); swap4U8(&ep, 12, 13, 14, 15, key)
            case 1:
                swap4U8(&ep, 11, 15, 10, 19, key); swap4U8(&ep, 23, 3, 22, 7, key)
            case 2:
                swap4U8(&ep, 0, 11, 6, 8, key); swap4U8(&ep, 12, 23, 18, 20, key)
            case 3:
                swap4U8(&ep, 4, 5, 6, 7, key); swap4U8(&ep, 16, 17, 18, 19, key)
            case 4:
                swap4U8(&ep, 1, 20, 5, 21, key); swap4U8(&ep, 13, 8, 17, 9, key)
            case 5:
                swap4U8(&ep, 2, 9, 4, 10, key); swap4U8(&ep, 14, 21, 16, 22, key)
            case 6:
                swap4U8(&ep, 0, 1, 2, 3, key); swap4U8(&ep, 12, 13, 14, 15, key); swap4U8(&ep, 9, 22, 11, 20, key)
            case 7:
                swap4U8(&ep, 11, 15, 10, 19, key); swap4U8(&ep, 23, 3, 22, 7, key); swap4U8(&ep, 2, 16, 6, 12, key)
            case 8:
                swap4U8(&ep, 0, 11, 6, 8, key); swap4U8(&ep, 12, 23, 18, 20, key); swap4U8(&ep, 3, 19, 5, 13, key)
            case 9:
                swap4U8(&ep, 4, 5, 6, 7, key); swap4U8(&ep, 16, 17, 18, 19, key); swap4U8(&ep, 8, 23, 10, 21, key)
            case 10:
                swap4U8(&ep, 1, 20, 5, 21, key); swap4U8(&ep, 13, 8, 17, 9, key); swap4U8(&ep, 14, 0, 18, 4, key)
            case 11:
                swap4U8(&ep, 2, 9, 4, 10, key); swap4U8(&ep, 14, 21, 16, 22, key); swap4U8(&ep, 7, 15, 1, 17, key)
            default: break
            }
        }
    }

    // MARK: - Search Instance (per-call state, thread-safe)

    private final class Searcher {
        static let phase1Solutions = 10000
        static let phase2Attempts = 500
        static let phase2Solutions = 100
        static let phase3Attempts = 100

        let t: Tables
        var move1 = [Int](repeating: 0, count: 15)
        var move2 = [Int](repeating: 0, count: 20)
        var move3 = [Int](repeating: 0, count: 20)
        var length1 = 0
        var length2 = 0
        var add1 = false

        var p1Sols: [FullCube] = []
        var p1SolsCnt = 0
        var arr2: [FullCube] = []
        var e12 = Edge3()
        var tempe = [Edge3](repeating: Edge3(), count: 20)

        // Reusable scratch buffers
        var c2rl = [Int](repeating: 0, count: 8)
        var c2ct = [Int](repeating: 0, count: 16)
        var c3ud = [Int](repeating: 0, count: 8)
        var c3rl = [Int](repeating: 0, count: 8)
        var c3fb = [Int](repeating: 0, count: 8)

        var baseCube: FullCube!
        var c1Temp: FullCube!

        init(tables: Tables) {
            self.t = tables
            self.p1Sols.reserveCapacity(Self.phase2Attempts + 1)
            self.arr2.reserveCapacity(Self.phase2Solutions)
        }

        func solveRandom<G: RandomNumberGenerator>(using rng: inout G) -> String {
            baseCube = FullCube(randomUsing: &rng, fact: t.fact)
            baseCube.syncCenter()
            var c1Arr = [UInt8](repeating: 0, count: 24)
            func extract(_ urf: Int) -> Int {
                for i in 0..<24 { c1Arr[i] = (Int(baseCube.ct[i]) / 2 == urf) ? 1 : 0 }
                return t.c1GetSym(c1Arr)
            }
            let ud = extract(0)
            let fb = extract(1)
            let rl = extract(2)
            let udprun = Int(t.c1Csprun[ud >> 6])
            let fbprun = Int(t.c1Csprun[fb >> 6])
            let rlprun = Int(t.c1Csprun[rl >> 6])

            p1SolsCnt = 0
            p1Sols.removeAll(keepingCapacity: true)
            arr2.removeAll(keepingCapacity: true)

            for l1 in min(min(udprun, fbprun), rlprun)..<100 {
                length1 = l1
                if (rlprun <= l1 && search1(ct: rl >> 6, sym: rl & 0x3F, maxl: l1, lm: -1, depth: 0))
                    || (udprun <= l1 && search1(ct: ud >> 6, sym: ud & 0x3F, maxl: l1, lm: -1, depth: 0))
                    || (fbprun <= l1 && search1(ct: fb >> 6, sym: fb & 0x3F, maxl: l1, lm: -1, depth: 0))
                {
                    break
                }
            }

            p1Sols.sort { $0.value < $1.value }
            var maxLength2 = 9
            var length12 = p1Sols[0].value
            var found2 = false
            while !found2 {
                let start12 = p1Sols[0].value
                outer: for l12 in start12..<100 {
                    for i in 0..<p1Sols.count {
                        if p1Sols[i].value > l12 { break }
                        if l12 - p1Sols[i].length1 > maxLength2 { continue }
                        c1Temp = p1Sols[i]
                        c1Temp.syncCenter()
                        c1Temp.syncEdge()
                        let (s2ct, s2rl) = extractC2(ct: c1Temp.ct, ep: c1Temp.ep)
                        length1 = c1Temp.length1
                        length2 = l12 - c1Temp.length1
                        if search2(ct: s2ct, rl: s2rl, maxl: length2, lm: 28, depth: 0) {
                            length12 = l12
                            found2 = true
                            break outer
                        }
                    }
                }
                maxLength2 += 1
            }
            _ = length12

            arr2.sort { $0.value < $1.value }
            var maxLength3 = 13
            var length123 = 0
            var chosenIndex = 0
            var found3 = false
            while !found3 {
                let start123 = arr2[0].value
                outer2: for l123 in start123..<100 {
                    for i in 0..<min(arr2.count, Self.phase3Attempts) {
                        if arr2[i].value > l123 { break }
                        let rem = l123 - arr2[i].length1 - arr2[i].length2
                        if rem > maxLength3 { continue }
                        arr2[i].syncEdge()
                        arr2[i].syncCenter()
                        arr2[i].syncCorner(moveCube: t.cornerMoveCube)
                        let eparity = e12.set(arr2[i].ep)
                        let cPar = parityInt(arr2[i].cp)
                        let ct = extractC3(ct: arr2[i].ct, eXcParity: eparity ^ cPar)
                        let edge = e12.get(10)
                        let prun = t.e3GetPrunDist(e12.getSym(raw2sym: t.e3Raw2Sym))
                        if prun <= rem && search3(edge: edge, ct: ct, prun: prun, maxl: rem, lm: 20, depth: 0) {
                            length123 = l123
                            chosenIndex = i
                            found3 = true
                            break outer2
                        }
                    }
                }
                maxLength3 += 1
            }

            var solcube = arr2[chosenIndex]
            length1 = solcube.length1
            length2 = solcube.length2
            let len3 = length123 - length1 - length2
            for i in 0..<len3 {
                solcube.move(move3std[move3[i]])
            }

            let facelet = solcube.to333Facelet(moveCube: t.cornerMoveCube)
            var sol333Str = Min2PhaseSolver.solveFacelets(facelet, maxDepth: 20, timeOutMillis: 100, timeMinMillis: 50, verbose: 0)
            if sol333Str.hasPrefix("Error 8") {
                sol333Str = Min2PhaseSolver.solveFacelets(facelet, maxDepth: 21, timeOutMillis: 100_000, timeMinMillis: 30, verbose: 0)
            }
            let solTokens = sol333Str.split(separator: " ")
            for tok in solTokens {
                if let m = Self.parse333Move(String(tok)) {
                    solcube.move(m)
                }
            }
            return solcube.getMoveString(tables: t)
        }

        private static func parse333Move(_ s: String) -> Int? {
            guard let first = s.first else { return nil }
            let base: Int
            switch first {
            case "U": base = 0
            case "R": base = 3
            case "F": base = 6
            case "D": base = 9
            case "L": base = 12
            case "B": base = 15
            default: return nil
            }
            if s.hasSuffix("2") { return base + 1 }
            if s.hasSuffix("'") { return base + 2 }
            return base
        }

        private func extractC2(ct: [UInt8], ep: [UInt8]) -> (Int, Int) {
            for i in 0..<16 { c2ct[i] = Int(ct[i]) / 2 }
            for i in 0..<8 { c2rl[i] = Int(ct[i + 16]) }
            let ePar = parity(ep)
            return (Tables.c2GetCT(c2ct, cnk: t.cnk), Tables.c2GetRL(c2rl, ePar, cnk: t.cnk))
        }

        private func extractC3(ct: [UInt8], eXcParity: Int) -> Int {
            let b0 = ct[0] > ct[8]
            let b1 = ct[8] > ct[16]
            let b2 = ct[0] > ct[16]
            let par = ((b0 != b1) != b2) ? 1 : 0
            for i in 0..<8 {
                c3ud[i] = (Int(ct[i]) & 1) ^ 1
                c3fb[i] = (Int(ct[i + 8]) & 1) ^ 1
                c3rl[i] = (Int(ct[i + 16]) & 1) ^ 1 ^ par
            }
            return Tables.c3Get(c3ud, c3rl, c3fb, par ^ eXcParity, cnk: t.cnk, std2rl: t.c3Std2RL)
        }

        private func search1(ct: Int, sym: Int, maxl: Int, lm: Int, depth: Int) -> Bool {
            if ct == 0 {
                return maxl == 0 && init2(sym: sym)
            }
            var axis = 0
            while axis < 27 {
                if axis == lm || axis == lm - 9 || axis == lm - 18 {
                    axis += 3
                    continue
                }
                for power in 0..<3 {
                    let m = axis + power
                    let ctx = Int(UInt32(bitPattern: t.c1Ctsmv[ct * 36 + t.c1SymMove[sym * 36 + m]]))
                    let prun = Int(t.c1Csprun[ctx >> 6])
                    if prun >= maxl {
                        if prun > maxl { break }
                        continue
                    }
                    let symx = t.c1SymMult[sym * 48 + (ctx & 0x3F)]
                    move1[depth] = m
                    if search1(ct: ctx >> 6, sym: symx, maxl: maxl - 1, lm: axis, depth: depth + 1) {
                        return true
                    }
                }
                axis += 3
            }
            return false
        }

        private func init2(sym rawSym: Int) -> Bool {
            var c1 = baseCube!
            for i in 0..<length1 {
                c1.move(move1[i])
            }
            var sym = rawSym
            switch t.c1Finish[sym] {
            case 0:
                c1.move(fx1)
                c1.move(bx3)
                move1[length1] = fx1
                move1[length1 + 1] = bx3
                add1 = true
                sym = 19
            case 12869:
                c1.move(ux1)
                c1.move(dx3)
                move1[length1] = ux1
                move1[length1 + 1] = dx3
                add1 = true
                sym = 34
            case 735470:
                add1 = false
                sym = 0
            default:
                break
            }
            c1.syncCenter()
            c1.syncEdge()
            let (s2ct, s2rl) = extractC2(ct: c1.ct, ep: c1.ep)
            let ctp = Int(t.c2Ctprun[s2ct * 70 + s2rl])

            c1.value = ctp + length1
            c1.length1 = length1
            c1.add1 = add1
            c1.sym = sym
            p1SolsCnt += 1

            // Keep the top `phase2Attempts` lowest-value phase 1 candidates.
            if p1Sols.count < Self.phase2Attempts {
                p1Sols.append(c1)
            } else {
                // Find worst entry in p1Sols (max value); replace if better.
                var worstIdx = 0
                var worstVal = p1Sols[0].value
                for i in 1..<p1Sols.count where p1Sols[i].value > worstVal {
                    worstVal = p1Sols[i].value
                    worstIdx = i
                }
                if c1.value < worstVal {
                    p1Sols[worstIdx] = c1
                }
            }
            return p1SolsCnt == Self.phase1Solutions
        }

        private func search2(ct: Int, rl: Int, maxl: Int, lm: Int, depth: Int) -> Bool {
            if ct == 0 && t.c2Ctprun[rl] == 0 {
                return maxl == 0 && init3()
            }
            var m = 0
            while m < 23 {
                if t.ckmv2[lm * 28 + m] {
                    m = t.skipAxis2[m] + 1
                    continue
                }
                let ctx = Int(t.c2Ctmv[ct * 28 + m])
                let rlx = Int(t.c2Rlmv[rl * 28 + m])
                let prun = Int(t.c2Ctprun[ctx * 70 + rlx])
                if prun >= maxl {
                    if prun > maxl {
                        m = t.skipAxis2[m] + 1
                    } else {
                        m += 1
                    }
                    continue
                }
                move2[depth] = move2std[m]
                if search2(ct: ctx, rl: rlx, maxl: maxl - 1, lm: m, depth: depth + 1) {
                    return true
                }
                m += 1
            }
            return false
        }

        private func init3() -> Bool {
            var c2 = c1Temp!
            for i in 0..<length2 {
                c2.move(move2[i])
            }
            if !c2.checkEdge() {
                return false
            }
            c2.syncCenter()
            c2.syncCorner(moveCube: t.cornerMoveCube)
            let eparity = e12.set(c2.ep)
            let ct = extractC3(ct: c2.ct, eXcParity: eparity ^ parityInt(c2.cp))
            let prun = t.e3GetPrunDist(e12.getSym(raw2sym: t.e3Raw2Sym))

            c2.value = length1 + length2 + max(prun, Int(t.c3Prun[ct]))
            c2.length2 = length2
            arr2.append(c2)
            return arr2.count == Self.phase2Solutions
        }

        private func search3(edge: Int, ct: Int, prun: Int, maxl: Int, lm: Int, depth: Int) -> Bool {
            if maxl == 0 {
                return edge == 0 && ct == 0
            }
            tempe[depth].set(edge, factX: t.factX)
            var m = 0
            while m < 17 {
                if t.ckmv3[lm * 20 + m] {
                    m = t.skipAxis3[m] + 1
                    continue
                }
                let ctx = Int(t.c3Ctmove[ct * 20 + m])
                let prun1 = Int(t.c3Prun[ctx])
                if prun1 >= maxl {
                    if prun1 > maxl && m < 14 {
                        m = t.skipAxis3[m] + 1
                    } else {
                        m += 1
                    }
                    continue
                }
                let edgex = Tables.e3GetMvRot(tempe[depth].edge, mrIdx: m << 3, end: 10, mvrot: t.e3Mvrot, mvroto: t.e3Mvroto)
                let cord1x = edgex / nE3Raw
                let rawSym = Int(t.e3Raw2Sym[cord1x])
                let symx = rawSym & 0x7
                let symcord1x = rawSym >> 3
                let cord2x = Tables.e3GetMvRot(tempe[depth].edge, mrIdx: (m << 3) | symx, end: 10, mvrot: t.e3Mvrot, mvroto: t.e3Mvroto) % nE3Raw
                let prunx = t.e3GetPrunDist(symcord1x * nE3Raw + cord2x, hint: prun)
                if prunx >= maxl {
                    if prunx > maxl && m < 14 {
                        m = t.skipAxis3[m] + 1
                    } else {
                        m += 1
                    }
                    continue
                }
                if search3(edge: edgex, ct: ctx, prun: prunx, maxl: maxl - 1, lm: m, depth: depth + 1) {
                    move3[depth] = m
                    return true
                }
                m += 1
            }
            return false
        }
    }

    private static let tables = Tables()

    public static func warmUp() {
        Min2PhaseSolver.warmUp()
        _ = tables
    }

    /// Generates a WCA-style random-state 4x4x4 scramble matching TNoodle v0.12.0 (`FourByFourCubePuzzle`).
    public static func generateScramble<G: RandomNumberGenerator>(using rng: inout G) -> String {
        let t = tables
        while true {
            let searcher = Searcher(tables: t)
            let scramble = searcher.solveRandom(using: &rng)
            if !scramble.isEmpty {
                // Verify distance >= 2 trivially (random state has >10^45 states, solved/1-move impossible).
                return scramble
            }
        }
    }
}
