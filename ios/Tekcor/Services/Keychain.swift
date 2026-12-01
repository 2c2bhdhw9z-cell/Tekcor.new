import Foundation
import Security

/// Keys live only in the phone's Keychain, readable after first unlock, never synced (rule 1).
enum Keychain {
    static let service = "tekcor"

    enum Item: String, CaseIterable {
        case githubToken = "github.token"          // JSON GitHubToken
        case oneproviderKey = "oneprovider.key"
        case e2bKeysProjectKey = "e2b.keys"        // the "keys" project: only the phone holds it
        case e2bSandboxesProjectKey = "e2b.sandboxes" // the "sandboxes" project: given to the build computer as a locked E2B Secret
        case workerSecret = "worker.secret"
        case supabaseToken = "supabase.token"

        var title: String {
            switch self {
            case .githubToken: return "GitHub sign-in"
            case .oneproviderKey: return "OneProvider key"
            case .e2bKeysProjectKey: return "E2B key (keys project)"
            case .e2bSandboxesProjectKey: return "E2B key (sandboxes project)"
            case .workerSecret: return "Build computer connection secret"
            case .supabaseToken: return "Supabase access token"
            }
        }
    }

    static func set(_ value: String?, for item: Item) { set(value, account: item.rawValue) }

    /// Keys for extra AI connections ("ai.<id>"): the same lock, one entry each.
    static func set(_ value: String?, account: String) {
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(base as CFDictionary)
        guard let value, !value.isEmpty else { return }
        var add = base
        add[kSecValueData as String] = Data(value.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }

    static func get(_ item: Item) -> String? { get(account: item.rawValue) }

    static func get(account: String) -> String? {
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }

    static func has(_ item: Item) -> Bool { get(item) != nil }

    static func wipeAll() { Item.allCases.forEach { set(nil, for: $0) } }
}
