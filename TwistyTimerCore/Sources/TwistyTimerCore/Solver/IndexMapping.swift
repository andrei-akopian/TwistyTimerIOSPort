import Foundation

/// Exact port of Android's `IndexMapping.java`.
public enum IndexMapping {
    public static func permutationToIndex(_ permutation: [UInt8]) -> Int {
        var index = 0
        let count = permutation.count
        guard count > 1 else { return 0 }
        for i in 0..<(count - 1) {
            index *= count - i
            for j in (i + 1)..<count {
                if permutation[i] > permutation[j] {
                    index += 1
                }
            }
        }
        return index
    }

    public static func indexToPermutation(_ index: Int, length: Int) -> [UInt8] {
        var idx = index
        var permutation = [UInt8](repeating: 0, count: length)
        guard length > 0 else { return permutation }
        permutation[length - 1] = 0
        if length >= 2 {
            for i in stride(from: length - 2, through: 0, by: -1) {
                permutation[i] = UInt8(idx % (length - i))
                idx /= (length - i)
                for j in (i + 1)..<length {
                    if permutation[j] >= permutation[i] {
                        permutation[j] += 1
                    }
                }
            }
        }
        return permutation
    }

    public static func orientationToIndex(_ orientation: [UInt8], nValues: Int) -> Int {
        var index = 0
        for val in orientation {
            index = nValues * index + Int(val)
        }
        return index
    }

    public static func indexToOrientation(_ index: Int, nValues: Int, length: Int) -> [UInt8] {
        var idx = index
        var orientation = [UInt8](repeating: 0, count: length)
        guard length > 0 else { return orientation }
        for i in stride(from: length - 1, through: 0, by: -1) {
            orientation[i] = UInt8(idx % nValues)
            idx /= nValues
        }
        return orientation
    }

    public static func zeroSumOrientationToIndex(_ orientation: [UInt8], nValues: Int) -> Int {
        var index = 0
        guard orientation.count > 1 else { return 0 }
        for i in 0..<(orientation.count - 1) {
            index = nValues * index + Int(orientation[i])
        }
        return index
    }

    public static func indexToZeroSumOrientation(_ index: Int, nValues: Int, length: Int) -> [UInt8] {
        var idx = index
        var orientation = [UInt8](repeating: 0, count: length)
        guard length > 0 else { return orientation }
        orientation[length - 1] = 0
        var sum = 0
        if length >= 2 {
            for i in stride(from: length - 2, through: 0, by: -1) {
                let v = idx % nValues
                orientation[i] = UInt8(v)
                idx /= nValues
                sum += v
            }
        }
        orientation[length - 1] = UInt8((nValues - (sum % nValues)) % nValues)
        return orientation
    }

    public static func nChooseK(_ n: Int, _ k: Int) -> Int {
        if k < 0 || k > n { return 0 }
        var value = 1
        for i in 0..<k {
            value *= (n - i)
        }
        for i in 0..<k {
            value /= (k - i)
        }
        return value
    }

    public static func combinationToIndex(_ combination: [Bool], k: Int) -> Int {
        var index = 0
        var remaining = k
        var i = combination.count - 1
        while i >= 0 && remaining > 0 {
            if combination[i] {
                index += nChooseK(i, remaining)
                remaining -= 1
            }
            i -= 1
        }
        return index
    }

    public static func indexToCombination(_ index: Int, k: Int, length: Int) -> [Bool] {
        var idx = index
        var remaining = k
        var combination = [Bool](repeating: false, count: length)
        var i = length - 1
        while i >= 0 && remaining >= 0 {
            let c = nChooseK(i, remaining)
            if idx >= c {
                combination[i] = true
                idx -= c
                remaining -= 1
            }
            i -= 1
        }
        return combination
    }
}
