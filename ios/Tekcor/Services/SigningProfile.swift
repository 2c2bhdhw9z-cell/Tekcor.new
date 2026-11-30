import Foundation

/// Reads the signing certificate's profile out of a signed build, so Settings can show what
/// the certificate actually allows: its App ID, its entitlements, whether it can send push,
/// and when it runs out (rule 49, rule 60).
///
/// The profile is only there in a build you signed yourself. The unsigned build from GitHub
/// has none, and Settings says so in plain words instead.
struct SigningProfile {
    struct Entitlement: Identifiable, Hashable {
        let name: String
        let value: String

        var id: String { name }
    }

    var name: String
    var appIdentifier: String
    var teamID: String
    var expires: Date?
    var apsEnvironment: String?
    var entitlements: [Entitlement]

    var daysLeft: Int? {
        guard let expires else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: expires).day
    }

    static func current() -> SigningProfile? {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let blob = try? Data(contentsOf: url),
              let plist = embeddedPlist(in: blob),
              let root = (try? PropertyListSerialization.propertyList(from: plist, options: [], format: nil)) as? [String: Any]
        else { return nil }

        let entitlements = (root["Entitlements"] as? [String: Any]) ?? [:]
        let pairs = entitlements
            .map { Entitlement(name: $0.key, value: describe($0.value)) }
            .sorted { $0.name < $1.name }

        return SigningProfile(
            name: (root["Name"] as? String) ?? "Signing profile",
            appIdentifier: (entitlements["application-identifier"] as? String) ?? "not stated",
            teamID: ((root["TeamIdentifier"] as? [String])?.first) ?? "not stated",
            expires: root["ExpirationDate"] as? Date,
            apsEnvironment: entitlements["aps-environment"] as? String,
            entitlements: pairs
        )
    }

    /// A .mobileprovision is a signed blob with the property list inside it.
    private static func embeddedPlist(in blob: Data) -> Data? {
        guard let start = blob.range(of: Data("<?xml".utf8)),
              let end = blob.range(of: Data("</plist>".utf8), in: start.lowerBound..<blob.count)
        else { return nil }
        return blob.subdata(in: start.lowerBound..<end.upperBound)
    }

    private static func describe(_ value: Any) -> String {
        switch value {
        case let text as String: return text
        case let flag as Bool: return flag ? "yes" : "no"
        case let number as NSNumber: return number.stringValue
        case let list as [Any]: return list.map { describe($0) }.joined(separator: ", ")
        case let dictionary as [String: Any]:
            return dictionary
                .sorted { $0.key < $1.key }
                .map { "\($0.key): \(describe($0.value))" }
                .joined(separator: ", ")
        default: return "\(value)"
        }
    }
}
