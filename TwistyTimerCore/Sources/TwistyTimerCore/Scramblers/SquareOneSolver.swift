// Port of WCA TNoodle v0.12.0 `cs.sq12phase` (`Shape`, `Square`, `FullCube`, `Search`)
// and `puzzle.SquareOneUnfilteredPuzzle` (GPL-3.0).
// Original author: Chen Shuang (cs0x7f).

import Foundation

public enum SquareOneSolver {
    private static let nShapes = 3678
    private static let nShapeParity = 3678 * 2
    private static let nPerm = 40320 // 8!
    private static let halflayer: [Int] = [
        0x00, 0x03, 0x06, 0x0c, 0x0f, 0x18, 0x1b, 0x1e,
        0x30, 0x33, 0x36, 0x3c, 0x3f,
    ]
    private static let fact: [Int] = [1, 1, 2, 6, 24, 120, 720, 5040]

    private final class Tables: @unchecked Sendable {
        let shapeIdx: [Int32]          // [3678] sorted
        let shapeTopMove: [Int32]      // [7356]
        let shapeBottomMove: [Int32]   // [7356]
        let shapeTwistMove: [Int32]    // [7356]
        let shapePrun: [Int8]          // [7356]

        let sqTwistMove: [UInt16]      // [40320]
        let sqTopMove: [UInt16]        // [40320]
        let sqBottomMove: [UInt16]     // [40320]
        let sqPrun: [Int8]             // [80640]

        init() {
            // 1. Shape tables
            var sIdx: [Int32] = []
            sIdx.reserveCapacity(nShapes)
            for i in 0..<(13 * 13 * 13 * 13) {
                let dr = halflayer[i % 13]
                let dl = halflayer[(i / 13) % 13]
                let ur = halflayer[(i / 169) % 13]
                let ul = halflayer[i / 2197]
                let value = (ul << 18) | (ur << 12) | (dl << 6) | dr
                if value.nonzeroBitCount == 16 {
                    sIdx.append(Int32(value))
                }
            }
            self.shapeIdx = sIdx

            func shape2Idx(_ shp: Int) -> Int {
                let key = Int32(shp & 0xFFFFFF)
                let lo = Self.binarySearch(sIdx, key)
                return (lo << 1) | (shp >> 24)
            }

            var sTop = [Int32](repeating: 0, count: nShapeParity)
            var sBot = [Int32](repeating: 0, count: nShapeParity)
            var sTwist = [Int32](repeating: 0, count: nShapeParity)

            for i in 0..<nShapeParity {
                let baseParity = i & 1
                let packed = Int(sIdx[i >> 1])
                let baseTop = packed >> 12
                let baseBot = packed & 0xFFF

                // Top move
                do {
                    var top = baseTop
                    var parity = baseParity
                    var move = 0
                    var moveParity = 0
                    repeat {
                        if (top & 0x800) == 0 {
                            move += 1
                            top = top << 1
                        } else {
                            move += 2
                            top = (top << 2) ^ 0x3003
                        }
                        moveParity = 1 - moveParity
                    } while (top & 0x3F).nonzeroBitCount & 1 != 0
                    if (top.nonzeroBitCount & 2) == 0 {
                        parity ^= moveParity
                    }
                    let nextIdx = shape2Idx((parity << 24) | (top << 12) | baseBot)
                    sTop[i] = Int32(move | (nextIdx << 4))
                }

                // Bottom move
                do {
                    var bot = baseBot
                    var parity = baseParity
                    var move = 0
                    var moveParity = 0
                    repeat {
                        if (bot & 0x800) == 0 {
                            move += 1
                            bot = bot << 1
                        } else {
                            move += 2
                            bot = (bot << 2) ^ 0x3003
                        }
                        moveParity = 1 - moveParity
                    } while (bot & 0x3F).nonzeroBitCount & 1 != 0
                    if (bot.nonzeroBitCount & 2) == 0 {
                        parity ^= moveParity
                    }
                    let nextIdx = shape2Idx((parity << 24) | (baseTop << 12) | bot)
                    sBot[i] = Int32(move | (nextIdx << 4))
                }

                // Twist move
                do {
                    let temp = baseTop & 0x3F
                    let p1 = temp.nonzeroBitCount
                    let p3 = (baseBot & 0xFC0).nonzeroBitCount
                    let parity = baseParity ^ (1 & ((p1 & p3) >> 1))
                    let top = (baseTop & 0xFC0) | ((baseBot >> 6) & 0x3F)
                    let bot = (baseBot & 0x3F) | (temp << 6)
                    sTwist[i] = Int32(shape2Idx((parity << 24) | (top << 12) | bot))
                }
            }

            var sPrun = [Int8](repeating: -1, count: nShapeParity)
            sPrun[shape2Idx(0x0DB66DB)] = 0
            sPrun[shape2Idx(0x1DB6DB6)] = 0
            sPrun[shape2Idx(0x16DB6DB)] = 0
            sPrun[shape2Idx(0x06DBDB6)] = 0

            var done = 4
            var done0 = 0
            var depth: Int8 = -1
            while done != done0 {
                done0 = done
                depth += 1
                for i in 0..<nShapeParity where sPrun[i] == depth {
                    var m = 0
                    var idx = i
                    repeat {
                        idx = Int(sTop[idx])
                        m += idx & 0xF
                        idx >>= 4
                        if sPrun[idx] == -1 {
                            done += 1
                            sPrun[idx] = depth + 1
                        }
                    } while m != 12

                    m = 0
                    idx = i
                    repeat {
                        idx = Int(sBot[idx])
                        m += idx & 0xF
                        idx >>= 4
                        if sPrun[idx] == -1 {
                            done += 1
                            sPrun[idx] = depth + 1
                        }
                    } while m != 12

                    idx = Int(sTwist[i])
                    if sPrun[idx] == -1 {
                        done += 1
                        sPrun[idx] = depth + 1
                    }
                }
            }

            self.shapeTopMove = sTop
            self.shapeBottomMove = sBot
            self.shapeTwistMove = sTwist
            self.shapePrun = sPrun

            // 2. Square permutation tables
            var qTwist = [UInt16](repeating: 0, count: nPerm)
            var qTop = [UInt16](repeating: 0, count: nPerm)
            var qBot = [UInt16](repeating: 0, count: nPerm)
            var pos = [Int](repeating: 0, count: 8)

            for i in 0..<nPerm {
                Self.set8Perm(&pos, idx: i)
                var tmp = pos[2]; pos[2] = pos[4]; pos[4] = tmp
                tmp = pos[3]; pos[3] = pos[5]; pos[5] = tmp
                qTwist[i] = UInt16(Self.get8Perm(pos))

                Self.set8Perm(&pos, idx: i)
                tmp = pos[0]; pos[0] = pos[1]; pos[1] = pos[2]; pos[2] = pos[3]; pos[3] = tmp
                qTop[i] = UInt16(Self.get8Perm(pos))

                Self.set8Perm(&pos, idx: i)
                tmp = pos[4]; pos[4] = pos[5]; pos[5] = pos[6]; pos[6] = pos[7]; pos[7] = tmp
                qBot[i] = UInt16(Self.get8Perm(pos))
            }

            var qPrun = [Int8](repeating: -1, count: nPerm * 2)
            qPrun[0] = 0
            var qDepth: Int8 = 0
            var qDone = 1
            while qDone < nPerm * 2 {
                let inv = qDepth >= 11
                let find: Int8 = inv ? -1 : qDepth
                let check: Int8 = inv ? qDepth : -1
                qDepth += 1
                for i in 0..<(nPerm * 2) where qPrun[i] == find {
                    let idx = i >> 1
                    let ml = i & 1

                    let idxxTwist = (Int(qTwist[idx]) << 1) | (1 - ml)
                    if qPrun[idxxTwist] == check {
                        qDone += 1
                        qPrun[inv ? i : idxxTwist] = qDepth
                        if inv { continue }
                    }

                    var idxx = idx
                    var matched = false
                    for _ in 0..<4 {
                        idxx = Int(qTop[idxx])
                        let key = (idxx << 1) | ml
                        if qPrun[key] == check {
                            qDone += 1
                            qPrun[inv ? i : key] = qDepth
                            if inv {
                                matched = true
                                break
                            }
                        }
                    }
                    if matched { continue }

                    for _ in 0..<4 {
                        idxx = Int(qBot[idxx])
                        let key = (idxx << 1) | ml
                        if qPrun[key] == check {
                            qDone += 1
                            qPrun[inv ? i : key] = qDepth
                            if inv { break }
                        }
                    }
                }
            }

            self.sqTwistMove = qTwist
            self.sqTopMove = qTop
            self.sqBottomMove = qBot
            self.sqPrun = qPrun
        }

        static func binarySearch(_ arr: [Int32], _ key: Int32) -> Int {
            var lo = 0
            var hi = arr.count - 1
            while lo <= hi {
                let mid = (lo + hi) >> 1
                let val = arr[mid]
                if val < key {
                    lo = mid + 1
                } else if val > key {
                    hi = mid - 1
                } else {
                    return mid
                }
            }
            return -1
        }

        static func set8Perm(_ arr: inout [Int], idx: Int) {
            var rem = idx
            var val: UInt64 = 0x76543210
            for i in 0..<7 {
                let p = fact[7 - i]
                let vIdx = rem / p
                rem -= vIdx * p
                let shift = UInt64(vIdx << 2)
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
    }

    private struct FullCube {
        var ul: Int = 0x011233
        var ur: Int = 0x455677
        var dl: Int = 0x998BBA
        var dr: Int = 0xDDCFFE
        var ml: Int = 0

        static func randomCube<G: RandomNumberGenerator>(using rng: inout G, tables t: Tables) -> FullCube {
            let shape = Int(t.shapeIdx[Int.random(in: 0..<nShapes, using: &rng)])
            var f = FullCube()
            var corner: UInt64 = (0x01234567 << 1) | 0x11111111
            var edge: UInt64 = 0x01234567 << 1
            var nCorner = 8
            var nEdge = 8
            var i = 0
            while i < 24 {
                if ((shape >> i) & 1) == 0 {
                    let rnd = UInt64(Int.random(in: 0..<nEdge, using: &rng) << 2)
                    f.setPiece(23 - i, Int((edge >> rnd) & 0xF))
                    let m: UInt64 = (1 << rnd) - 1
                    edge = (edge & m) + ((edge >> 4) & ~m)
                    nEdge -= 1
                } else {
                    let rnd = UInt64(Int.random(in: 0..<nCorner, using: &rng) << 2)
                    let val = Int((corner >> rnd) & 0xF)
                    f.setPiece(23 - i, val)
                    f.setPiece(22 - i, val)
                    let m: UInt64 = (1 << rnd) - 1
                    corner = (corner & m) + ((corner >> 4) & ~m)
                    nCorner -= 1
                    i += 1
                }
                i += 1
            }
            f.ml = Int.random(in: 0..<2, using: &rng)
            return f
        }

        mutating func doMove(_ rawMove: Int) {
            var move = rawMove << 2
            if move > 24 {
                move = 48 - move
                let temp = ul
                ul = ((ul >> move) | (ur << (24 - move))) & 0xFFFFFF
                ur = ((ur >> move) | (temp << (24 - move))) & 0xFFFFFF
            } else if move > 0 {
                let temp = ul
                ul = ((ul << move) | (ur >> (24 - move))) & 0xFFFFFF
                ur = ((ur << move) | (temp >> (24 - move))) & 0xFFFFFF
            } else if move == 0 {
                let temp = ur
                ur = dl
                dl = temp
                ml = 1 - ml
            } else if move >= -24 {
                move = -move
                let temp = dl
                dl = ((dl << move) | (dr >> (24 - move))) & 0xFFFFFF
                dr = ((dr << move) | (temp >> (24 - move))) & 0xFFFFFF
            } else {
                move = 48 + move
                let temp = dl
                dl = ((dl >> move) | (dr << (24 - move))) & 0xFFFFFF
                dr = ((dr >> move) | (temp << (24 - move))) & 0xFFFFFF
            }
        }

        func pieceAt(_ idx: Int) -> Int {
            let ret: Int
            if idx < 6 {
                ret = ul >> ((5 - idx) << 2)
            } else if idx < 12 {
                ret = ur >> ((11 - idx) << 2)
            } else if idx < 18 {
                ret = dl >> ((17 - idx) << 2)
            } else {
                ret = dr >> ((23 - idx) << 2)
            }
            return ret & 0x0F
        }

        mutating func setPiece(_ idx: Int, _ value: Int) {
            if idx < 6 {
                let sh = (5 - idx) << 2
                ul &= ~(0xF << sh)
                ul |= value << sh
            } else if idx < 12 {
                let sh = (11 - idx) << 2
                ur &= ~(0xF << sh)
                ur |= value << sh
            } else if idx < 18 {
                let sh = (17 - idx) << 2
                dl &= ~(0xF << sh)
                dl |= value << sh
            } else if idx < 24 {
                let sh = (23 - idx) << 2
                dr &= ~(0xF << sh)
                dr |= value << sh
            } else {
                ml = value
            }
        }

        func getParity() -> Int {
            var arr = [Int](repeating: 0, count: 16)
            var cnt = 0
            arr[0] = pieceAt(0)
            for i in 1..<24 {
                let p = pieceAt(i)
                if p != arr[cnt] {
                    cnt += 1
                    arr[cnt] = p
                }
            }
            var parity = 0
            for a in 0..<16 {
                for b in (a + 1)..<16 where arr[a] > arr[b] {
                    parity ^= 1
                }
            }
            return parity
        }

        func getShapeIdx(tables t: Tables) -> Int {
            var urx = ur & 0x111111
            urx |= urx >> 3
            urx |= urx >> 6
            urx = (urx & 0xF) | ((urx >> 12) & 0x30)
            var ulx = ul & 0x111111
            ulx |= ulx >> 3
            ulx |= ulx >> 6
            ulx = (ulx & 0xF) | ((ulx >> 12) & 0x30)
            var drx = dr & 0x111111
            drx |= drx >> 3
            drx |= drx >> 6
            drx = (drx & 0xF) | ((drx >> 12) & 0x30)
            var dlx = dl & 0x111111
            dlx |= dlx >> 3
            dlx |= dlx >> 6
            dlx = (dlx & 0xF) | ((dlx >> 12) & 0x30)
            let key = Int32((ulx << 18) | (urx << 12) | (dlx << 6) | drx)
            return (Tables.binarySearch(t.shapeIdx, key) << 1) | getParity()
        }

        func getSquare() -> (edgePerm: Int, cornPerm: Int, topEdgeFirst: Bool, botEdgeFirst: Bool, ml: Int) {
            var prm = [Int](repeating: 0, count: 8)
            for a in 0..<8 {
                prm[a] = pieceAt(a * 3 + 1) >> 1
            }
            let cornPerm = Tables.get8Perm(prm)

            let topEdgeFirst = pieceAt(0) == pieceAt(1)
            var a = topEdgeFirst ? 2 : 0
            var b = 0
            while b < 4 {
                prm[b] = pieceAt(a) >> 1
                a += 3
                b += 1
            }
            let botEdgeFirst = pieceAt(12) == pieceAt(13)
            a = botEdgeFirst ? 14 : 12
            while b < 8 {
                prm[b] = pieceAt(a) >> 1
                a += 3
                b += 1
            }
            let edgePerm = Tables.get8Perm(prm)
            return (edgePerm, cornPerm, topEdgeFirst, botEdgeFirst, ml)
        }
    }

    private final class Search {
        let t: Tables
        var move = [Int](repeating: 0, count: 100)
        var cube = FullCube()
        var length1 = 0
        var maxlen2 = 0
        var solString = ""

        init(tables: Tables) {
            self.t = tables
        }

        func solution(_ c: FullCube) -> String {
            self.cube = c
            self.solString = ""
            let shape = c.getShapeIdx(tables: t)
            let startDepth = Int(t.shapePrun[shape])
            for l1 in startDepth..<100 {
                self.length1 = l1
                self.maxlen2 = min(31 - l1, 17)
                if phase1(shape: shape, prunValue: startDepth, maxl: l1, depth: 0, lm: -1) {
                    break
                }
            }
            return solString
        }

        private func phase1(shape: Int, prunValue: Int, maxl: Int, depth: Int, lm: Int) -> Bool {
            if prunValue == 0 && maxl < 4 {
                return maxl == 0 && init2()
            }

            if lm != 0 {
                let shapex = Int(t.shapeTwistMove[shape])
                let prunx = Int(t.shapePrun[shapex])
                if prunx < maxl {
                    move[depth] = 0
                    if phase1(shape: shapex, prunValue: prunx, maxl: maxl - 1, depth: depth + 1, lm: 0) {
                        return true
                    }
                }
            }

            var shapex = shape
            if lm <= 0 {
                var m = 0
                while true {
                    let step = Int(t.shapeTopMove[shapex])
                    m += step
                    shapex = m >> 4
                    m &= 0x0F
                    if m >= 12 { break }
                    let prunx = Int(t.shapePrun[shapex])
                    if prunx > maxl {
                        break
                    } else if prunx < maxl {
                        move[depth] = m
                        if phase1(shape: shapex, prunValue: prunx, maxl: maxl - 1, depth: depth + 1, lm: 1) {
                            return true
                        }
                    }
                }
            }

            shapex = shape
            if lm <= 1 {
                var m = 0
                while true {
                    let step = Int(t.shapeBottomMove[shapex])
                    m += step
                    shapex = m >> 4
                    m &= 0x0F
                    if m >= 6 { break }
                    let prunx = Int(t.shapePrun[shapex])
                    if prunx > maxl {
                        break
                    } else if prunx < maxl {
                        move[depth] = -m
                        if phase1(shape: shapex, prunValue: prunx, maxl: maxl - 1, depth: depth + 1, lm: 2) {
                            return true
                        }
                    }
                }
            }

            return false
        }

        private func init2() -> Bool {
            var d = cube
            for i in 0..<length1 {
                d.doMove(move[i])
            }
            let sq = d.getSquare()
            let prun = max(Int(t.sqPrun[(sq.edgePerm << 1) | sq.ml]), Int(t.sqPrun[(sq.cornPerm << 1) | sq.ml]))
            guard prun < maxlen2 else { return false }
            for i in prun..<maxlen2 {
                if phase2(edge: sq.edgePerm, corner: sq.cornPerm, topEdgeFirst: sq.topEdgeFirst, botEdgeFirst: sq.botEdgeFirst, ml: sq.ml, maxl: i, depth: length1, lm: 0) {
                    solString = move2string(len: i + length1)
                    return true
                }
            }
            return false
        }

        private func phase2(edge: Int, corner: Int, topEdgeFirst: Bool, botEdgeFirst: Bool, ml: Int, maxl: Int, depth: Int, lm: Int) -> Bool {
            if maxl == 0 && !topEdgeFirst && botEdgeFirst {
                return edge == 0 && corner == 0 && ml == 0
            }

            if lm != 0 && topEdgeFirst == botEdgeFirst {
                let edgex = Int(t.sqTwistMove[edge])
                let cornerx = Int(t.sqTwistMove[corner])
                if Int(t.sqPrun[(edgex << 1) | (1 - ml)]) < maxl && Int(t.sqPrun[(cornerx << 1) | (1 - ml)]) < maxl {
                    move[depth] = 0
                    if phase2(edge: edgex, corner: cornerx, topEdgeFirst: topEdgeFirst, botEdgeFirst: botEdgeFirst, ml: 1 - ml, maxl: maxl - 1, depth: depth + 1, lm: 0) {
                        return true
                    }
                }
            }

            if lm <= 0 {
                var topEdgeFirstx = !topEdgeFirst
                var edgex = topEdgeFirstx ? Int(t.sqTopMove[edge]) : edge
                var cornerx = topEdgeFirstx ? corner : Int(t.sqTopMove[corner])
                var m = topEdgeFirstx ? 1 : 2
                var prun1 = Int(t.sqPrun[(edgex << 1) | ml])
                var prun2 = Int(t.sqPrun[(cornerx << 1) | ml])
                while m < 12 && prun1 <= maxl {
                    if prun1 < maxl && prun2 < maxl {
                        move[depth] = m
                        if phase2(edge: edgex, corner: cornerx, topEdgeFirst: topEdgeFirstx, botEdgeFirst: botEdgeFirst, ml: ml, maxl: maxl - 1, depth: depth + 1, lm: 1) {
                            return true
                        }
                    }
                    topEdgeFirstx = !topEdgeFirstx
                    if topEdgeFirstx {
                        edgex = Int(t.sqTopMove[edgex])
                        prun1 = Int(t.sqPrun[(edgex << 1) | ml])
                        m += 1
                    } else {
                        cornerx = Int(t.sqTopMove[cornerx])
                        prun2 = Int(t.sqPrun[(cornerx << 1) | ml])
                        m += 2
                    }
                }
            }

            if lm <= 1 {
                var botEdgeFirstx = !botEdgeFirst
                var edgex = botEdgeFirstx ? Int(t.sqBottomMove[edge]) : edge
                var cornerx = botEdgeFirstx ? corner : Int(t.sqBottomMove[corner])
                var m = botEdgeFirstx ? 1 : 2
                var prun1 = Int(t.sqPrun[(edgex << 1) | ml])
                var prun2 = Int(t.sqPrun[(cornerx << 1) | ml])
                let limit = maxl > 6 ? 6 : 12
                while m < limit && prun1 <= maxl {
                    if prun1 < maxl && prun2 < maxl {
                        move[depth] = -m
                        if phase2(edge: edgex, corner: cornerx, topEdgeFirst: topEdgeFirst, botEdgeFirst: botEdgeFirstx, ml: ml, maxl: maxl - 1, depth: depth + 1, lm: 2) {
                            return true
                        }
                    }
                    botEdgeFirstx = !botEdgeFirstx
                    if botEdgeFirstx {
                        edgex = Int(t.sqBottomMove[edgex])
                        prun1 = Int(t.sqPrun[(edgex << 1) | ml])
                        m += 1
                    } else {
                        cornerx = Int(t.sqBottomMove[cornerx])
                        prun2 = Int(t.sqPrun[(cornerx << 1) | ml])
                        m += 2
                    }
                }
            }

            return false
        }

        private func move2string(len: Int) -> String {
            var s = ""
            var top = 0
            var bottom = 0
            for i in stride(from: len - 1, through: 0, by: -1) {
                var val = move[i]
                if val > 0 {
                    val = 12 - val
                    top = val > 6 ? (val - 12) : val
                } else if val < 0 {
                    val = 12 + val
                    bottom = val > 6 ? (val - 12) : val
                } else {
                    if top == 0 && bottom == 0 {
                        s += " / "
                    } else {
                        s += "(\(top),\(bottom)) / "
                    }
                    top = 0
                    bottom = 0
                }
            }
            if top != 0 || bottom != 0 {
                s += "(\(top),\(bottom))"
            }
            return s.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    private static let tables = Tables()

    public static func warmUp() {
        _ = tables
    }

    /// Generates a random-state Square-1 scramble matching TNoodle v0.12.0 (`SquareOneUnfilteredPuzzle`).
    public static func generateScramble<G: RandomNumberGenerator>(using rng: inout G) -> String {
        let t = tables
        let cube = FullCube.randomCube(using: &rng, tables: t)
        let searcher = Search(tables: t)
        return searcher.solution(cube)
    }
}
