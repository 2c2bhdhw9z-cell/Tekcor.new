import Foundation

/// One way the AI can think: a label for the picker, the model id to ask for,
/// and the `reasoning_effort` value to send with it (nil when the model id itself carries it).
public struct ThinkingChoice: Equatable, Sendable {
    public let label: String
    public let modelId: String
    public let effort: String?
}

/// How hard the AI thinks, as OneProvider offers it:
/// - OpenAI models take `reasoning_effort` on /v1/chat/completions (low, medium, high, and xhigh on newer ones, shown as Max).
/// - Claude thinks when you ask for its `-thinking` model id; sending `reasoning_effort` to Claude is refused.
/// - Anything else has no switch, so no control is shown.
public enum Thinking {
    static let labels = ["low": "Low", "medium": "Medium", "high": "High", "xhigh": "Max"]

    /// The model without a `-thinking` ending (and the id the picker should show).
    public static func base(_ id: String) -> String {
        id.hasSuffix("-thinking") ? String(id.dropLast("-thinking".count)) : id
    }

    /// The choices for a model, given every model id the AI service lists. Empty means: don't show a control.
    public static func choices(for id: String, catalog: [String]) -> [ThinkingChoice] {
        let b = base(id)
        let plain = b.split(separator: "/").last.map(String.init) ?? b
        if let efforts = openAIEfforts[plain] {
            return efforts.compactMap { e in labels[e].map { ThinkingChoice(label: $0, modelId: b, effort: e) } }
        }
        let thinking = b + "-thinking"
        if catalog.contains(thinking) {
            return [ThinkingChoice(label: "Standard", modelId: b, effort: nil),
                    ThinkingChoice(label: "Thinking", modelId: thinking, effort: nil)]
        }
        return []
    }

    /// The choice in use: the remembered label if this model has it, otherwise the model's own default
    /// (Medium for OpenAI, which is what it uses when nothing is sent; for Claude, whichever id was picked).
    public static func resolve(model id: String, catalog: [String], remembered: String?) -> ThinkingChoice? {
        let c = choices(for: id, catalog: catalog)
        guard !c.isEmpty else { return nil }
        if let r = remembered, let hit = c.first(where: { $0.label == r }) { return hit }
        if let exact = c.first(where: { $0.modelId == id && $0.effort == nil }) { return exact }
        return c.first(where: { $0.effort == "medium" }) ?? c.first
    }

    /// Model ids worth listing in the picker: a `-thinking` twin is hidden when its plain model is listed,
    /// because the thinking control switches between them.
    public static func listed(_ ids: [String]) -> [String] {
        let all = Set(ids)
        return ids.filter { !($0.hasSuffix("-thinking") && all.contains(base($0))) }
    }
}
