import Foundation

/// The three consonant classes. The class of a syllable's first consonant decides its tone.
public enum ConsonantClass: String, Codable, CaseIterable, Sendable {
    case mid, high, low

    public var title: String {
        switch self {
        case .mid: return tr("Middle class")
        case .high: return tr("High class")
        case .low: return tr("Low class")
        }
    }
}

/// The five tones of Central Thai.
public enum Tone: String, Codable, CaseIterable, Sendable {
    case mid, low, falling, high, rising

    /// The tone's name in the app language ("Mid", "Low", "Falling", "High", "Rising" in English).
    public var title: String { tr(rawValue.capitalized) }
}

public enum ToneMark: String, Codable, CaseIterable, Sendable {
    case none, maiEk, maiTho, maiTri, maiChattawa

    /// The mark as it is written over a dotted circle.
    public var glyph: String {
        switch self {
        case .none: return ""
        case .maiEk: return "◌่"
        case .maiTho: return "◌้"
        case .maiTri: return "◌๊"
        case .maiChattawa: return "◌๋"
        }
    }
}

public struct Consonant: Identifiable, Hashable, Codable, Sendable {
    public var id: String { letter }
    public let letter: String
    /// The key word the letter is named after, e.g. ไก่ for ก.
    public let keyWord: String
    /// The letter's spoken name in romanization, e.g. "gor gài".
    public let name: String
    public let meaning: String
    public let cls: ConsonantClass
    public let initial: String
    /// Sound at the end of a syllable; nil when the letter does not end syllables.
    public let final: String?
    public let obsolete: Bool

    public init(_ letter: String, _ keyWord: String, _ name: String, _ meaning: String,
                _ cls: ConsonantClass, _ initial: String, _ final: String?, obsolete: Bool = false) {
        self.letter = letter
        self.keyWord = keyWord
        self.name = name
        self.meaning = meaning
        self.cls = cls
        self.initial = initial
        self.final = final
        self.obsolete = obsolete
    }
}

public enum ThaiScript {
    /// All 44 consonants in dictionary order.
    public static let consonants: [Consonant] = [
        Consonant("ก", "ไก่", "gor gài", "chicken", .mid, "g", "k"),
        Consonant("ข", "ไข่", "khǒr khài", "egg", .high, "kh", "k"),
        Consonant("ฃ", "ขวด", "khǒr khùat", "bottle", .high, "kh", "k", obsolete: true),
        Consonant("ค", "ควาย", "khor khwaai", "buffalo", .low, "kh", "k"),
        Consonant("ฅ", "คน", "khor khon", "person", .low, "kh", "k", obsolete: true),
        Consonant("ฆ", "ระฆัง", "khor rá-khang", "bell", .low, "kh", "k"),
        Consonant("ง", "งู", "ngor nguu", "snake", .low, "ng", "ng"),
        Consonant("จ", "จาน", "jor jaan", "plate", .mid, "j", "t"),
        Consonant("ฉ", "ฉิ่ง", "chǒr chìng", "cymbals", .high, "ch", nil),
        Consonant("ช", "ช้าง", "chor cháang", "elephant", .low, "ch", "t"),
        Consonant("ซ", "โซ่", "sor sôo", "chain", .low, "s", "t"),
        Consonant("ฌ", "เฌอ", "chor choe", "tree", .low, "ch", nil),
        Consonant("ญ", "หญิง", "yor yǐng", "woman", .low, "y", "n"),
        Consonant("ฎ", "ชฎา", "dor chá-daa", "headdress", .mid, "d", "t"),
        Consonant("ฏ", "ปฏัก", "dtor bpà-dtàk", "goad", .mid, "dt", "t"),
        Consonant("ฐ", "ฐาน", "thǒr thǎan", "pedestal", .high, "th", "t"),
        Consonant("ฑ", "มณโฑ", "thor mon-thoo", "Montho", .low, "th", "t"),
        Consonant("ฒ", "ผู้เฒ่า", "thor phûu-thâo", "elder", .low, "th", "t"),
        Consonant("ณ", "เณร", "nor neen", "novice monk", .low, "n", "n"),
        Consonant("ด", "เด็ก", "dor dèk", "child", .mid, "d", "t"),
        Consonant("ต", "เต่า", "dtor dtào", "turtle", .mid, "dt", "t"),
        Consonant("ถ", "ถุง", "thǒr thǔng", "bag", .high, "th", "t"),
        Consonant("ท", "ทหาร", "thor thá-hǎan", "soldier", .low, "th", "t"),
        Consonant("ธ", "ธง", "thor thong", "flag", .low, "th", "t"),
        Consonant("น", "หนู", "nor nǔu", "mouse", .low, "n", "n"),
        Consonant("บ", "ใบไม้", "bor bai-máai", "leaf", .mid, "b", "p"),
        Consonant("ป", "ปลา", "bpor bplaa", "fish", .mid, "bp", "p"),
        Consonant("ผ", "ผึ้ง", "phǒr phûeng", "bee", .high, "ph", nil),
        Consonant("ฝ", "ฝา", "fǒr fǎa", "lid", .high, "f", nil),
        Consonant("พ", "พาน", "phor phaan", "tray", .low, "ph", "p"),
        Consonant("ฟ", "ฟัน", "for fan", "teeth", .low, "f", "p"),
        Consonant("ภ", "สำเภา", "phor sǎm-phao", "junk boat", .low, "ph", "p"),
        Consonant("ม", "ม้า", "mor máa", "horse", .low, "m", "m"),
        Consonant("ย", "ยักษ์", "yor yák", "giant", .low, "y", "y"),
        Consonant("ร", "เรือ", "ror ruea", "boat", .low, "r", "n"),
        Consonant("ล", "ลิง", "lor ling", "monkey", .low, "l", "n"),
        Consonant("ว", "แหวน", "wor wǎen", "ring", .low, "w", "w"),
        Consonant("ศ", "ศาลา", "sǒr sǎa-laa", "pavilion", .high, "s", "t"),
        Consonant("ษ", "ฤๅษี", "sǒr rue-sǐi", "hermit", .high, "s", "t"),
        Consonant("ส", "เสือ", "sǒr sǔea", "tiger", .high, "s", "t"),
        Consonant("ห", "หีบ", "hǒr hìip", "chest", .high, "h", nil),
        Consonant("ฬ", "จุฬา", "lor jù-laa", "kite", .low, "l", "n"),
        Consonant("อ", "อ่าง", "or àang", "basin", .mid, "-", nil),
        Consonant("ฮ", "นกฮูก", "hor nók-hûuk", "owl", .low, "h", nil),
    ]

    public static func consonant(_ letter: String) -> Consonant? {
        consonants.first { $0.letter == letter }
    }

    public static func consonants(in cls: ConsonantClass) -> [Consonant] {
        consonants.filter { $0.cls == cls }
    }
}
