import SwiftUI
import TekcorCore

/// tekcor's design tokens (docs/design-refs/freemilk/DESIGN_SPEC.md). Dark is the reference look.
struct TK {
    let scheme: ColorScheme
    let appearance: Appearance

    var dark: Bool { scheme == .dark }
    var page: Color {
        switch appearance.theme {
        case .softMatcha, .warmPaper: return appearance.palette.background
        default: return dark ? .black : .white
        }
    }
    var surface: Color {
        switch appearance.theme {
        case .softMatcha, .warmPaper: return appearance.palette.surface
        default: return dark ? Color(white: 0.112) : Color(red: 0.957, green: 0.957, blue: 0.965)
        }
    }
    var raised: Color { dark ? Color(white: 0.176) : .white }
    var sheet: Color { dark ? Color(white: 0.137) : Color(red: 0.965, green: 0.965, blue: 0.97) }
    var hairline: Color { dark ? .white.opacity(0.07) : .black.opacity(0.06) }
    var text: Color { appearance.theme == .softMatcha || appearance.theme == .warmPaper ? appearance.palette.text : (dark ? Color(white: 0.93) : Color(white: 0.07)) }
    var secondary: Color { text.opacity(0.55) }
    var tertiary: Color { text.opacity(0.36) }
    static let done = Color(red: 0.30, green: 0.85, blue: 0.39)
    static let added = Color(red: 0.30, green: 0.85, blue: 0.39)
    static let removed = Color(red: 0.90, green: 0.28, blue: 0.30)
}


extension View {
    /// The page colour behind a whole screen.
    func tkPage() -> some View { modifier(TKPage()) }
}

struct TKPage: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    @Environment(Appearance.self) private var appearance
    func body(content: Content) -> some View {
        content.background(TK(scheme: scheme, appearance: appearance).page.ignoresSafeArea())
    }
}

/// Reads the tokens for the current scheme.
struct WithTK<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(Appearance.self) private var appearance
    @ViewBuilder var content: (TK) -> Content
    var body: some View { content(TK(scheme: scheme, appearance: appearance)) }
}

/// A 44 pt glass circle with an SF Symbol (back, close, globe, menu…).
struct GlassCircle: View {
    var systemName: String
    var accentGlyph = false
    var size: CGFloat = 44
    var label: String
    var action: () -> Void
    @Environment(Appearance.self) private var appearance

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(accentGlyph ? appearance.accentColor : Color.primary)
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: Circle())
        .accessibilityLabel(label)
    }
}

/// A glass pill with optional icon and text (top-right controls, Sign out, branch).
struct GlassPill<Label: View>: View {
    var action: () -> Void
    @ViewBuilder var label: () -> Label

    var body: some View {
        Button(action: action) {
            label()
                .font(.system(size: 16, weight: .semibold))
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: Capsule())
    }
}

/// The accent pill (New, More Ideas, Set): accent fill, text black or white by contrast.
struct AccentPillStyle: ButtonStyle {
    @Environment(Appearance.self) private var appearance
    @Environment(\.isEnabled) private var isEnabled
    var height: CGFloat = 46

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .padding(.horizontal, 20)
            .frame(minHeight: height)
            .foregroundStyle(appearance.onAccent)
            .background(Capsule().fill(appearance.accentColor.opacity(isEnabled ? 1 : 0.3)))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, p in p }
    }
}

/// A rounded settings-style row container on a sheet (radius 22).
struct TKRow<Content: View>: View {
    var radius: CGFloat = 22
    var minHeight: CGFloat = 56
    @ViewBuilder var content: () -> Content
    @Environment(\.colorScheme) private var scheme
    @Environment(Appearance.self) private var appearance

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        content()
            .padding(.horizontal, 18).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(t.raised))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(t.hairline))
    }
}

/// Small caps section header (PROJECT, MCP SERVERS…).
struct TKCaps: View {
    var text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased()).font(.system(size: 13, weight: .regular)).foregroundStyle(.secondary)
            .padding(.leading, 4).padding(.top, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// tekcor's fuel gauge: a rounded glass tank with a cap and tick marks, filled with the accent from the bottom.
/// Never a bottle or cup (PLAN Part 1).
struct FuelTank: View {
    var fraction: Double            // fuel left, 0...1
    var width: CGFloat = 44
    var height: CGFloat = 58
    var tint: Color
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let body = RoundedRectangle(cornerRadius: width * 0.26, style: .continuous)
        VStack(spacing: 2) {
            Capsule().fill(Color.primary.opacity(0.35)).frame(width: width * 0.36, height: height * 0.07)
            ZStack(alignment: .bottom) {
                body.fill(Color.primary.opacity(scheme == .dark ? 0.06 : 0.04))
                GeometryReader { g in
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        LinearGradient(colors: [tint.opacity(0.75), tint], startPoint: .top, endPoint: .bottom)
                            .frame(height: max(2, g.size.height * min(1, max(0, fraction))))
                    }
                }
                .clipShape(body)
                VStack(spacing: height * 0.17) {
                    ForEach(0..<3) { _ in Capsule().fill(Color.primary.opacity(0.22)).frame(width: width * 0.22, height: 1.5) }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                .padding(.trailing, width * 0.12)
                body.strokeBorder(LinearGradient(colors: [.white.opacity(scheme == .dark ? 0.5 : 0.9), .primary.opacity(0.18)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5)
                // Glass highlight.
                RoundedRectangle(cornerRadius: width * 0.1).fill(.white.opacity(scheme == .dark ? 0.18 : 0.5))
                    .frame(width: width * 0.1).padding(.vertical, height * 0.14)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.leading, width * 0.14)
            }
        }
        .frame(width: width, height: height)
        .accessibilityHidden(true)
    }
}

/// The 22 pt context meter: how full the AI's memory is for this chat, up to the summing-up point.
struct ContextRing: View {
    var fraction: Double
    var size: CGFloat = 22
    @Environment(Appearance.self) private var appearance

    var body: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.15), lineWidth: 2.5)
            Circle().trim(from: 0, to: min(1, max(0.02, fraction)))
                .stroke(fraction > 0.85 ? Color.orange : appearance.accentColor, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: size, height: size)
    }
}
