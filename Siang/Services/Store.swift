import StoreKit
import SiangKit
import SwiftUI
import UserNotifications

/// Subscriptions with StoreKit 2, no server. Yearly carries the free week as an introductory offer
/// set up in App Store Connect.
@MainActor
final class Store: ObservableObject {
    enum Plan: String, CaseIterable {
        case yearly = "com.keremsekerci.siang.yearly"
        case monthly = "com.keremsekerci.siang.monthly"
        case lifetime = "com.keremsekerci.siang.lifetime"
    }

    enum Phase: Equatable {
        case loading, ready, unavailable, purchasing, pending
        case failed(String)
    }

    @Published private(set) var products: [Plan: Product] = [:]
    @Published private(set) var hasAccess = false
    @Published private(set) var activePlan: Plan?
    @Published private(set) var renewal: Date?
    @Published private(set) var trialEligible = true
    @Published private(set) var phase: Phase = .loading

    private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let t) = update {
                    await t.finish()
                    await self?.refresh()
                }
            }
        }
        Task { await load() }
    }

    func load() async {
        await refresh()
        do {
            let found = try await Product.products(for: Plan.allCases.map(\.rawValue))
            var map: [Plan: Product] = [:]
            for p in found { if let plan = Plan(rawValue: p.id) { map[plan] = p } }
            products = map
            if let yearly = map[.yearly], let sub = yearly.subscription {
                trialEligible = await sub.isEligibleForIntroOffer
            }
            phase = map.isEmpty ? .unavailable : .ready
        } catch {
            phase = .unavailable
        }
    }

    func refresh() async {
        var access = false
        var plan: Plan?
        var renews: Date?
        for await entitlement in Transaction.currentEntitlements {
            guard case .verified(let t) = entitlement, t.revocationDate == nil, let p = Plan(rawValue: t.productID) else { continue }
            if let exp = t.expirationDate, exp < Date() { continue }
            access = true
            plan = p
            renews = t.expirationDate
        }
        hasAccess = access
        activePlan = plan
        renewal = renews
    }

    func buy(_ plan: Plan) async -> Bool {
        guard let product = products[plan], phase != .purchasing else { return false }
        let startsTrial = plan == .yearly && trialEligible
        phase = .purchasing
        Track.purchase(.tap, plan: plan)
        do {
            switch try await product.purchase() {
            case .success(let result):
                if case .verified(let t) = result {
                    await t.finish()
                    Track.purchase(startsTrial ? .trial : .success, plan: plan)
                    if startsTrial { await TrialReminder.schedule() }
                    await refresh()
                    phase = .ready
                    return true
                }
                Track.purchase(.fail, plan: plan)
                phase = .failed(tr("The purchase could not be verified."))
            case .pending:
                Track.purchase(.pending, plan: plan)
                phase = .pending
            case .userCancelled:
                Track.purchase(.cancel, plan: plan)
                phase = .ready
            @unknown default:
                phase = .ready
            }
        } catch {
            Track.purchase(.fail, plan: plan)
            phase = .failed(error.localizedDescription)
        }
        return false
    }

    func restore() async {
        Track.restore(.tapped)
        try? await AppStore.sync()
        await refresh()
        Track.restore(hasAccess ? .restored : .nothingFound)
    }

    func price(_ plan: Plan, fallback: String) -> String {
        products[plan]?.displayPrice ?? fallback
    }
}

/// The paywall promises a reminder on day 5 of the free week. This keeps that promise with one local notification.
enum TrialReminder {
    static let id = "siang.trial.day5"

    static func schedule(from start: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
        let content = UNMutableNotificationContent()
        content.title = tr("Your free week ends in 2 days")
        content.body = tr("Siang Premium starts on day 7. To cancel, open Settings, tap your name, then Subscriptions.")
        content.sound = .default
        let seconds = start.addingTimeInterval(5 * 24 * 60 * 60).timeIntervalSinceNow
        guard seconds > 60 else { return }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        center.removePendingNotificationRequests(withIdentifiers: [id])
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
