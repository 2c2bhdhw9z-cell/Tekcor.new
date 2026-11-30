import Foundation
import Security

/// The four secrets the phone holds (rule 1). Keys never leave the Keychain for anywhere
/// except the one request that checks them.
enum KeychainKey: String, CaseIterable {
    case githubToken = "github.token"
    case oneproviderKey = "oneprovider.key"
    case e2bKeysProjectKey = "e2b.keys-project"
    case e2bSandboxesProjectKey = "e2b.sandboxes-project"
}

enum Keychain {
    private static let service = "com.tekcor.new"

    /// kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly: readable after the first unlock,
    /// so a build keeps going while the phone is locked, and never copied to another device.
    static func set(_ value: String?, for key: KeychainKey) {
        guard let value, !value.isEmpty else {
            remove(key)
            return
        }
        var query = baseQuery(key)
        SecItemDelete(query as CFDictionary)
        query[kSecValueData as String] = Data(value.utf8)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(query as CFDictionary, nil)
    }

    static func get(_ key: KeychainKey) -> String? {
        var query = baseQuery(key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func has(_ key: KeychainKey) -> Bool {
        guard let value = get(key) else { return false }
        return !value.isEmpty
    }

    static func remove(_ key: KeychainKey) {
        SecItemDelete(baseQuery(key) as CFDictionary)
    }

    static func removeAll() {
        for key in KeychainKey.allCases { remove(key) }
    }

    private static func baseQuery(_ key: KeychainKey) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key.rawValue,
        ]
    }
}
