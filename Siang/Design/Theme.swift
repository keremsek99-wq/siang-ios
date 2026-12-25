import SwiftUI
import SiangKit

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

enum Palette {
    static let cream = Color(hex: 0xFBF5EC)
    static let creamLine = Color(hex: 0xEDE3D3)
    static let creamShadow = Color(hex: 0xE3D8C6)
    static let card = Color.white
    static let night = Color(hex: 0x1F1A3D)
    static let nightCard = Color(hex: 0x2C2554)
    static let nightLine = Color(hex: 0x3D3570)
    static let nightShadow = Color(hex: 0x15112E)
    static let ink = Color(hex: 0x1F1A3D)
    static let muted = Color(hex: 0x6B6585)
    static let lavender = Color(hex: 0xB7B0D9)
    static let indigo = Color(hex: 0x4B4FD8)
    static let indigoShadow = Color(hex: 0x3236A6)
    static let indigoTint = Color(hex: 0xE9E9FD)
    static let indigoLight = Color(hex: 0x8A8FF5)
    static let saffron = Color(hex: 0xF5A524)
    static let saffronShadow = Color(hex: 0xC98100)
    static let saffronText = Color(hex: 0x9A5B00)
    static let saffronTint = Color(hex: 0xFFF0D6)
    static let saffronLight = Color(hex: 0xFFC766)
    static let jade = Color(hex: 0x12A27A)
    static let jadeShadow = Color(hex: 0x0B7655)
    static let jadeTint = Color(hex: 0xDDF5EC)
    static let jadeLight = Color(hex: 0x5BE0B5)
    static let coral = Color(hex: 0xFF7A50)

    static func fill(_ cls: ConsonantClass) -> Color {
        switch cls { case .mid: return indigo; case .high: return saffron; case .low: return jade }
    }
    static func shadow(_ cls: ConsonantClass) -> Color {
        switch cls { case .mid: return indigoShadow; case .high: return saffronShadow; case .low: return jadeShadow }
    }
    static func tint(_ cls: ConsonantClass) -> Color {
        switch cls { case .mid: return indigoTint; case .high: return saffronTint; case .low: return jadeTint }
    }
    static func text(_ cls: ConsonantClass) -> Color {
        switch cls { case .mid: return indigo; case .high: return saffronText; case .low: return jadeShadow }
    }
}

enum Face {
    static func display(_ size: CGFloat) -> Font { .custom("BricolageGrotesque-ExtraBold", size: size, relativeTo: .title) }
    static func ui(_ size: CGFloat, heavy: Bool = false) -> Font {
        .custom(heavy ? "Nunito-ExtraBold" : "Nunito-Bold", size: size, relativeTo: .body)
    }
    static func thai(_ size: CGFloat, looped: Bool = true, medium: Bool = false) -> Font {
        if !looped { return .custom("NotoSansThai-Bold", size: size, relativeTo: .title) }
        return .custom(medium ? "NotoSansThaiLooped-Medium" : "NotoSansThaiLooped-Bold", size: size, relativeTo: .title)
    }
}

/// A button that sits on a solid shadow and sinks into it when pressed.
struct ChunkyStyle: ButtonStyle {
    var fill: Color = Palette.indigo
    var shadow: Color = Palette.indigoShadow
    var text: Color = .white
    var radius: CGFloat = 18
    var depth: CGFloat = 5
    var height: CGFloat = 56

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(Face.ui(17, heavy: true))
            .foregroundStyle(text)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(shadow).offset(y: pressed ? 0 : depth))
            .offset(y: pressed ? depth : 0)
            .animation(.spring(duration: 0.15), value: pressed)
            .contentShape(Rectangle())
    }
}

/// A card that sits on its own shadow, like the buttons.
struct Slab: ViewModifier {
    var fill: Color = Palette.card
    var shadow: Color = Palette.creamShadow
    var radius: CGFloat = 22
    var depth: CGFloat = 4
    var border: Color? = nil

    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .overlay {
                if let border {
                    RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(border, lineWidth: 2)
                }
            }
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(shadow).offset(y: depth))
    }
}

extension View {
    func slab(_ fill: Color = Palette.card, shadow: Color = Palette.creamShadow, radius: CGFloat = 22, depth: CGFloat = 4, border: Color? = nil) -> some View {
        modifier(Slab(fill: fill, shadow: shadow, radius: radius, depth: depth, border: border))
    }
}

/// A round icon button used for close, back and play.
struct RoundIconButton: View {
    var systemName: String
    var size: CGFloat = 40
    var fill: Color = Palette.card
    var shadow: Color = Palette.creamShadow
    var tint: Color = Palette.muted
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.38, weight: .heavy))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background(Circle().fill(fill))
                .background(Circle().fill(shadow).offset(y: 3))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr(label))
    }
}

/// A thick progress bar with a darker inner edge.
struct ChunkyBar: View {
    var value: Double
    var fill: Color = Palette.indigo
    var track: Color = Palette.creamLine

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule().fill(fill)
                    .frame(width: max(12, geo.size.width * min(1, max(0, value))))
                    .overlay(alignment: .bottom) {
                        Capsule().fill(.black.opacity(0.14)).frame(height: 3).padding(.horizontal, 4)
                    }
            }
        }
        .frame(height: 12)
        .accessibilityElement()
        .accessibilityValue(tr("%ld percent", Int(value * 100)))
    }
}

/// Lays content out to fill the screen, and scrolls it when it does not fit,
/// as on iPhone SE or an iPhone app running on iPad.
struct FitScroll<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { geo in
            ScrollView(.vertical) {
                content
                    .frame(maxWidth: .infinity, minHeight: geo.size.height, alignment: .top)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
    }
}
