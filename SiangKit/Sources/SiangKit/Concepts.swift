import Foundation

/// A short phrase for the reading lessons: signs, menus, messages. Several syllables, so no single tone.
public struct Phrase: Identifiable, Hashable, Codable, Sendable {
    public var id: String { thai }
    public let thai: String
    public let rom: String
    public let meaning: String

    public init(_ thai: String, _ rom: String, _ meaning: String) {
        self.thai = thai
        self.rom = rom
        self.meaning = meaning
    }
}

/// One page of a concept lesson: a big symbol, a few words, and the words or phrases that show it.
public struct ConceptStep: Hashable, Sendable {
    public let glyph: String
    public let title: String
    /// The Thai words asked for. Tests check each one is in the lexicon.
    public let wordKeys: [String]
    public let words: [Word]
    public let phrases: [Phrase]
}

/// One question at the end of a concept lesson.
public struct ConceptCheck: Identifiable, Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable { case tone, sound, liveDead, meaning }

    public var id: String { kind.rawValue + thai }
    public let kind: Kind
    public let thai: String
    public let rom: String
    public let options: [String]
    public let answer: Int

    public var prompt: String {
        switch kind {
        case .tone: return tr("Which tone?")
        case .sound: return tr("Which sound?")
        case .liveDead: return tr("Live or dead?")
        case .meaning: return tr("What does it say?")
        }
    }

    /// For tone questions, the tone each option stands for.
    public var tones: [Tone] { kind == .tone ? Tone.allCases : [] }
}

public struct ConceptLesson: Hashable, Sendable {
    public let id: Int
    public let steps: [ConceptStep]
    public let checks: [ConceptCheck]

    /// Distinct words and phrases the lesson shows.
    public var itemCount: Int {
        Set(steps.flatMap { $0.words.map(\.thai) + $0.phrases.map(\.thai) }).count
    }
}

/// Content for the 15 concept lessons of the course: vowels, live and dead syllables, tone marks,
/// the tone rules per class, leading ห and อ, clusters, and three reading lessons.
public enum Concepts {
    public static func lesson(_ id: Int) -> ConceptLesson? {
        all.first { $0.id == id }
    }

    // MARK: Builders

    private static func step(_ glyph: String, _ title: String, _ keys: [String]) -> ConceptStep {
        ConceptStep(glyph: glyph, title: title, wordKeys: keys, words: keys.compactMap(Lexicon.word), phrases: [])
    }

    private static func step(_ glyph: String, _ title: String, phrases: [Phrase]) -> ConceptStep {
        ConceptStep(glyph: glyph, title: title, wordKeys: [], words: [], phrases: phrases)
    }

    private static func tone(_ thai: String) -> ConceptCheck? {
        guard let w = Lexicon.word(thai), let i = Tone.allCases.firstIndex(of: w.tone) else { return nil }
        return ConceptCheck(kind: .tone, thai: w.thai, rom: w.rom, options: Tone.allCases.map(\.title), answer: i)
    }

    private static func liveDead(_ thai: String) -> ConceptCheck? {
        guard let w = Lexicon.word(thai) else { return nil }
        return ConceptCheck(kind: .liveDead, thai: w.thai, rom: w.rom, options: ["Live", "Dead"], answer: w.shape.live ? 0 : 1)
    }

    /// Hear the word, pick its romanization among two others. Options are sorted so the answer moves around.
    private static func sound(_ thai: String, _ others: [String]) -> ConceptCheck? {
        guard let w = Lexicon.word(thai) else { return nil }
        let options = Array(Set([w.rom] + others.compactMap { Lexicon.word($0)?.rom })).sorted()
        guard let i = options.firstIndex(of: w.rom) else { return nil }
        return ConceptCheck(kind: .sound, thai: w.thai, rom: w.rom, options: options, answer: i)
    }

    private static func meaning(_ p: Phrase, _ others: [Phrase]) -> ConceptCheck? {
        let options = Array(Set([p.meaning] + others.map(\.meaning))).sorted()
        guard let i = options.firstIndex(of: p.meaning) else { return nil }
        return ConceptCheck(kind: .meaning, thai: p.thai, rom: p.rom, options: options, answer: i)
    }

    // MARK: Phrases

    static let entrance = Phrase("ทางเข้า", "thaang khâo", "Entrance")
    static let exit = Phrase("ทางออก", "thaang àwk", "Exit")
    static let toilet = Phrase("ห้องน้ำ", "hâwng náam", "Toilet")
    static let open = Phrase("เปิด", "bpèrt", "Open")
    static let closed = Phrase("ปิด", "bpìt", "Closed")
    static let noSmoking = Phrase("ห้ามสูบบุหรี่", "hâam sùup bù-rìi", "No smoking")

    static let friedRice = Phrase("ข้าวผัด", "khâao phàt", "Fried rice")
    static let padThai = Phrase("ผัดไทย", "phàt thai", "Pad thai")
    static let tomYum = Phrase("ต้มยำกุ้ง", "dtôm yam gûng", "Spicy shrimp soup")
    static let papaya = Phrase("ส้มตำ", "sôm dtam", "Papaya salad")
    static let plainWater = Phrase("น้ำเปล่า", "náam bplào", "Plain water")
    static let notSpicy = Phrase("ไม่เผ็ด", "mâi phèt", "Not spicy")
    static let bitSpicy = Phrase("เผ็ดนิดหน่อย", "phèt nít nòi", "A little spicy")

    static let arrived = Phrase("ถึงแล้ว", "thǔeng láew", "I'm here")
    static let waitASec = Phrase("รอแป๊บนะ", "ror bpáep ná", "Wait a moment")
    static let callBack = Phrase("เดี๋ยวโทรกลับ", "dǐaw thoo glàp", "I'll call you back")
    static let eaten = Phrase("กินข้าวหรือยัง", "gin khâao rǔe yang", "Have you eaten?")
    static let thanks = Phrase("ขอบคุณนะ", "khàwp-khun ná", "Thank you")
    static let noProblem = Phrase("ไม่เป็นไร", "mâi bpen rai", "No problem")

    // MARK: Lessons

    public static let all: [ConceptLesson] = [
        ConceptLesson(id: 5, steps: [
            step("◌า", "Long aa", ["มา", "ตา", "นา"]),
            step("◌ี", "Long ii", ["ดี", "ปี"]),
            step("◌ู  ◌ือ", "Long uu, long ue", ["ดู", "งู", "มือ"]),
            step("เ◌  แ◌", "Long ee, long ae", ["เลข", "แดง"]),
            step("โ◌  ◌อ", "Long oo, long or", ["โมง", "รอ"]),
        ], checks: [
            sound("ดี", ["ดู", "แดง"]), sound("มือ", ["มา", "โมง"]),
            sound("แดง", ["เลข", "ดี"]), sound("รอ", ["โมง", "มา"]),
        ].compactMap { $0 }),

        ConceptLesson(id: 6, steps: [
            step("◌ะ  ◌ั", "Short a", ["จะ", "วัน", "จับ"]),
            step("◌ิ", "Short i", ["กิน", "ลิง"]),
            step("◌ุ  ◌ึ", "Short u, short ue", ["ดุ", "มุม", "ดึง"]),
            step("เ◌็", "Short e", ["เด็ก"]),
        ], checks: [
            sound("กิน", ["จะ", "ดึง"]), sound("มุม", ["มา", "ลิง"]),
            sound("ดึง", ["ดุ", "แดง"]), sound("เด็ก", ["แดง", "ดี"]),
        ].compactMap { $0 }),

        ConceptLesson(id: 7, steps: [
            step("ม น ง ย ว", "Ends in m, n, ng, y, w: live", ["กิน", "ลิง", "ยาว"]),
            step("◌า  ◌ี  ◌ู", "Long and open: live", ["มา", "ดี", "ดู"]),
            step("ก ด บ", "Ends in k, t, p: dead", ["มาก", "จับ", "เด็ก"]),
            step("◌ะ  ◌ุ", "Short and open: dead", ["จะ", "ดุ"]),
        ], checks: [
            liveDead("วัน"), liveDead("จับ"), liveDead("ตา"),
            liveDead("มาก"), liveDead("ดุ"), liveDead("มุม"),
        ].compactMap { $0 }),

        ConceptLesson(id: 8, steps: [
            step("◌่", "Mái èek", ["ไก่", "ป่า", "แม่"]),
            step("◌้", "Mái thoo", ["บ้าน", "ม้า", "น้ำ"]),
            step("ไม่  ไม้", "One mark, a new word", ["ไม่", "ไม้"]),
        ], checks: [
            tone("ป่า"), tone("บ้าน"), tone("แม่"), tone("ม้า"),
        ].compactMap { $0 }),

        ConceptLesson(id: 9, steps: [
            step("ก", "Live, no mark: mid", ["กิน", "ตา", "ไป"]),
            step("ก", "Dead, no mark: low", ["จับ", "เด็ก", "จะ"]),
            step("◌่", "Mái èek: low", ["ไก่", "เต่า"]),
            step("◌้", "Mái thoo: falling", ["บ้าน", "ใกล้"]),
        ], checks: [
            tone("ดี"), tone("จับ"), tone("ป่า"), tone("บ้าน"), tone("อ่าง"),
        ].compactMap { $0 }),

        ConceptLesson(id: 13, steps: [
            step("ข", "Live, no mark: rising", ["ขา", "หิว", "สอง"]),
            step("ข", "Dead, no mark: low", ["ผัก", "ถูก", "หก"]),
            step("◌่", "Mái èek: low", ["ข่าว", "ถ่าน"]),
            step("◌้", "Mái thoo: falling", ["ข้าว", "ผ้า", "ถ้า"]),
        ], checks: [
            tone("ฉัน"), tone("ผัก"), tone("ข่าว"), tone("ข้าว"), tone("เสือ"),
        ].compactMap { $0 }),

        ConceptLesson(id: 16, steps: [
            step("ค", "Live, no mark: mid", ["คน", "มา", "ทำ"]),
            step("ค", "Dead, short: high", ["รัก", "ครับ", "พริก"]),
            step("ค", "Dead, long: falling", ["มาก", "เลข"]),
            step("◌่", "Mái èek: falling", ["แม่", "พ่อ", "ค่ะ"]),
            step("◌้", "Mái thoo: high", ["ม้า", "น้ำ", "ช้าง"]),
        ], checks: [
            tone("ฟัน"), tone("รัก"), tone("มาก"), tone("พ่อ"), tone("ช้าง"),
        ].compactMap { $0 }),

        ConceptLesson(id: 17, steps: [
            step("ห◌", "Silent ห: high class", ["หมา", "หนู", "ไหม"]),
            step("มา  หมา", "Same sound, new tone", ["มา", "หมา"]),
            step("ไม่  ใหม่  ไหม้", "Three words, three tones", ["ไม่", "ใหม่", "ไหม้"]),
            step("อย◌", "Silent อ: middle class", ["อยาก", "อยู่"]),
        ], checks: [
            tone("หมา"), tone("มา"), tone("ใหม่"), tone("ไม่"), tone("อยาก"),
        ].compactMap { $0 }),

        ConceptLesson(id: 19, steps: [
            step("เ◌ีย", "ia", ["เรียน", "เขียว"]),
            step("เ◌ือ", "uea", ["เสือ", "เพื่อน"]),
            step("◌ัว  ◌ว◌", "ua", ["ตัว", "วัว", "สวย"]),
        ], checks: [
            sound("เรียน", ["ตัว", "เสือ"]), sound("ตัว", ["ดู", "เรียน"]),
            sound("เพื่อน", ["เขียว", "พ่อ"]), sound("เขียว", ["เสือ", "หิว"]),
        ].compactMap { $0 }),

        ConceptLesson(id: 20, steps: [
            step("กล  ปล", "Two sounds, one start", ["ไกล", "ปลา", "กลับ"]),
            step("คร  พร", "With r", ["ครับ", "พริก"]),
            step("ก  ค", "The first letter sets the class", ["ใกล้", "ครับ"]),
        ], checks: [
            tone("กลับ"), tone("ครับ"), tone("ปลา"), tone("พริก"),
        ].compactMap { $0 }),

        ConceptLesson(id: 21, steps: [
            step("◌๊", "Mái dtrii: high", ["โต๊ะ", "เป๊ะ"]),
            step("◌๋", "Mái jàt-dtà-waa: rising", ["ตั๋ว", "จ๋า"]),
        ], checks: [
            tone("โต๊ะ"), tone("ตั๋ว"), tone("จ๋า"), tone("ไก่"),
        ].compactMap { $0 }),

        ConceptLesson(id: 22, steps: [
            step("ป้าย", "Signs", phrases: [entrance, exit, toilet]),
            step("ร้าน", "Shop doors", phrases: [open, closed, noSmoking]),
        ], checks: [
            meaning(exit, [entrance, toilet]), meaning(toilet, [open, exit]),
            meaning(closed, [open, noSmoking]), meaning(noSmoking, [closed, entrance]),
        ].compactMap { $0 }),

        ConceptLesson(id: 23, steps: [
            step("เมนู", "Dishes", phrases: [friedRice, padThai, tomYum, papaya]),
            step("สั่ง", "Drinks and spice", phrases: [plainWater, notSpicy, bitSpicy]),
        ], checks: [
            meaning(friedRice, [padThai, papaya]), meaning(papaya, [tomYum, friedRice]),
            meaning(plainWater, [notSpicy, padThai]), meaning(bitSpicy, [notSpicy, plainWater]),
        ].compactMap { $0 }),

        ConceptLesson(id: 24, steps: [
            step("ข้อความ", "On the way", phrases: [arrived, waitASec, callBack]),
            step("ข้อความ", "Friendly lines", phrases: [eaten, thanks, noProblem]),
        ], checks: [
            meaning(arrived, [waitASec, callBack]), meaning(callBack, [thanks, arrived]),
            meaning(eaten, [noProblem, waitASec]), meaning(noProblem, [thanks, eaten]),
        ].compactMap { $0 }),
    ]
}
