import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Rule 56: OneProvider's errors, told apart.
public enum ProviderProblem: Equatable, Sendable {
    case balanceEmpty          // 429 insufficient_balance / insufficient_quota: never retry
    case rateLimited(retryAfter: Int?)
    case keyExpired            // 403 "API key expired"
    case keyInvalid            // 401
    case other(status: Int)

    public var friendly: FriendlyError {
        switch self {
        case .balanceEmpty:
            return FriendlyError("Your OneProvider balance is empty.", action: "Top up OneProvider")
        case .rateLimited:
            return FriendlyError("OneProvider asked tekcor to wait a moment.", action: "Try again shortly")
        case .keyExpired:
            return FriendlyError("Your OneProvider key has expired. You can extend it in OneProvider's cabinet.", action: "Paste a new key")
        case .keyInvalid:
            return FriendlyError("OneProvider didn't accept that key.", action: "Check the key")
        case .other:
            return FriendlyError("The AI service had a problem.", action: "Try again")
        }
    }

    public static func classify(status: Int, body: Data, headers: [String: String]) -> ProviderProblem? {
        if (200..<300).contains(status) { return nil }
        let obj = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
        let err = obj?["error"] as? [String: Any]
        let type = err?["type"] as? String
        let code = err?["code"] as? String
        let message = (err?["message"] as? String ?? "").lowercased()
        let h = Dictionary(uniqueKeysWithValues: headers.map { ($0.key.lowercased(), $0.value) })
        if status == 429 {
            if type == "insufficient_balance" || code == "insufficient_quota" || h["x-should-retry"] == "false" { return .balanceEmpty }
            return .rateLimited(retryAfter: h["retry-after"].flatMap { Int($0) })
        }
        if status == 403 && message.contains("expired") { return .keyExpired }
        if status == 401 { return .keyInvalid }
        return .other(status: status)
    }
}

public struct ProviderModel: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var contextLength: Int?
    public var price: ModelPrice?
    public var supportsTools: Bool?
    public var supportsVision: Bool?
    public var supportsImages: Bool?

    public init(id: String, contextLength: Int? = nil, price: ModelPrice? = nil, supportsTools: Bool? = nil,
                supportsVision: Bool? = nil, supportsImages: Bool? = nil) {
        self.id = id; self.contextLength = contextLength; self.price = price
        self.supportsTools = supportsTools; self.supportsVision = supportsVision; self.supportsImages = supportsImages
    }
}

public enum ProviderPreset: String, Codable, CaseIterable, Sendable {
    case oneprovider, openrouter, anthropic, openai, google, custom

    public var title: String {
        switch self {
        case .oneprovider: return "OneProvider"
        case .openrouter: return "OpenRouter"
        case .anthropic: return "Anthropic"
        case .openai: return "OpenAI"
        case .google: return "Google"
        case .custom: return "Custom"
        }
    }

    /// Rule 10: OpenAI-style base URL used for the model list.
    public var modelsBaseURL: String? {
        switch self {
        case .oneprovider: return "https://api.oneprovider.dev/v1"
        case .openrouter: return "https://openrouter.ai/api/v1"
        case .anthropic: return "https://api.anthropic.com/v1"
        case .openai: return "https://api.openai.com/v1"
        case .google: return "https://generativelanguage.googleapis.com/v1beta/openai"
        case .custom: return nil
        }
    }
}

/// Reads the provider's model list (never sends a prompt, so it costs nothing; rule 12).
public struct ModelCatalog: Sendable {
    public var baseURL: String
    public var key: String
    public var transport: HTTPTransport

    public init(baseURL: String, key: String, transport: HTTPTransport = URLSessionTransport()) {
        self.baseURL = baseURL; self.key = key; self.transport = transport
    }

    public func fetch() async throws -> [ProviderModel] {
        if let bad = URLSafety.check(baseURL) { throw bad }
        var req = URLRequest(url: URL(string: baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/models")!)
        req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        req.setValue(key, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        let r = try await transport.send(req)
        if let p = ProviderProblem.classify(status: r.status, body: r.body, headers: r.headers) { throw p.friendly }
        return Self.parse(r.body)
    }

    /// Accepts OpenAI-style {data:[...]} with optional context/pricing fields (OpenRouter style).
    public static func parse(_ data: Data) -> [ProviderModel] {
        guard let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let list = obj["data"] as? [[String: Any]] else { return [] }
        return list.compactMap { m in
            guard let id = m["id"] as? String else { return nil }
            func num(_ v: Any?) -> Double? {
                if let d = v as? Double { return d }
                if let i = v as? Int { return Double(i) }
                if let s = v as? String { return Double(s) }
                return nil
            }
            let ctx = (m["context_length"] as? Int) ?? (m["context_window"] as? Int)
                ?? ((m["top_provider"] as? [String: Any])?["context_length"] as? Int)
            var price: ModelPrice?
            if let p = m["pricing"] as? [String: Any], let i = num(p["prompt"] ?? p["input"]), let o = num(p["completion"] ?? p["output"]) {
                // OpenRouter-style prices are per token; convert to per million.
                let scale = i < 0.01 ? 1_000_000.0 : 1.0
                price = ModelPrice(input: i * scale, output: o * scale,
                                   cacheWrite: num(p["input_cache_write"] ?? p["cache_write"]).map { $0 * scale },
                                   cacheRead: num(p["input_cache_read"] ?? p["cache_read"]).map { $0 * scale })
            }
            let caps = (m["capabilities"] as? [String: Any]) ?? [:]
            return ProviderModel(id: id, contextLength: ctx, price: price,
                                 supportsTools: caps["tools"] as? Bool, supportsVision: caps["vision"] as? Bool,
                                 supportsImages: caps["image_generation"] as? Bool)
        }
    }
}
