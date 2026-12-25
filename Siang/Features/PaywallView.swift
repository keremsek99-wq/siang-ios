import SwiftUI
import SiangKit

struct PaywallView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    var showsScore: Bool
    var source: FunnelEvents.PaywallSource
    var close: () -> Void

    @State private var plan: Store.Plan = .yearly
    @State private var busy = false

    private var score: Int { model.progress.placementScore ?? 0 }

    var body: some View {
        GeometryReader { geo in
            ScrollView(.vertical) {
                VStack(spacing: 0) {
                    header
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                        .padding(.bottom, 24)
                    sheet
                        .frame(maxHeight: .infinity, alignment: .top)
                }
                .frame(minHeight: geo.size.height, alignment: .top)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        // Close, Restore, the buy button and the legal links stay on screen however short the screen is.
        .safeAreaInset(edge: .top, spacing: 0) { topBar }
        .safeAreaInset(edge: .bottom, spacing: 0) { purchaseBar }
        .onAppear { Track.paywall(source) }
        .background {
            ZStack(alignment: .top) {
                Palette.night
                VStack(spacing: 0) {
                    Spacer()
                    Palette.cream.frame(height: 240)
                }
                SoundRings(color: Palette.indigoLight, center: UnitPoint(x: 0.85, y: 0.18), count: 8, step: 32, opacity: 0.14)
                    .frame(height: 360)
            }
            .ignoresSafeArea()
        }
    }

    private var topBar: some View {
        HStack {
            RoundIconButton(systemName: "xmark", size: 36, fill: Palette.nightCard, shadow: Palette.nightShadow, tint: Palette.lavender, label: "Close") { close() }
            Spacer()
            Button(tr("Restore")) { Task { await store.restore(); if store.hasAccess { close() } } }
                .font(Face.ui(14)).foregroundStyle(Palette.lavender)
                .frame(minHeight: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 4)
        .background(Palette.night.opacity(0.96).ignoresSafeArea(edges: .top))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom, spacing: 6) {
                Gecko().frame(width: 108, height: 108)
                if showsScore, model.progress.placementScore != nil {
                    VStack(spacing: 0) {
                        Text("\(score)/\(ToneIntro.pairs.count)").font(Face.display(26))
                        Text(tr("TONE EAR")).font(Face.ui(11, heavy: true)).tracking(0.4)
                            .lineLimit(2).minimumScaleFactor(0.6).multilineTextAlignment(.center)
                            .padding(.horizontal, 10)
                    }
                    .foregroundStyle(Palette.ink)
                    .frame(width: 86, height: 86)
                    .background(Circle().fill(Palette.saffron))
                    .overlay(Circle().strokeBorder(Palette.saffronLight, lineWidth: 6))
                    .background(Circle().fill(Palette.saffronShadow).offset(y: 5))
                    .padding(.bottom, 16)
                    .accessibilityLabel(tr("Tone test score %ld out of %ld", score, ToneIntro.pairs.count))
                }
            }
            Text(tr("Speak Thai people understand."))
                .font(Face.display(31))
                .foregroundStyle(Palette.cream)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var sheet: some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                benefit(tr("44 letters")) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7).fill(Palette.indigo).frame(width: 22, height: 22).rotationEffect(.degrees(-8)).offset(x: -6, y: -2)
                        RoundedRectangle(cornerRadius: 7).fill(Palette.saffron).frame(width: 22, height: 22).rotationEffect(.degrees(7)).offset(x: 6, y: 3)
                    }
                }
                benefit(tr("350+ words")) {
                    Image(systemName: "rectangle.stack.fill").font(.system(size: 26)).foregroundStyle(Palette.indigo)
                }
                benefit(tr("12 scenes")) {
                    Image(systemName: "bubble.left.and.bubble.right.fill").font(.system(size: 26)).foregroundStyle(Palette.jade)
                }
            }

            if plan == .yearly && store.trialEligible {
                timeline
            } else {
                Text(tr(plan == .lifetime ? "One payment. No renewal." : "No trial on this plan. Cancel anytime."))
                    .font(Face.ui(14)).foregroundStyle(Palette.muted)
                    .frame(height: 64)
            }

            HStack(spacing: 12) {
                planCard(.yearly, title: tr("Yearly"), price: yearlyPrice, sub: tr("per year"), badge: store.trialEligible ? tr("7 days free") : nil)
                planCard(.monthly, title: tr("Monthly"), price: monthlyPrice, sub: tr("per month"), badge: nil)
            }

            Button { plan = .lifetime } label: {
                HStack(spacing: 8) {
                    Image(systemName: plan == .lifetime ? "checkmark.circle.fill" : "circle")
                    Text(tr("Lifetime · %@ once", lifetimePrice))
                }
                .font(Face.ui(15, heavy: true))
                .foregroundStyle(plan == .lifetime ? Palette.indigo : Palette.muted)
                .frame(minHeight: 36)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(plan == .lifetime ? .isSelected : [])

        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .padding(.bottom, 12)
        .background(UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30).fill(Palette.cream).ignoresSafeArea(edges: .bottom))
    }

    private var purchaseBar: some View {
        VStack(spacing: 8) {
            Button(tr(busy ? "One moment…" : (plan == .yearly && store.trialEligible ? "Start my free week" : "Continue"))) {
                Task {
                    busy = true
                    if await store.buy(plan) { close() }
                    busy = false
                }
            }
            .buttonStyle(ChunkyStyle())
            .disabled(busy || store.products[plan] == nil)
            .padding(.bottom, 4)

            Text(disclosure)
                .font(Face.ui(12))
                .foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 16) {
                Link(tr("Terms of Use (EULA)"), destination: Legal.terms)
                Link(tr("Privacy Policy"), destination: Legal.privacy)
            }
            .font(Face.ui(13, heavy: true))
            .foregroundStyle(Palette.indigo)
            .tint(Palette.indigo)
            .underline()
            .frame(minHeight: 30)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(Palette.cream.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(Palette.creamLine).frame(height: 1) }
    }

    private var yearlyPrice: String { store.price(.yearly, fallback: "$59.99") }
    private var monthlyPrice: String { store.price(.monthly, fallback: "$12.99") }
    private var lifetimePrice: String { store.price(.lifetime, fallback: "$149.99") }

    /// What the selected plan costs, how long it runs and how it renews.
    private var disclosure: String {
        let renew = tr("Renews automatically until cancelled. Cancel anytime in Settings at least 24 hours before renewal.")
        switch plan {
        case .yearly where store.trialEligible:
            return tr("Siang Premium Yearly: 7 days free, then %@ per year.", yearlyPrice) + " " + renew
        case .yearly:
            return tr("Siang Premium Yearly: %@ per year.", yearlyPrice) + " " + renew
        case .monthly:
            return tr("Siang Premium Monthly: %@ per month.", monthlyPrice) + " " + renew
        case .lifetime:
            return tr("Siang Lifetime: %@, paid once. Not a subscription, nothing renews.", lifetimePrice)
        }
    }

    private func benefit<I: View>(_ title: String, @ViewBuilder icon: () -> I) -> some View {
        VStack(spacing: 6) {
            icon().frame(height: 40)
            Text(tr(title)).font(Face.ui(13, heavy: true)).foregroundStyle(Palette.ink)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .slab(radius: 18)
    }

    private var timeline: some View {
        HStack(alignment: .top, spacing: 0) {
            step(tr("Today"), tr("All unlocked"), state: 2)
            step(tr("Day 5"), tr("We remind you"), state: 1)
            step(tr("Day 7"), tr("Trial ends"), state: 0)
        }
        .background(alignment: .top) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.creamShadow).frame(height: 4)
                    Capsule().fill(Palette.indigo).frame(width: g.size.width / 2, height: 4)
                }
                .padding(.horizontal, g.size.width / 6)
                .offset(y: 11)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func step(_ title: String, _ sub: String, state: Int) -> some View {
        VStack(spacing: 4) {
            ZStack {
                Circle().fill(state == 2 ? Palette.indigo : .white).frame(width: 26, height: 26)
                Circle().strokeBorder(state == 0 ? Palette.creamShadow : Palette.indigo, lineWidth: 3).frame(width: 26, height: 26)
                if state == 2 { Image(systemName: "checkmark").font(.system(size: 11, weight: .black)).foregroundStyle(.white) }
                if state == 1 { Image(systemName: "bell.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(Palette.indigo) }
            }
            Text(tr(title)).font(Face.ui(13, heavy: true)).foregroundStyle(Palette.ink)
            Text(tr(sub)).font(Face.ui(12)).foregroundStyle(Palette.muted)
        }
        .frame(maxWidth: .infinity)
    }

    private func planCard(_ p: Store.Plan, title: String, price: String, sub: String, badge: String?) -> some View {
        let on = plan == p
        return Button { plan = p } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(tr(title)).font(Face.ui(14, heavy: true)).foregroundStyle(Palette.muted)
                Text(price).font(Face.display(24)).foregroundStyle(Palette.ink)
                Text(p == .yearly ? "\(sub) · \(perMonth)" : sub).font(Face.ui(12)).foregroundStyle(Palette.muted)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14).padding(.top, 16).padding(.bottom, 14)
            .slab(on ? Palette.indigoTint : Palette.card, shadow: on ? Palette.indigo : Palette.creamShadow, radius: 20, border: on ? Palette.indigo : nil)
            .overlay(alignment: .topTrailing) {
                if let badge {
                    Text(tr(badge)).font(Face.ui(12, heavy: true)).foregroundStyle(Palette.ink)
                        .padding(.horizontal, 9).padding(.vertical, 3)
                        .background(Capsule().fill(Palette.coral))
                        .offset(x: -12, y: -12)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var perMonth: String {
        guard let p = store.products[.yearly] else { return tr("%@/mo", "$5.00") }
        let monthly = p.price / 12
        return tr("%@/mo", monthly.formatted(p.priceFormatStyle))
    }
}

enum Legal {
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let privacy = URL(string: "https://keremsek99-wq.github.io/siang-ios/privacy")!
}
