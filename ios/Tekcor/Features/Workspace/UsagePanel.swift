import SwiftUI
import TekcorCore

/// The meter left of Send: Plan Mode, fuel left, and the context window (tap through for detail).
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
                FuelGauge(fuel: model.prepaidFuel)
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
        .frame(width: 310, height: path.isEmpty ? 200 : 430)
        .task { await model.loadKeyBalance() }
    }
}

/// Context Window, kept small: a little ring, tokens used of the window, when it compacts, what takes the room, Compact Now.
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
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    ZStack {
                        ContextRing(fraction: fraction, size: 46, lineWidth: 5)
                        Text("\(Int((fraction * 100).rounded()))%").tkFont(12, weight: .semibold).monospacedDigit()
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(Int((fraction * 100).rounded())) percent of the context window used")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(ChatContext.short(used.tokens)) / \(ChatContext.short(window)) tokens").tkFont(14, weight: .semibold).monospacedDigit()
                        Text("Compacts on its own at \(ChatContext.short(Int(Double(window) * ChatContext.autoCompactAt)))").tkFont(11).foregroundStyle(.secondary)
                        Text(used.measured ? "Counted by OneProvider on the last reply." : "Estimated until the first reply comes back.").tkFont(10).foregroundStyle(.tertiary)
                    }
                    Spacer(minLength: 0)
                }
                Text("Everything the AI reads with each message: this chat, your rules and notes, the Canvas list and its tools. When it fills, older messages get summed up so the chat can go on.")
                    .tkFont(11).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if !groups.isEmpty {
                    let total = max(1, groups.reduce(0) { $0 + $1.tokens })
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(groups) { g in
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(g.id).tkFont(12)
                                    Spacer()
                                    Text(ChatContext.short(g.tokens)).tkFont(11).foregroundStyle(.secondary).monospacedDigit()
                                }
                                FuelBar(fraction: Double(g.tokens) / Double(total), tint: appearance.accentColor, height: 3)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                Button { Task { await model.compactChat(slug) } } label: { Text("Compact Now").frame(maxWidth: .infinity) }
                    .buttonStyle(AccentPillStyle(height: 38))
                    .disabled(!model.canCompact(slug))
                    .accessibilityIdentifier("compactButton")
                if !model.canCompact(slug) {
                    Text("Compact needs more than \(ChatContext.keepRecent) messages.").tkFont(10).foregroundStyle(.tertiary)
                }
                Button("Continue in a new chat") { Task { await model.continueInNewChat(slug) } }
                    .tkFont(13, weight: .semibold).foregroundStyle(appearance.accentText)
                    .frame(minHeight: 32)
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
        }
        .scrollBounceBehavior(.basedOnSize)
        .navigationTitle("Context Window")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}
