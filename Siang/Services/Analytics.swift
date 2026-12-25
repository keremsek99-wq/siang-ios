import Foundation
import SiangKit

/// Anonymous aggregate counts (1.2), sent to our own worker (funnel-worker/ in this repo,
/// deployed as siang-funnel) instead of an analytics company.
///
/// A count is an event name, a level or a short detail, and a coarse context: app version,
/// region, the app's language, App Store / TestFlight / debug, and the UTC day. No user or device id,
/// no advertising id, nothing typed or recorded. The allow-list is funnel-worker/events.json.
/// Off when no endpoint is configured and under unit tests. Debug builds (and so the CI screenshot
/// runs) send only with the `siang.funnel.debug` default set, and are marked env=debug.
@MainActor
enum Analytics {
    private(set) static var isOn = false
    private static var sender: FunnelSender?
    /// Tests watch what would be counted, even with sending off.
    static var observer: ((FunnelEvent) -> Void)?

    /// hadProgress: the learner was already set up before this version, so the install is older than the counts.
    static func start(hadProgress: Bool) {
        guard !isOn, !runningTests, sendingAllowed, let endpoint else { return }
        sender = FunnelSender(endpoint: endpoint)
        isOn = true
        sender?.noteOpen(context: context(), hadProgress: hadProgress)
    }

    /// Back in front: one open per UTC day, and leftovers go out.
    static func becameActive(hadProgress: Bool) {
        sender?.noteOpen(context: context(), hadProgress: hadProgress)
    }

    static func wentToBackground() {
        sender?.flush()
    }

    static func count(_ event: FunnelEvent) {
        observer?(event)
        guard isOn else { return }
        sender?.add(event, context: context())
    }

    /// The endpoint from Info.plist (SiangFunnelEndpoint); nil when empty or not https. Clear it to stop sending.
    nonisolated static var endpoint: URL? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "SiangFunnelEndpoint") as? String else { return nil }
        let text = raw.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty, !text.hasPrefix("$("), let url = URL(string: text), url.scheme == "https" else { return nil }
        return url
    }

    private static var sendingAllowed: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "siang.funnel.debug")
        #else
        return true
        #endif
    }

    private static var runningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    static func context(now: Date = Date()) -> FunnelContext {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        #if DEBUG
        let env = "debug"
        #else
        // TestFlight installs carry a sandbox receipt; App Store installs do not.
        let env = Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" ? "testflight" : "appstore"
        #endif
        return FunnelContext(version: version, region: FunnelBook.region(Locale.current.region?.identifier),
                             lang: FunnelBook.language(L10n.language), env: env,
                             day: FunnelBook.utcDay(now))
    }
}

/// Every count the app makes. The events themselves are built in SiangKit (FunnelEvents),
/// where the unit tests check each one against the worker's allow-list.
@MainActor
enum Track {
    static func onboarding(_ step: FunnelEvents.OnboardingStep) {
        Analytics.count(FunnelEvents.onboarding(step))
    }

    static func placement(score: Int) {
        Analytics.count(FunnelEvents.placement(score: score))
    }

    static func paywall(_ source: FunnelEvents.PaywallSource) {
        Analytics.count(FunnelEvents.paywallShown(source))
    }

    static func purchase(_ step: FunnelEvents.PurchaseStep, plan: Store.Plan) {
        Analytics.count(FunnelEvents.purchase(step, plan: plan.name))
    }

    static func restore(_ result: FunnelEvents.RestoreResult) {
        Analytics.count(FunnelEvents.restore(result))
    }

    static func lessonDone(_ id: Int) {
        Analytics.count(FunnelEvents.lessonDone(id))
    }

    static func practice(_ step: AppModel.DailyStep) {
        guard let step = FunnelEvents.PracticeStep(rawValue: step.rawValue) else { return }
        Analytics.count(FunnelEvents.practice(step))
    }

    static func sceneDone(_ id: String) {
        Analytics.count(FunnelEvents.sceneDone(id))
    }

    static func deckOpened(_ id: String) {
        Analytics.count(FunnelEvents.deckOpened(id))
    }

    static func priceRound(_ level: PriceDrill.Level) {
        Analytics.count(FunnelEvents.priceRound(level))
    }

    static func mirrorTry() {
        Analytics.count(FunnelEvents.mirrorTry())
    }

    static func reminder(_ choice: FunnelEvents.ReminderChoice) {
        Analytics.count(FunnelEvents.reminder(choice))
    }

    static func ratingPrompt() {
        Analytics.count(FunnelEvents.ratingPrompt())
    }
}

extension Store.Plan {
    /// The short name the counts use: yearly, monthly, lifetime.
    var name: String {
        switch self {
        case .yearly: return "yearly"
        case .monthly: return "monthly"
        case .lifetime: return "lifetime"
        }
    }
}

/// Sends the book to the worker: on launch, when it fills up, and when the app goes to the background.
@MainActor
final class FunnelSender {
    enum Outcome { case accepted, rejected, retry }

    static let defaultsKey = "siang.funnel.v1"

    private let endpoint: URL
    private let defaults: UserDefaults
    private(set) var book: FunnelBook
    private var sending = false

    init(endpoint: URL, defaults: UserDefaults = .standard) {
        self.endpoint = endpoint
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.defaultsKey),
           let state = try? JSONDecoder().decode(FunnelState.self, from: data) {
            book = FunnelBook(state: state)
        } else {
            book = FunnelBook()
        }
    }

    func add(_ event: FunnelEvent, context: FunnelContext) {
        guard book.add(event, context: context) else { return }
        save()
        if book.pendingKeys >= FunnelBook.batchSize { flush() }
    }

    func noteOpen(context: FunnelContext, hadProgress: Bool) {
        book.noteOpen(context: context, hadProgress: hadProgress)
        save()
        flush()
    }

    func flush() {
        guard !sending, book.pendingKeys > 0 else { return }
        sending = true
        Task { await drain() }
    }

    private func drain() async {
        defer { sending = false }
        for _ in 0..<10 {
            let batch = book.nextBatch()
            guard !batch.isEmpty, let body = FunnelBook.body(batch: batch) else { return }
            switch await send(body) {
            case .accepted, .rejected:
                // A refused body never succeeds; dropping it keeps one bad count from blocking the rest.
                book.settle(batch)
                save()
            case .retry:
                return
            }
        }
    }

    private func send(_ body: Data) async -> Outcome {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        request.timeoutInterval = 15
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { return .retry }
            if (200..<300).contains(http.statusCode) { return .accepted }
            if http.statusCode == 429 || (500..<600).contains(http.statusCode) { return .retry }
            return .rejected
        } catch {
            return .retry
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(book.state) {
            defaults.set(data, forKey: Self.defaultsKey)
        }
    }
}
