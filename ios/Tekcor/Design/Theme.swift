import SwiftUI
import TekcorCore

extension Color {
    init(_ rgb: RGB) { self.init(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b, opacity: 1) }

    /// Back to plain numbers so the accent maths can run on any colour, including a custom one.
    var rgb: RGB {
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return RGB(r: Double(r), g: Double(g), b: Double(b))
    }
}

/// Colours for one theme. Light/Dark/Automatic use Apple's system colours.
struct Palette {
    var scheme: ColorScheme?
    var background: Color
    var surface: Color
    var text: Color
    var secondary: Color

    static func of(_ theme: ThemeChoice) -> Palette {
        switch theme {
        case .system:
            return Palette(scheme: nil, background: Color(uiColor: .systemGroupedBackground),
                           surface: Color(uiColor: .secondarySystemGroupedBackground), text: .primary, secondary: .secondary)
        case .light:
            return Palette(scheme: .light, background: Color(uiColor: .systemGroupedBackground),
                           surface: Color(uiColor: .secondarySystemGroupedBackground), text: .primary, secondary: .secondary)
        case .dark:
            return Palette(scheme: .dark, background: Color(uiColor: .systemGroupedBackground),
                           surface: Color(uiColor: .secondarySystemGroupedBackground), text: .primary, secondary: .secondary)
        case .softMatcha:
            return Palette(scheme: .light, background: Color(RGB(hex: "#EAF0E1")!), surface: Color(RGB(hex: "#F6F9F1")!),
                           text: Color(RGB(hex: "#22301F")!), secondary: Color(RGB(hex: "#5E6E57")!))
        case .warmPaper:
            return Palette(scheme: .light, background: Color(RGB(hex: "#F4ECDD")!), surface: Color(RGB(hex: "#FBF6EC")!),
                           text: Color(RGB(hex: "#3A2F22")!), secondary: Color(RGB(hex: "#7A6A55")!))
        }
    }
}

/// Theme and accent are two separate choices (Part 2). Changing either updates the whole app at once.
@Observable
final class Appearance {
    var theme: ThemeChoice = .system
    var accent: RGB = Accent.defaultAccent

    var palette: Palette { Palette.of(theme) }
    var accentColor: Color { Color(accent) }
    var onAccent: Color { Color(Accent.textColor(on: accent)) }
    var mutedAccent: Color { Color(Accent.muted(accent)) }
    var mutedAccentLight: Color { Color(accent.mixed(with: .white, amount: 0.78)) }
}

/// Fingertip-sized round icon button (design rule 6).
struct CircleIconButton: View {
    var systemName: String
    var size: CGFloat = 44
    var tint: Color = .primary
    var background: Color = Color(uiColor: .tertiarySystemFill)
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background(background, in: Circle())
        }
        .buttonStyle(.plain)
        .contentShape(Circle())
    }
}

/// Big, calm primary button in the accent colour.
struct AccentButtonStyle: ButtonStyle {
    @Environment(Appearance.self) private var appearance
    var enabled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(appearance.onAccent)
            .background(appearance.accentColor.opacity(enabled ? (configuration.isPressed ? 0.8 : 1) : 0.35),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// The 5-second Undo toast (design rule 7).
struct UndoToast: View {
    var text: String
    var undo: () -> Void
    @Environment(Appearance.self) private var appearance

    var body: some View {
        HStack {
            Text(text).font(.subheadline).lineLimit(2)
            Spacer()
            Button("Undo", action: undo).font(.subheadline.bold()).foregroundStyle(appearance.accentColor)
                .frame(minWidth: 44, minHeight: 44)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(.regularMaterial, in: Capsule())
        .padding(.horizontal, 16)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

/// Soft Matcha and Warm Paper tint the page backgrounds; the system themes keep Apple's own colours.
struct ThemedBackground: ViewModifier {
    @Environment(Appearance.self) private var appearance

    func body(content: Content) -> some View {
        switch appearance.theme {
        case .softMatcha, .warmPaper:
            content.scrollContentBackground(.hidden).background(appearance.palette.background)
        default:
            content
        }
    }
}

extension View {
    func themedBackground() -> some View { modifier(ThemedBackground()) }
}
