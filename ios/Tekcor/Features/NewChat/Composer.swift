import SwiftUI
import TekcorCore

/// The one rounded chat bar (Part 2 rule 2): field on top; + , Quick/Guided, context meter, fuel, Send below.
struct Composer: View {
    @Binding var draft: String
    @Binding var mode: BuildMode
    var placeholder: String
    var canSend: Bool
    var context: Double? = nil
    var onContext: () -> Void = {}
    var onPlus: (() -> Void)? = nil
    var send: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @State private var showFuel = false

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        VStack(alignment: .leading, spacing: 12) {
            TextField(placeholder, text: $draft, axis: .vertical)
                .font(.system(size: 16))
                .lineLimit(1...6)
                .tint(appearance.accentColor)
                .accessibilityIdentifier("chatField")
            HStack(spacing: 10) {
                if let onPlus {
                    Button(action: onPlus) {
                        Image(systemName: "plus").font(.system(size: 15, weight: .semibold)).foregroundStyle(t.text)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(t.text.opacity(0.08)))
                            .overlay(Circle().strokeBorder(t.hairline))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Attach or bring in")
                }
                ModeSwitch(mode: $mode)
                Spacer(minLength: 4)
                if let context {
                    Button(action: onContext) { ContextRing(fraction: context) }
                        .buttonStyle(.plain)
                        .frame(minWidth: 32, minHeight: 32)
                        .accessibilityLabel("AI memory \(Int(context * 100))% full")
                }
                Button { showFuel = true } label: { miniFuel }
                    .buttonStyle(.plain)
                    .frame(minWidth: 30, minHeight: 32)
                    .accessibilityLabel("Fuel")
                    .popover(isPresented: $showFuel) { FuelPopover().presentationCompactAdaptation(.popover) }
                Button(action: send) {
                    Image(systemName: "arrow.up").font(.system(size: 16, weight: .bold))
                        .foregroundStyle(sendEnabled ? appearance.onAccent : appearance.onAccent.opacity(0.5))
                        .frame(width: 44, height: 36)
                        .background(Capsule().fill(appearance.accentColor.opacity(sendEnabled ? 1 : 0.28)))
                }
                .buttonStyle(.plain)
                .disabled(!sendEnabled)
                .accessibilityLabel("Send")
                .sensoryFeedback(.impact(weight: .medium), trigger: draft.isEmpty) { old, new in !old && new }
            }
        }
        .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 12)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(t.surface))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(t.hairline))
        .shadow(color: .black.opacity(t.dark ? 0.4 : 0.08), radius: 18, y: 6)
    }

    private var miniFuel: some View {
        let cap = model.settings.monthlyCapUsd
        let left = cap.map { max(0, 1 - model.spentThisMonth / max($0, 0.01)) } ?? 0
        return FuelArc(fraction: left, size: 22, lineWidth: 2.5, tint: appearance.accentColor, showsPercent: false)
    }

    private var sendEnabled: Bool { canSend && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

/// Quick / Guided as one small capsule switch.
struct ModeSwitch: View {
    @Binding var mode: BuildMode
    @Environment(Appearance.self) private var appearance

    var body: some View {
        HStack(spacing: 0) {
            ForEach(BuildMode.allCases, id: \.self) { m in
                Button { withAnimation(.snappy) { mode = m } } label: {
                    Text(m.title).font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 11).frame(height: 30)
                        .foregroundStyle(mode == m ? appearance.onAccent : Color.secondary)
                        .background(Capsule().fill(mode == m ? appearance.accentColor : .clear))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .frame(minHeight: 36)
            }
        }
        .padding(.horizontal, 3)
        .background(Capsule().fill(Color.primary.opacity(0.07)))
        .sensoryFeedback(.selection, trigger: mode)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Build mode")
    }
}

/// Tapping the mini fuel gauge: money left this month and when it resets.
struct FuelPopover: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    var body: some View {
        let cap = model.settings.monthlyCapUsd
        let left = cap.map { max(0, 1 - model.spentThisMonth / max($0, 0.01)) } ?? 0
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Fuel this month").font(.system(size: 15, weight: .semibold))
                Spacer()
                Text(cap == nil ? "No cap" : "\(Int(left * 100))% left").font(.system(size: 13)).foregroundStyle(.secondary)
            }
            ProgressView(value: left).tint(appearance.accentColor)
            Text(cap.map { String(format: "$%.2f of $%.0f left. tekcor warns at 80%% and stops at 100%%. Refills on the 1st.", max(0, $0 - model.spentThisMonth), $0) } ?? "Set a monthly cap in Settings.")
                .font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(width: 300)
    }
}
