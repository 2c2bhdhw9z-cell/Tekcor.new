import SwiftUI
import TekcorCore

/// A small fuel gauge for money (Part 1): how much of this month's cap is used.
struct FuelGauge: View {
    var spent: Double
    var cap: Double?
    var compact: Bool = false
    @Environment(Appearance.self) private var appearance

    private var state: CapState { Spending.capState(spent: spent, cap: cap) }

    private var fraction: Double {
        switch state {
        case .notSet: return 0
        case .ok(let f), .warning(let f): return min(1, f)
        case .stopped: return 1
        }
    }

    private var tint: Color {
        switch state {
        case .warning: return .orange
        case .stopped: return .red
        default: return appearance.accentColor
        }
    }

    var body: some View {
        if compact {
            ZStack {
                Circle().trim(from: 0.15, to: 0.85).stroke(Color.secondary.opacity(0.25), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                Circle().trim(from: 0.15, to: 0.15 + 0.7 * (1 - fraction))
                    .stroke(tint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                Image(systemName: "fuelpump.fill").font(.system(size: 9)).foregroundStyle(.secondary)
            }
            .rotationEffect(.degrees(90))
            .frame(width: 26, height: 26)
            .accessibilityLabel(label)
        } else {
            HStack(spacing: 12) {
                Image(systemName: "fuelpump.fill").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                    .frame(width: 32, height: 32).background(tint.gradient, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.secondary.opacity(0.18))
                            Capsule().fill(LinearGradient(colors: [tint.opacity(0.75), tint], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(6, geo.size.width * (1 - fraction)))
                        }
                    }
                    .frame(height: 8)
                    Text(label).font(.caption.weight(.medium)).foregroundStyle(.secondary)
                        .lineLimit(1).minimumScaleFactor(0.85)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }

    private var label: String {
        guard let cap else { return "Set a monthly cap to start" }
        let left = max(0, cap - spent)
        return String(format: "$%.2f left of $%.0f this month", left, cap)
    }
}
