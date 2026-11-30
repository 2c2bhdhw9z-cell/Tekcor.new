import Foundation

/// "Check this key" (rule 12). Both checks only list what the key can already see, so they
/// cost nothing and change nothing.
enum KeyCheck {
    static func oneprovider(_ key: String) async throws -> String {
        var request = URLRequest(url: URL(string: "https://api.oneprovider.dev/v1/models")!)
        request.httpMethod = "GET"
        request.timeoutInterval = 30
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("tekcor", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200:
            let count = modelCount(in: data)
            return count > 0 ? "Works: \(count) models" : "Works"
        case 401, 403:
            throw FriendlyError("That key didn't work. Check it was copied whole, and that it hasn't expired.")
        case 429:
            throw FriendlyError("OneProvider is busy with this key. Try again in a minute.")
        default:
            throw FriendlyError("OneProvider didn't answer properly. Try again.", detail: "\(status)")
        }
    }

    static func e2b(_ key: String) async throws -> String {
        var request = URLRequest(url: URL(string: "https://api.e2b.app/sandboxes")!)
        request.httpMethod = "GET"
        request.timeoutInterval = 30
        request.setValue(key, forHTTPHeaderField: "X-API-Key")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("tekcor", forHTTPHeaderField: "User-Agent")

        let (_, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200:
            return "Works"
        case 401, 403:
            throw FriendlyError("That E2B key didn't work. Copy it again from the project's settings.")
        case 429:
            throw FriendlyError("E2B is busy with this key. Try again in a minute.")
        default:
            throw FriendlyError("E2B didn't answer properly. Try again.", detail: "\(status)")
        }
    }

    private static func modelCount(in data: Data) -> Int {
        let object = try? JSONSerialization.jsonObject(with: data)
        if let dictionary = object as? [String: Any],
           let list = dictionary["data"] as? [[String: Any]] {
            return list.count
        }
        if let list = object as? [[String: Any]] {
            return list.count
        }
        return 0
    }
}
