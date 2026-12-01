import SwiftUI
import TekcorCore

/// The meter left of Send: Plan Mode, fuel left this month, and the context window (tap through for detail).
struct UsagePopover: View {
    let slug: String
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @State private var path: [String] = LaunchOptions.screen == "workspace-context-detail" ? ["context"] : []

    var body: some View {
        let fraction = model.contextFraction(slug)
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: 14) {
                Toggle(isOn: Binding(get: { model.planMode[slug] == true }, set: { model.setPlanMode($0, for: slug) })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Plan Mode").tkFont(15, weight: .semibold)
                        Text("Plan first; nothing changes until you tap Implement.").tkFont(12).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .tint(appearance.accentColor)
                .accessibilityIdentifier("planModeToggle")
                Divider()
                VStack(alignment: .leading, spacing: 6) {
                    FuelGauge(spent: model.spentThisMonth, cap: model.settings.monthlyCapUsd)
                    Text(resetLine).tkFont(12).foregroundStyle(.secondary)
                }
                Divider()
                NavigationLink(value: "context") {
                    HStack {
                        Text("Context window").tkFont(15)
                        Spacer()
                        Text("\(Int((fraction * 100).rounded()))%").tkFont(15).foregroundStyle(fraction >= ChatContext.warnAt ? Color.orange : .secondary).monospacedDigit()
                        Image(systemName: "chevron.right").tkFont(12, weight: .semibold).foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("contextWindowRow")
            }
            .padding(18)
            .navigationDestination(for: String.self) { _ in ContextDetail(slug: slug) }
            .toolbar(.hidden, for: .navigationBar)
        }
        .frame(width: 310, height: path.isEmpty ? 250 : 520)
    }

    /// Fuel is a monthly cap: it fills again on the 1st (in the owner's time zone).
    private var resetLine: String {
        guard let cap = model.settings.monthlyCapUsd else { return "Set a monthly cap in Settings." }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: model.settings.timeZone) ?? .current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
        let next = cal.date(byAdding: .month, value: 1, to: start) ?? Date()
        let left = max(0, cap - model.spentThisMonth)
        return "$\(String(format: "%.2f", left)) left of $\(String(format: "%.0f", cap)). Fills up again \(next.formatted(.dateTime.day().month(.abbreviated)))."
    }
}

/// Context Window: a big ring, what it means, tokens used of the window, when it compacts, and Compact Now.
struct ContextDetail: View {
    let slug: String
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    private var parts: [ContextPart] {
        let fixed = model.contextParts[slug] ?? []
        let chat = max(0, model.contextUsed(slug).tokens - fixed.reduce(0) { $0 + $1.tokens })
        return ([ContextPart(id: "messages", tokens: chat)] + fixed).filter { $0.tokens > 0 }
    }

    /// System, Messages, Files, Tools.
    private var groups: [ContextPart] {
        func sum(_ ids: [String]) -> Int { parts.filter { ids.contains($0.id) }.reduce(0) { $0 + $1.tokens } }
        return [ContextPart(id: "System", tokens: sum(["instructions", "rules", "notes", "remember", "database"])),
                ContextPart(id: "Messages", tokens: sum(["messages"])),
                ContextPart(id: "Files", tokens: sum(["canvas"])),
                ContextPart(id: "Tools", tokens: sum(["tools", "skills"]))].filter { $0.tokens > 0 }
    }

    var body: some View {
        let used = model.contextUsed(slug)
        let window = model.contextWindow
        let fraction = ChatContext.fraction(used: used.tokens, window: window)
        ScrollView {
            VStack(spacing: 16) {
                ZStack {
                    ContextRing(fraction: fraction, size: 120, lineWidth: 10)
                    Text("\(Int((fraction * 100).rounded()))%").tkFont(28, weight: .semibold).monospacedDigit()
                }
                .padding(.top, 6)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(Int((fraction * 100).rounded())) percent of the context window used")
                Text("Everything the AI reads with each message: this chat, your rules and notes, the Canvas list and its tools. When it fills, older messages get summed up so the chat can go on.")
                    .tkFont(13).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 4) {
                    Text("\(ChatContext.short(used.tokens)) / \(ChatContext.short(window)) tokens").tkFont(15, weight: .semibold).monospacedDigit()
                    Text("Compacts on its own at \(ChatContext.short(Int(Double(window) * ChatContext.autoCompactAt)))").tkFont(12).foregroundStyle(.secondary)
                    Text(used.measured ? "Counted by OneProvider on the last reply." : "Estimated until the first reply comes back.").tkFont(11).foregroundStyle(.tertiary)
                }
                if !groups.isEmpty {
                    let total = max(1, groups.reduce(0) { $0 + $1.tokens })
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(groups) { g in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(g.id).tkFont(13)
                                    Spacer()
                                    Text(ChatContext.short(g.tokens)).tkFont(12).foregroundStyle(.secondary).monospacedDigit()
                                }
                                FuelBar(fraction: Double(g.tokens) / Double(total), tint: appearance.accentColor, height: 4)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                Button { Task { await model.compactChat(slug) } } label: { Text("Compact Now").frame(maxWidth: .infinity) }
                    .buttonStyle(AccentPillStyle(height: 44))
                    .disabled(!model.canCompact(slug))
                    .accessibilityIdentifier("compactButton")
                if !model.canCompact(slug) {
                    Text("Compact needs more than \(ChatContext.keepRecent) messages.").tkFont(11).foregroundStyle(.tertiary)
                }
                Button("Continue in a new chat") { Task { await model.continueInNewChat(slug) } }
                    .tkFont(14, weight: .semibold).foregroundStyle(appearance.accentText)
                    .frame(minHeight: 36)
            }
            .padding(18)
        }
        .navigationTitle("Context Window")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}
