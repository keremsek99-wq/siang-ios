import XCTest
@testable import SiangKit

final class AudioKeyTests: XCTestCase {
    func testKeysMatchThePythonScript() {
        XCTAssertEqual(AudioKey.key("สวัสดี"), "th_3e0dcf56d00e781a")
        XCTAssertEqual(AudioKey.key("ก ไก่"), "th_3a883c0a53242349")
        XCTAssertEqual(AudioKey.key(" สวัสดี "), AudioKey.key("สวัสดี"))
    }

    func testPreferredSpeakerThenTheOther() {
        let k = AudioKey.key("ได้ค่ะ")
        let both: Set = [k + "_f", k + "_m"]
        XCTAssertEqual(AudioKey.recording(for: "ได้ค่ะ", preferMale: true, exists: both.contains), k + "_m")
        XCTAssertEqual(AudioKey.recording(for: "ได้ค่ะ", preferMale: false, exists: both.contains), k + "_f")
        XCTAssertEqual(AudioKey.recording(for: "ได้ค่ะ", preferMale: true, exists: { $0 == k + "_f" }), k + "_f")
        XCTAssertNil(AudioKey.recording(for: "ได้ค่ะ", preferMale: false, exists: { _ in false }))
    }

    /// Every row of the recording script is named by the same key the app looks up,
    /// and the letters are read the way the lesson speaks them.
    func testRecordingScriptFileNames() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let url = root.appendingPathComponent("store/recording/script.csv")
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            throw XCTSkip("store/recording/script.csv is not in this checkout")
        }
        let rows = CSV.parse(text)
        let header = try XCTUnwrap(rows.first)
        let file = try XCTUnwrap(header.firstIndex(of: "file"))
        let thai = try XCTUnwrap(header.firstIndex(of: "thai"))
        let speaker = try XCTUnwrap(header.firstIndex(of: "speaker"))
        let body = rows.dropFirst().filter { $0.count == header.count }
        XCTAssertEqual(body.count, rows.count - 1, "malformed rows")
        XCTAssertGreaterThan(body.count, 400)
        for row in body {
            let suffix = row[speaker] == "male" ? "_m" : "_f"
            XCTAssertEqual(row[file], AudioKey.key(row[thai]) + suffix + ".m4a", row[thai])
        }
        let spoken = Set(body.map { $0[thai] })
        for c in ThaiScript.consonants {
            XCTAssertTrue(spoken.contains("\(c.letter) \(c.keyWord)"), c.letter)
        }
    }
}

/// Just enough CSV for the recording script: commas, quoted fields, doubled quotes.
private enum CSV {
    static func parse(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var quoted = false
        var chars = Array(text.unicodeScalars)[...]
        while let c = chars.popFirst() {
            if quoted {
                if c == "\"" {
                    if chars.first == "\"" { field.unicodeScalars.append(c); chars.removeFirst() } else { quoted = false }
                } else {
                    field.unicodeScalars.append(c)
                }
            } else if c == "\"" {
                quoted = true
            } else if c == "," {
                row.append(field); field = ""
            } else if c == "\n" || c == "\r" {
                if c == "\r", chars.first == "\n" { chars.removeFirst() }
                row.append(field); field = ""
                rows.append(row); row = []
            } else {
                field.unicodeScalars.append(c)
            }
        }
        if !field.isEmpty || !row.isEmpty { row.append(field); rows.append(row) }
        return rows
    }
}
