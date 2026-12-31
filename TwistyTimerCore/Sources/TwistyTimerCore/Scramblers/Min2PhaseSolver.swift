// Port of WCA TNoodle v0.12.0 `cs.min2phase` (`Util`, `CubieCube`, `CoordCube`, `Search`, `Tools`)
// and `puzzle.ThreeByThreeCubePuzzle` (GPL-3.0).
// Original author: Chen Shuang (cs0x7f).

import Foundation

public enum Min2PhaseSolver {
    public static let useSeparator = 0x1
    public static let inverseSolution = 0x2
    public static let appendLength = 0x4

    private static let useTwistFlipPrun = true
    private static let nMoves = 18
    private static let nMoves2 = 10
    private static let nSlice = 495
    private static let nTwistSym = 324
    private static let nFlipSym = 336
    private static let nPermSym = 2768
    private static let nMPerm = 24

    static let move2str = [
        "U", "U2", "U'", "R", "R2", "R'", "F", "F2", "F'",
        "D", "D2", "D'", "L", "L2", "L'", "B", "B2", "B'",
    ]
    private static let str2move: [String: Int] = {
        var d: [String: Int] = [:]
        for (i, s) in move2str.enumerated() { d[s] = i }
        return d
    }()
    private static let ud2std = [0, 1, 2, 4, 7, 9, 10, 11, 13, 16]
    private static let cornerFacelet: [[Int]] = [
        [8, 9, 20], [6, 18, 38], [0, 36, 47], [2, 45, 11],
        [29, 26, 15], [27, 44, 24], [33, 53, 42], [35, 17, 51],
    ]
    private static let edgeFacelet: [[Int]] = [
        [5, 10], [7, 19], [3, 37], [1, 46], [32, 16], [28, 25],
        [30, 43], [34, 52], [23, 12], [21, 41], [50, 39], [48, 14],
    ]
    private static let e2c: [Int] = [0, 0, 0, 0, 1, 3, 1, 3, 1, 3, 1, 3, 0, 0, 0, 0]
    private static let urfMove: [[Int]] = [
        [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17],
        [6, 7, 8, 0, 1, 2, 3, 4, 5, 15, 16, 17, 9, 10, 11, 12, 13, 14],
        [3, 4, 5, 6, 7, 8, 0, 1, 2, 12, 13, 14, 15, 16, 17, 9, 10, 11],
        [2, 1, 0, 5, 4, 3, 8, 7, 6, 11, 10, 9, 14, 13, 12, 17, 16, 15],
        [8, 7, 6, 2, 1, 0, 5, 4, 3, 17, 16, 15, 11, 10, 9, 14, 13, 12],
        [5, 4, 3, 8, 7, 6, 2, 1, 0, 14, 13, 12, 17, 16, 15, 11, 10, 9],
    ]
    private static let urfMoveInv: [[Int]] = {
        urfMove.map { arr in
            var inv = [Int](repeating: 0, count: arr.count)
            for (m, mapped) in arr.enumerated() { inv[mapped] = m }
            return inv
        }
    }()

    // MARK: - CubieCube Value Type

    struct CubieCube {
        var cp: [Int] = [0, 1, 2, 3, 4, 5, 6, 7]
        var co: [Int] = [0, 0, 0, 0, 0, 0, 0, 0]
        var ep: [Int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
        var eo: [Int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

        init() {}

        init(cperm: Int, twist: Int, eperm: Int, flip: Int, tables: Tables) {
            setCPerm(cperm)
            setTwist(twist)
            Tables.setNPerm(&ep, idx: eperm, n: 12)
            setFlip(flip)
        }

        mutating func setFlip(_ raw: Int) {
            var idx = raw
            var parity = 0
            for i in stride(from: 10, through: 0, by: -1) {
                let bit = idx & 1
                eo[i] = bit
                parity ^= bit
                idx >>= 1
            }
            eo[11] = parity
        }

        func getFlip() -> Int {
            var idx = 0
            for i in 0..<11 {
                idx = (idx << 1) | eo[i]
            }
            return idx
        }

        mutating func setTwist(_ raw: Int) {
            var idx = raw
            var twst = 0
            for i in stride(from: 6, through: 0, by: -1) {
                let d = idx % 3
                co[i] = d
                twst += d
                idx /= 3
            }
            co[7] = (15 - twst) % 3
        }

        func getTwist() -> Int {
            var idx = 0
            for i in 0..<7 {
                idx = idx * 3 + co[i]
            }
            return idx
        }

        func getUDSlice(_ cnk: [Int]) -> Int { Tables.getComb(ep, mask: 8, cnk: cnk) }
        mutating func setUDSlice(_ idx: Int, cnk: [Int]) { Tables.setComb(&ep, idx: idx, mask: 8, cnk: cnk) }
        func getU4Comb(_ cnk: [Int]) -> Int { Tables.getComb(ep, mask: 0, cnk: cnk) }
        func getD4Comb(_ cnk: [Int]) -> Int { Tables.getComb(ep, mask: 4, cnk: cnk) }
        func getCPerm() -> Int { Tables.get8Perm(cp) }
        mutating func setCPerm(_ idx: Int) { Tables.set8Perm(&cp, idx: idx) }
        func getEPerm() -> Int { Tables.get8Perm(ep) }
        mutating func setEPerm(_ idx: Int) { Tables.set8Perm(&ep, idx: idx) }
        func getMPerm(_ cnk: [Int]) -> Int { Tables.getComb(ep, mask: 8, cnk: cnk) >> 9 }
        mutating func setMPerm(_ idx: Int, cnk: [Int]) { Tables.setComb(&ep, idx: idx << 9, mask: 8, cnk: cnk) }

        func invCubieCube() -> CubieCube {
            var res = CubieCube()
            for e in 0..<12 { res.ep[ep[e]] = e }
            for e in 0..<12 { res.eo[e] = eo[res.ep[e]] }
            for c in 0..<8 { res.cp[cp[c]] = c }
            for c in 0..<8 {
                var ori = -co[res.cp[c]]
                if ori < 0 { ori += 3 }
                res.co[c] = ori
            }
            return res
        }

        static func cornMult(_ a: CubieCube, _ b: CubieCube, into prod: inout CubieCube) {
            for corn in 0..<8 {
                let bc = b.cp[corn]
                prod.cp[corn] = a.cp[bc]
                let oriA = a.co[bc]
                let oriB = b.co[corn]
                var ori = oriA + (oriA < 3 ? oriB : 6 - oriB)
                ori %= 3
                if (oriA >= 3) != (oriB >= 3) {
                    ori += 3
                }
                prod.co[corn] = ori
            }
        }

        static func edgeMult(_ a: CubieCube, _ b: CubieCube, into prod: inout CubieCube) {
            for ed in 0..<12 {
                let be = b.ep[ed]
                prod.ep[ed] = a.ep[be]
                prod.eo[ed] = b.eo[ed] ^ a.eo[be]
            }
        }

        static func cornConjugate(_ a: CubieCube, idx: Int, into b: inout CubieCube, cubeSym: [CubieCube], symInv: [Int]) {
            let sinv = cubeSym[symInv[idx]]
            let s = cubeSym[idx]
            for corn in 0..<8 {
                let sc = s.cp[corn]
                let ac = a.cp[sc]
                b.cp[corn] = sinv.cp[ac]
                let oriA = sinv.co[ac]
                let oriB = a.co[sc]
                b.co[corn] = oriA < 3 ? oriB : (3 - oriB) % 3
            }
        }

        static func edgeConjugate(_ a: CubieCube, idx: Int, into b: inout CubieCube, cubeSym: [CubieCube], symInv: [Int]) {
            let sinv = cubeSym[symInv[idx]]
            let s = cubeSym[idx]
            for ed in 0..<12 {
                let se = s.ep[ed]
                let ae = a.ep[se]
                b.ep[ed] = sinv.ep[ae]
                b.eo[ed] = s.eo[ed] ^ a.eo[se] ^ sinv.eo[ae]
            }
        }

        mutating func urfConjugate() {
            var temp = CubieCube()
            let u1 = CubieCube(rawURF1: true)
            let u2 = CubieCube(rawURF2: true)
            Self.cornMult(u2, self, into: &temp)
            Self.cornMult(temp, u1, into: &self)
            Self.edgeMult(u2, self, into: &temp)
            Self.edgeMult(temp, u1, into: &self)
        }

        private init(rawURF1: Bool) {
            setCPerm(2531); setTwist(1373); Tables.setNPerm(&ep, idx: 67026819, n: 12); setFlip(1367)
        }

        private init(rawURF2: Bool) {
            setCPerm(2089); setTwist(1906); Tables.setNPerm(&ep, idx: 322752913, n: 12); setFlip(2040)
        }

        func verify() -> Int {
            var sum = 0
            var edgeMask = 0
            for e in 0..<12 { edgeMask |= 1 << ep[e] }
            if edgeMask != 0x0FFF { return -2 }
            for i in 0..<12 { sum ^= eo[i] }
            if sum % 2 != 0 { return -3 }
            var cornMask = 0
            for c in 0..<8 { cornMask |= 1 << cp[c] }
            if cornMask != 0x00FF { return -4 }
            sum = 0
            for i in 0..<8 { sum += co[i] }
            if sum % 3 != 0 { return -5 }
            if (Tables.getNParity(Tables.getNPerm(ep, n: 12), n: 12) ^ Tables.getNParity(getCPerm(), n: 8)) != 0 {
                return -6
            }
            return 0
        }
    }

    // MARK: - Immutable Precomputed Tables

    final class Tables: @unchecked Sendable {
        let cnk: [Int]          // [12 * 12]
        let std2ud: [Int]       // [18]
        let ckmv2: [Bool]       // [11 * 10]
        let permMult: [Int32]   // [24 * 24]

        let cubeSym: [CubieCube]
        let moveCube: [CubieCube]
        let symInv: [Int]       // [16]
        let symMult: [Int]      // [16 * 16]
        let symMove: [Int]      // [16 * 18]
        let symMoveUD: [Int]    // [16 * 10]
        let sym8Mult: [Int]     // [8 * 8]
        let sym8MultInv: [Int]  // [8 * 8]
        let sym8Move: [Int]     // [8 * 18]

        let flipR2S: [UInt16]   // [2048]
        let twistR2S: [UInt16]  // [2187]
        let ePermR2S: [UInt16]  // [40320]
        let mToEPerm: [UInt16]  // [40320]

        let udSliceMove: [UInt16]   // [495 * 18]
        let udSliceConj: [UInt16]   // [495 * 8]
        let twistMove: [UInt16]     // [324 * 18]
        let flipMove: [UInt16]      // [336 * 18]
        let cPermMove: [UInt16]     // [2768 * 18]
        let ePermMove: [UInt16]     // [2768 * 10]
        let mPermMove: [UInt16]     // [24 * 10]
        let mPermConj: [UInt16]     // [24 * 16]

        let udSliceTwistPrun: [UInt32]
        let udSliceFlipPrun: [UInt32]
        let twistFlipPrun: [UInt32]
        let mcPermPrun: [UInt32]
        let mePermPrun: [UInt32]

        static let fact: [Int] = {
            var f = [Int](repeating: 1, count: 13)
            for i in 1...12 { f[i] = f[i - 1] * i }
            return f
        }()

        static func getNParity(_ idxRaw: Int, n: Int) -> Int {
            var idx = idxRaw
            var p = 0
            for i in stride(from: n - 2, through: 0, by: -1) {
                p ^= idx % (n - i)
                idx /= (n - i)
            }
            return p & 1
        }

        static func set8Perm(_ arr: inout [Int], idx raw: Int) {
            var idx = raw
            var val: UInt64 = 0x76543210
            for i in 0..<7 {
                let p = fact[7 - i]
                let v = idx / p
                idx -= v * p
                let shift = UInt64(v << 2)
                arr[i] = Int((val >> shift) & 0x7)
                let m: UInt64 = (1 << shift) - 1
                val = (val & m) + ((val >> 4) & ~m)
            }
            arr[7] = Int(val)
        }

        static func get8Perm(_ arr: [Int]) -> Int {
            var idx = 0
            var val: UInt64 = 0x76543210
            for i in 0..<7 {
                let shift = UInt64(arr[i] << 2)
                idx = (8 - i) * idx + Int((val >> shift) & 0x7)
                val &-= (0x11111110 as UInt64) << shift
            }
            return idx
        }

        static func setNPerm(_ arr: inout [Int], idx raw: Int, n: Int) {
            var idx = raw
            arr[n - 1] = 0
            for i in stride(from: n - 2, through: 0, by: -1) {
                let rem = n - i
                arr[i] = idx % rem
                idx /= rem
                for j in (i + 1)..<n where arr[j] >= arr[i] {
                    arr[j] += 1
                }
            }
        }

        static func getNPerm(_ arr: [Int], n: Int) -> Int {
            var idx = 0
            for i in 0..<n {
                idx *= (n - i)
                for j in (i + 1)..<n where arr[j] < arr[i] {
                    idx += 1
                }
            }
            return idx
        }

        static func getComb(_ arr: [Int], mask: Int, cnk: [Int]) -> Int {
            var idxC = 0
            var idxP = 0
            var r = 4
            var val: UInt32 = 0x123
            for i in stride(from: 11, through: 0, by: -1) {
                if (arr[i] & 0xC) == mask {
                    let v = UInt32((arr[i] & 3) << 2)
                    idxP = r * idxP + Int((val >> v) & 0x0F)
                    val &-= 0x0111 >> (12 - v)
                    idxC += cnk[i * 12 + r]
                    r -= 1
                }
            }
            return (idxP << 9) | (494 - idxC)
        }

        static func setComb(_ arr: inout [Int], idx: Int, mask: Int, cnk: [Int]) {
            var r = 4
            var fill = 11
            var val: UInt32 = 0x123
            var idxC = 494 - (idx & 0x1FF)
            var idxP = idx >> 9
            for i in stride(from: 11, through: 0, by: -1) {
                let cVal = cnk[i * 12 + r]
                if idxC >= cVal {
                    idxC -= cVal
                    r -= 1
                    let p = fact[r & 3]
                    let v = UInt32((idxP / p) << 2)
                    idxP %= p
                    arr[i] = Int((val >> v) & 3) | mask
                    let m: UInt32 = (1 << v) - 1
                    val = (val & m) + ((val >> 4) & ~m)
                } else {
                    if (fill & 0xC) == mask { fill -= 4 }
                    arr[i] = fill
                    fill -= 1
                }
            }
        }

        @inline(__always)
        static func getPruning(_ table: [UInt32], _ index: Int) -> Int {
            Int((table[index >> 3] >> ((index & 7) << 2)) & 0x0F)
        }

        @inline(__always)
        static func setPruning(_ table: inout [UInt32], _ index: Int, _ value: Int) {
            table[index >> 3] ^= UInt32(0x0F ^ value) << ((index & 7) << 2)
        }

        init() {
            // Util tables
            var s2u = [Int](repeating: 0, count: 18)
            for i in 0..<10 { s2u[ud2std[i]] = i }
            var ck = [Bool](repeating: false, count: 11 * 10)
            for i in 0..<10 {
                for j in 0..<10 {
                    let ix = ud2std[i]
                    let jx = ud2std[j]
                    ck[i * 10 + j] = (ix / 3 == jx / 3) || ((ix / 3 % 3 == jx / 3 % 3) && (ix >= jx))
                }
            }
            var cnkTable = [Int](repeating: 0, count: 12 * 12)
            for i in 0..<12 {
                cnkTable[i * 12 + 0] = 1
                cnkTable[i * 12 + i] = 1
                if i > 1 {
                    for j in 1..<i {
                        cnkTable[i * 12 + j] = cnkTable[(i - 1) * 12 + j - 1] + cnkTable[(i - 1) * 12 + j]
                    }
                }
            }
            var pMult = [Int32](repeating: 0, count: 24 * 24)
            var a1 = [Int](repeating: 0, count: 4)
            var a2 = [Int](repeating: 0, count: 4)
            var a3 = [Int](repeating: 0, count: 4)
            for i in 0..<24 {
                Self.setNPerm(&a1, idx: i, n: 4)
                for j in 0..<24 {
                    Self.setNPerm(&a2, idx: j, n: 4)
                    for k in 0..<4 { a3[k] = a1[a2[k]] }
                    pMult[i * 24 + j] = Int32(Self.getNPerm(a3, n: 4))
                }
            }
            self.cnk = cnkTable
            self.std2ud = s2u
            self.ckmv2 = ck
            self.permMult = pMult

            // Move cubes
            func makeCC(_ cp: Int, _ tw: Int, _ ep: Int, _ fl: Int) -> CubieCube {
                var c = CubieCube()
                c.setCPerm(cp)
                c.setTwist(tw)
                Self.setNPerm(&c.ep, idx: ep, n: 12)
                c.setFlip(fl)
                return c
            }

            var mCube = [CubieCube](repeating: CubieCube(), count: 18)
            mCube[0] = makeCC(15120, 0, 119750400, 0)
            mCube[3] = makeCC(21021, 1494, 323403417, 0)
            mCube[6] = makeCC(8064, 1236, 29441808, 550)
            mCube[9] = makeCC(9, 0, 5880, 0)
            mCube[12] = makeCC(1230, 412, 2949660, 0)
            mCube[15] = makeCC(224, 137, 328552, 137)
            for a in stride(from: 0, to: 18, by: 3) {
                for p in 0..<2 {
                    var next = CubieCube()
                    CubieCube.edgeMult(mCube[a + p], mCube[a], into: &next)
                    CubieCube.cornMult(mCube[a + p], mCube[a], into: &next)
                    mCube[a + p + 1] = next
                }
            }
            self.moveCube = mCube

            // Symmetry tables
            let f2 = makeCC(28783, 0, 259268407, 0)
            let u4 = makeCC(15138, 0, 119765538, 7)
            var lr2 = makeCC(5167, 0, 83473207, 0)
            lr2.co = [3, 3, 3, 3, 3, 3, 3, 3]

            var cSym = [CubieCube](repeating: CubieCube(), count: 16)
            var c = CubieCube()
            var d = CubieCube()
            for i in 0..<16 {
                cSym[i] = c
                CubieCube.cornMult(c, u4, into: &d)
                CubieCube.edgeMult(c, u4, into: &d)
                swap(&c, &d)
                if i % 4 == 3 {
                    CubieCube.cornMult(c, lr2, into: &d)
                    CubieCube.edgeMult(c, lr2, into: &d)
                    swap(&c, &d)
                }
                if i % 8 == 7 {
                    CubieCube.cornMult(c, f2, into: &d)
                    CubieCube.edgeMult(c, f2, into: &d)
                    swap(&c, &d)
                }
            }
            self.cubeSym = cSym

            var sMult = [Int](repeating: 0, count: 16 * 16)
            var sInv = [Int](repeating: 0, count: 16)
            for i in 0..<16 {
                for j in 0..<16 {
                    CubieCube.cornMult(cSym[i], cSym[j], into: &c)
                    for k in 0..<16 {
                        if cSym[k].cp[0] == c.cp[0] && cSym[k].cp[1] == c.cp[1] && cSym[k].cp[2] == c.cp[2] {
                            sMult[i * 16 + j] = k
                            if k == 0 { sInv[i] = j }
                            break
                        }
                    }
                }
            }
            self.symMult = sMult
            self.symInv = sInv

            var sMove = [Int](repeating: 0, count: 16 * 18)
            for j in 0..<18 {
                for s in 0..<16 {
                    CubieCube.cornConjugate(mCube[j], idx: sInv[s], into: &c, cubeSym: cSym, symInv: sInv)
                    for m in 0..<18 {
                        if c.cp[0] == mCube[m].cp[0] && c.cp[2] == mCube[m].cp[2] && c.cp[4] == mCube[m].cp[4] && c.cp[6] == mCube[m].cp[6] {
                            sMove[s * 18 + j] = m
                            break
                        }
                    }
                }
            }
            self.symMove = sMove

            var sMoveUD = [Int](repeating: 0, count: 16 * 10)
            for j in 0..<10 {
                for s in 0..<16 {
                    sMoveUD[s * 10 + j] = s2u[sMove[s * 18 + ud2std[j]]]
                }
            }
            self.symMoveUD = sMoveUD

            var s8Mult = [Int](repeating: 0, count: 64)
            var s8MultInv = [Int](repeating: 0, count: 64)
            for j in 0..<8 {
                for s in 0..<8 {
                    s8Mult[j * 8 + s] = sMult[(j << 1) * 16 + (s << 1)] >> 1
                    s8MultInv[j * 8 + s] = sMult[(j << 1) * 16 + sInv[s << 1]] >> 1
                }
            }
            self.sym8Mult = s8Mult
            self.sym8MultInv = s8MultInv

            var s8Move = [Int](repeating: 0, count: 8 * 18)
            for j in 0..<18 {
                for s in 0..<8 {
                    s8Move[s * 18 + j] = sMove[(s << 1) * 18 + j]
                }
            }
            self.sym8Move = s8Move

            // Flip sym2raw
            var flipS2R = [UInt16](repeating: 0, count: nFlipSym)
            var flipR2S = [UInt16](repeating: 0, count: 2048)
            var symStateFlip = [UInt16](repeating: 0, count: nFlipSym)
            var occ = [UInt32](repeating: 0, count: 2048 >> 5)
            var count = 0
            c = CubieCube()
            for i in 0..<2048 where (occ[i >> 5] & (1 << (i & 31))) == 0 {
                c.setFlip(i)
                for s in stride(from: 0, to: 16, by: 2) {
                    CubieCube.edgeConjugate(c, idx: s, into: &d, cubeSym: cSym, symInv: sInv)
                    let idx = d.getFlip()
                    if idx == i { symStateFlip[count] |= 1 << (s >> 1) }
                    occ[idx >> 5] |= 1 << (idx & 31)
                    flipR2S[idx] = UInt16((count << 3) | (s >> 1))
                }
                flipS2R[count] = UInt16(i)
                count += 1
            }
            self.flipR2S = flipR2S

            // Twist sym2raw
            var twistS2R = [UInt16](repeating: 0, count: nTwistSym)
            var twistR2S = [UInt16](repeating: 0, count: 2187)
            var symStateTwist = [UInt16](repeating: 0, count: nTwistSym)
            occ = [UInt32](repeating: 0, count: 2187 / 32 + 1)
            count = 0
            c = CubieCube()
            for i in 0..<2187 where (occ[i >> 5] & (1 << (i & 31))) == 0 {
                c.setTwist(i)
                for s in stride(from: 0, to: 16, by: 2) {
                    CubieCube.cornConjugate(c, idx: s, into: &d, cubeSym: cSym, symInv: sInv)
                    let idx = d.getTwist()
                    if idx == i { symStateTwist[count] |= 1 << (s >> 1) }
                    occ[idx >> 5] |= 1 << (idx & 31)
                    twistR2S[idx] = UInt16((count << 3) | (s >> 1))
                }
                twistS2R[count] = UInt16(i)
                count += 1
            }
            self.twistR2S = twistR2S

            // Perm sym2raw
            var ePermS2R = [UInt16](repeating: 0, count: nPermSym)
            var ePermR2S = [UInt16](repeating: 0, count: 40320)
            var mToEPerm = [UInt16](repeating: 0, count: 40320)
            var symStatePerm = [UInt16](repeating: 0, count: nPermSym)
            occ = [UInt32](repeating: 0, count: 40320 / 32)
            count = 0
            c = CubieCube()
            for i in 0..<40320 where (occ[i >> 5] & (1 << (i & 31))) == 0 {
                c.setEPerm(i)
                for s in 0..<16 {
                    CubieCube.edgeConjugate(c, idx: s, into: &d, cubeSym: cSym, symInv: sInv)
                    let idx = d.getEPerm()
                    if idx == i { symStatePerm[count] |= 1 << s }
                    occ[idx >> 5] |= 1 << (idx & 31)
                    let a = d.getU4Comb(cnkTable)
                    let b = d.getD4Comb(cnkTable) >> 9
                    let m = 494 - (a & 0x1FF) + (a >> 9) * 70 + b * 1680
                    let packed = UInt16((count << 4) | s)
                    ePermR2S[idx] = packed
                    mToEPerm[m] = packed
                }
                ePermS2R[count] = UInt16(i)
                count += 1
            }
            self.ePermR2S = ePermR2S
            self.mToEPerm = mToEPerm

            // Move tables
            var udMove = [UInt16](repeating: 0, count: nSlice * nMoves)
            var udConj = [UInt16](repeating: 0, count: nSlice * 8)
            c = CubieCube()
            for i in 0..<nSlice {
                c.setUDSlice(i, cnk: cnkTable)
                for j in stride(from: 0, to: nMoves, by: 3) {
                    CubieCube.edgeMult(c, mCube[j], into: &d)
                    udMove[i * nMoves + j] = UInt16(d.getUDSlice(cnkTable))
                }
                for j in stride(from: 0, to: 16, by: 2) {
                    CubieCube.edgeConjugate(c, idx: sInv[j], into: &d, cubeSym: cSym, symInv: sInv)
                    udConj[i * 8 + (j >> 1)] = UInt16(d.getUDSlice(cnkTable) & 0x1FF)
                }
            }
            for i in 0..<nSlice {
                for j in stride(from: 0, to: nMoves, by: 3) {
                    var udslice = Int(udMove[i * nMoves + j])
                    for k in 1..<3 {
                        let cx = Int(udMove[(udslice & 0x1FF) * nMoves + j])
                        udslice = (Int(pMult[(udslice >> 9) * 24 + (cx >> 9)]) << 9) | (cx & 0x1FF)
                        udMove[i * nMoves + j + k] = UInt16(udslice)
                    }
                }
            }
            self.udSliceMove = udMove
            self.udSliceConj = udConj

            var fMove = [UInt16](repeating: 0, count: nFlipSym * nMoves)
            c = CubieCube()
            for i in 0..<nFlipSym {
                c.setFlip(Int(flipS2R[i]))
                for j in 0..<nMoves {
                    CubieCube.edgeMult(c, mCube[j], into: &d)
                    fMove[i * nMoves + j] = flipR2S[d.getFlip()]
                }
            }
            self.flipMove = fMove

            var tMove = [UInt16](repeating: 0, count: nTwistSym * nMoves)
            c = CubieCube()
            for i in 0..<nTwistSym {
                c.setTwist(Int(twistS2R[i]))
                for j in 0..<nMoves {
                    CubieCube.cornMult(c, mCube[j], into: &d)
                    tMove[i * nMoves + j] = twistR2S[d.getTwist()]
                }
            }
            self.twistMove = tMove

            var cpMove = [UInt16](repeating: 0, count: nPermSym * nMoves)
            c = CubieCube()
            for i in 0..<nPermSym {
                c.setCPerm(Int(ePermS2R[i]))
                for j in 0..<nMoves {
                    CubieCube.cornMult(c, mCube[j], into: &d)
                    let idx = Int(ePermR2S[d.getCPerm()])
                    cpMove[i * nMoves + j] = UInt16(idx ^ e2c[idx & 0x0F])
                }
            }
            self.cPermMove = cpMove

            var epMove = [UInt16](repeating: 0, count: nPermSym * nMoves2)
            c = CubieCube()
            for i in 0..<nPermSym {
                c.setEPerm(Int(ePermS2R[i]))
                for j in 0..<nMoves2 {
                    CubieCube.edgeMult(c, mCube[ud2std[j]], into: &d)
                    epMove[i * nMoves2 + j] = ePermR2S[d.getEPerm()]
                }
            }
            self.ePermMove = epMove

            var mpMove = [UInt16](repeating: 0, count: nMPerm * nMoves2)
            var mpConj = [UInt16](repeating: 0, count: nMPerm * 16)
            c = CubieCube()
            for i in 0..<nMPerm {
                c.setMPerm(i, cnk: cnkTable)
                for j in 0..<nMoves2 {
                    CubieCube.edgeMult(c, mCube[ud2std[j]], into: &d)
                    mpMove[i * nMoves2 + j] = UInt16(d.getMPerm(cnkTable))
                }
                for j in 0..<16 {
                    CubieCube.edgeConjugate(c, idx: sInv[j], into: &d, cubeSym: cSym, symInv: sInv)
                    mpConj[i * 16 + j] = UInt16(d.getMPerm(cnkTable))
                }
            }
            self.mPermMove = mpMove
            self.mPermConj = mpConj

            // Pruning tables
            self.udSliceTwistPrun = Self.buildRawSymPrun(
                nWords: (nSlice * nTwistSym) / 8 + 1,
                invDepth: 6,
                nRaw: nSlice, rawStride: nMoves, rawMove: udMove,
                nConjStride: 8, rawConj: udConj,
                nSym: nTwistSym, symStride: nMoves, symMove: tMove,
                symState: symStateTwist, symSwitch: nil, moveMap: nil, symShift: 3
            )
            self.udSliceFlipPrun = Self.buildRawSymPrun(
                nWords: (nSlice * nFlipSym) / 8,
                invDepth: 6,
                nRaw: nSlice, rawStride: nMoves, rawMove: udMove,
                nConjStride: 8, rawConj: udConj,
                nSym: nFlipSym, symStride: nMoves, symMove: fMove,
                symState: symStateFlip, symSwitch: nil, moveMap: nil, symShift: 3
            )
            self.mePermPrun = Self.buildRawSymPrun(
                nWords: (nMPerm * nPermSym) / 8,
                invDepth: 7,
                nRaw: nMPerm, rawStride: nMoves2, rawMove: mpMove,
                nConjStride: 16, rawConj: mpConj,
                nSym: nPermSym, symStride: nMoves2, symMove: epMove,
                symState: symStatePerm, symSwitch: nil, moveMap: nil, symShift: 4
            )
            self.mcPermPrun = Self.buildRawSymPrun(
                nWords: (nMPerm * nPermSym) / 8,
                invDepth: 10,
                nRaw: nMPerm, rawStride: nMoves2, rawMove: mpMove,
                nConjStride: 16, rawConj: mpConj,
                nSym: nPermSym, symStride: nMoves, symMove: cpMove,
                symState: symStatePerm, symSwitch: e2c, moveMap: ud2std, symShift: 4
            )

            // TwistFlipPrun
            var tfPrun = [UInt32](repeating: UInt32.max, count: (nFlipSym * nTwistSym * 8) / 8)
            for i in 0..<8 { Self.setPruning(&tfPrun, i, 0) }
            var depth = 0
            var done = 8
            let totalTF = nFlipSym * nTwistSym * 8
            while done < totalTF {
                let inv = depth > 6
                let select = inv ? 0x0F : depth
                let check = inv ? depth : 0x0F
                depth += 1
                for i in 0..<totalTF {
                    if Self.getPruning(tfPrun, i) == select {
                        let twist = i / 2688
                        let flip = (i % 2688) >> 3
                        let fsym = i & 7
                        for m in 0..<nMoves {
                            var twistx = Int(tMove[twist * nMoves + m])
                            let tsymx = twistx & 7
                            twistx >>= 3
                            var flipx = Int(fMove[flip * nMoves + s8Move[fsym * nMoves + m]])
                            let fsymx = s8MultInv[s8Mult[(flipx & 7) * 8 + fsym] * 8 + tsymx]
                            flipx >>= 3
                            let idx = ((twistx * 336 + flipx) << 3) | fsymx
                            if Self.getPruning(tfPrun, idx) == check {
                                done += 1
                                if inv {
                                    Self.setPruning(&tfPrun, i, depth)
                                    break
                                } else {
                                    Self.setPruning(&tfPrun, idx, depth)
                                    let sym = symStateTwist[twistx]
                                    var symF = symStateFlip[flipx]
                                    if sym != 1 || symF != 1 {
                                        var j = 0
                                        while j < 8 {
                                            if (symF & 1) == 1 {
                                                let fsymxx = s8MultInv[fsymx * 8 + j]
                                                for k in 0..<8 where (sym & (1 << k)) != 0 {
                                                    let idxx = twistx * 2688 + ((flipx << 3) | s8MultInv[fsymxx * 8 + k])
                                                    if Self.getPruning(tfPrun, idxx) == 0x0F {
                                                        Self.setPruning(&tfPrun, idxx, depth)
                                                        done += 1
                                                    }
                                                }
                                            }
                                            symF >>= 1
                                            j += 1
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            self.twistFlipPrun = tfPrun
        }

        private static func buildRawSymPrun(
            nWords: Int,
            invDepth: Int,
            nRaw: Int, rawStride: Int, rawMove: [UInt16],
            nConjStride: Int, rawConj: [UInt16],
            nSym: Int, symStride: Int, symMove: [UInt16],
            symState: [UInt16], symSwitch: [Int]?, moveMap: [Int]?, symShift: Int
        ) -> [UInt32] {
            let symMask = (1 << symShift) - 1
            let nSize = nRaw * nSym
            var prun = [UInt32](repeating: UInt32.max, count: max(nWords, (nSize + 7) / 8))
            setPruning(&prun, 0, 0)

            var depth = 0
            var done = 1
            while done < nSize {
                let inv = depth > invDepth
                let select = inv ? 0x0F : depth
                let check = inv ? depth : 0x0F
                depth += 1
                var i = 0
                while i < nSize {
                    var val = prun[i >> 3]
                    if !inv && val == UInt32.max {
                        i += 8
                        continue
                    }
                    let end = min(i + 8, nSize)
                    while i < end {
                        if Int(val & 0x0F) == select {
                            let raw = i % nRaw
                            let sym = i / nRaw
                            var m = 0
                            while m < rawStride {
                                let mappedM = moveMap?[m] ?? m
                                var symx = Int(symMove[sym * symStride + mappedM])
                                let rVal = Int(rawMove[raw * rawStride + m]) & 0x1FF
                                let rawx = Int(rawConj[rVal * nConjStride + (symx & symMask)])
                                symx >>= symShift
                                let idx = symx * nRaw + rawx
                                if getPruning(prun, idx) == check {
                                    done += 1
                                    if inv {
                                        setPruning(&prun, i, depth)
                                        break
                                    } else {
                                        setPruning(&prun, idx, depth)
                                        var j = 1
                                        var st = symState[symx] >> 1
                                        while st != 0 {
                                            if (st & 1) == 1 {
                                                let conjIdx = j ^ (symSwitch?[j] ?? 0)
                                                let idxx = symx * nRaw + Int(rawConj[rawx * nConjStride + conjIdx])
                                                if getPruning(prun, idxx) == 0x0F {
                                                    setPruning(&prun, idxx, depth)
                                                    done += 1
                                                }
                                            }
                                            j += 1
                                            st >>= 1
                                        }
                                    }
                                }
                                m += 1
                            }
                        }
                        i += 1
                        val >>= 4
                    }
                }
            }
            return prun
        }
    }

    static let tables = Tables()

    public static func warmUp() {
        _ = tables
    }

    // MARK: - Search Instance (per-call state, thread-safe)

    private final class Searcher {
        let t: Tables
        var move = [Int](repeating: 0, count: 31)
        var corn = [Int](repeating: 0, count: 20)
        var mid4 = [Int](repeating: 0, count: 20)
        var ud8e = [Int](repeating: 0, count: 20)
        var twist = [Int](repeating: 0, count: 6)
        var flip = [Int](repeating: 0, count: 6)
        var slice = [Int](repeating: 0, count: 6)
        var corn0 = [Int](repeating: 0, count: 6)
        var ud8e0 = [Int](repeating: 0, count: 6)
        var prun = [Int](repeating: 0, count: 6)

        var urfIdx = 0
        var depth1 = 0
        var maxDep2 = 0
        var sol = 0
        var valid1 = 0
        var valid2 = 0
        var solution: String?
        var timeOut: Double = 0
        var timeMin: Double = 0
        var verbose = 0
        var firstAxisRestriction = -1
        var lastAxisRestriction = -1

        init(tables: Tables) {
            self.t = tables
        }

        private static func nowMillis() -> Double {
            CFAbsoluteTimeGetCurrent() * 1000.0
        }

        func solution(
            facelets: String,
            maxDepth: Int,
            timeOutMillis: Int,
            timeMinMillis: Int,
            verbose: Int,
            firstAxisRestrictionStr: String? = nil,
            lastAxisRestrictionStr: String? = nil
        ) -> String {
            var cc = CubieCube()
            let check = Self.parseFacelets(facelets, into: &cc)
            if check != 0 {
                return "Error \(abs(check))"
            }
            return solution(
                cubie: cc,
                maxDepth: maxDepth,
                timeOutMillis: timeOutMillis,
                timeMinMillis: timeMinMillis,
                verbose: verbose,
                firstAxisRestrictionStr: firstAxisRestrictionStr,
                lastAxisRestrictionStr: lastAxisRestrictionStr
            )
        }

        func solution(
            cubie cInput: CubieCube,
            maxDepth: Int,
            timeOutMillis: Int,
            timeMinMillis: Int,
            verbose: Int,
            firstAxisRestrictionStr: String? = nil,
            lastAxisRestrictionStr: String? = nil
        ) -> String {
            self.sol = maxDepth + 1
            let now = Self.nowMillis()
            self.timeOut = now + Double(timeOutMillis)
            self.timeMin = self.timeOut + Double(min(timeMinMillis - timeOutMillis, 0))
            self.verbose = verbose
            self.solution = nil
            self.firstAxisRestriction = -1
            self.lastAxisRestriction = -1

            if let firstStr = firstAxisRestrictionStr {
                guard let m = str2move[firstStr], m % 3 == 0 else { return "Error 9" }
                firstAxisRestriction = m < 9 ? m + 9 : m
            }
            if let lastStr = lastAxisRestrictionStr {
                guard let m = str2move[lastStr], m % 3 == 0 else { return "Error 9" }
                lastAxisRestriction = m < 9 ? m + 9 : m
            }

            var c = cInput
            var conjMask = 0
            for i in 0..<6 {
                twist[i] = Int(t.twistR2S[c.getTwist()])
                flip[i] = Int(t.flipR2S[c.getFlip()])
                slice[i] = c.getUDSlice(t.cnk)
                let cpRaw = Int(t.ePermR2S[c.getCPerm()])
                corn0[i] = cpRaw ^ e2c[cpRaw & 0x0F]
                ud8e0[i] = (c.getU4Comb(t.cnk) << 16) | c.getD4Comb(t.cnk)

                for j in 0..<i {
                    if twist[i] == twist[j] && flip[i] == flip[j] && slice[i] == slice[j]
                        && corn0[i] == corn0[j] && ud8e0[i] == ud8e0[j]
                    {
                        conjMask |= 1 << i
                        break
                    }
                }
                if (conjMask & (1 << i)) == 0 {
                    let p1 = Tables.getPruning(t.udSliceTwistPrun, (twist[i] >> 3) * 495 + Int(t.udSliceConj[(slice[i] & 0x1FF) * 8 + (twist[i] & 7)]))
                    let p2 = Tables.getPruning(t.udSliceFlipPrun, (flip[i] >> 3) * 495 + Int(t.udSliceConj[(slice[i] & 0x1FF) * 8 + (flip[i] & 7)]))
                    let p3 = useTwistFlipPrun
                        ? Tables.getPruning(t.twistFlipPrun, (twist[i] >> 3) * 2688 + ((flip[i] & 0xFFF8) | t.sym8MultInv[(flip[i] & 7) * 8 + (twist[i] & 7)]))
                        : 0
                    prun[i] = max(max(p1, p2), p3)
                }
                c.urfConjugate()
                if i == 2 { c = c.invCubieCube() }
            }

            for d1 in 0..<sol {
                self.depth1 = d1
                self.maxDep2 = min(12, sol - d1)
                for uIdx in 0..<6 {
                    if (firstAxisRestriction != -1 || lastAxisRestriction != -1) && uIdx >= 3 {
                        continue
                    }
                    if (conjMask & (1 << uIdx)) != 0 {
                        continue
                    }
                    self.urfIdx = uIdx
                    corn[0] = corn0[uIdx]
                    mid4[0] = slice[uIdx]
                    ud8e[0] = ud8e0[uIdx]
                    valid1 = 0
                    valid2 = 0
                    let lm = firstAxisRestriction == -1 ? -1 : (urfMoveInv[uIdx][firstAxisRestriction] / 3) * 3
                    if prun[uIdx] <= d1 && phase1(
                        twist: twist[uIdx] >> 3,
                        tsym: twist[uIdx] & 7,
                        flip: flip[uIdx] >> 3,
                        fsym: flip[uIdx] & 7,
                        slice: slice[uIdx] & 0x1FF,
                        maxl: d1,
                        lastAxis: lm
                    ) == 0 {
                        return (solution ?? "Error 8").trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                }
            }
            return (solution ?? "Error 7").trimmingCharacters(in: .whitespacesAndNewlines)
        }

        private func phase1(twist: Int, tsym: Int, flip: Int, fsym: Int, slice: Int, maxl: Int, lastAxis: Int) -> Int {
            if twist == 0 && flip == 0 && slice == 0 && maxl < 5 {
                return maxl == 0 ? initPhase2() : 1
            }
            var axis = 0
            while axis < 18 {
                if axis == lastAxis || axis == lastAxis - 9 {
                    axis += 3
                    continue
                }
                for power in 0..<3 {
                    let m = axis + power
                    let slicex = Int(t.udSliceMove[slice * nMoves + m]) & 0x1FF
                    var twistx = Int(t.twistMove[twist * nMoves + t.sym8Move[tsym * nMoves + m]])
                    let tsymx = t.sym8Mult[(twistx & 7) * 8 + tsym]
                    twistx >>= 3
                    var pr = Tables.getPruning(t.udSliceTwistPrun, twistx * 495 + Int(t.udSliceConj[slicex * 8 + tsymx]))
                    if pr > maxl { break }
                    else if pr == maxl { continue }

                    var flipx = Int(t.flipMove[flip * nMoves + t.sym8Move[fsym * nMoves + m]])
                    let fsymx = t.sym8Mult[(flipx & 7) * 8 + fsym]
                    flipx >>= 3
                    if useTwistFlipPrun {
                        pr = Tables.getPruning(t.twistFlipPrun, ((twistx * 336 + flipx) << 3) | t.sym8MultInv[fsymx * 8 + tsymx])
                        if pr > maxl { break }
                        else if pr == maxl { continue }
                    }
                    pr = Tables.getPruning(t.udSliceFlipPrun, flipx * 495 + Int(t.udSliceConj[slicex * 8 + fsymx]))
                    if pr > maxl { break }
                    else if pr == maxl { continue }

                    move[depth1 - maxl] = m
                    valid1 = min(valid1, depth1 - maxl)
                    let ret = phase1(twist: twistx, tsym: tsymx, flip: flipx, fsym: fsymx, slice: slicex, maxl: maxl - 1, lastAxis: axis)
                    if ret != 1 { return ret >> 1 }
                }
                axis += 3
            }
            return 1
        }

        private func initPhase2() -> Int {
            let limit = solution == nil ? timeOut : timeMin
            if Self.nowMillis() >= limit { return 0 }

            valid2 = min(valid2, valid1)
            var cidx = corn[valid1] >> 4
            var csym = corn[valid1] & 0xF
            for i in valid1..<depth1 {
                let m = move[i]
                let moved = Int(t.cPermMove[cidx * nMoves + t.symMove[csym * nMoves + m]])
                csym = t.symMult[(moved & 0xF) * 16 + csym]
                cidx = moved >> 4
                corn[i + 1] = (cidx << 4) | csym

                let cx = Int(t.udSliceMove[(mid4[i] & 0x1FF) * nMoves + m])
                mid4[i + 1] = (Int(t.permMult[(mid4[i] >> 9) * 24 + (cx >> 9)]) << 9) | (cx & 0x1FF)
            }
            valid1 = depth1
            let mid = mid4[depth1] >> 9
            var pr = Tables.getPruning(t.mcPermPrun, cidx * 24 + Int(t.mPermConj[mid * 16 + csym]))
            if pr >= maxDep2 {
                return pr > maxDep2 ? 2 : 1
            }

            var u4e = ud8e[valid2] >> 16
            var d4e = ud8e[valid2] & 0xFFFF
            for i in valid2..<depth1 {
                let m = move[i]
                var cx = Int(t.udSliceMove[(u4e & 0x1FF) * nMoves + m])
                u4e = (Int(t.permMult[(u4e >> 9) * 24 + (cx >> 9)]) << 9) | (cx & 0x1FF)
                cx = Int(t.udSliceMove[(d4e & 0x1FF) * nMoves + m])
                d4e = (Int(t.permMult[(d4e >> 9) * 24 + (cx >> 9)]) << 9) | (cx & 0x1FF)
                ud8e[i + 1] = (u4e << 16) | d4e
            }
            valid2 = depth1

            var edge = Int(t.mToEPerm[494 - (u4e & 0x1FF) + (u4e >> 9) * 70 + (d4e >> 9) * 1680])
            let esym = edge & 15
            edge >>= 4
            pr = max(Tables.getPruning(t.mePermPrun, edge * 24 + Int(t.mPermConj[mid * 16 + esym])), pr)
            if pr >= maxDep2 {
                return pr > maxDep2 ? 2 : 1
            }

            let firstAxisUD = firstAxisRestriction == -1 ? 10 : t.std2ud[(urfMoveInv[urfIdx][firstAxisRestriction] / 3) * 3 + 1]
            let lm = depth1 == 0 ? firstAxisUD : t.std2ud[(move[depth1 - 1] / 3) * 3 + 1]
            for depth2 in pr..<maxDep2 {
                if phase2(eidx: edge, esym: esym, cidx: cidx, csym: csym, mid: mid, maxl: depth2, depth: depth1, lm: lm) {
                    sol = depth1 + depth2
                    maxDep2 = min(12, sol - depth1)
                    solution = solutionToString()
                    return Self.nowMillis() >= timeMin ? 0 : 1
                }
            }
            return 1
        }

        private func phase2(eidx: Int, esym: Int, cidx: Int, csym: Int, mid: Int, maxl: Int, depth: Int, lm: Int) -> Bool {
            if maxl == 0 {
                if lastAxisRestriction != -1 {
                    let stdLm = urfMove[urfIdx][ud2std[lm]]
                    let lastAxis = (stdLm / 3) * 3
                    if lastAxisRestriction == lastAxis || lastAxisRestriction == lastAxis + 9 {
                        return false
                    }
                }
                return eidx == 0 && cidx == 0 && mid == 0
            }
            for m in 0..<10 {
                if t.ckmv2[lm * 10 + m] { continue }
                let midx = Int(t.mPermMove[mid * nMoves2 + m])
                var cidxx = Int(t.cPermMove[cidx * nMoves + t.symMove[csym * nMoves + ud2std[m]]])
                let csymx = t.symMult[(cidxx & 15) * 16 + csym]
                cidxx >>= 4
                if Tables.getPruning(t.mcPermPrun, cidxx * 24 + Int(t.mPermConj[midx * 16 + csymx])) >= maxl {
                    continue
                }
                var eidxx = Int(t.ePermMove[eidx * nMoves2 + t.symMoveUD[esym * nMoves2 + m]])
                let esymx = t.symMult[(eidxx & 15) * 16 + esym]
                eidxx >>= 4
                if Tables.getPruning(t.mePermPrun, eidxx * 24 + Int(t.mPermConj[midx * 16 + esymx])) >= maxl {
                    continue
                }
                if phase2(eidx: eidxx, esym: esymx, cidx: cidxx, csym: csymx, mid: midx, maxl: maxl - 1, depth: depth + 1, lm: m) {
                    move[depth] = ud2std[m]
                    return true
                }
            }
            return false
        }

        private func solutionToString() -> String {
            var parts: [String] = []
            parts.reserveCapacity(sol + 2)
            let urf = (verbose & inverseSolution) != 0 ? (urfIdx + 3) % 6 : urfIdx
            if urf < 3 {
                for s in 0..<depth1 { parts.append(move2str[urfMove[urf][move[s]]]) }
                if (verbose & useSeparator) != 0 { parts.append(".") }
                for s in depth1..<sol { parts.append(move2str[urfMove[urf][move[s]]]) }
            } else {
                for s in stride(from: sol - 1, through: depth1, by: -1) { parts.append(move2str[urfMove[urf][move[s]]]) }
                if (verbose & useSeparator) != 0 { parts.append(".") }
                for s in stride(from: depth1 - 1, through: 0, by: -1) { parts.append(move2str[urfMove[urf][move[s]]]) }
            }
            if (verbose & appendLength) != 0 { parts.append("(\(sol)f)") }
            return parts.joined(separator: " ")
        }

        private static func parseFacelets(_ facelets: String, into cc: inout CubieCube) -> Int {
            let chars = Array(facelets)
            guard chars.count == 54 else { return -1 }
            let centers = [chars[4], chars[13], chars[22], chars[31], chars[40], chars[49]]
            var f = [Int](repeating: 0, count: 54)
            var count = 0
            for i in 0..<54 {
                guard let idx = centers.firstIndex(of: chars[i]) else { return -1 }
                f[i] = idx
                count += 1 << (idx << 2)
            }
            guard count == 0x999999 else { return -1 }

            for i in 0..<8 { cc.cp[i] = 0 }
            for i in 0..<12 { cc.ep[i] = 0 }
            for i in 0..<8 {
                var ori = 0
                while ori < 3 {
                    let col = f[cornerFacelet[i][ori]]
                    if col == 0 || col == 3 { break }
                    ori += 1
                }
                let col1 = f[cornerFacelet[i][(ori + 1) % 3]]
                let col2 = f[cornerFacelet[i][(ori + 2) % 3]]
                for j in 0..<8 {
                    if col1 == cornerFacelet[j][1] / 9 && col2 == cornerFacelet[j][2] / 9 {
                        cc.cp[i] = j
                        cc.co[i] = ori % 3
                        break
                    }
                }
            }
            for i in 0..<12 {
                let a = f[edgeFacelet[i][0]]
                let b = f[edgeFacelet[i][1]]
                for j in 0..<12 {
                    let c0 = edgeFacelet[j][0] / 9
                    let c1 = edgeFacelet[j][1] / 9
                    if a == c0 && b == c1 {
                        cc.ep[i] = j
                        cc.eo[i] = 0
                        break
                    }
                    if a == c1 && b == c0 {
                        cc.ep[i] = j
                        cc.eo[i] = 1
                        break
                    }
                }
            }
            return cc.verify()
        }
    }

    // MARK: - Public API

    /// Solves a 54-char Kociemba facelet string (`URFDLB` order), matching `cs.min2phase.Search.solution`.
    public static func solveFacelets(
        _ facelets: String,
        maxDepth: Int = 21,
        timeOutMillis: Int = 60_000,
        timeMinMillis: Int = 0,
        verbose: Int = 0,
        firstAxisRestriction: String? = nil,
        lastAxisRestriction: String? = nil
    ) -> String {
        let s = Searcher(tables: tables)
        return s.solution(
            facelets: facelets,
            maxDepth: maxDepth,
            timeOutMillis: timeOutMillis,
            timeMinMillis: timeMinMillis,
            verbose: verbose,
            firstAxisRestrictionStr: firstAxisRestriction,
            lastAxisRestrictionStr: lastAxisRestriction
        )
    }

    /// Generates a random-state 3x3x3 scramble matching TNoodle v0.12.0 (`ThreeByThreeCubePuzzle`).
    /// Enforces `wcaMinScrambleDistance = 2` and max length 21 HTM.
    /// Default `timeMinMillis = 0` returns immediately once a valid <= 21-move scramble is found;
    /// pass `timeMinMillis = 200` to match TNoodle's exact search-time floor.
    public static func generateRandomScramble<G: RandomNumberGenerator>(
        using rng: inout G,
        maxDepth: Int = 21,
        timeMinMillis: Int = 0
    ) -> String {
        let t = tables
        while true {
            let cp = Int.random(in: 0..<40320, using: &rng)
            let parity = Tables.getNParity(cp, n: 8)
            var ep = 0
            repeat {
                ep = Int.random(in: 0..<479_001_600, using: &rng)
            } while Tables.getNParity(ep, n: 12) != parity
            let twist = Int.random(in: 0..<2187, using: &rng)
            let flip = Int.random(in: 0..<2048, using: &rng)

            let cube = CubieCube(cperm: cp, twist: twist, eperm: ep, flip: flip, tables: t)
            let searcher = Searcher(tables: t)
            // Enforce wcaMinScrambleDistance = 2 (not solved and not 1 move from solved).
            let short = searcher.solution(cubie: cube, maxDepth: 1, timeOutMillis: 5_000, timeMinMillis: 0, verbose: 0)
            if !short.hasPrefix("Error") {
                continue
            }
            let scramble = searcher.solution(cubie: cube, maxDepth: maxDepth, timeOutMillis: 60_000, timeMinMillis: timeMinMillis, verbose: inverseSolution)
            if !scramble.hasPrefix("Error") && !scramble.isEmpty {
                return scramble
            }
        }
    }

    // Exact mapping from `RubiksCubeState` indices to `min2phase` CubieCube indices.
    // Verified against U, D, L, R, F, B base moves in unit tests.
    private static let rcsCornerToM2P = [2, 3, 0, 1, 6, 7, 4, 5] // ULB,UBR,URF,UFL,DBL,DRB,DFR,DLF -> URF,UFL,ULB,UBR,DFR,DLF,DBL,DRB
    private static let rcsEdgeToM2P = [10, 11, 8, 9, 3, 0, 1, 2, 7, 4, 5, 6] // BL,BR,FR,FL,UB,UR,UF,UL,DB,DR,DF,DL -> UR,UF,UL,UB,DR,DF,DL,DB,FR,FL,BL,BR

    static func toCubieCube(_ state: RubiksCubeState) -> CubieCube {
        var cc = CubieCube()
        for rcsPos in 0..<8 {
            let m2pPos = rcsCornerToM2P[rcsPos]
            cc.cp[m2pPos] = rcsCornerToM2P[Int(state.cornersPermutation[rcsPos])]
            cc.co[m2pPos] = Int(state.cornersOrientation[rcsPos]) % 3
        }
        for rcsPos in 0..<12 {
            let m2pPos = rcsEdgeToM2P[rcsPos]
            cc.ep[m2pPos] = rcsEdgeToM2P[Int(state.edgesPermutation[rcsPos])]
            cc.eo[m2pPos] = Int(state.edgesOrientation[rcsPos]) & 1
        }
        return cc
    }

    /// Solves a `RubiksCubeState` using symmetry-reduced min2phase search.
    public static func solve(state: RubiksCubeState, maxDepth: Int = 21) -> [String] {
        if state == .solved { return [] }
        let cc = toCubieCube(state)
        let s = Searcher(tables: tables)
        let str = s.solution(cubie: cc, maxDepth: maxDepth, timeOutMillis: 60_000, timeMinMillis: 0, verbose: 0)
        if str.hasPrefix("Error") || str.isEmpty {
            return []
        }
        return str.split(separator: " ").map(String.init)
    }

    /// Returns a scramble sequence bringing a solved cube to `state` (inverse of `solve(state:)`).
    public static func generateScramble(for state: RubiksCubeState, maxDepth: Int = 21) -> [String] {
        if state == .solved { return [] }
        let cc = toCubieCube(state)
        let s = Searcher(tables: tables)
        let str = s.solution(cubie: cc, maxDepth: maxDepth, timeOutMillis: 60_000, timeMinMillis: 0, verbose: inverseSolution)
        if str.hasPrefix("Error") || str.isEmpty {
            return []
        }
        return str.split(separator: " ").map(String.init)
    }
}
