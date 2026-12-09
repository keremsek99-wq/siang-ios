import SwiftUI
import SiangKit

struct PaywallView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    var showsScore: Bool
    var close: () -> Void

    @State private var plan: Store.Plan = .yearly
    @State private var busy = false

    private var score: Int { model.progress.placementScore ?? 0 }

    var body: some View {
        ZStack(alignment: .top) {
            Palette.night.ignoresSafeArea()
            SoundRings(color: Palette.indigoLight, center: UnitPoint(x: 0.85, y: 0.18), count: 8, step: 32, opacity: 0.14)
                .frame(height: 360)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    RoundIconButton(systemName: "xmark", size: 36, fill: Palette.nightCard, shadow: Palette.nightShadow, tint: Palette.lavender, label: "Close") { close() }
                    Spacer()
                    Button("Restore") { Task { await store.restore(); if store.hasAccess { close() } } }
                        .font(Face.ui(14)).foregroundStyle(Palette.lavender)
                }
                HStack(alignment: .bottom, spacing: 6) {
                    Gecko().frame(width: 108, height: 108)
                    if showsScore, model.progress.placementScore != nil {
                        VStack(spacing: 0) {
                            Text("\(score)/\(ToneIntro.pairs.count)").font(Face.display(26))
                            Text("TONE EAR").font(Face.ui(11, heavy: true)).tracking(0.4)
                        }
                        .foregroundStyle(Palette.ink)
                        .frame(width: 86, height: 86)
                        .background(Circle().fill(Palette.saffron))
                        .overlay(Circle().strokeBorder(Palette.saffronLight, lineWidth: 6))
                        .background(Circle().fill(Palette.saffronShadow).offset(y: 5))
                        .padding(.bottom, 16)
                        .accessibilityLabel("Tone test score \(score) out of \(ToneIntro.pairs.count)")
                    }
                }
                Text("Speak Thai people understand.")
                    .font(Face.display(31))
                    .foregroundStyle(Palette.cream)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            sheet
                .padding(.top, 300)
        }
    }

    private var sheet: some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                benefit("44 letters") {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7).fill(Palette.indigo).frame(width: 22, height: 22).rotationEffect(.degrees(-8)).offset(x: -6, y: -2)
                        RoundedRectangle(cornerRadius: 7).fill(Palette.saffron).frame(width: 22, height: 22).rotationEffect(.degrees(7)).offset(x: 6, y: 3)
                    }
                }
                benefit("5 tones") { ToneGlyph(tone: .rising, color: Palette.indigo, lineWidth: 3).frame(width: 46, height: 34) }
                benefit("Real scenes") {
                    Image(systemName: "bubble.left.and.bubble.right.fill").font(.system(size: 26)).foregroundStyle(Palette.jade)
                }
            }

            if plan == .yearly && store.trialEligible {
                timeline
            } else {
                Text(plan == .lifetime ? "One payment. No renewal." : "No trial on this plan. Cancel anytime.")
                    .font(Face.ui(14)).foregroundStyle(Palette.muted)
                    .frame(height: 64)
            }

            HStack(spacing: 12) {
                planCard(.yearly, title: "Yearly", price: store.price(.yearly, fallback: "$59.99"), sub: "7 days free", badge: store.trialEligible ? "7 days free" : nil)
                planCard(.monthly, title: "Monthly", price: store.price(.monthly, fallback: "$12.99"), sub: "per month", badge: nil)
            }

            Spacer(minLength: 0)

            Button(busy ? "One moment…" : (plan == .yearly && store.trialEligible ? "Start my free week" : "Continue")) {
                Task {
                    busy = true
                    if await store.buy(plan) { close() }
                    busy = false
                }
            }
            .buttonStyle(ChunkyStyle())
            .disabled(busy || store.products[plan] == nil)

            HStack(spacing: 6) {
                Button("Lifetime \(store.price(.lifetime, fallback: "$149.99"))") { plan = .lifetime }
                Text("·")
                Link("Terms", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                Text("·")
                Link("Privacy", destination: URL(string: "https://keremsek99-wq.github.io/siang-ios/privacy")!)
            }
            .font(Face.ui(12))
            .foregroundStyle(Color(hex: 0x8A84A3))
            .tint(Color(hex: 0x8A84A3))
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .padding(.bottom, 12)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30).fill(Palette.cream).ignoresSafeArea(edges: .bottom))
    }

    private func benefit<I: View>(_ title: String, @ViewBuilder icon: () -> I) -> some View {
        VStack(spacing: 6) {
            icon().frame(height: 40)
            Text(title).font(Face.ui(13, heavy: true)).foregroundStyle(Palette.ink)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .slab(radius: 18)
    }

    private var timeline: some View {
        HStack(alignment: .top, spacing: 0) {
            step("Today", "All unlocked", state: 2)
            step("Day 5", "We remind you", state: 1)
            step("Day 7", "Trial ends", state: 0)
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
            Text(title).font(Face.ui(13, heavy: true)).foregroundStyle(Palette.ink)
            Text(sub).font(Face.ui(12)).foregroundStyle(Palette.muted)
        }
        .frame(maxWidth: .infinity)
    }

    private func planCard(_ p: Store.Plan, title: String, price: String, sub: String, badge: String?) -> some View {
        let on = plan == p
        return Button { plan = p } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Face.ui(14, heavy: true)).foregroundStyle(Palette.muted)
                Text(price).font(Face.display(24)).foregroundStyle(Palette.ink)
                Text(p == .yearly ? perMonth : sub).font(Face.ui(12)).foregroundStyle(Palette.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14).padding(.top, 16).padding(.bottom, 14)
            .slab(on ? Palette.indigoTint : Palette.card, shadow: on ? Palette.indigo : Palette.creamShadow, radius: 20, border: on ? Palette.indigo : nil)
            .overlay(alignment: .topTrailing) {
                if let badge {
                    Text(badge).font(Face.ui(12, heavy: true)).foregroundStyle(Palette.ink)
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
        guard let p = store.products[.yearly] else { return "$5.00 a month" }
        let monthly = p.price / 12
        return "\(monthly.formatted(p.priceFormatStyle)) a month"
    }
}
