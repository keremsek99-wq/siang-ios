import Foundation

public struct Lesson: Identifiable, Hashable, Codable, Sendable {
    public enum Kind: String, Codable, Sendable { case letters, concept }

    public let id: Int
    public let title: String
    public let kind: Kind
    /// For letter lessons, the consonants taught, in order.
    public let letters: [String]

    public init(_ id: Int, _ title: String, _ kind: Kind = .letters, _ letters: [String] = []) {
        self.id = id
        self.title = title
        self.kind = kind
        self.letters = letters
    }

    public var minutes: Int { kind == .letters ? max(4, letters.count * 2) : 6 }
}

/// The 24-lesson script course. Consonant lessons carry their letters; concept lessons
/// (vowels, live and dead syllables, tone marks) are listed so the course reads in order.
public enum Course {
    public static let lessons: [Lesson] = [
        Lesson(1, "Middle class I", .letters, ["ก", "จ", "ด", "ต"]),
        Lesson(2, "Middle class II", .letters, ["บ", "ป", "อ", "ฎ", "ฏ"]),
        Lesson(3, "Low sonorants I", .letters, ["ง", "น", "ม"]),
        Lesson(4, "Low sonorants II", .letters, ["ย", "ร", "ล", "ว"]),
        Lesson(5, "Long vowels", .concept),
        Lesson(6, "Short vowels", .concept),
        Lesson(7, "Live and dead syllables", .concept),
        Lesson(8, "Tone marks: mái èek and mái thoo", .concept),
        Lesson(9, "Middle-class tones", .concept),
        Lesson(10, "High class I", .letters, ["ข", "ฉ", "ถ", "ผ"]),
        Lesson(11, "High class II", .letters, ["ฝ", "ส", "ศ", "ษ", "ห"]),
        Lesson(12, "High class III", .letters, ["ฐ", "ฃ"]),
        Lesson(13, "High-class tones", .concept),
        Lesson(14, "Low pairs I", .letters, ["ค", "ช", "ซ", "ท"]),
        Lesson(15, "Low pairs II", .letters, ["พ", "ฟ", "ฮ", "ภ"]),
        Lesson(16, "Low-class tones", .concept),
        Lesson(17, "Leading ห and อ", .concept),
        Lesson(18, "Rare low letters", .letters, ["ฆ", "ฌ", "ญ", "ฑ", "ฒ", "ณ", "ธ", "ฬ", "ฅ"]),
        Lesson(19, "Diphthongs", .concept),
        Lesson(20, "Consonant clusters", .concept),
        Lesson(21, "Rare tone marks", .concept),
        Lesson(22, "Reading signs", .concept),
        Lesson(23, "Reading menus", .concept),
        Lesson(24, "Reading a message", .concept),
    ]

    public static func lesson(_ id: Int) -> Lesson? {
        lessons.first { $0.id == id }
    }

    /// The order letters are taught in.
    public static var letterOrder: [String] {
        lessons.flatMap(\.letters)
    }
}
