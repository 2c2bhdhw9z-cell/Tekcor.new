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
    /// A lit-from-above gradient of the accent: a little lighter at the top, a little deeper at the bottom.
    var accentGradient: LinearGradient {
        LinearGradient(colors: [Color(accent.mixed(with: .white, amount: 0.18)), Color(accent), Color(accent.mixed(with: .black, amount: 0.12))],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    /// Text in the accent colour that stays readable on the page in both light and dark.
    var accentText: Color {
        let a = accent
        let light = Accent.readable(a, on: RGB(hex: "#F2F2F7")!), dark = Accent.readable(a, on: RGB(hex: "#1C1C1E")!)
        return Color(uiColor: UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.r, green: c.g, blue: c.b, alpha: 1)
        })
    }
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

/// Big primary button: accent gradient, soft glow, a little press, and a clearly different disabled state.
struct AccentButtonStyle: ButtonStyle {
    @Environment(Appearance.self) private var appearance
    @Environment(\.isEnabled) private var isEnabled
    var enabled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        let on = enabled && isEnabled
        configuration.label
            .font(.headline)
            .labelStyle(.titleAndIcon)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(on ? appearance.onAccent : Color.secondary)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(on ? AnyShapeStyle(appearance.accentGradient) : AnyShapeStyle(Color(uiColor: .tertiarySystemFill)))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(on ? 0.22 : 0), lineWidth: 1))
            }
            .shadow(color: on ? appearance.accentColor.opacity(configuration.isPressed ? 0.2 : 0.38) : .clear, radius: 14, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, pressed in pressed && on }
    }
}

/// Second-level action: a tinted capsule-ish button in the accent.
struct SecondaryButtonStyle: ButtonStyle {
    @Environment(Appearance.self) private var appearance
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(isEnabled ? appearance.accentText : Color.secondary)
            .background((isEnabled ? appearance.accentColor.opacity(configuration.isPressed ? 0.22 : 0.14) : Color(uiColor: .tertiarySystemFill)),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// A small pill button (Paste, Check this key).
struct PillButtonStyle: ButtonStyle {
    @Environment(Appearance.self) private var appearance
    @Environment(\.isEnabled) private var isEnabled
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .foregroundStyle(!isEnabled ? Color.secondary : prominent ? appearance.onAccent : appearance.accentText)
            .background(Capsule().fill(!isEnabled ? AnyShapeStyle(Color(uiColor: .tertiarySystemFill)) : prominent ? AnyShapeStyle(appearance.accentGradient) : AnyShapeStyle(appearance.accentColor.opacity(0.15))))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .contentShape(Capsule())
    }
}

/// Cards: the raised surface every screen uses, with a hairline edge in dark mode and a soft shadow in light.
struct CardModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    @Environment(Appearance.self) private var appearance
    var padding: CGFloat = 18
    var radius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(cardFill)
                    .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(scheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.04), lineWidth: 1))
                    .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.06), radius: 12, y: 4)
            }
    }

    private var cardFill: Color {
        switch appearance.theme {
        case .softMatcha, .warmPaper: return appearance.palette.surface
        default: return scheme == .dark ? Color(red: 0.11, green: 0.11, blue: 0.13) : .white
        }
    }
}

/// A rounded-square tile holding an SF Symbol, filled with the accent gradient (or a tint).
struct IconTile: View {
    var systemName: String
    var size: CGFloat = 40
    var tint: Color? = nil
    @Environment(Appearance.self) private var appearance

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(tint == nil ? appearance.onAccent : .white)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(tint.map { AnyShapeStyle($0.gradient) } ?? AnyShapeStyle(appearance.accentGradient)))
    }
}

/// The input well used by text fields across the app.
struct FieldWell: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var focused: Bool = false
    @Environment(Appearance.self) private var appearance

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 14)
            .frame(minHeight: 50)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(scheme == .dark ? Color.white.opacity(0.07) : Color.black.opacity(0.045)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(focused ? appearance.accentColor.opacity(0.8) : Color.clear, lineWidth: 1.5))
    }
}

/// A screen header: icon tile, big rounded title and one calm line under it.
struct ScreenHeader: View {
    var icon: String
    var title: String
    var subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            IconTile(systemName: icon, size: 52)
            Text(title).font(.system(.largeTitle, design: .rounded, weight: .bold))
            Text(subtitle).font(.body).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }
}

/// Onboarding and empty-state backdrop: the page colour with a soft accent glow at the top.
struct GlowBackground: View {
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack(alignment: .top) {
            pageColor
            RadialGradient(colors: [appearance.accentColor.opacity(scheme == .dark ? 0.35 : 0.22), .clear],
                           center: .top, startRadius: 0, endRadius: 420)
                .frame(height: 520)
                .blur(radius: 30)
                .offset(y: -140)
        }
        .ignoresSafeArea()
    }

    private var pageColor: Color {
        switch appearance.theme {
        case .softMatcha, .warmPaper: return appearance.palette.background
        default: return scheme == .dark ? .black : Color(uiColor: .systemGroupedBackground)
        }
    }
}

extension View {
    func card(padding: CGFloat = 18, radius: CGFloat = 22) -> some View { modifier(CardModifier(padding: padding, radius: radius)) }
    func fieldWell(focused: Bool = false) -> some View { modifier(FieldWell(focused: focused)) }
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
