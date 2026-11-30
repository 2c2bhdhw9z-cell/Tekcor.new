import Foundation
import Observation
import SwiftUI
import UIKit

/// A colour as plain numbers, so the accent's shades can be worked out without asking
/// SwiftUI what a colour is. Also what gets saved to tekcor-data, as a hex string.
struct RGB: Hashable, Codable {
    var r: Double
    var g: Double
    var b: Double

    init(r: Double, g: Double, b: Double) {
        self.r = min(max(r, 0), 1)
        self.g = min(max(g, 0), 1)
        self.b = min(max(b, 0), 1)
    }

    init?(hex: String) {
        var text = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("#") { text.removeFirst() }
        guard text.count == 6, let value = UInt32(text, radix: 16) else { return nil }
        self.init(r: Double((value >> 16) & 0xFF) / 255,
                  g: Double((value >> 8) & 0xFF) / 255,
                  b: Double(value & 0xFF) / 255)
    }

    var hex: String {
        String(format: "#%02X%02X%02X",
               Int((r * 255).rounded()),
               Int((g * 255).rounded()),
               Int((b * 255).rounded()))
    }

    func mixed(with other: RGB, amount: Double) -> RGB {
        let t = min(max(amount, 0), 1)
        return RGB(r: r + (other.r - r) * t,
                   g: g + (other.g - g) * t,
                   b: b + (other.b - b) * t)
    }

    /// WCAG relative luminance, used to pick readable text on the accent.
    var luminance: Double {
        func channel(_ value: Double) -> Double {
            value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
    }

    func contrast(with other: RGB) -> Double {
        let first = luminance
        let second = other.luminance
        return (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }
}

/// The colour choice, kept separate from the theme (Part 2).
enum Accent {
    static let presets: [RGB] = [
        RGB(r: 0.95, g: 0.33, b: 0.49),   // pink
        RGB(r: 0.94, g: 0.49, b: 0.31),   // coral
        RGB(r: 0.91, g: 0.64, b: 0.09),   // amber
        RGB(r: 0.18, g: 0.64, b: 0.35),   // green
        RGB(r: 0.12, g: 0.60, b: 0.65),   // teal
        RGB(r: 0.18, g: 0.49, b: 0.89),   // sky
        RGB(r: 0.36, g: 0.36, b: 0.88),   // indigo
        RGB(r: 0.61, g: 0.32, b: 0.85),   // violet
    ]

    static let defaultAccent = presets[0]

    private static let nearBlack = RGB(r: 0.06, g: 0.06, b: 0.07)
    private static let white = RGB(r: 1, g: 1, b: 1)

    /// Black or white, whichever reads better on the accent. Never both unreadable.
    static func text(on accent: RGB) -> RGB {
        accent.contrast(with: nearBlack) >= accent.contrast(with: white) ? nearBlack : white
    }

    /// The softer shade tekcor tints cards and the play button with.
    static func muted(_ accent: RGB) -> RGB {
        accent.mixed(with: white, amount: 0.38)
    }

    static func isPreset(_ colour: RGB) -> Bool {
        presets.contains { $0.hex == colour.hex }
    }
}

/// Theme and colour are two separate choices (Part 2, Part 3 Step 1).
enum ThemeChoice: String, Codable, CaseIterable, Identifiable, Hashable {
    case system
    case light
    case dark
    case softMatcha
    case warmPaper

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "Automatic"
        case .light: return "Light"
        case .dark: return "Dark"
        case .softMatcha: return "Soft Matcha"
        case .warmPaper: return "Warm Paper"
        }
    }

    var detail: String {
        switch self {
        case .system: return "Follows your iPhone"
        case .light: return "Bright, all the time"
        case .dark: return "Dim, all the time"
        case .softMatcha: return "Calm green"
        case .warmPaper: return "Warm cream"
        }
    }

    /// nil means "leave it to iOS", which is what Automatic needs.
    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light, .softMatcha, .warmPaper: return .light
        }
    }

    var coloursThePage: Bool {
        switch self {
        case .softMatcha, .warmPaper: return true
        case .system, .light, .dark: return false
        }
    }
}

struct Palette {
    var background: Color
    var surface: Color
    var text: Color
    var secondaryText: Color
    var hairline: Color

    static func of(_ theme: ThemeChoice) -> Palette {
        switch theme {
        case .system, .light, .dark:
            return Palette(background: Color(uiColor: .systemGroupedBackground),
                           surface: Color(uiColor: .secondarySystemGroupedBackground),
                           text: .primary,
                           secondaryText: .secondary,
                           hairline: Color.primary.opacity(0.08))
        case .softMatcha:
            return Palette(background: Color(RGB(r: 0.92, g: 0.94, b: 0.88)),
                           surface: Color(RGB(r: 0.97, g: 0.98, b: 0.95)),
                           text: Color(RGB(r: 0.13, g: 0.19, b: 0.12)),
                           secondaryText: Color(RGB(r: 0.37, g: 0.43, b: 0.34)),
                           hairline: Color(RGB(r: 0.13, g: 0.19, b: 0.12)).opacity(0.10))
        case .warmPaper:
            return Palette(background: Color(RGB(r: 0.96, g: 0.93, b: 0.87)),
                           surface: Color(RGB(r: 0.99, g: 0.97, b: 0.93)),
                           text: Color(RGB(r: 0.23, g: 0.18, b: 0.13)),
                           secondaryText: Color(RGB(r: 0.48, g: 0.41, b: 0.33)),
                           hairline: Color(RGB(r: 0.23, g: 0.18, b: 0.13)).opacity(0.10))
        }
    }
}

/// The app-wide look, in one place. Changing either choice updates every screen at once.
@MainActor
@Observable
final class Appearance {
    var theme: ThemeChoice = .system
    var accent: RGB = Accent.defaultAccent

    var palette: Palette { Palette.of(theme) }
    var accentColor: Color { Color(accent) }
    var onAccent: Color { Color(Accent.text(on: accent)) }
    var mutedAccent: Color { Color(Accent.muted(accent)) }
    var accentTint: Color { Color(accent).opacity(0.14) }
}

extension Color {
    init(_ rgb: RGB) {
        self.init(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b, opacity: 1)
    }

    /// Back to plain numbers for a colour that came from Apple's own picker.
    var rgb: RGB {
        let ui = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        ui.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return RGB(r: Double(red), g: Double(green), b: Double(blue))
    }
}

// MARK: - The pieces every screen is built from

/// A calm card: one rounded surface with a hairline edge.
struct Card<Content: View>: View {
    @Environment(Appearance.self) private var appearance
    private let padding: CGFloat
    private let content: Content

    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(appearance.palette.surface,
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(appearance.palette.hairline)
            }
    }
}

/// The one big button per screen, in the accent colour (rule 6: fingertip-sized).
struct PrimaryButton: View {
    @Environment(Appearance.self) private var appearance

    private let title: String
    private let enabled: Bool
    private let busy: Bool
    private let action: () -> Void

    init(_ title: String, enabled: Bool = true, busy: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.enabled = enabled
        self.busy = busy
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                Text(title).opacity(busy ? 0 : 1)
                if busy { ProgressView().tint(appearance.onAccent) }
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(enabled ? appearance.onAccent : appearance.palette.secondaryText)
            .background(enabled ? appearance.accentColor : Color(uiColor: .tertiarySystemFill),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled || busy)
    }
}

/// Fingertip-sized round icon button.
struct CircleIconButton: View {
    private let systemName: String
    private let size: CGFloat
    private let tint: Color
    private let action: () -> Void

    init(_ systemName: String, size: CGFloat = 44, tint: Color = .primary, action: @escaping () -> Void) {
        self.systemName = systemName
        self.size = size
        self.tint = tint
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .contentShape(Circle())
                .background(Color(uiColor: .tertiarySystemFill), in: Circle())
        }
        .buttonStyle(.plain)
    }
}

/// What a screen with nothing on it yet says. It never promises a "coming soon" feature:
/// it says what is true now (design rule 10).
struct EmptyState: View {
    /// One small drawing per empty screen, so three empty tabs never look like the same tab.
    enum Art {
        case symbol(String)
        case preview
        case plan
        case canvas
        case chat
    }

    @Environment(Appearance.self) private var appearance

    private let art: Art
    private let title: String
    private let message: String

    init(systemImage: String, title: String, message: String) {
        self.art = .symbol(systemImage)
        self.title = title
        self.message = message
    }

    init(art: Art, title: String, message: String) {
        self.art = art
        self.title = title
        self.message = message
    }

    var body: some View {
        VStack(spacing: 14) {
            EmptyArt(art: art)
            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(appearance.palette.secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 30)
        .frame(maxWidth: .infinity)
    }
}

/// Thin line drawings, drawn from shapes so they stay sharp at any text size.
struct EmptyArt: View {
    @Environment(Appearance.self) private var appearance

    let art: EmptyState.Art

    var body: some View {
        ZStack {
            switch art {
            case .symbol(let name):
                Image(systemName: name)
                    .font(.system(size: 34, weight: .light))
                    .foregroundStyle(appearance.accentColor)
            case .preview:
                phone
            case .plan:
                checklist
            case .canvas:
                board
            case .chat:
                bubbles
            }
        }
        .frame(height: 76)
        .accessibilityHidden(true)
    }

    private var phone: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(appearance.accentColor.opacity(0.5), lineWidth: 1.5)
                .frame(width: 46, height: 70)
            VStack(alignment: .leading, spacing: 5) {
                Capsule().fill(appearance.accentColor.opacity(0.5)).frame(width: 22, height: 4)
                Capsule().fill(appearance.accentColor.opacity(0.22)).frame(width: 26, height: 4)
                Capsule().fill(appearance.accentColor.opacity(0.22)).frame(width: 16, height: 4)
            }
            .offset(y: -2)
        }
    }

    private var checklist: some View {
        VStack(alignment: .leading, spacing: 9) {
            checklistRow(done: true, width: 58)
            checklistRow(done: true, width: 44)
            checklistRow(done: false, width: 52)
        }
    }

    private func checklistRow(done: Bool, width: CGFloat) -> some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .strokeBorder(appearance.accentColor.opacity(done ? 0.85 : 0.3), lineWidth: 1.4)
                    .frame(width: 15, height: 15)
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(appearance.accentColor)
                }
            }
            Capsule()
                .fill(appearance.accentColor.opacity(done ? 0.3 : 0.13))
                .frame(width: width, height: 5)
        }
    }

    private var board: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(appearance.accentColor.opacity(0.28),
                              style: StrokeStyle(lineWidth: 1.3, dash: [3.5, 3.5]))
                .frame(width: 88, height: 64)
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(appearance.accentColor.opacity(0.16))
                .frame(width: 34, height: 24)
                .offset(x: -16, y: -8)
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(appearance.accentColor.opacity(0.3))
                .frame(width: 28, height: 20)
                .offset(x: 18, y: 12)
        }
    }

    private var bubbles: some View {
        VStack(alignment: .trailing, spacing: 7) {
            Capsule()
                .fill(appearance.accentColor.opacity(0.5))
                .frame(width: 54, height: 15)
            Capsule()
                .fill(appearance.accentColor.opacity(0.18))
                .frame(width: 38, height: 15)
                .frame(maxWidth: .infinity, alignment: .leading)
            Capsule()
                .fill(appearance.accentColor.opacity(0.32))
                .frame(width: 46, height: 15)
        }
        .frame(width: 96)
    }
}

/// The 5-second Undo, over the bottom of the screen (design rule 7).
struct UndoToast: View {
    @Environment(Appearance.self) private var appearance

    private let text: String
    private let undo: () -> Void

    init(text: String, undo: @escaping () -> Void) {
        self.text = text
        self.undo = undo
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(text)
                .font(.subheadline)
                .lineLimit(2)
            Spacer(minLength: 8)
            Button("Undo", action: undo)
                .font(.subheadline.bold())
                .foregroundStyle(appearance.accentColor)
                .frame(minWidth: 44, minHeight: 44)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .background(.regularMaterial, in: Capsule())
        .overlay { Capsule().strokeBorder(appearance.palette.hairline) }
        .padding(.horizontal, 16)
        .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
    }
}

struct ProjectBadge: View {
    @Environment(Appearance.self) private var appearance

    private let initial: String
    private let size: CGFloat

    init(_ initial: String, size: CGFloat = 40) {
        self.initial = initial
        self.size = size
    }

    var body: some View {
        Text(initial)
            .font(.headline)
            .foregroundStyle(appearance.accentColor)
            .frame(width: size, height: size)
            .background(appearance.accentColor.opacity(0.16),
                        in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
    }
}

/// A small line of explanation under a control. Plain, never an error code.
struct Footnote: View {
    private let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct ThemedScreen: ViewModifier {
    @Environment(Appearance.self) private var appearance

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(appearance.palette.background)
    }
}

extension View {
    func themedScreen() -> some View { modifier(ThemedScreen()) }
}
