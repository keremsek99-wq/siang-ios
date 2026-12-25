import Foundation

/// Thai number words, for prices and the Price Ear drill.
/// 21 is ยี่สิบเอ็ด (twenty-one): the tens 1 is สิบ alone, the tens 2 is ยี่สิบ, and a final 1 after
/// a higher digit is เอ็ด.
public enum ThaiNumber {
    private static let digits: [(thai: String, rom: String)] = [
        ("ศูนย์", "sǔun"), ("หนึ่ง", "nùeng"), ("สอง", "sǒrng"), ("สาม", "sǎam"), ("สี่", "sìi"),
        ("ห้า", "hâa"), ("หก", "hòk"), ("เจ็ด", "jèt"), ("แปด", "bpàet"), ("เก้า", "gâo"),
    ]
    /// Place names from tens up to hundred thousands.
    private static let places: [(thai: String, rom: String)] = [
        ("", ""), ("สิบ", "sìp"), ("ร้อย", "ráwy"), ("พัน", "phan"), ("หมื่น", "mùen"), ("แสน", "sǎen"),
    ]

    /// Words for 0 to 9,999,999, Thai script and romanization with hyphens between syllables.
    public static func words(_ n: Int) -> (thai: String, rom: String) {
        precondition(n >= 0 && n < 10_000_000, "ThaiNumber covers 0 to 9,999,999")
        if n == 0 { return digits[0] }
        if n >= 1_000_000 {
            let millions = words(n / 1_000_000)
            let rest = n % 1_000_000
            let head: (thai: String, rom: String) = (millions.thai + "ล้าน", millions.rom + "-láan")
            guard rest > 0 else { return head }
            let tail = words(rest)
            return (head.thai + tail.thai, head.rom + "-" + tail.rom)
        }
        var thai = "", rom: [String] = []
        let ds = String(n).compactMap { $0.wholeNumberValue }
        for (i, d) in ds.enumerated() where d != 0 {
            let place = ds.count - 1 - i
            switch place {
            case 0:
                if d == 1 && ds.count > 1 { thai += "เอ็ด"; rom.append("èt") }
                else { thai += digits[d].thai; rom.append(digits[d].rom) }
            case 1:
                if d == 2 { thai += "ยี่"; rom.append("yîi") }
                else if d != 1 { thai += digits[d].thai; rom.append(digits[d].rom) }
                thai += places[1].thai; rom.append(places[1].rom)
            default:
                thai += digits[d].thai + places[place].thai
                rom.append(digits[d].rom); rom.append(places[place].rom)
            }
        }
        return (thai, rom.joined(separator: "-"))
    }

    /// Thai for a price in baht, e.g. 120 → หนึ่งร้อยยี่สิบบาท.
    public static func baht(_ n: Int) -> (thai: String, rom: String) {
        let w = words(n)
        return (w.thai + "บาท", w.rom + " bàat")
    }
}

/// The Price Ear drill: hear a price in Thai, pick it among four.
public enum PriceDrill {
    public enum Level: Int, CaseIterable, Sendable {
        case ones = 1, tens, hundreds, thousands

        public var range: ClosedRange<Int> {
            switch self {
            case .ones: return 1...10
            case .tens: return 11...99
            case .hundreds: return 100...999
            case .thousands: return 1_000...20_000
            }
        }

        /// English source title; shown through tr().
        public var title: String {
            switch self {
            case .ones: return "1 to 10"
            case .tens: return "11 to 99"
            case .hundreds: return "100 to 999"
            case .thousands: return "1,000 to 20,000"
            }
        }
    }

    public struct Question: Identifiable, Hashable, Sendable {
        public var id: Int { answer }
        public let answer: Int
        public let options: [Int]
    }

    /// Prices look like real prices: hundreds end in 0 or 5, thousands in 00 or 50.
    static func price(_ level: Level, using rng: inout SeededGenerator) -> Int {
        let n = Int.random(in: level.range, using: &rng)
        switch level {
        case .ones, .tens: return n
        case .hundreds: return max(100, n / 5 * 5)
        case .thousands: return max(1_000, n / 50 * 50)
        }
    }

    /// Ten questions. Wrong options are close to the answer, the way prices get misheard.
    public static func questions(_ level: Level, count: Int = 10, seed: UInt64) -> [Question] {
        var rng = SeededGenerator(seed: seed)
        var out: [Question] = []
        var used = Set<Int>()
        while out.count < count {
            let a = price(level, using: &rng)
            guard !used.contains(a) || used.count >= level.range.count else { continue }
            used.insert(a)
            var opts: Set<Int> = [a]
            var tries = 0
            while opts.count < 4 && tries < 50 {
                tries += 1
                let o = near(a, level, using: &rng)
                if o != a, level.range.contains(o) { opts.insert(o) }
            }
            while opts.count < 4 { opts.insert(Int.random(in: level.range, using: &rng)) }
            out.append(Question(answer: a, options: opts.sorted()))
        }
        return out
    }

    private static func near(_ a: Int, _ level: Level, using rng: inout SeededGenerator) -> Int {
        let s = String(a)
        switch Int.random(in: 0..<3, using: &rng) {
        case 0:
            // Swap two digits: 120 ↔ 210, 15 ↔ 51.
            var c = Array(s)
            if c.count > 1 { c.swapAt(0, 1) }
            return Int(String(c)) ?? a + 1
        case 1:
            // Change one digit.
            var c = Array(s)
            let i = Int.random(in: 0..<c.count, using: &rng)
            let d = Int.random(in: (i == 0 ? 1 : 0)...9, using: &rng)
            c[i] = Character(String(d))
            return Int(String(c)) ?? a + 1
        default:
            // A step away in the same scale.
            let step = max(1, a / 10)
            return a + (Bool.random(using: &rng) ? step : -step)
        }
    }
}
