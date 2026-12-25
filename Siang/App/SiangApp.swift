import SwiftUI
import SiangKit

@main
struct SiangApp: App {
    @StateObject private var model: AppModel
    @StateObject private var store = Store()
    @StateObject private var speech = Speech()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // The app language follows iOS (Settings → Siang → Language), limited to the languages Siang has.
        L10n.use(preferred: Bundle.main.preferredLocalizations)
        let model = AppModel()
        _model = StateObject(wrappedValue: model)
        Analytics.start(hadProgress: model.hadProgress)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(store)
                .environmentObject(speech)
                .preferredColorScheme(.light)
                .tint(Palette.indigo)
        }
        .onChange(of: scenePhase) { _, phase in
            // A day practised in this session gets no reminder; the next days do.
            if phase == .background {
                let progress = model.progress
                Task { await DailyReminder.refresh(progress) }
                Analytics.wentToBackground()
            } else if phase == .active {
                Analytics.becameActive(hadProgress: model.hadProgress)
            }
        }
    }
}

/// First run: set-up → hear the five tones → plans. Afterwards: the four tabs.
struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @State private var stage: Stage = .setup

    enum Stage {
        case setup, test, plans

        var funnel: FunnelEvents.OnboardingStep {
            switch self {
            case .setup: return .setup
            case .test: return .tones
            case .plans: return .plans
            }
        }
    }

    var body: some View {
        #if DEBUG
        if let shot = DebugShot.name {
            DebugShotView(name: shot)
        } else {
            flow
        }
        #else
        flow
        #endif
    }

    private var flow: some View {
        Group {
            if model.progress.onboarded {
                MainTabs()
            } else {
                switch stage {
                case .setup:
                    OnboardingView { stage = .test }
                case .test:
                    ToneIntroView { stage = .plans }
                case .plans:
                    PaywallView(showsScore: true, source: .onboarding) { model.progress.onboarded = true }
                }
            }
        }
        .task(id: stage) {
            if !model.progress.onboarded { Track.onboarding(stage.funnel) }
        }
        .animation(.easeInOut(duration: 0.25), value: model.progress.onboarded)
    }
}

enum Tab: Hashable { case today, script, words, tones, scenes }

struct MainTabs: View {
    @State private var tab: Tab

    init(initial: Tab = .today) {
        _tab = State(initialValue: initial)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .today: TodayView(tab: $tab)
                case .script: CourseView()
                case .words: WordsView()
                case .tones: ToneMirrorHome()
                case .scenes: ScenesView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            TabBar(tab: $tab)
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
        }
        .background(Palette.cream.ignoresSafeArea())
    }
}

struct TabBar: View {
    @Binding var tab: Tab

    var body: some View {
        HStack(spacing: 4) {
            item(.today, tr("Today")) { Image(systemName: "house.fill") }
            item(.script, tr("Script")) { Text("ก").font(Face.thai(22)) }
            item(.words, tr("Words")) { Image(systemName: "rectangle.stack.fill") }
            item(.tones, tr("Tones")) { Image(systemName: "waveform.path") }
            item(.scenes, tr("Scenes")) { Image(systemName: "bubble.left.and.bubble.right.fill") }
        }
        .padding(8)
        .frame(height: 64)
        .slab(Palette.night, shadow: Color(hex: 0x120F26), radius: 24, depth: 5)
    }

    private func item<Icon: View>(_ t: Tab, _ title: String, @ViewBuilder icon: () -> Icon) -> some View {
        let on = tab == t
        return Button {
            withAnimation(.spring(duration: 0.25)) { tab = t }
        } label: {
            HStack(spacing: 7) {
                icon().font(.system(size: 19, weight: .bold))
                if on { Text(tr(title)).font(Face.ui(14, heavy: true)).lineLimit(1).fixedSize() }
            }
            .foregroundStyle(on ? .white : Palette.lavender)
            .padding(.horizontal, on ? 14 : 0)
            .frame(maxWidth: on ? nil : .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(on ? Palette.indigo : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .layoutPriority(on ? 1 : 0)
        .accessibilityLabel(tr(title))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Shows the paywall when a locked feature is tapped without a subscription.
struct Gate: ViewModifier {
    @EnvironmentObject private var store: Store
    @Binding var asked: Bool
    let source: FunnelEvents.PaywallSource

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: $asked) {
            PaywallView(showsScore: false, source: source) { asked = false }
        }
    }
}

extension View {
    /// source: where the paywall was opened, for the anonymous counts.
    func paywallGate(_ asked: Binding<Bool>, from source: FunnelEvents.PaywallSource) -> some View {
        modifier(Gate(asked: asked, source: source))
    }
}
