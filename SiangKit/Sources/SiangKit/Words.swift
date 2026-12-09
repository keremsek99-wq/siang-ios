import Foundation

/// A one-syllable word whose tone the rules can check.
public struct Word: Identifiable, Hashable, Codable, Sendable {
    public var id: String { thai }
    public let thai: String
    public let rom: String
    public let meaning: String
    public let shape: SyllableShape
    /// The tone a native speaker says. Tests check it against the rules.
    public let tone: Tone
    /// The consonant that decides the class (the first letter, or the one after a leading ห).
    public let key: String

    /// True when a silent ห in front of the key letter lifts it to high class (หมา, ใหม่).
    /// Compared by Unicode scalars: a vowel or tone mark joins the key letter into one character (นู, ม่),
    /// so a plain String search for "หน" would miss หนู.
    public var hasLeadingH: Bool {
        guard key != "ห" else { return false }
        let text = Array(thai.unicodeScalars), pair = Array(("ห" + key).unicodeScalars)
        guard text.count >= pair.count else { return false }
        for i in 0...(text.count - pair.count) where Array(text[i..<(i + pair.count)]) == pair {
            return true
        }
        return false
    }

    /// True for the four words where a silent อ in front of ย makes it middle class (อยาก, อยู่).
    public var hasLeadingO: Bool {
        Array(thai.unicodeScalars.prefix(2)) == Array("อย".unicodeScalars)
    }

    public init(_ thai: String, _ rom: String, _ meaning: String, key: String, _ shape: SyllableShape, _ tone: Tone) {
        self.thai = thai
        self.rom = rom
        self.meaning = meaning
        self.key = key
        self.shape = shape
        self.tone = tone
    }
}

public enum Lexicon {
    private static func w(_ t: String, _ r: String, _ m: String, _ key: String, _ c: ConsonantClass,
                          live: Bool, long: Bool, _ tone: Tone) -> Word {
        Word(t, r, m, key: key, SyllableShape(c, live: live, long: long, mark: .none), tone)
    }

    private static func w(_ t: String, _ r: String, _ m: String, _ key: String, _ c: ConsonantClass,
                          live: Bool, long: Bool, _ mark: ToneMark, _ tone: Tone) -> Word {
        Word(t, r, m, key: key, SyllableShape(c, live: live, long: long, mark: mark), tone)
    }

    public static let words: [Word] = [
        // Middle class
        w("กิน", "gin", "eat", "ก", .mid, live: true, long: false, .mid),
        w("ไก่", "gài", "chicken", "ก", .mid, live: true, long: false, .maiEk, .low),
        w("ใกล้", "glâi", "near", "ก", .mid, live: true, long: false, .maiTho, .falling),
        w("ไกล", "glai", "far", "ก", .mid, live: true, long: false, .mid),
        w("จาน", "jaan", "plate", "จ", .mid, live: true, long: true, .mid),
        w("จับ", "jàp", "catch", "จ", .mid, live: false, long: false, .low),
        w("ดี", "dii", "good", "ด", .mid, live: true, long: true, .mid),
        w("เด็ก", "dèk", "child", "ด", .mid, live: false, long: false, .low),
        w("ตา", "dtaa", "eye", "ต", .mid, live: true, long: true, .mid),
        w("เต่า", "dtào", "turtle", "ต", .mid, live: true, long: false, .maiEk, .low),
        w("บ้าน", "bâan", "house", "บ", .mid, live: true, long: true, .maiTho, .falling),
        w("ไป", "bpai", "go", "ป", .mid, live: true, long: false, .mid),
        w("ปลา", "bplaa", "fish", "ป", .mid, live: true, long: true, .mid),
        w("ป่า", "bpàa", "forest", "ป", .mid, live: true, long: true, .maiEk, .low),
        w("อ่าง", "àang", "basin", "อ", .mid, live: true, long: true, .maiEk, .low),
        // Low class
        w("งู", "nguu", "snake", "ง", .low, live: true, long: true, .mid),
        w("นา", "naa", "rice field", "น", .low, live: true, long: true, .mid),
        w("น้ำ", "náam", "water", "น", .low, live: true, long: true, .maiTho, .high),
        w("มา", "maa", "come", "ม", .low, live: true, long: true, .mid),
        w("ม้า", "máa", "horse", "ม", .low, live: true, long: true, .maiTho, .high),
        w("มาก", "mâak", "very", "ม", .low, live: false, long: true, .falling),
        w("แม่", "mâe", "mother", "ม", .low, live: true, long: true, .maiEk, .falling),
        w("ไม่", "mâi", "not", "ม", .low, live: true, long: false, .maiEk, .falling),
        w("ไม้", "mái", "wood", "ม", .low, live: true, long: false, .maiTho, .high),
        w("ยาว", "yaao", "long", "ย", .low, live: true, long: true, .mid),
        w("รัก", "rák", "love", "ร", .low, live: false, long: false, .high),
        w("ร้อน", "rórn", "hot", "ร", .low, live: true, long: true, .maiTho, .high),
        w("แล้ว", "láew", "already", "ล", .low, live: true, long: true, .maiTho, .high),
        w("ลิง", "ling", "monkey", "ล", .low, live: true, long: false, .mid),
        w("วัน", "wan", "day", "ว", .low, live: true, long: false, .mid),
        w("คน", "khon", "person", "ค", .low, live: true, long: false, .mid),
        w("ครับ", "khráp", "polite (male)", "ค", .low, live: false, long: false, .high),
        w("ค่ะ", "khâ", "polite (female)", "ค", .low, live: true, long: false, .maiEk, .falling),
        w("ช้าง", "cháang", "elephant", "ช", .low, live: true, long: true, .maiTho, .high),
        w("ทำ", "tham", "do", "ท", .low, live: true, long: false, .mid),
        w("พ่อ", "phâw", "father", "พ", .low, live: true, long: true, .maiEk, .falling),
        w("ฟัน", "fan", "teeth", "ฟ", .low, live: true, long: false, .mid),
        // High class
        w("ขา", "khǎa", "leg", "ข", .high, live: true, long: true, .rising),
        w("ข่าว", "khàao", "news", "ข", .high, live: true, long: true, .maiEk, .low),
        w("ข้าว", "khâao", "rice", "ข", .high, live: true, long: true, .maiTho, .falling),
        w("ฉัน", "chǎn", "I", "ฉ", .high, live: true, long: false, .rising),
        w("ถุง", "thǔng", "bag", "ถ", .high, live: true, long: false, .rising),
        w("ถ่าน", "thàan", "charcoal", "ถ", .high, live: true, long: true, .maiEk, .low),
        w("ถ้า", "thâa", "if", "ถ", .high, live: true, long: true, .maiTho, .falling),
        w("ถูก", "thùuk", "cheap", "ถ", .high, live: false, long: true, .low),
        w("ผม", "phǒm", "I (male)", "ผ", .high, live: true, long: false, .rising),
        w("ผ้า", "phâa", "cloth", "ผ", .high, live: true, long: true, .maiTho, .falling),
        w("ผัก", "phàk", "vegetable", "ผ", .high, live: false, long: false, .low),
        w("เผ็ด", "phèt", "spicy", "ผ", .high, live: false, long: false, .low),
        w("สอง", "sǒrng", "two", "ส", .high, live: true, long: true, .rising),
        w("เสือ", "sǔea", "tiger", "ส", .high, live: true, long: true, .rising),
        w("สวย", "sǔay", "beautiful", "ส", .high, live: true, long: true, .rising),
        w("หิว", "hǐw", "hungry", "ห", .high, live: true, long: false, .rising),
        w("หก", "hòk", "six", "ห", .high, live: false, long: false, .low),
        // Leading ห: a low sonorant behaves as high class
        w("หมา", "mǎa", "dog", "ม", .high, live: true, long: true, .rising),
        w("หนู", "nǔu", "mouse", "น", .high, live: true, long: true, .rising),
        w("ใหม่", "mài", "new", "ม", .high, live: true, long: false, .maiEk, .low),
        w("ไหม", "mǎi", "question word", "ม", .high, live: true, long: false, .rising),
        w("ไหม้", "mâi", "burn", "ม", .high, live: true, long: false, .maiTho, .falling),
        // Vowel, cluster and rare-mark lessons
        w("ปี", "bpii", "year", "ป", .mid, live: true, long: true, .mid),
        w("ดู", "duu", "look", "ด", .mid, live: true, long: true, .mid),
        w("มือ", "mue", "hand", "ม", .low, live: true, long: true, .mid),
        w("แดง", "daeng", "red", "ด", .mid, live: true, long: true, .mid),
        w("เลข", "lêek", "number", "ล", .low, live: false, long: true, .falling),
        w("โมง", "moong", "o'clock", "ม", .low, live: true, long: true, .mid),
        w("รอ", "ror", "wait", "ร", .low, live: true, long: true, .mid),
        w("จะ", "jà", "will", "จ", .mid, live: false, long: false, .low),
        w("ดุ", "dù", "fierce", "ด", .mid, live: false, long: false, .low),
        w("มุม", "mum", "corner", "ม", .low, live: true, long: false, .mid),
        w("ดึง", "dueng", "pull", "ด", .mid, live: true, long: false, .mid),
        w("ถึง", "thǔeng", "arrive", "ถ", .high, live: true, long: false, .rising),
        w("เรียน", "rian", "study", "ร", .low, live: true, long: true, .mid),
        w("เขียว", "khǐaw", "green", "ข", .high, live: true, long: true, .rising),
        w("เพื่อน", "phûean", "friend", "พ", .low, live: true, long: true, .maiEk, .falling),
        w("ตัว", "dtua", "body", "ต", .mid, live: true, long: true, .mid),
        w("วัว", "wua", "cow", "ว", .low, live: true, long: true, .mid),
        w("กลับ", "glàp", "go back", "ก", .mid, live: false, long: false, .low),
        w("พริก", "phrík", "chili", "พ", .low, live: false, long: false, .high),
        w("โต๊ะ", "dtó", "table", "ต", .mid, live: false, long: false, .maiTri, .high),
        w("เป๊ะ", "bpé", "exactly", "ป", .mid, live: false, long: false, .maiTri, .high),
        w("ตั๋ว", "dtǔa", "ticket", "ต", .mid, live: true, long: true, .maiChattawa, .rising),
        w("จ๋า", "jǎa", "yes, dear", "จ", .mid, live: true, long: true, .maiChattawa, .rising),
        // Leading อ: four words where a silent อ makes ย middle class
        w("อยาก", "yàak", "want", "อ", .mid, live: false, long: true, .low),
        w("อยู่", "yùu", "be at", "อ", .mid, live: true, long: true, .maiEk, .low),
    ]

    /// Example words for a letter lesson. Words with a leading ห or อ wait for that lesson.
    public static func examples(for letter: String) -> [Word] {
        words.filter { $0.key == letter && !$0.hasLeadingH && !$0.hasLeadingO }
    }

    public static func words(with tone: Tone) -> [Word] {
        words.filter { $0.tone == tone }
    }

    public static func word(_ thai: String) -> Word? {
        words.first { $0.thai == thai }
    }
}
