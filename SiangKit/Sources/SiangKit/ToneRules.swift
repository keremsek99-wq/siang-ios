import Foundation

/// The facts about a syllable that decide its tone.
public struct SyllableShape: Hashable, Codable, Sendable {
    /// The effective class: a leading ห or อ makes a low sonorant act as high or mid.
    public let cls: ConsonantClass
    /// Live: ends in a long vowel or a sonorant (m, n, ng, y, w). Dead: short vowel or a stop (k, t, p).
    public let live: Bool
    public let longVowel: Bool
    public let mark: ToneMark

    public init(_ cls: ConsonantClass, live: Bool, long: Bool, mark: ToneMark = .none) {
        self.cls = cls
        self.live = live
        self.longVowel = long
        self.mark = mark
    }
}

public enum ToneRules {
    /// The standard tone rules of Central Thai.
    public static func tone(of s: SyllableShape) -> Tone {
        switch s.mark {
        case .maiEk:
            return s.cls == .low ? .falling : .low
        case .maiTho:
            return s.cls == .low ? .high : .falling
        case .maiTri:
            return .high
        case .maiChattawa:
            return .rising
        case .none:
            if s.live {
                return s.cls == .high ? .rising : .mid
            }
            switch s.cls {
            case .mid, .high:
                return .low
            case .low:
                return s.longVowel ? .falling : .high
            }
        }
    }

    /// A one-line reason a learner can read, e.g. "High class, live, no mark → rising".
    public static func explain(_ s: SyllableShape) -> String {
        let cls: String
        switch s.cls {
        case .mid: cls = "Middle class"
        case .high: cls = "High class"
        case .low: cls = "Low class"
        }
        let body: String
        switch s.mark {
        case .none:
            if s.live { body = "live, no mark" }
            else { body = s.cls == .low ? (s.longVowel ? "dead, long vowel" : "dead, short vowel") : "dead, no mark" }
        case .maiEk: body = "mái èek"
        case .maiTho: body = "mái thoo"
        case .maiTri: body = "mái dtrii"
        case .maiChattawa: body = "mái jàt-dtà-waa"
        }
        // Class, syllable and tone names are looked up in the app language; tone mark names stay romanized.
        let name = tone(of: s).title
        return "\(tr(cls)), \(tr(body)) → \(L10n.language == "de" ? name : name.lowercased())"
    }
}
