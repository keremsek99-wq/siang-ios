#if DEBUG
import SwiftUI
import SiangKit

/// Debug builds only: `-shot <name>` opens one screen straight away, with sample progress,
/// so CI can screenshot every screen on small simulators. Never compiled into release builds.
enum DebugShot {
    static var name: String? { UserDefaults.standard.string(forKey: "shot") }
}

struct DebugShotView: View {
    @EnvironmentObject private var model: AppModel
    let name: String
    @State private var ready = false

    var body: some View {
        Group {
            if ready { screen } else { Palette.cream.ignoresSafeArea() }
        }
        .onAppear(perform: seed)
    }

    private func seed() {
        guard !ready else { return }
        var p = model.progress
        p.onboarded = !["onboarding", "intro", "paywall"].contains(name)
        p.placementScore = 4
        if name == "review", let concept = Concepts.lesson(5) {
            p.addCards(concept.steps.flatMap(\.words), now: Date().addingTimeInterval(-3600))
        }
        if name == "returning" {
            // A learner back for day two: lesson 1 done, reminder not yet decided, so Today offers it.
            p.complete(Course.lessons[0], now: Date().addingTimeInterval(-86_400))
            p.reminderOn = nil
        }
        if ["words", "deck", "review"].contains(name) {
            p.addCards(thai: Decks.all[0].items.prefix(12).map(\.thai) + Decks.all[3].items.prefix(5).map(\.thai),
                       now: Date().addingTimeInterval(-3600))
        }
        model.progress = p
        ready = true
    }

    @ViewBuilder private var screen: some View {
        switch name {
        case "onboarding": OnboardingView {}
        case "intro": ToneIntroView {}
        case "paywall": PaywallView(showsScore: true, source: .onboarding) {}
        case "today", "returning": MainTabs(initial: .today)
        case "course": MainTabs(initial: .script)
        case "tones": MainTabs(initial: .tones)
        case "scenes": MainTabs(initial: .scenes)
        case "words": MainTabs(initial: .words)
        case "deck": DeckView(deck: Decks.all[3]) {}
        case "price": PriceDrillView {}
        case "lesson1": LessonFlow(lesson: Course.lessons[0]) {}
        case "lesson5": LessonFlow(lesson: Course.lessons[4]) {}
        case "complete": LessonCompleteView(lesson: Course.lessons[0]) {}
        case "review": ReviewView {}
        case "drill": ToneDrillView(mode: .daily) {}
        case "scene": SceneView(scene: Scenes.all[0]) {}
        case "mirror": ToneMirrorView(target: Scenes.all[0].opener.spoken(by: .male)) {}
        case "profile": ProfileView()
        default: Text("Unknown shot: \(name)")
        }
    }
}
#endif
