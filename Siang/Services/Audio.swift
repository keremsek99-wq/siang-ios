import AVFoundation
import SiangKit
import SwiftUI

enum AudioSessionHelper {
    static func activate(record: Bool = false) {
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(record ? .playAndRecord : .playback, mode: .default, options: record ? [.defaultToSpeaker] : [])
        try? s.setActive(true)
    }
}

/// Plain sample helpers, safe to call from audio threads.
enum PCM {
    static func floats(_ buffer: AVAudioPCMBuffer) -> [Float] {
        let n = Int(buffer.frameLength)
        guard n > 0 else { return [] }
        if let data = buffer.floatChannelData {
            return Array(UnsafeBufferPointer(start: data[0], count: n))
        }
        if let data = buffer.int16ChannelData {
            return UnsafeBufferPointer(start: data[0], count: n).map { Float($0) / 32768 }
        }
        if let data = buffer.int32ChannelData {
            return UnsafeBufferPointer(start: data[0], count: n).map { Float($0) / 2_147_483_648 }
        }
        return []
    }
}

/// The model voice. Plays a native recording when one is bundled for the line (Siang/Voice, named by
/// AudioKey), otherwise uses the Thai voices installed on the device; drills rotate through them
/// so the learner hears more than one speaker.
@MainActor
final class Speech: NSObject, ObservableObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    @Published private(set) var speaking = false
    @Published var slow = UserDefaults.standard.bool(forKey: "slowSpeech") {
        didSet { UserDefaults.standard.set(slow, forKey: "slowSpeech") }
    }

    private let synth = AVSpeechSynthesizer()
    private var renderer: AVSpeechSynthesizer?
    private var player: AVAudioPlayer?

    /// Bundled recordings by file name, without the extension.
    private static let recordings: [String: URL] = {
        var map: [String: URL] = [:]
        for url in Bundle.main.urls(forResourcesWithExtension: "m4a", subdirectory: nil) ?? [] {
            map[url.deletingPathExtension().lastPathComponent] = url
        }
        return map
    }()

    /// The native recording for a line, if one ships. Odd speaker numbers prefer the male speaker.
    static func recording(_ text: String, speaker: Int) -> URL? {
        guard !recordings.isEmpty,
              let name = AudioKey.recording(for: text, preferMale: speaker % 2 == 1, exists: { recordings[$0] != nil })
        else { return nil }
        return recordings[name]
    }

    override init() {
        super.init()
        synth.delegate = self
    }

    static var thaiVoices: [AVSpeechSynthesisVoice] {
        let all = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "th-TH" }
        return all.sorted { $0.quality.rawValue > $1.quality.rawValue }
    }

    static var speakerCount: Int { max(1, thaiVoices.count) }

    private func utterance(_ text: String, speaker: Int) -> AVSpeechUtterance {
        let u = AVSpeechUtterance(string: text)
        let voices = Self.thaiVoices
        u.voice = voices.isEmpty ? AVSpeechSynthesisVoice(language: "th-TH") : voices[speaker % voices.count]
        u.rate = AVSpeechUtteranceDefaultSpeechRate * (slow ? 0.65 : 0.85)
        return u
    }

    func speak(_ text: String, speaker: Int = 0) {
        AudioSessionHelper.activate()
        synth.stopSpeaking(at: .immediate)
        player?.stop()
        player = nil
        if let url = Self.recording(text, speaker: speaker), let p = try? AVAudioPlayer(contentsOf: url) {
            p.enableRate = true
            p.rate = slow ? 0.75 : 1
            p.delegate = self
            player = p
            speaking = p.play()
            return
        }
        synth.speak(utterance(text, speaker: speaker))
    }

    /// Renders the model voice to samples so Tone Mirror can trace its pitch.
    func render(_ text: String) async -> (samples: [Float], rate: Double) {
        if let url = Self.recording(text, speaker: 0), let decoded = Self.decode(url) {
            return decoded
        }
        let u = utterance(text, speaker: 0)
        let r = AVSpeechSynthesizer()
        renderer = r
        return await withCheckedContinuation { cont in
            var samples: [Float] = []
            var rate: Double = 22050
            var finished = false
            r.write(u) { buffer in
                guard !finished else { return }
                guard let pcm = buffer as? AVAudioPCMBuffer, pcm.frameLength > 0 else {
                    finished = true
                    cont.resume(returning: (samples, rate))
                    return
                }
                rate = pcm.format.sampleRate
                samples.append(contentsOf: PCM.floats(pcm))
            }
        }
    }

    private static func decode(_ url: URL) -> (samples: [Float], rate: Double)? {
        guard let file = try? AVAudioFile(forReading: url),
              file.length > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil
        else { return nil }
        let samples = PCM.floats(buffer)
        return samples.isEmpty ? nil : (samples, file.processingFormat.sampleRate)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.speaking = false }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        Task { @MainActor in self.speaking = false }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        Task { @MainActor in self.speaking = true }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.speaking = false }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.speaking = false }
    }
}

/// Collects microphone samples from the audio thread.
final class SampleSink: @unchecked Sendable {
    private let lock = NSLock()
    private var samples: [Float] = []

    func append(_ s: [Float]) {
        lock.lock(); samples.append(contentsOf: s); lock.unlock()
    }

    func take() -> [Float] {
        lock.lock(); defer { samples.removeAll(); lock.unlock() }
        return samples
    }
}

/// Hold-to-record for Tone Mirror. Takes stay in the app's temporary folder.
@MainActor
final class Recorder: ObservableObject {
    @Published private(set) var recording = false
    @Published private(set) var hasTake = false

    private let engine = AVAudioEngine()
    private let sink = SampleSink()
    private var rate: Double = 48000
    private var player: AVAudioPlayer?
    private let takeURL = FileManager.default.temporaryDirectory.appendingPathComponent("siang-take.caf")

    func permission() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    func start() {
        guard !recording else { return }
        AudioSessionHelper.activate(record: true)
        _ = sink.take()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        rate = format.sampleRate
        input.removeTap(onBus: 0)
        let sink = self.sink
        input.installTap(onBus: 0, bufferSize: 2048, format: format) { buffer, _ in
            sink.append(PCM.floats(buffer))
        }
        engine.prepare()
        do {
            try engine.start()
            recording = true
        } catch {
            input.removeTap(onBus: 0)
        }
    }

    func stop() -> (samples: [Float], rate: Double) {
        guard recording else { return ([], rate) }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        recording = false
        let samples = sink.take()
        save(samples)
        return (samples, rate)
    }

    func playTake() {
        guard hasTake else { return }
        AudioSessionHelper.activate()
        player = try? AVAudioPlayer(contentsOf: takeURL)
        player?.play()
    }

    private func save(_ samples: [Float]) {
        guard !samples.isEmpty,
              let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData else { return }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { src in
            channel[0].update(from: src.baseAddress!, count: samples.count)
        }
        try? FileManager.default.removeItem(at: takeURL)
        do {
            let file = try AVAudioFile(forWriting: takeURL, settings: format.settings)
            try file.write(from: buffer)
            hasTake = true
        } catch {
            hasTake = false
        }
    }
}

/// Pitch tracking with the YIN method, returned as semitones around the speaker's median pitch.
enum PitchTrace {
    static func contour(_ x: [Float], rate: Double) -> [Double] {
        guard rate > 0, x.count > 4096 else { return [] }
        let factor = max(1, Int(rate / 16000))
        var y: [Float] = []
        y.reserveCapacity(x.count / factor + 1)
        var i = 0
        while i + factor <= x.count {
            var s: Float = 0
            for j in 0..<factor { s += x[i + j] }
            y.append(s / Float(factor))
            i += factor
        }
        let sr = rate / Double(factor)
        let frame = 1024, hop = 256
        let minLag = max(2, Int(sr / 420)), maxLag = Int(sr / 70)
        guard y.count > frame + maxLag + hop else { return [] }

        var starts: [Int] = []
        var energy: [Float] = []
        var s = 0
        while s + frame + maxLag < y.count {
            var e: Float = 0
            for k in 0..<frame { e += y[s + k] * y[s + k] }
            energy.append((e / Float(frame)).squareRoot())
            starts.append(s)
            s += hop
        }
        let loud = (energy.max() ?? 0) * 0.15
        var hz: [Double?] = []
        var d = [Float](repeating: 0, count: maxLag + 1)
        var cm = [Float](repeating: 1, count: maxLag + 1)
        for (n, start) in starts.enumerated() {
            guard energy[n] >= loud else { hz.append(nil); continue }
            for tau in 1...maxLag {
                var sum: Float = 0
                for k in 0..<frame {
                    let diff = y[start + k] - y[start + k + tau]
                    sum += diff * diff
                }
                d[tau] = sum
            }
            var running: Float = 0
            for tau in 1...maxLag {
                running += d[tau]
                cm[tau] = running > 0 ? d[tau] * Float(tau) / running : 1
            }
            var lag = -1
            var tau = minLag
            while tau <= maxLag {
                if cm[tau] < 0.15 {
                    var t = tau
                    while t + 1 <= maxLag && cm[t + 1] < cm[t] { t += 1 }
                    lag = t
                    break
                }
                tau += 1
            }
            hz.append(lag > 0 ? sr / Double(lag) : nil)
        }
        // Keep the voiced stretch from first to last voiced frame.
        guard let first = hz.firstIndex(where: { $0 != nil }), let last = hz.lastIndex(where: { $0 != nil }) else { return [] }
        let core = Array(hz[first...last])
        let voiced = core.compactMap { $0 }.sorted()
        let median = voiced[voiced.count / 2]
        // Fill gaps with the previous value, convert to semitones, then smooth.
        var semis: [Double] = []
        var prev = 0.0
        for v in core {
            if let v { prev = 12 * log2(v / median) }
            semis.append(prev)
        }
        return smooth(semis)
    }

    private static func smooth(_ v: [Double]) -> [Double] {
        guard v.count > 4 else { return v }
        return v.indices.map { i in
            let lo = max(0, i - 2), hi = min(v.count - 1, i + 2)
            let window = v[lo...hi].sorted()
            return window[window.count / 2]
        }
    }
}
