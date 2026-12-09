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

    private var pair: (Word, Word) { ToneDrill.featuredPair }
    private var looped: Bool { model.progress.loopedFont }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                hero.padding(.top, 26)
                HStack(alignment: .top, spacing: 12) {
                    lettersTile
                    VStack(spacing: 12) {
                        mirrorTile
                        reviewTile
                    }
                }
                sceneTile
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
        .paywallGate($askPaywall)
    }

    private func open(_ action: () -> Void) {
        if store.hasAccess { action() } else { askPaywall = true }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Text("สวัสดี").font(Face.thai(26, looped: looped))
                    Text("there").font(Face.display(26))
                }
                .foregroundStyle(Palette.ink)
                if model.progress.showRomanization {
                    Text("sà-wàt-dii").font(Face.ui(13)).foregroundStyle(Palette.muted)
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
            .accessibilityLabel("\(model.streak)-day streak")
            Button { profile = true } label: {
                Image(systemName: "person.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Palette.cream)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Palette.night))
                    .background(Circle().fill(Color(hex: 0x120F26)).offset(y: 3))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Profile and settings")
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TONE EAR")
                .font(Face.ui(12, heavy: true)).tracking(0.6)
                .foregroundStyle(Palette.lavender)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 10).fill(Palette.nightCard))
            HStack(alignment: .bottom) {
                Spacer()
                heroWord(pair.0)
                Spacer()
                heroWord(pair.1)
                Spacer()
            }
            Button {
                if store.hasAccess || model.freeDrillAvailable {
                    if !store.hasAccess { model.useFreeDrill() }
                    drill = true
                } else {
                    askPaywall = true
                }
            } label: {
                Text("Start · 3 min")
            }
            .buttonStyle(ChunkyStyle(fill: Palette.cream, shadow: Palette.lavender, text: Palette.ink, radius: 16, depth: 4, height: 52))
        }
        .padding(.horizontal, 20).padding(.vertical, 18)
        .background(alignment: .bottomTrailing) {
            SoundRings(color: Palette.indigoLight, center: .bottomTrailing).clipShape(RoundedRectangle(cornerRadius: 26))
        }
        .slab(Palette.night, shadow: Color(hex: 0x120F26), radius: 26, depth: 6)
        .overlay(alignment: .topTrailing) {
            Gecko(headphones: true).frame(width: 84, height: 84).offset(x: -14, y: -46)
        }
    }

    private func heroWord(_ w: Word) -> some View {
        VStack(spacing: 2) {
            Text(w.thai).font(Face.thai(42, looped: looped))
            ToneGlyph(tone: w.tone, color: w.tone == .falling ? Palette.saffron : Palette.indigoLight, guide: Palette.nightLine, lineWidth: 2.8)
                .frame(width: 46, height: 32)
            if model.progress.showRomanization { Text(w.rom).font(Face.ui(16, heavy: true)) }
            Text(w.meaning).font(Face.ui(13)).foregroundStyle(Palette.lavender)
        }
        .foregroundStyle(Palette.cream)
    }

    private var lettersTile: some View {
        Button { tab = .script } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Letters").font(Face.display(17))
                    Spacer()
                    Text("\(model.progress.learnedLetters.count)/44").font(Face.ui(14, heavy: true)).foregroundStyle(Palette.muted)
                }
                let order = Course.letterOrder
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 8), spacing: 4) {
                    ForEach(order, id: \.self) { l in
                        let c = ThaiScript.consonant(l)?.cls ?? .mid
                        RoundedRectangle(cornerRadius: 4)
                            .fill(model.progress.learnedLetters.contains(l) ? Palette.fill(c) : Palette.creamLine)
                            .aspectRatio(1, contentMode: .fit)
                    }
                }
                .accessibilityHidden(true)
                let next = model.progress.currentLesson
                HStack(spacing: 8) {
                    if let first = next.letters.first {
                        Text(first).font(Face.thai(18, looped: looped)).foregroundStyle(Palette.saffronText)
                    }
                    Text("Next: \(next.title)").font(Face.ui(13)).foregroundStyle(Palette.muted).lineLimit(1)
                }
            }
            .foregroundStyle(Palette.ink)
            .padding(14)
            .slab()
        }
        .buttonStyle(.plain)
    }

    private var mirrorTile: some View {
        Button { tab = .tones } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text("Tone Mirror").font(Face.display(17)).foregroundStyle(Palette.ink)
                ZStack {
                    ToneGlyph(tone: .rising, color: Palette.indigo, guide: .clear, lineWidth: 3)
                    ToneGlyph(tone: .rising, color: Palette.saffronShadow, guide: .clear, lineWidth: 2).offset(y: 3).opacity(0.7)
                }
                .frame(height: 30)
            }
            .frame(maxWidth: .infinity, minHeight: 86, alignment: .leading)
            .padding(14)
            .slab(Palette.indigoTint, shadow: Color(hex: 0xC9CBF6))
        }
        .buttonStyle(.plain)
    }

    private var reviewTile: some View {
        Button { open { review = true } } label: {
            HStack {
                VStack(alignment: .leading) {
                    Text("Review").font(Face.display(17))
                    Text("3 min").font(Face.ui(13)).foregroundStyle(Palette.muted)
                }
                Spacer()
                Text("\(model.dueCards.count)")
                    .font(Face.display(19))
                    .foregroundStyle(Palette.cream)
                    .frame(width: 46, height: 46)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Palette.night))
                    .background(RoundedRectangle(cornerRadius: 14).fill(Palette.saffron).offset(x: 4, y: 4))
            }
            .foregroundStyle(Palette.ink)
            .padding(14)
            .frame(minHeight: 86)
            .slab()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Review, \(model.dueCards.count) cards due")
    }

    private var sceneTile: some View {
        let s = Scenes.all.first { !model.progress.finishedScenes.contains($0.id) } ?? Scenes.all[0]
        return Button { open { scene = s } } label: {
            HStack(spacing: 14) {
                SceneArt(compact: true).frame(width: 96, height: 72).clipShape(RoundedRectangle(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 6) {
                    Text(s.title).font(Face.display(17)).foregroundStyle(Palette.ink)
                    HStack(spacing: 6) {
                        Text("Scene").font(Face.ui(12, heavy: true)).foregroundStyle(Palette.jadeShadow)
                            .padding(.horizontal, 9).padding(.vertical, 3).background(Capsule().fill(Palette.jadeTint))
                        Text("6 min").font(Face.ui(12, heavy: true)).foregroundStyle(Palette.muted)
                            .padding(.horizontal, 9).padding(.vertical, 3).background(Capsule().fill(Color(hex: 0xF3ECE1)))
                    }
                }
                Spacer()
            }
            .padding(12)
            .slab()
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
