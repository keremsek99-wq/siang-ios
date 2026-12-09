import Foundation

/// The learner's speaking voice decides the polite particle: ครับ (khráp) or ค่ะ (khâ).
public enum Voice: String, Codable, CaseIterable, Sendable {
    case male, female

    public var particle: (thai: String, rom: String) {
        self == .male ? ("ครับ", "khráp") : ("ค่ะ", "khâ")
    }
}

public struct SceneLine: Identifiable, Hashable, Codable, Sendable {
    public var id: String { thai }
    public let thai: String
    public let rom: String
    public let english: String

    public init(_ thai: String, _ rom: String, _ english: String) {
        self.thai = thai
        self.rom = rom
        self.english = english
    }

    /// Fills the {p} placeholder with the learner's polite particle. Lines spoken to the learner carry their own.
    public func spoken(by voice: Voice) -> SceneLine {
        let p = voice.particle
        return SceneLine(thai.replacingOccurrences(of: "{p}", with: p.thai),
                         rom.replacingOccurrences(of: "{p}", with: p.rom),
                         english)
    }
}

public struct SceneReply: Identifiable, Hashable, Codable, Sendable {
    public var id: String { line.thai }
    public let line: SceneLine
    public let fits: Bool
    /// Their answer when the reply fits; a hint when it does not.
    public let response: SceneLine?
    public let hint: String?

    public init(_ line: SceneLine, fits: Bool, response: SceneLine? = nil, hint: String? = nil) {
        self.line = line
        self.fits = fits
        self.response = response
        self.hint = hint
    }
}

public struct LifeScene: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let title: String
    public let setting: String
    public let speaker: String
    public let opener: SceneLine
    public let replies: [SceneReply]
}

public enum Scenes {
    private static let thanks = SceneLine("ขอบคุณ{p}", "khàwp-khun {p}", "Thank you.")

    public static let all: [LifeScene] = [
        LifeScene(
            id: "family", title: "Partner's family", setting: "Sunday dinner. Her mother opens the door.", speaker: "แม่",
            opener: SceneLine("กินข้าวหรือยัง", "gin khâao rǔe yang?", "Have you eaten yet?"),
            replies: [
                SceneReply(SceneLine("กินแล้ว{p}", "gin láew {p}", "I've eaten."), fits: true,
                           response: SceneLine("กินอีกนะ", "gin ìik ná", "Eat more!")),
                SceneReply(SceneLine("ยัง{p} หิวมาก", "yang {p}, hǐw mâak", "Not yet, very hungry."), fits: true,
                           response: SceneLine("มา กินเลย", "maa gin loei", "Come, eat!")),
                SceneReply(SceneLine("ไม่{p}", "mâi {p}", "No."), fits: false,
                           hint: "Sounds like a refusal. Say ยัง (yang), not yet."),
            ]),
        LifeScene(
            id: "taxi", title: "Taxi and Grab", setting: "You get into a taxi on Sukhumvit.", speaker: "คนขับ",
            opener: SceneLine("ไปไหนครับ", "bpai nǎi khráp?", "Where to?"),
            replies: [
                SceneReply(SceneLine("ไปสนามบิน{p}", "bpai sà-nǎam-bin {p}", "To the airport."), fits: true,
                           response: SceneLine("ได้{p}", "dâai {p}", "Okay.")),
                SceneReply(SceneLine("ไม่ไป{p}", "mâi bpai {p}", "Not going."), fits: false,
                           hint: "That says you are not going. Name the place: ไป ... (bpai ...)."),
            ]),
        LifeScene(
            id: "restaurant", title: "Restaurant", setting: "A street restaurant. The server comes over.", speaker: "พนักงาน",
            opener: SceneLine("รับอะไรดีคะ", "ráp à-rai dii khá?", "What would you like?"),
            replies: [
                SceneReply(SceneLine("ขอข้าวผัดหนึ่งจาน{p}", "khǒr khâao-phàt nùeng jaan {p}", "One fried rice, please."), fits: true,
                           response: SceneLine("ได้ค่ะ", "dâai khâ", "Sure.")),
                SceneReply(SceneLine("ไม่เผ็ดนะ{p}", "mâi phèt ná {p}", "Not spicy, please."), fits: true,
                           response: SceneLine("ได้ค่ะ ไม่เผ็ด", "dâai khâ, mâi phèt", "Sure, not spicy.")),
                SceneReply(SceneLine("สวัสดี{p}", "sà-wàt-dii {p}", "Hello."), fits: false,
                           hint: "You already greeted. Order with ขอ ... (khǒr ...), may I have."),
            ]),
        LifeScene(
            id: "landlord", title: "Landlord", setting: "Your landlord knocks at the start of the month.", speaker: "เจ้าของห้อง",
            opener: SceneLine("เดือนนี้จ่ายค่าเช่าหรือยัง", "duean níi jàai khâa-châo rǔe yang?", "Have you paid this month's rent?"),
            replies: [
                SceneReply(SceneLine("จ่ายแล้ว{p}", "jàai láew {p}", "I've paid."), fits: true, response: thanks),
                SceneReply(SceneLine("พรุ่งนี้จ่าย{p}", "phrûng-níi jàai {p}", "I'll pay tomorrow."), fits: true,
                           response: SceneLine("โอเค", "oo-khee", "OK.")),
                SceneReply(SceneLine("ไม่จ่าย{p}", "mâi jàai {p}", "Not paying."), fits: false,
                           hint: "That refuses to pay. Use แล้ว (láew), already, or พรุ่งนี้ (phrûng-níi), tomorrow."),
            ]),
        LifeScene(
            id: "immigration", title: "Visa office", setting: "Your turn at the immigration desk.", speaker: "เจ้าหน้าที่",
            opener: SceneLine("ขอพาสปอร์ตด้วยครับ", "khǒr phâat-sà-bpàwt dûay khráp", "Your passport, please."),
            replies: [
                SceneReply(SceneLine("นี่{p}", "nîi {p}", "Here you are."), fits: true, response: thanks),
                SceneReply(SceneLine("รอสักครู่{p}", "ror sàk-khrûu {p}", "One moment, please."), fits: true,
                           response: SceneLine("ได้{p}", "dâai {p}", "Sure.")),
                SceneReply(SceneLine("ไม่มี{p}", "mâi mii {p}", "I don't have it."), fits: false,
                           hint: "That says you have no passport. Hand it over with นี่ (nîi), here."),
            ]),
        LifeScene(
            id: "market", title: "Market", setting: "A fruit stall at the morning market.", speaker: "แม่ค้า",
            opener: SceneLine("เอาอะไรคะ", "ao à-rai khá?", "What would you like?"),
            replies: [
                SceneReply(SceneLine("อันนี้เท่าไหร่{p}", "an níi thâo-rài {p}", "How much is this?"), fits: true,
                           response: SceneLine("ยี่สิบบาทค่ะ", "yîi-sìp bàat khâ", "Twenty baht.")),
                SceneReply(SceneLine("ลดได้ไหม{p}", "lót dâai mǎi {p}", "Can you lower the price?"), fits: true,
                           response: SceneLine("ได้ค่ะ", "dâai khâ", "Okay.")),
                SceneReply(SceneLine("ไม่เอา", "mâi ao", "Don't want it."), fits: false,
                           hint: "Blunt without a particle. Try ไม่เป็นไร{p} (mâi bpen rai), no thanks."),
            ]),
    ]

    public static func scene(_ id: String) -> LifeScene? { all.first { $0.id == id } }
}
