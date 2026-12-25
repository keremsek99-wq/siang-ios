import SwiftUI
import SiangKit

struct TodayView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @Binding var tab: Tab

    @State private var drill = false
    @State private var lesson: Lesson?
    @State private var review = false
    @State private var profile = false
    @State private var scene: LifeScene?
    @State private var askPaywall = false

    private var looped: Bool { model.progress.loopedFont }

    /// One step of Today's plan. Locked steps open the paywall; idle steps have nothing to do yet.
    private struct PlanItem {
        let step: AppModel.DailyStep
        let title: String
        let sub: String
        let locked: Bool
        let idle: Bool
        let action: () -> Void
    }

    private var nextScene: LifeScene {
        Scenes.all.first { !model.progress.finishedScenes.contains($0.id) } ?? Scenes.all[0]
    }

    private var items: [PlanItem] {
        let l = model.progress.currentLesson
        let due = model.dueCards.count
        let s = nextScene
        let lessonTitle = l.kind == .letters ? tr("Learn %@", l.letters.joined(separator: " ")) : tr(l.title)
        return [
            PlanItem(step: .lesson, title: lessonTitle, sub: tr("Lesson %ld · %ld min", l.id, l.minutes),
                     locked: !store.hasAccess && l.id != 1, idle: false) { lesson = l },
            PlanItem(step: .drill, title: tr("Train your ear"), sub: tr("Tone Ear · 10 words · 3 min"),
                     locked: !store.hasAccess && !model.freeDrillAvailable, idle: false) {
                if !store.hasAccess { model.useFreeDrill() }
                drill = true
            },
            PlanItem(step: .review, title: tr("Review"), sub: due > 0 ? trp("%ld words due · 3 min", due) : tr("Words from lessons come back here"),
                     locked: false, idle: due == 0) { review = true },
            PlanItem(step: .scene, title: tr("Speak: %@", tr(s.title)), sub: tr("Scene · 6 min"),
                     locked: !store.hasAccess, idle: false) { scene = s },
        ]
    }

    var body: some View {
        let plan = items
        let nextIndex = plan.firstIndex { !model.isDone($0.step) && !$0.idle }
        let doneCount = plan.filter { model.isDone($0.step) }.count
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                HStack(alignment: .lastTextBaseline) {
                    Text(tr("Today's plan")).font(Face.display(24)).foregroundStyle(Palette.ink)
                    Spacer()
                    Text(tr("%ld/%ld done", doneCount, plan.count)).font(Face.ui(14, heavy: true)).foregroundStyle(Palette.muted)
                }
                .padding(.top, 10)
                VStack(spacing: 10) {
                    ForEach(Array(plan.enumerated()), id: \.offset) { i, item in
                        row(item, number: i + 1, next: i == nextIndex)
                    }
                }
                if model.progress.reminderOn == nil && !model.progress.completedLessons.isEmpty {
                    reminderCard
                }
                if nextIndex == nil {
                    HStack(spacing: 10) {
                        Gecko().frame(width: 44, height: 44)
                        Text(tr("All done for today. See you tomorrow.")).font(Face.ui(15, heavy: true)).foregroundStyle(Palette.jadeShadow)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .slab(Palette.jadeTint, shadow: Color(hex: 0xBFE8D9), radius: 20)
                }
                HStack(alignment: .top, spacing: 12) {
                    lettersTile
                    mirrorTile
                }
                .padding(.top, 6)
                wordsTile
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .scrollIndicators(.hidden)
        .background(Palette.cream.ignoresSafeArea())
        .fullScreenCover(isPresented: $drill) { ToneDrillView(mode: .daily) { drill = false } }
        .fullScreenCover(item: $lesson) { l in LessonFlow(lesson: l) { lesson = nil } }
        .fullScreenCover(isPresented: $review) { ReviewView { review = false } }
        .fullScreenCover(item: $scene) { s in SceneView(scene: s) { scene = nil } }
        .sheet(isPresented: $profile) { ProfileView() }
        .paywallGate($askPaywall, from: .today)
    }

    private func row(_ item: PlanItem, number: Int, next: Bool) -> some View {
        let done = model.isDone(item.step)
        return Button {
            if item.locked { askPaywall = true } else { item.action() }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(done ? Palette.jade : next ? Palette.saffron : Palette.creamLine)
                    if done {
                        Image(systemName: "checkmark").font(.system(size: 15, weight: .black)).foregroundStyle(.white)
                    } else if item.locked {
                        Image(systemName: "lock.fill").font(.system(size: 14, weight: .bold)).foregroundStyle(next ? Palette.ink : Palette.muted)
                    } else {
                        Text("\(number)").font(Face.display(17)).foregroundStyle(next ? Palette.ink : Palette.muted)
                    }
                }
                .frame(width: 38, height: 38)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tr(item.title)).font(Face.display(17)).foregroundStyle(next ? Palette.cream : Palette.ink)
                        .lineLimit(2).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true)
                    Text(tr(item.sub)).font(Face.ui(13)).foregroundStyle(next ? Palette.lavender : Palette.muted).lineLimit(1)
                }
                Spacer(minLength: 4)
                if next {
                    Text(tr(item.locked ? "Unlock" : "Start"))
                        .font(Face.ui(15, heavy: true)).foregroundStyle(Palette.ink)
                        .lineLimit(1).fixedSize()
                        .padding(.horizontal, 16).frame(height: 38)
                        .background(Capsule().fill(Palette.cream))
                } else {
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(Palette.muted)
                }
            }
            .padding(14)
            .opacity(item.idle && !done ? 0.7 : 1)
            .slab(next ? Palette.night : Palette.card, shadow: next ? Color(hex: 0x120F26) : Palette.creamShadow, radius: 22, depth: next ? 5 : 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(number). \(tr(item.title)). \(tr(item.sub))\(done ? ". " + tr("Done") : item.locked ? ". " + tr("Locked") : "")")
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Text(tr("สวัสดี")).font(Face.thai(26, looped: looped))
                    // "สวัสดี there" only reads naturally in English; other languages keep the Thai alone.
                    if L10n.language == "en" {
                        Text(verbatim: "there").font(Face.display(26))
                    }
                }
                .foregroundStyle(Palette.ink)
                if model.progress.showRomanization {
                    Text(tr("sà-wàt-dii")).font(Face.ui(13)).foregroundStyle(Palette.muted)
                }
            }
            Spacer()
            HStack(spacing: 4) {
                Gecko().frame(width: 32, height: 32)
                Text("\(model.streak)").font(Face.ui(15, heavy: true)).foregroundStyle(Palette.ink)
            }
            .padding(.leading, 4).padding(.trailing, 14)
            .frame(height: 40)
            .slab(radius: 20, depth: 3)
            .accessibilityLabel(trp("%ld-day streak", model.streak))
            Button { profile = true } label: {
                Image(systemName: "person.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Palette.cream)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Palette.night))
                    .background(Circle().fill(Color(hex: 0x120F26)).offset(y: 3))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tr("Profile and settings"))
        }
    }

    private var lettersTile: some View {
        Button { tab = .script } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(tr("Letters")).font(Face.display(17))
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 4)
                    Text("\(model.progress.learnedLetters.count)/44").font(Face.ui(14, heavy: true)).foregroundStyle(Palette.muted)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 8), spacing: 4) {
                    ForEach(Course.letterOrder, id: \.self) { l in
                        let c = ThaiScript.consonant(l)?.cls ?? .mid
                        RoundedRectangle(cornerRadius: 4)
                            .fill(model.progress.learnedLetters.contains(l) ? Palette.fill(c) : Palette.creamLine)
                            .aspectRatio(1, contentMode: .fit)
                    }
                }
                .accessibilityHidden(true)
            }
            .foregroundStyle(Palette.ink)
            .padding(14)
            .slab()
        }
        .buttonStyle(.plain)
    }

    /// Asked once, after the first lesson: a daily nudge is the cheapest way to keep the streak.
    private var reminderCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "bell.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(Palette.saffronShadow)
                .frame(width: 42, height: 42)
                .background(Circle().fill(.white))
            VStack(alignment: .leading, spacing: 2) {
                Text(tr("Daily reminder")).font(Face.ui(15, heavy: true)).foregroundStyle(Palette.ink)
                Text(tr("Only on days you have not practised yet.")).font(Face.ui(13)).foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Button(tr("Turn on")) {
                Task { @MainActor in
                    let ok = await DailyReminder.requestPermission()
                    model.progress.reminderOn = ok
                    Track.reminder(ok ? .on : .denied)
                    await DailyReminder.refresh(model.progress)
                }
            }
            .font(Face.ui(14, heavy: true)).foregroundStyle(Palette.ink)
            .lineLimit(1).fixedSize()
            .padding(.horizontal, 12).frame(height: 36)
            .background(Capsule().fill(.white))
            Button {
                model.progress.reminderOn = false
                Track.reminder(.off)
            } label: {
                Image(systemName: "xmark").font(.system(size: 12, weight: .heavy)).foregroundStyle(Palette.muted)
                    .frame(width: 28, height: 28)
            }
            .accessibilityLabel(tr("Not now"))
        }
        .padding(12)
        .slab(Palette.saffronTint, shadow: Color(hex: 0xF2D9A6), radius: 20)
    }

    private var wordsTile: some View {
        let learned = Decks.all.reduce(0) { $0 + model.progress.learned(in: $1) }
        return Button { tab = .words } label: {
            HStack(spacing: 14) {
                Image(systemName: "rectangle.stack.fill")
                    .font(.system(size: 20, weight: .bold)).foregroundStyle(Palette.indigo)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Palette.indigoTint))
                VStack(alignment: .leading, spacing: 3) {
                    Text(tr("Words")).font(Face.display(17)).foregroundStyle(Palette.ink)
                    Text(tr("%ld of %ld words learned", learned, Decks.itemCount)).font(Face.ui(13)).foregroundStyle(Palette.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .heavy)).foregroundStyle(Palette.muted)
            }
            .padding(14)
            .slab()
        }
        .buttonStyle(.plain)
    }

    private var mirrorTile: some View {
        Button { tab = .tones } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(tr("Tone Mirror")).font(Face.display(17)).foregroundStyle(Palette.ink)
                Text(tr("Say it, see your pitch")).font(Face.ui(13)).foregroundStyle(Palette.muted)
                ZStack {
                    ToneGlyph(tone: .rising, color: Palette.indigo, guide: .clear, lineWidth: 3)
                    ToneGlyph(tone: .rising, color: Palette.saffronShadow, guide: .clear, lineWidth: 2).offset(y: 3).opacity(0.7)
                }
                .frame(height: 30)
            }
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
            .padding(14)
            .slab(Palette.indigoTint, shadow: Color(hex: 0xC9CBF6))
        }
        .buttonStyle(.plain)
    }
}

/// Night dinner scene: lamp, window, pot of soup, rice bowls.
struct SceneArt: View {
    var compact = false

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Palette.nightCard))
            let lamp = CGPoint(x: w / 2, y: h * 0.32)
            for (r, o) in [(h * 0.9, 0.10), (h * 0.5, 0.14)] {
                ctx.fill(Path(ellipseIn: CGRect(x: lamp.x - r, y: lamp.y - r, width: r * 2, height: r * 2)), with: .color(Palette.saffron.opacity(o)))
            }
            if !compact {
                let win = CGRect(x: w * 0.73, y: h * 0.26, width: w * 0.2, height: h * 0.38)
                ctx.fill(Path(roundedRect: win, cornerRadius: 12), with: .color(Palette.nightShadow))
                var bars = Path()
                bars.move(to: CGPoint(x: win.midX, y: win.minY)); bars.addLine(to: CGPoint(x: win.midX, y: win.maxY))
                bars.move(to: CGPoint(x: win.minX, y: win.midY)); bars.addLine(to: CGPoint(x: win.maxX, y: win.midY))
                ctx.stroke(bars, with: .color(Palette.nightLine), lineWidth: 4)
                ctx.fill(Path(ellipseIn: CGRect(x: win.maxX - 26, y: win.minY + 12, width: 16, height: 16)), with: .color(Color(hex: 0xFFD86B)))
                for (dx, dy, a) in [(-6.0, -14.0, -22.0), (12.0, -20.0, 12.0), (-22.0, 0.0, -48.0)] {
                    var c = ctx
                    c.translateBy(x: w * 0.17 + dx, y: h * 0.66 + dy)
                    c.rotate(by: .degrees(a))
                    c.fill(Path(ellipseIn: CGRect(x: -10, y: -26, width: 20, height: 52)), with: .color(a > 0 ? Palette.jadeShadow : Palette.jade))
                }
                ctx.fill(Path(CGRect(x: w * 0.11, y: h * 0.73, width: w * 0.1, height: h * 0.15)), with: .color(Color(hex: 0xC9874A)))
            }
            var cord = Path(); cord.move(to: CGPoint(x: lamp.x, y: 0)); cord.addLine(to: CGPoint(x: lamp.x, y: lamp.y - h * 0.08))
            ctx.stroke(cord, with: .color(Palette.lavender), lineWidth: 1.5)
            var shade = Path()
            shade.move(to: CGPoint(x: lamp.x - h * 0.12, y: lamp.y))
            shade.addQuadCurve(to: CGPoint(x: lamp.x + h * 0.12, y: lamp.y), control: CGPoint(x: lamp.x, y: lamp.y - h * 0.16))
            shade.closeSubpath()
            ctx.fill(shade, with: .color(Palette.saffron))
            ctx.fill(Path(CGRect(x: -w * 0.1, y: h * 0.86, width: w * 1.2, height: h * 0.3)).applying(.identity), with: .color(Color(hex: 0xB86E3C)))
            ctx.fill(Path(ellipseIn: CGRect(x: -w * 0.05, y: h * 0.78, width: w * 1.1, height: h * 0.4)), with: .color(Color(hex: 0xD08A52)))
            var pot = Path()
            pot.move(to: CGPoint(x: w * 0.42, y: h * 0.86))
            pot.addQuadCurve(to: CGPoint(x: w * 0.58, y: h * 0.86), control: CGPoint(x: w * 0.5, y: h * 0.62))
            pot.closeSubpath()
            ctx.fill(pot, with: .color(Palette.indigo))
            for x in [w * 0.27, w * 0.73] {
                var bowl = Path()
                bowl.move(to: CGPoint(x: x - w * 0.06, y: h * 0.88))
                bowl.addQuadCurve(to: CGPoint(x: x + w * 0.06, y: h * 0.88), control: CGPoint(x: x, y: h * 1.0))
                bowl.closeSubpath()
                ctx.fill(bowl, with: .color(Palette.cream))
            }
        }
        .accessibilityHidden(true)
    }
}
