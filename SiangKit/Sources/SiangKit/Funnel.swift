import Foundation

// Anonymous aggregate counts (from 1.2), the studio's funnel design (as in Purl and Kartuli).
// A count is an event name, a level or a short detail, and a coarse context: app version, region,
// language, App Store / TestFlight / debug, and the UTC day. No user or device id, no advertising id,
// nothing typed. The allow-list is funnel-worker/events.json; FunnelTests checks every count below against it.

/// One count: an event name, a level (0 when unused) and a detail ("" when unused).
public struct FunnelEvent: Equatable, Sendable {
    public var name: String
    public var level: Int
    public var detail: String
    public var n: Int
    /// Counted once per install (people, not times), under this key.
    public var onceKey: String?

    public init(name: String, level: Int = 0, detail: String = "", n: Int = 1, onceKey: String? = nil) {
        self.name = name
        self.level = level
        self.detail = detail
        self.n = n
        self.onceKey = onceKey
    }
}

/// The coarse context a count is filed under. Never an identifier.
public struct FunnelContext: Equatable, Sendable {
    public var version: String
    public var region: String
    public var lang: String
    public var env: String
    public var day: String

    public init(version: String, region: String, lang: String, env: String, day: String) {
        self.version = version
        self.region = region
        self.lang = lang
        self.env = env
        self.day = day
    }
}

/// A bucket waiting to be sent: what was counted and the context it was counted in.
public struct FunnelKey: Codable, Hashable, Sendable {
    public var name: String
    public var level: Int
    public var detail: String
    public var version: String
    public var region: String
    public var lang: String
    public var env: String
    public var day: String
}

/// What stays on the phone between sends: counts not yet sent, which once-per-install
/// counts this install has made, and the first day this install counted anything.
public struct FunnelState: Codable, Equatable, Sendable {
    public var pending: [FunnelKey: Int] = [:]
    public var once: Set<String> = []
    /// "yyyy-MM-dd", or `FunnelBook.unknownInstall` for learners who had progress before 1.2.
    public var installDay: String?
    public var lastOpenDay: String?

    public init() {}
}

/// The queue's rules, without the network or the disk, so they can be tested.
public struct FunnelBook: Equatable, Sendable {
    public static let app = "siang"
    public static let unknownInstall = "before-1.2"
    /// Distinct buckets kept while offline; the oldest days go first beyond this.
    public static let maxKeys = 400
    public static let batchSize = 20

    public private(set) var state: FunnelState

    public init(state: FunnelState = FunnelState()) {
        self.state = state
    }

    public var pendingKeys: Int { state.pending.count }

    /// Adds a count. A once-per-install count already made is ignored. Returns whether it was added.
    @discardableResult
    public mutating func add(_ event: FunnelEvent, context: FunnelContext) -> Bool {
        if let once = event.onceKey {
            guard !state.once.contains(once) else { return false }
            state.once.insert(once)
        }
        let key = FunnelKey(name: event.name, level: event.level, detail: event.detail,
                            version: context.version, region: context.region, lang: context.lang,
                            env: context.env, day: context.day)
        state.pending[key, default: 0] += max(1, event.n)
        trim()
        return true
    }

    /// The app came to the front: a first launch for a new install, and one open per UTC day,
    /// filed by how many days ago this install first counted (d0, d1 ... d7, d14, d30).
    /// `hadProgress`: the learner already had progress, so this install is older than the counts.
    public mutating func noteOpen(context: FunnelContext, hadProgress: Bool) {
        if state.installDay == nil {
            if hadProgress {
                state.installDay = Self.unknownInstall
            } else {
                state.installDay = context.day
                add(FunnelEvent(name: "first_launch", onceKey: "first_launch"), context: context)
            }
        }
        guard state.lastOpenDay != context.day else { return }
        state.lastOpenDay = context.day
        let bucket: String
        if let installDay = state.installDay, let days = Self.days(from: installDay, to: context.day) {
            bucket = Self.sinceInstall(days)
        } else {
            bucket = "upgrade"
        }
        add(FunnelEvent(name: "app_open", detail: bucket), context: context)
    }

    /// Up to `batchSize` buckets, oldest day first.
    public func nextBatch() -> [(key: FunnelKey, n: Int)] {
        state.pending
            .sorted { ($0.key.day, $0.key.name, $0.key.level, $0.key.detail) < ($1.key.day, $1.key.name, $1.key.level, $1.key.detail) }
            .prefix(Self.batchSize)
            .map { (key: $0.key, n: $0.value) }
    }

    /// The server took (or refused for good) these counts. Anything added meanwhile stays.
    public mutating func settle(_ batch: [(key: FunnelKey, n: Int)]) {
        for item in batch {
            let left = (state.pending[item.key] ?? 0) - item.n
            state.pending[item.key] = left > 0 ? left : nil
        }
    }

    private mutating func trim() {
        guard state.pending.count > Self.maxKeys else { return }
        let drop = state.pending.keys.sorted { $0.day < $1.day }.prefix(state.pending.count - Self.maxKeys)
        for key in drop { state.pending[key] = nil }
    }

    // MARK: Dimensions

    public static func sinceInstall(_ days: Int) -> String {
        switch days {
        case ..<0: return "d0"
        case 0...7: return "d\(days)"
        case 8...13: return "d8-13"
        case 14: return "d14"
        case 15...29: return "d15-29"
        case 30: return "d30"
        default: return "d31plus"
        }
    }

    /// An id-like detail: lower-case letters, digits and . _ - (anything else becomes "_"),
    /// starting with a letter, at most 24 characters.
    public static func clean(_ value: String) -> String {
        tidy(value, allowed: "abcdefghijklmnopqrstuvwxyz0123456789._-")
    }

    /// "step:plan": the first part letters, digits and _; the second may also hold dots.
    public static func pair(_ first: String, _ second: String) -> String {
        "\(tidy(first, allowed: "abcdefghijklmnopqrstuvwxyz0123456789_")):\(tidy(second, allowed: "abcdefghijklmnopqrstuvwxyz0123456789_."))"
    }

    private static func tidy(_ value: String, allowed: String) -> String {
        let set = Set(allowed)
        let mapped = String(value.lowercased().map { set.contains($0) ? $0 : "_" })
        let text = mapped.first.map { $0 >= "a" && $0 <= "z" } == true ? mapped : "x" + mapped
        return String(text.prefix(24))
    }

    /// Two capital letters, or ZZ.
    public static func region(_ code: String?) -> String {
        guard let code, code.count == 2, code.allSatisfy({ $0.isASCII && $0.isUppercase }) else { return "ZZ" }
        return code
    }

    /// The UI language's first subtag ("zh-Hans" → "zh"), or "und".
    public static func language(_ code: String?) -> String {
        let first = (code ?? "").split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map { String($0).lowercased() } ?? ""
        guard (2...3).contains(first.count), first.allSatisfy({ $0.isASCII && $0.isLowercase }) else { return "und" }
        return first
    }

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    public static func utcDay(_ date: Date) -> String {
        dayFormatter.string(from: date)
    }

    public static func days(from start: String, to end: String) -> Int? {
        guard let a = dayFormatter.date(from: start), let b = dayFormatter.date(from: end) else { return nil }
        return Int((b.timeIntervalSince(a) / 86_400).rounded())
    }

    /// The JSON body the worker takes.
    public static func body(batch: [(key: FunnelKey, n: Int)]) -> Data? {
        let events: [[String: Any]] = batch.map { item in
            var event: [String: Any] = [
                "name": item.key.name, "version": item.key.version, "region": item.key.region,
                "lang": item.key.lang, "env": item.key.env, "day": item.key.day, "n": item.n,
            ]
            if item.key.level != 0 { event["level"] = item.key.level }
            if !item.key.detail.isEmpty { event["detail"] = item.key.detail }
            return event
        }
        return try? JSONSerialization.data(withJSONObject: ["app": app, "events": events], options: [.sortedKeys])
    }
}

/// Every count Siang makes, in one place, so the worker's allow-list and the app stay in step.
/// The app calls these through `Track`; FunnelTests runs each one against funnel-worker/events.json.
public enum FunnelEvents {
    public enum OnboardingStep: String, CaseIterable, Sendable { case setup, tones, plans }
    public enum PaywallSource: String, CaseIterable, Sendable {
        case onboarding, today, course, words, price, tones, scenes, profile
    }
    public enum PurchaseStep: String, CaseIterable, Sendable { case tap, trial, success, pending, cancel, fail }
    public enum RestoreResult: String, CaseIterable, Sendable { case tapped, restored, nothingFound = "none" }
    public enum PracticeStep: String, CaseIterable, Sendable { case lesson, drill, review, scene }
    public enum ReminderChoice: String, CaseIterable, Sendable { case on, off, denied }

    public static func onboarding(_ step: OnboardingStep) -> FunnelEvent {
        FunnelEvent(name: "onboarding", detail: step.rawValue, onceKey: "onboarding.\(step.rawValue)")
    }

    public static func placement(score: Int) -> FunnelEvent {
        FunnelEvent(name: "placement", level: min(max(score, 0), 30), onceKey: "placement")
    }

    public static func paywallShown(_ source: PaywallSource) -> FunnelEvent {
        FunnelEvent(name: "paywall_shown", detail: source.rawValue, onceKey: "paywall.\(source.rawValue)")
    }

    /// plan: the product's short name (yearly, monthly, lifetime).
    public static func purchase(_ step: PurchaseStep, plan: String) -> FunnelEvent {
        FunnelEvent(name: "purchase", detail: FunnelBook.pair(step.rawValue, plan))
    }

    public static func restore(_ result: RestoreResult) -> FunnelEvent {
        FunnelEvent(name: "restore", detail: result.rawValue)
    }

    public static func lessonDone(_ id: Int) -> FunnelEvent {
        let lesson = min(max(id, 1), 100)
        return FunnelEvent(name: "lesson_done", level: lesson, onceKey: "lesson.\(lesson)")
    }

    public static func practice(_ step: PracticeStep) -> FunnelEvent {
        FunnelEvent(name: "practice", detail: step.rawValue)
    }

    public static func sceneDone(_ id: String) -> FunnelEvent {
        let scene = FunnelBook.clean(id)
        return FunnelEvent(name: "scene_done", detail: scene, onceKey: "scene.\(scene)")
    }

    public static func deckOpened(_ id: String) -> FunnelEvent {
        let deck = FunnelBook.clean(id)
        return FunnelEvent(name: "deck_open", detail: deck, onceKey: "deck.\(deck)")
    }

    public static func priceRound(_ level: PriceDrill.Level) -> FunnelEvent {
        let name: String
        switch level {
        case .ones: name = "ones"
        case .tens: name = "tens"
        case .hundreds: name = "hundreds"
        case .thousands: name = "thousands"
        }
        return FunnelEvent(name: "price_round", detail: name)
    }

    public static func mirrorTry() -> FunnelEvent { FunnelEvent(name: "mirror_try") }

    public static func reminder(_ choice: ReminderChoice) -> FunnelEvent {
        FunnelEvent(name: "reminder", detail: choice.rawValue)
    }

    public static func ratingPrompt() -> FunnelEvent { FunnelEvent(name: "rating_prompt") }
}
