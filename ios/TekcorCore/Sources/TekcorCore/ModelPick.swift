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
