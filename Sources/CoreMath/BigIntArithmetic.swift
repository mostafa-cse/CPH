import Foundation

/// Lightweight arbitrary-precision signed integer for exact competitive-programming
/// matrix sums, XORs, and GCDs without 64-bit overflow.
public struct CPBigInt: Equatable, Comparable, Hashable, Sendable, CustomStringConvertible {
    public var isNegative: Bool
    /// Magnitude stored in base 10^9 limbs, least-significant limb first.
    public var limbs: [UInt32]

    private static let base: UInt64 = 1_000_000_000

    public static let zero = CPBigInt(isNegative: false, limbs: [])
    public static let one = CPBigInt(isNegative: false, limbs: [1])

    public init(isNegative: Bool = false, limbs: [UInt32] = []) {
        var trimmed = limbs
        while let last = trimmed.last, last == 0 {
            trimmed.removeLast()
        }
        self.limbs = trimmed
        self.isNegative = trimmed.isEmpty ? false : isNegative
    }

    public init(_ value: Int64) {
        if value == 0 {
            self = .zero
            return
        }
        let neg = value < 0
        let mag: UInt64 = value == Int64.min ? UInt64(Int64.max) + 1 : UInt64(neg ? -value : value)
        self.init(uint64: mag, isNegative: neg)
    }

    public init(_ value: Int) {
        self.init(Int64(value))
    }

    private init(uint64 mag: UInt64, isNegative: Bool) {
        var n = mag
        var out: [UInt32] = []
        while n > 0 {
            out.append(UInt32(n % Self.base))
            n /= Self.base
        }
        self.init(isNegative: isNegative, limbs: out)
    }

    public init?(parsing raw: String) {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return nil }
        var neg = false
        if s.hasPrefix("-") {
            neg = true
            s.removeFirst()
        } else if s.hasPrefix("+") {
            s.removeFirst()
        }
        guard !s.isEmpty, s.allSatisfy({ $0 >= "0" && $0 <= "9" }) else { return nil }
        while s.count > 1 && s.first == "0" {
            s.removeFirst()
        }
        if s == "0" {
            self = .zero
            return
        }
        var parsedLimbs: [UInt32] = []
        var idx = s.endIndex
        while idx > s.startIndex {
            let start = s.index(idx, offsetBy: -9, limitedBy: s.startIndex) ?? s.startIndex
            let chunk = String(s[start..<idx])
            guard let val = UInt32(chunk) else { return nil }
            parsedLimbs.append(val)
            idx = start
        }
        self.init(isNegative: neg, limbs: parsedLimbs)
    }

    public var isZero: Bool { limbs.isEmpty }

    public var magnitude: CPBigInt {
        CPBigInt(isNegative: false, limbs: limbs)
    }

    public var description: String {
        guard !limbs.isEmpty else { return "0" }
        var parts = [String]()
        parts.reserveCapacity(limbs.count)
        for i in stride(from: limbs.count - 1, through: 0, by: -1) {
            if i == limbs.count - 1 {
                parts.append(String(limbs[i]))
            } else {
                parts.append(String(format: "%09u", limbs[i]))
            }
        }
        return (isNegative ? "-" : "") + parts.joined()
    }

    public static func < (lhs: CPBigInt, rhs: CPBigInt) -> Bool {
        if lhs.isNegative != rhs.isNegative {
            return lhs.isNegative
        }
        let magCmp = compareMagnitudes(lhs.limbs, rhs.limbs)
        return lhs.isNegative ? magCmp > 0 : magCmp < 0
    }

    private static func compareMagnitudes(_ a: [UInt32], _ b: [UInt32]) -> Int {
        if a.count != b.count { return a.count < b.count ? -1 : 1 }
        for i in stride(from: a.count - 1, through: 0, by: -1) {
            if a[i] != b[i] { return a[i] < b[i] ? -1 : 1 }
        }
        return 0
    }

    private static func addMagnitudes(_ a: [UInt32], _ b: [UInt32]) -> [UInt32] {
        let maxCount = max(a.count, b.count)
        var res: [UInt32] = []
        res.reserveCapacity(maxCount + 1)
        var carry: UInt64 = 0
        for i in 0..<maxCount {
            let av = i < a.count ? UInt64(a[i]) : 0
            let bv = i < b.count ? UInt64(b[i]) : 0
            let sum = av + bv + carry
            res.append(UInt32(sum % base))
            carry = sum / base
        }
        if carry > 0 { res.append(UInt32(carry)) }
        return res
    }

    /// Assumes |a| >= |b|.
    private static func subMagnitudes(_ a: [UInt32], _ b: [UInt32]) -> [UInt32] {
        var res: [UInt32] = []
        res.reserveCapacity(a.count)
        var borrow: Int64 = 0
        for i in 0..<a.count {
            let av = Int64(a[i])
            let bv = i < b.count ? Int64(b[i]) : 0
            var diff = av - bv - borrow
            if diff < 0 {
                diff += Int64(base)
                borrow = 1
            } else {
                borrow = 0
            }
            res.append(UInt32(diff))
        }
        return res
    }

    public static prefix func - (value: CPBigInt) -> CPBigInt {
        value.isZero ? .zero : CPBigInt(isNegative: !value.isNegative, limbs: value.limbs)
    }

    public static func + (lhs: CPBigInt, rhs: CPBigInt) -> CPBigInt {
        if lhs.isNegative == rhs.isNegative {
            return CPBigInt(isNegative: lhs.isNegative, limbs: addMagnitudes(lhs.limbs, rhs.limbs))
        }
        let cmp = compareMagnitudes(lhs.limbs, rhs.limbs)
        if cmp == 0 { return .zero }
        if cmp > 0 {
            return CPBigInt(isNegative: lhs.isNegative, limbs: subMagnitudes(lhs.limbs, rhs.limbs))
        } else {
            return CPBigInt(isNegative: rhs.isNegative, limbs: subMagnitudes(rhs.limbs, lhs.limbs))
        }
    }

    public static func - (lhs: CPBigInt, rhs: CPBigInt) -> CPBigInt {
        lhs + (-rhs)
    }

    public static func * (lhs: CPBigInt, rhs: CPBigInt) -> CPBigInt {
        if lhs.isZero || rhs.isZero { return .zero }
        var acc = [UInt64](repeating: 0, count: lhs.limbs.count + rhs.limbs.count)
        for i in 0..<lhs.limbs.count {
            var carry: UInt64 = 0
            let av = UInt64(lhs.limbs[i])
            for j in 0..<rhs.limbs.count {
                let cur = acc[i + j] + av * UInt64(rhs.limbs[j]) + carry
                acc[i + j] = cur % base
                carry = cur / base
            }
            if carry > 0 { acc[i + rhs.limbs.count] += carry }
        }
        let out = acc.map { UInt32($0) }
        return CPBigInt(isNegative: lhs.isNegative != rhs.isNegative, limbs: out)
    }

    /// Converts magnitude to binary words (little-endian UInt64) for exact XOR & division.
    private func toBinaryWords() -> [UInt64] {
        guard !limbs.isEmpty else { return [] }
        var cur = limbs
        var bits: [UInt64] = []
        var word: UInt64 = 0
        var bitPos = 0
        while !cur.isEmpty {
            var rem: UInt64 = 0
            for i in stride(from: cur.count - 1, through: 0, by: -1) {
                let val = rem * Self.base + UInt64(cur[i])
                cur[i] = UInt32(val >> 1)
                rem = val & 1
            }
            while let last = cur.last, last == 0 { cur.removeLast() }
            if rem == 1 { word |= (1 << bitPos) }
            bitPos += 1
            if bitPos == 64 {
                bits.append(word)
                word = 0
                bitPos = 0
            }
        }
        if bitPos > 0 { bits.append(word) }
        while let last = bits.last, last == 0 { bits.removeLast() }
        return bits
    }

    private static func fromBinaryWords(_ words: [UInt64], isNegative: Bool) -> CPBigInt {
        var acc = CPBigInt.zero
        for i in stride(from: words.count - 1, through: 0, by: -1) {
            acc = acc.multipliedByPowerOfTwo64() + CPBigInt(uint64: words[i], isNegative: false)
        }
        return acc.isZero ? .zero : CPBigInt(isNegative: isNegative, limbs: acc.limbs)
    }

    private func multipliedByPowerOfTwo64() -> CPBigInt {
        if isZero { return .zero }
        let shift: UInt64 = 1 << 32
        var cur = self
        for _ in 0..<2 {
            var carry: UInt64 = 0
            var next: [UInt32] = []
            next.reserveCapacity(cur.limbs.count + 2)
            for limb in cur.limbs {
                let prod = UInt64(limb) * shift + carry
                next.append(UInt32(prod % Self.base))
                carry = prod / Self.base
            }
            while carry > 0 {
                next.append(UInt32(carry % Self.base))
                carry /= Self.base
            }
            cur = CPBigInt(isNegative: cur.isNegative, limbs: next)
        }
        return cur
    }

    /// Exact arbitrary-precision XOR matching JS `BigInt ^ BigInt` (two's-complement semantics).
    public static func ^ (lhs: CPBigInt, rhs: CPBigInt) -> CPBigInt {
        let aWords = lhs.twosComplementWords(minWords: max(lhs.limbs.count, rhs.limbs.count) + 1)
        let bWords = rhs.twosComplementWords(minWords: max(lhs.limbs.count, rhs.limbs.count) + 1)
        let count = max(aWords.count, bWords.count)
        let aSign: UInt64 = lhs.isNegative ? UInt64.max : 0
        let bSign: UInt64 = rhs.isNegative ? UInt64.max : 0
        var xored = [UInt64](repeating: 0, count: count)
        for i in 0..<count {
            let aw = i < aWords.count ? aWords[i] : aSign
            let bw = i < bWords.count ? bWords[i] : bSign
            xored[i] = aw ^ bw
        }
        let resNegative = lhs.isNegative != rhs.isNegative
        if resNegative {
            // Invert + 1 to recover magnitude from two's-complement bits.
            var inv = xored.map { ~$0 }
            var carry: UInt64 = 1
            for i in 0..<inv.count {
                let (sum, ov) = inv[i].addingReportingOverflow(carry)
                inv[i] = sum
                carry = ov ? 1 : 0
            }
            while let last = inv.last, last == 0 { inv.removeLast() }
            return fromBinaryWords(inv, isNegative: true)
        } else {
            while let last = xored.last, last == 0 { xored.removeLast() }
            return fromBinaryWords(xored, isNegative: false)
        }
    }

    private func twosComplementWords(minWords: Int) -> [UInt64] {
        var words = toBinaryWords()
        let target = max(words.count + 1, minWords)
        while words.count < target { words.append(0) }
        if isNegative {
            var inv = words.map { ~$0 }
            var carry: UInt64 = 1
            for i in 0..<inv.count {
                let (sum, ov) = inv[i].addingReportingOverflow(carry)
                inv[i] = sum
                carry = ov ? 1 : 0
            }
            return inv
        }
        return words
    }

    /// Divides `self` by `divisor`, returning `(quotient, remainder)` truncated toward zero.
    public func quotientAndRemainder(dividingBy divisor: CPBigInt) -> (quotient: CPBigInt, remainder: CPBigInt) {
        precondition(!divisor.isZero, "Division by zero")
        let absDivisor = divisor.magnitude
        let aBits = magnitude.toBinaryWords()
        if aBits.isEmpty { return (.zero, .zero) }

        // Fast path when both fit in UInt64.
        if limbs.count <= 2 && divisor.limbs.count <= 2,
           let aVal = UInt64(self.magnitude.description),
           let bVal = UInt64(absDivisor.description) {
            let q = CPBigInt(uint64: aVal / bVal, isNegative: isNegative != divisor.isNegative)
            let r = CPBigInt(uint64: aVal % bVal, isNegative: isNegative)
            return (q, r)
        }

        // Binary long division on magnitudes.
        var rem = CPBigInt.zero
        let totalBits = aBits.count * 64
        var qWords = [UInt64](repeating: 0, count: aBits.count)
        for bitIdx in stride(from: totalBits - 1, through: 0, by: -1) {
            rem = rem + rem
            let wordIdx = bitIdx / 64
            let bitOffset = bitIdx % 64
            if ((aBits[wordIdx] >> bitOffset) & 1) == 1 {
                rem = rem + .one
            }
            if rem >= absDivisor {
                rem = rem - absDivisor
                qWords[wordIdx] |= (1 << bitOffset)
            }
        }
        while let last = qWords.last, last == 0 { qWords.removeLast() }
        let q = Self.fromBinaryWords(qWords, isNegative: isNegative != divisor.isNegative)
        let r = rem.isZero ? .zero : CPBigInt(isNegative: isNegative, limbs: rem.limbs)
        return (q, r)
    }

    public static func gcd(_ a: CPBigInt, _ b: CPBigInt) -> CPBigInt {
        var x = a.magnitude
        var y = b.magnitude
        while !y.isZero {
            let (_, r) = x.quotientAndRemainder(dividingBy: y)
            x = y
            y = r
        }
        return x
    }
}

/// Safe numeric formatting helpers that avoid `Int64(Double)` overflow traps on large CP values.
public enum CPNumberFormat {
    public static func format(_ v: Double, precision: String = "%.3g") -> String {
        guard v.isFinite else { return v.isNaN ? "NaN" : (v > 0 ? "∞" : "-∞") }
        let rounded = v.rounded()
        if abs(v - rounded) < 1e-9 && abs(rounded) < 9.0e18 {
            return String(Int64(rounded))
        }
        return String(format: precision, v)
    }

    public static func safeInt64(_ v: Double) -> Int64? {
        guard v.isFinite && abs(v) < 9.0e18 else { return nil }
        return Int64(v.rounded())
    }
}
