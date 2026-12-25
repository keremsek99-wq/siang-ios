import Foundation

/// File names of the native recordings. Must match scripts/recording_script.py:
/// "th_" + FNV-1a 64-bit of the NFC UTF-8 text, then "_f" (female) or "_m" (male).
/// A line without a bundled recording is spoken by the device voice, so recordings can ship in batches.
public enum AudioKey {
    public static func key(_ text: String) -> String {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in text.trimmingCharacters(in: .whitespacesAndNewlines).precomposedStringWithCanonicalMapping.utf8 {
            h ^= UInt64(byte)
            h = h &* 0x0000_0100_0000_01b3
        }
        let hex = String(h, radix: 16)
        return "th_" + String(repeating: "0", count: 16 - hex.count) + hex
    }

    /// The recording to play for a line: the preferred speaker first, then the other one.
    /// Each line is recorded once, by the speaker whose particle it carries, so the fallback is the usual case.
    public static func recording(for text: String, preferMale: Bool, exists: (String) -> Bool) -> String? {
        let k = key(text)
        let order = preferMale ? ["_m", "_f"] : ["_f", "_m"]
        return order.map { k + $0 }.first(where: exists)
    }
}
