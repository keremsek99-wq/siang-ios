import SwiftUI
import SiangKit

/// The 44 consonants by class, with the lesson in progress on top.
struct CourseView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @State private var lesson: Lesson?
    @State private var askPaywall = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(tr("Script")).font(Face.display(30)).foregroundStyle(Palette.ink)
                        Text(tr("%ld of %ld letters learned", model.progress.learnedLetters.count, 44)).font(Face.ui(14)).foregroundStyle(Palette.muted)
                    }
                    Spacer()
                    ring
                }
                current
                ForEach(ConsonantClass.allCases, id: \.self) { cls in
                    section(cls)
                }
                lessonList
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .scrollIndicators(.hidden)
        .background(Palette.cream.ignoresSafeArea())
        .fullScreenCover(item: $lesson) { l in LessonFlow(lesson: l) { lesson = nil } }
        .paywallGate($askPaywall, from: .course)
    }

    private func start(_ l: Lesson) {
        // The first lesson is free so the method can be tried before paying.
        if store.hasAccess || l.id == 1 { lesson = l } else { askPaywall = true }
    }

    private var ring: some View {
        let share = Double(model.progress.learnedLetters.count) / 44
        return ZStack {
            Circle().stroke(Palette.creamLine, lineWidth: 7)
            Circle().trim(from: 0, to: share).stroke(Palette.indigo, style: StrokeStyle(lineWidth: 7, lineCap: .round)).rotationEffect(.degrees(-90))
            Text("\(Int(share * 100))%").font(Face.display(13)).foregroundStyle(Palette.ink)
        }
        .frame(width: 58, height: 58)
        .accessibilityLabel(tr("%ld percent of letters learned", Int(share * 100)))
    }

    private var current: some View {
        let l = model.progress.currentLesson
        let cls = l.letters.first.flatMap { ThaiScript.consonant($0)?.cls } ?? .mid
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(tr(l.title)).font(Face.display(20)).foregroundStyle(Palette.ink)
                Spacer()
                Text(tr("Lesson %ld", l.id)).font(Face.ui(13, heavy: true)).foregroundStyle(Palette.text(cls))
            }
            HStack(spacing: 12) {
                if l.kind == .letters {
                    ForEach(l.letters.prefix(4), id: \.self) { letter in
                        LetterTile(letter: letter, cls: cls, state: model.status(of: letter), size: 54)
                    }
                } else {
                    Text(tr("Reading rules")).font(Face.ui(15)).foregroundStyle(Palette.muted)
                }
                Spacer()
                Button { start(l) } label: {
                    Image(systemName: "chevron.right").font(.system(size: 20, weight: .black)).foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(Circle().fill(Palette.indigo))
                        .background(Circle().fill(Palette.indigoShadow).offset(y: 4))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr("Continue lesson %ld", l.id))
            }
        }
        .padding(16)
        .slab(Palette.tint(cls), shadow: cls == .high ? Color(hex: 0xF1D9AC) : Palette.creamShadow, radius: 24, depth: 5)
    }

    private func section(_ cls: ConsonantClass) -> some View {
        let letters = ThaiScript.consonants(in: cls)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 4).fill(Palette.fill(cls)).frame(width: 12, height: 12)
                Text(tr(cls.title)).font(Face.ui(15, heavy: true)).foregroundStyle(Palette.ink)
                Spacer()
                Text("\(model.progress.learned(in: cls))/\(letters.count)").font(Face.ui(13, heavy: true)).foregroundStyle(Palette.muted)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 10) {
                ForEach(letters) { c in
                    LetterTile(letter: c.letter, cls: cls, state: model.status(of: c.letter), size: 38)
                }
            }
        }
    }

    private var lessonList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(tr("All lessons")).font(Face.ui(15, heavy: true)).foregroundStyle(Palette.ink).padding(.top, 6)
            ForEach(Course.lessons) { l in
                Button { start(l) } label: {
                    HStack(spacing: 12) {
                        Text("\(l.id)").font(Face.display(15)).frame(width: 30)
                        Text(tr(l.title)).font(Face.ui(15)).lineLimit(1)
                        Spacer()
                        if model.progress.completedLessons.contains(l.id) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.jade)
                        } else if !store.hasAccess && l.id != 1 {
                            Image(systemName: "lock.fill").foregroundStyle(Palette.muted)
                        }
                    }
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 14).frame(height: 48)
                    .slab(radius: 16, depth: 3)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
