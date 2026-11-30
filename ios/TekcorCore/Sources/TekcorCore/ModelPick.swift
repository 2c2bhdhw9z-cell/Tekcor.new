import Foundation

/// Role routing defaults (rule 13): the builder starts on a mid-priced model, a top model is opt-in.
public enum ModelPick {
    static let midHints = ["sonnet", "gpt-5-mini", "gpt-5.1-mini", "gemini-3-flash", "gemini-2.5-flash", "mini"]
    static let cheapHints = ["haiku", "nano", "flash-lite", "flash", "mini"]

    public static func builder(from models: [ProviderModel]) -> ProviderModel? {
        pick(models, hints: midHints, minContext: Compaction.minimumContextToBuild)
    }

    public static func cheap(from models: [ProviderModel]) -> ProviderModel? {
        pick(models, hints: cheapHints, minContext: 0)
    }

    static func pick(_ models: [ProviderModel], hints: [String], minContext: Int) -> ProviderModel? {
        let usable = models.filter { ($0.contextLength ?? Compaction.defaultContext) >= minContext && $0.supportsTools != false }
        for h in hints {
            if let m = usable.filter({ $0.id.lowercased().contains(h) }).sorted(by: { $0.id > $1.id }).first { return m }
        }
        return usable.first
    }
}

/// Friendly names for model ids: "anthropic/claude-sonnet-4.5" → "Claude Sonnet 4.5".
public enum ModelName {
    static let upper: Set<String> = ["gpt", "glm", "ai", "r1", "v3", "v4", "o1", "o3", "o4"]

    public static func pretty(_ id: String) -> String {
        let last = id.split(separator: "/").last.map(String.init) ?? id
        let words = last.replacingOccurrences(of: "_", with: "-").split(separator: "-").map(String.init)
        var out: [String] = []
        for w in words where !w.isEmpty {
            let l = w.lowercased()
            if l.count == 8, Int(l) != nil { continue }           // dates like 20250929
            if l == "latest" || l == "preview" && out.count > 2 { continue }
            if upper.contains(l) { out.append(l.uppercased()); continue }
            if let first = l.first, first.isNumber { out.append(l); continue }
            out.append(l.prefix(1).uppercased() + l.dropFirst())
        }
        // "4 5" is a version: "4.5".
        var merged: [String] = []
        for w in out {
            if let prev = merged.last, prev.allSatisfy(\.isNumber), w.allSatisfy(\.isNumber), w.count <= 2 { merged[merged.count - 1] = "\(prev).\(w)" }
            else { merged.append(w) }
        }
        out = merged
        // "GPT 5" reads as "GPT-5".
        if out.count >= 2, out[0] == "GPT" { out[0] = "GPT-\(out[1])"; out.remove(at: 1) }
        return out.isEmpty ? id : out.joined(separator: " ")
    }

    /// Who makes it, from the id prefix or the name.
    public static func maker(_ id: String) -> String {
        let l = id.lowercased()
        if l.contains("claude") { return "Anthropic" }
        if l.contains("gpt") || l.hasPrefix("openai/") || l.contains("/o3") || l.contains("/o4") { return "OpenAI" }
        if l.contains("gemini") || l.contains("gemma") { return "Google" }
        if l.contains("deepseek") { return "DeepSeek" }
        if l.contains("grok") { return "xAI" }
        if l.contains("llama") { return "Meta" }
        if l.contains("qwen") { return "Qwen" }
        if l.contains("mistral") || l.contains("codestral") { return "Mistral" }
        if l.contains("kimi") || l.contains("moonshot") { return "Moonshot" }
        if l.contains("glm") { return "Zhipu" }
        return id.split(separator: "/").first.map { String($0).capitalized } ?? "Other"
    }
}
