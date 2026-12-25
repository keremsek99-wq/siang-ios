import SwiftUI
import SiangKit

struct ProfileView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage("loopedFont") private var loopedFontStore = true
    @State private var askPaywall = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    RoundIconButton(systemName: "chevron.down", tint: Palette.ink, label: "Close") { dismiss() }
                    Text(tr("Profile")).font(Face.display(20)).foregroundStyle(Palette.ink)
                }

                HStack(spacing: 14) {
                    Image(systemName: "person.fill").font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 60, height: 60)
                        .background(Circle().fill(Palette.indigo))
                        .overlay(Circle().strokeBorder(Palette.nightCard, lineWidth: 4))
                    VStack(alignment: .leading, spacing: 6) {
                        Text(tr(model.progress.reason?.title ?? "Learning Thai")).font(Face.display(18)).foregroundStyle(Palette.cream)
                        HStack(spacing: 6) {
                            chip(trp("%ld days", model.streak), Palette.saffronLight)
                            chip(tr("%ld/44 letters", model.progress.learnedLetters.count), Palette.jadeLight)
                        }
                    }
                    Spacer()
                }
                .padding(18)
                .slab(Palette.night, shadow: Color(hex: 0x120F26), radius: 26, depth: 6)
                .overlay(alignment: .bottomTrailing) {
                    Gecko().frame(width: 80).offset(x: 6, y: 14)
                }

                VStack(spacing: 0) {
                    picker(tr("Daily goal"), value: tr("%ld min", model.progress.dailyMinutes)) {
                        let next = [5, 10, 15]
                        let i = next.firstIndex(of: model.progress.dailyMinutes) ?? 1
                        model.progress.dailyMinutes = next[(i + 1) % next.count]
                    }
                    divider
                    toggle(tr("Daily reminder"), isOn: Binding(get: { model.progress.reminderOn == true }, set: { on in
                        Task { await setReminder(on) }
                    }))
                    if model.progress.reminderOn == true {
                        divider
                        picker(tr("Reminder time"), value: hourLabel(model.progress.reminderHour)) {
                            model.progress.reminderHour = ReminderPlan.next(after: model.progress.reminderHour)
                            let progress = model.progress
                            Task { await DailyReminder.refresh(progress) }
                        }
                    }
                    divider
                    picker(tr("Your voice"), value: "\(tr(model.progress.voice == .male ? "Male" : "Female")) · \(model.progress.voice.particle.thai)") {
                        model.progress.voice = model.progress.voice == .male ? .female : .male
                    }
                    divider
                    toggle(tr("Romanization"), isOn: Binding(get: { model.progress.showRomanization }, set: { model.progress.showRomanization = $0 }))
                    divider
                    toggle(tr("Looped Thai"), isOn: Binding(get: { model.progress.loopedFont }, set: {
                        model.progress.loopedFont = $0
                        loopedFontStore = $0
                    }), sample: true)
                }
                .slab(radius: 22)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.hasAccess ? planName : tr("Free plan")).font(Face.ui(16, heavy: true)).foregroundStyle(Palette.ink)
                        if let r = store.renewal {
                            Text(tr("Renews %@", r.formatted(date: .abbreviated, time: .omitted))).font(Face.ui(13)).foregroundStyle(Palette.muted)
                        } else if !store.hasAccess {
                            Text(tr("One tone drill a day")).font(Face.ui(13)).foregroundStyle(Palette.muted)
                        }
                    }
                    Spacer()
                    Button(tr(store.hasAccess ? "Manage" : "Upgrade")) {
                        if store.hasAccess {
                            if let url = URL(string: "https://apps.apple.com/account/subscriptions") { openURL(url) }
                        } else {
                            askPaywall = true
                        }
                    }
                    .font(Face.ui(14, heavy: true)).foregroundStyle(Palette.indigo)
                    .padding(.horizontal, 14).frame(height: 40)
                    .background(RoundedRectangle(cornerRadius: 14).fill(.white))
                }
                .padding(16)
                .slab(Palette.indigoTint, shadow: Color(hex: 0xC9CBF6))

                HStack(spacing: 16) {
                    Link(tr("Terms of Use (EULA)"), destination: Legal.terms)
                    Link(tr("Privacy Policy"), destination: Legal.privacy)
                }
                .font(Face.ui(13, heavy: true))
                .foregroundStyle(Palette.muted)
                .tint(Palette.muted)
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
            }
            .padding(20)
        }
        .background(Palette.cream.ignoresSafeArea())
        .paywallGate($askPaywall, from: .profile)
    }

    @MainActor
    private func setReminder(_ on: Bool) async {
        if on, await !DailyReminder.requestPermission() {
            model.progress.reminderOn = false
            Track.reminder(.denied)
            return
        }
        model.progress.reminderOn = on
        Track.reminder(on ? .on : .off)
        await DailyReminder.refresh(model.progress)
    }

    private func hourLabel(_ hour: Int) -> String {
        var c = DateComponents()
        c.hour = hour
        c.minute = 0
        let date = Calendar.current.date(from: c) ?? Date()
        return date.formatted(date: .omitted, time: .shortened)
    }

    private var planName: String {
        switch store.activePlan {
        case .yearly: return tr("Siang Yearly")
        case .monthly: return tr("Siang Monthly")
        case .lifetime: return tr("Siang Lifetime")
        case .none: return "Siang"
        }
    }

    private var divider: some View { Rectangle().fill(Color(hex: 0xF1E9DC)).frame(height: 1) }

    private func chip(_ text: String, _ color: Color) -> some View {
        Text(tr(text)).font(Face.ui(12, heavy: true)).foregroundStyle(color)
            .padding(.horizontal, 9).padding(.vertical, 3)
            .background(Capsule().fill(Palette.nightCard))
    }

    private func picker(_ title: String, value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(tr(title)).font(Face.ui(16, heavy: true)).foregroundStyle(Palette.ink)
                Spacer()
                Text(tr(value)).font(Face.ui(15)).foregroundStyle(Palette.muted)
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Color(hex: 0xB3A994))
            }
            .padding(.horizontal, 16).frame(minHeight: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func toggle(_ title: String, isOn: Binding<Bool>, sample: Bool = false) -> some View {
        HStack {
            Text(tr(title)).font(Face.ui(16, heavy: true)).foregroundStyle(Palette.ink)
            Spacer()
            if sample {
                Text("ก").font(Face.thai(22, looped: isOn.wrappedValue)).foregroundStyle(Palette.muted)
            }
            Toggle(title, isOn: isOn).labelsHidden().tint(Palette.jade)
        }
        .padding(.horizontal, 16).frame(minHeight: 54)
    }
}
