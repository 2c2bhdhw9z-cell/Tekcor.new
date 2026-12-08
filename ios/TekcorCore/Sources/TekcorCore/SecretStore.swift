import Foundation

/// The phone's Keychain, behind a small interface so the fallback can be tested without one.
public protocol KeychainBackend: Sendable {
    /// The stored value (nil when there is none) and the Keychain status code.
    func read(account: String) -> (value: String?, status: Int32)
    /// The Keychain status code (0 is success).
    func write(_ value: String, account: String) -> Int32
    func delete(account: String)
}

/// A copy of each secret in a file inside the app's own container (Application Support).
/// A sideloaded app is re-signed on each install, which can hide the Keychain from the new copy;
/// the app's container survives an update over the same bundle id, so this copy is still there.
public struct SecretFiles: Sendable {
    public let directory: URL
    public init(directory: URL) { self.directory = directory }

    func url(_ account: String) -> URL {
        let safe = account.map { $0.isLetter || $0.isNumber || $0 == "." || $0 == "-" || $0 == "_" ? $0 : "_" }
        return directory.appendingPathComponent(String(safe) + ".secret")
    }

    public func read(account: String) -> String? {
        guard let d = try? Data(contentsOf: url(account)), let s = String(data: d, encoding: .utf8), !s.isEmpty else { return nil }
        return s
    }

    public func write(_ value: String, account: String) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var dir = directory
        var u = url(account)
        #if os(iOS)
        try Data(value.utf8).write(to: u, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        #else
        try Data(value.utf8).write(to: u, options: [.atomic])
        #endif
        #if canImport(Darwin)
        var rv = URLResourceValues()
        rv.isExcludedFromBackup = true
        try? u.setResourceValues(rv)
        try? dir.setResourceValues(rv)
        #endif
        _ = dir; _ = u
    }

    public func delete(account: String) { try? FileManager.default.removeItem(at: url(account)) }
}

/// Keychain first, with a file copy in the app's container. Reads take whichever is there.
public final class SecretStore: @unchecked Sendable {
    public enum Saved: Equatable, Sendable { case both, keychainOnly, fileOnly }

    let keychain: KeychainBackend
    let files: SecretFiles
    private let lock = NSLock()

    public init(keychain: KeychainBackend, files: SecretFiles) {
        self.keychain = keychain; self.files = files
    }

    /// Saves (or, for nil/empty, removes) a secret. Throws a plain reason only when it could be kept nowhere.
    @discardableResult
    public func save(_ value: String?, account: String) throws -> Saved {
        lock.lock(); defer { lock.unlock() }
        guard let value, !value.isEmpty else {
            keychain.delete(account: account)
            files.delete(account: account)
            return .both
        }
        let status = keychain.write(value, account: account)
        // Only trust the Keychain if the value reads back.
        let inKeychain = status == 0 && keychain.read(account: account).value == value
        var fileError: Error?
        do { try files.write(value, account: account) } catch { fileError = error }
        switch (inKeychain, fileError == nil) {
        case (true, true): return .both
        case (true, false): return .keychainOnly
        case (false, true): return .fileOnly
        case (false, false):
            throw FriendlyError("Rocket couldn't save your sign-in on this iPhone.",
                                action: "OK",
                                detail: "\(Self.keychainReason(status)) The backup file couldn't be written either: \(fileError?.localizedDescription ?? "unknown").")
        }
    }

    public func read(account: String) -> String? {
        lock.lock(); defer { lock.unlock() }
        if let v = keychain.read(account: account).value, !v.isEmpty {
            // Keep the file copy current, so the next re-signed install still finds it.
            if files.read(account: account) != v { try? files.write(v, account: account) }
            return v
        }
        if let v = files.read(account: account) {
            // The Keychain lost it (a re-signed install); try to put it back there.
            _ = keychain.write(v, account: account)
            return v
        }
        return nil
    }

    /// The Keychain's status in plain words.
    public static func keychainReason(_ status: Int32) -> String {
        switch status {
        case 0: return "The Keychain saved it but couldn't read it back."
        case -34018: return "iPhone wouldn't let this copy of Rocket use the Keychain (the install is missing its Keychain permission, error -34018)."
        case -25308: return "The Keychain was locked (error -25308)."
        case -25299: return "The Keychain already had an entry it couldn't replace (error -25299)."
        case -25291, -25293: return "The Keychain isn't available right now (error \(status))."
        default: return "The Keychain refused it (error \(status))."
        }
    }
}
