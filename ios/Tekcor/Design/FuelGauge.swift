import SwiftUI
import UIKit

/// The fuel gauge: how much of this month's spending cap is used (Part 1, Part 2 rule 3).
/// It shows money, never tokens, and is separate from the context meter that comes later.
struct FuelGauge: View {
    @Environment(Appearance.self) private var appearance

    /// How this gauge is drawn: a thin bar in a row, a tick strip as the page's headline
    /// number, or the one-line capsule used inside a control row.
    enum Style {
        case bar
        case ticks
        case compact
    }

    private let spent: Double
    private let cap: Double?
    private let style: Style

    init(spent: Double, cap: Double?, compact: Bool = false) {
        self.spent = spent
        self.cap = cap
        self.style = compact ? .compact : .bar
    }

    init(spent: Double, cap: Double?, style: Style) {
        self.spent = spent
        self.cap = cap
        self.style = style
    }

    private enum Level {
        case notSet
        case calm
        case warning
        case stopped
    }

    private var fraction: Double {
        guard let cap, cap > 0 else { return 0 }
        return min(1, max(0, spent / cap))
    }

    private var level: Level {
        guard cap != nil else { return .notSet }
        if fraction >= 1 { return .stopped }
        if fraction >= 0.8 { return .warning }
        return .calm
    }

    private var tint: Color {
        switch level {
        case .notSet: return .secondary
        case .warning: return .orange
        case .stopped: return .red
        case .calm: return appearance.accentColor
        }
    }

    private var headline: String {
        guard let cap else { return "No spending cap yet" }
        switch level {
        case .stopped:
            return "Cap reached"
        default:
            return "\(Format.money(max(0, cap - spent))) left"
        }
    }

    private var detail: String {
        guard let cap else { return "Set one in Settings" }
        return "of \(Format.money(cap)) this month"
    }

    private var tickHeadline: String {
        cap == nil ? "No cap" : headline
    }

    private var label: String {
        guard let cap else { return "No spending cap yet" }
        let left = max(0, cap - spent)
        switch level {
        case .stopped:
            return "This month's cap is used up"
        case .warning:
            return "\(Format.money(left)) left this month, nearly there"
        default:
            return "\(Format.money(left)) left of \(Format.money(cap)) this month"
        }
    }

    private var compactLabel: String {
        guard let cap else { return "No cap" }
        return Format.money(max(0, cap - spent))
    }

    var body: some View {
        switch style {
        case .compact:
            HStack(spacing: 6) {
                Image(systemName: "fuelpump.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(tint)
                Text(compactLabel)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 32)
            .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)

        case .ticks:
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(tickHeadline)
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(appearance.palette.text)
                        if cap != nil {
                            Text("left")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(appearance.palette.secondaryText)
                        }
                    }
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(appearance.palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                tickStrip
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(appearance.accentTint,
                        in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)

        case .bar:
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Image(systemName: "fuelpump.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(tint)
                    Text(headline)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(appearance.palette.text)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(appearance.palette.secondaryText)
                    Spacer(minLength: 4)
                    if cap != nil {
                        Text("\(Int((fraction * 100).rounded()))%")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(tint)
                            .monospacedDigit()
                    }
                }
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.08))
                        Capsule()
                            .fill(tint)
                            .frame(width: max(6, geometry.size.width * fraction))
                    }
                }
                .frame(height: 7)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
        }
    }

    /// Seven marks, filled as the cap is used: a fuel gauge rather than a progress bar.
    private var tickStrip: some View {
        let marks = 7
        let used = fraction <= 0 ? 0 : max(1, Int((fraction * Double(marks)).rounded(.up)))
        return HStack(alignment: .center, spacing: 3) {
            ForEach(0..<marks, id: \.self) { index in
                Capsule()
                    .fill(index < used ? tint : appearance.palette.text.opacity(0.12))
                    .frame(width: 4, height: 28)
            }
        }
        .accessibilityHidden(true)
    }
}
