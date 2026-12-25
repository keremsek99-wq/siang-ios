import SwiftUI
import StoreKit
import SiangKit

struct ScenesView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @State private var scene: LifeScene?
    @State private var askPaywall = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(tr("Scenes")).font(Face.display(30)).foregroundStyle(Palette.ink)
                ForEach(Scenes.all) { s in
                    Button {
                        if store.hasAccess { scene = s } else { askPaywall = true }
                    } label: {
                        HStack(spacing: 14) {
                            SceneArt(compact: true).frame(width: 84, height: 64).clipShape(RoundedRectangle(cornerRadius: 14))
                                .overlay(alignment: .bottomTrailing) {
                                    Image(systemName: Self.symbol(s.id))
                                        .font(.system(size: 15, weight: .bold)).foregroundStyle(Palette.ink)
                                        .frame(width: 30, height: 30)
                                        .background(Circle().fill(Palette.saffronLight))
                                        .offset(x: 6, y: 6)
                                }
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(tr(s.title)).font(Face.display(17)).foregroundStyle(Palette.ink)
                                Text(tr(s.opener.english)).font(Face.ui(13)).foregroundStyle(Palette.muted).lineLimit(1)
                            }
                            Spacer()
                            if model.progress.finishedScenes.contains(s.id) {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.jade)
                            }
                        }
                        .padding(12)
                        .slab()
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .scrollIndicators(.hidden)
        .background(Palette.cream.ignoresSafeArea())
        .fullScreenCover(item: $scene) { s in SceneView(scene: s) { scene = nil } }
        .paywallGate($askPaywall, from: .scenes)
    }

    static func symbol(_ id: String) -> String {
        switch id {
        case "family": return "house.fill"
        case "taxi": return "car.fill"
        case "restaurant": return "fork.knife"
        case "landlord": return "key.fill"
        case "immigration": return "person.text.rectangle.fill"
        case "market": return "basket.fill"
        case "pharmacy": return "cross.case.fill"
        case "seven": return "cart.fill"
        case "massage": return "hand.raised.fill"
        case "hotel": return "bed.double.fill"
        case "bike": return "scooter"
        case "cafe": return "cup.and.saucer.fill"
        default: return "bubble.left.and.bubble.right.fill"
        }
    }
}

/// A short exchange: they speak, the learner picks a reply, they answer.
struct SceneView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.requestReview) private var requestReview
    @EnvironmentObject private var speech: Speech
    let scene: LifeScene
    var close: () -> Void

    @State private var chosen: SceneReply?
    @State private var mirror = false

    private var voice: Voice { model.progress.voice }
    private var looped: Bool { model.progress.loopedFont }
    private var showRom: Bool { model.progress.showRomanization }

    var body: some View {
        ZStack(alignment: .top) {
            Palette.cream.ignoresSafeArea()
            SceneArt().frame(height: 250).ignoresSafeArea(edges: .top)
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    RoundIconButton(systemName: "xmark", fill: Palette.nightCard, shadow: Palette.nightShadow, tint: Palette.lavender, label: "Close scene") { close() }
                    ChunkyBar(value: chosen?.fits == true ? 1 : 0.3, fill: Palette.jade, track: Palette.nightLine)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                Spacer().frame(height: 140)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        bubble(scene.opener, speaker: scene.speaker, play: true)
                        VStack(spacing: 10) {
                            ForEach(scene.replies) { r in reply(r) }
                        }
                        .padding(.leading, 54)
                        if let chosen, chosen.fits, let answer = chosen.response {
                            bubble(answer.spoken(by: voice), speaker: scene.speaker, play: false)
                                .transition(.opacity)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                    .padding(.bottom, 120)
                }
                .background(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28).fill(Palette.cream))
            }
            VStack {
                Spacer()
                if let chosen, !chosen.fits, let hint = chosen.hint {
                    Text(hint.replacingOccurrences(of: "{p}", with: voice.particle.thai))
                        .font(Face.ui(15, heavy: true)).foregroundStyle(Palette.saffronText)
                        .multilineTextAlignment(.center)
                        .padding(12).frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Palette.saffronTint))
                }
                if chosen?.fits == true {
                    Button(tr("Say it aloud")) { mirror = true }.buttonStyle(ChunkyStyle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .onAppear { speech.speak(scene.opener.thai) }
        .fullScreenCover(isPresented: $mirror) {
            if let line = chosen?.line.spoken(by: voice) {
                ToneMirrorView(target: line) {
                    mirror = false
                    if !model.progress.finishedScenes.contains(scene.id) { model.progress.finishedScenes.append(scene.id) }
                    Track.sceneDone(scene.id)
                    model.progress.markPractised(Date())
                    model.markDone(.scene)
                    let ask = ReviewPrompt.shouldAsk(model.progress, now: Date())
                    if ask {
                        ReviewPrompt.recordAsk(&model.progress, now: Date())
                        Track.ratingPrompt()
                    }
                    close()
                    if ask { requestReview() }
                }
            }
        }
    }

    private func bubble(_ line: SceneLine, speaker: String, play: Bool) -> some View {
        HStack(alignment: .bottom, spacing: 10) {
            Text(speaker).font(Face.thai(14, looped: looped)).foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Palette.jade))
                .background(Circle().fill(Palette.jadeShadow).offset(y: 3))
                .accessibilityHidden(true)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(line.thai).font(Face.thai(24, looped: looped)).foregroundStyle(Palette.ink)
                    if showRom { Text(line.rom).font(Face.ui(15, heavy: true)).foregroundStyle(Palette.ink) }
                    Text(tr(line.english)).font(Face.ui(13)).foregroundStyle(Palette.muted)
                }
                Button { speech.speak(line.thai, speaker: 1) } label: {
                    Image(systemName: "play.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Palette.jadeShadow)
                        .frame(width: 40, height: 40).background(Circle().fill(Palette.jadeTint))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr("Play line"))
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .slab(radius: 20)
        }
    }

    private func reply(_ r: SceneReply) -> some View {
        let line = r.line.spoken(by: voice)
        let on = chosen == r
        let fill: Color = on ? (r.fits ? Palette.jadeTint : Palette.saffronTint) : Palette.card
        let edge: Color = on ? (r.fits ? Palette.jade : Palette.saffron) : Palette.creamShadow
        return Button {
            withAnimation(.spring(duration: 0.3)) { chosen = r }
            speech.speak(line.thai)
            if r.fits, let answer = r.response {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { speech.speak(answer.spoken(by: voice).thai, speaker: 1) }
            }
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                Text(line.thai).font(Face.thai(21, looped: looped)).foregroundStyle(Palette.ink)
                if showRom { Text(line.rom).font(Face.ui(14, heavy: true)).foregroundStyle(Palette.ink) }
                Text(tr(line.english)).font(Face.ui(13)).foregroundStyle(Palette.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16).padding(.vertical, 10)
            .slab(fill, shadow: edge, radius: 20, border: on ? edge : nil)
        }
        .buttonStyle(.plain)
        .disabled(chosen?.fits == true)
    }
}
