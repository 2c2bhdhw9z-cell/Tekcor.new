import Foundation

/// The one kind of error any screen ever sees: a plain sentence, and an optional detail
/// for the error log. Design rule 8: never show error codes.
struct FriendlyError: Error, Identifiable, Hashable {
    let message: String
    let detail: String?

    var id: String { message + (detail ?? "") }

    init(_ message: String, detail: String? = nil) {
        self.message = message
        self.detail = detail
    }

    static let generic = FriendlyError("Something went wrong. Try again.")
}

enum Errors {
    /// Turns anything thrown by the services into a sentence the owner can act on.
    static func friendly(_ error: Error) -> FriendlyError {
        if let friendly = error as? FriendlyError { return friendly }
        if let failure = error as? GitHubFailure { return failure.friendly }
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                return FriendlyError("You're not online. Check your connection and try again.")
            case .timedOut:
                return FriendlyError("GitHub took too long to answer. Try again.")
            default:
                return FriendlyError("Couldn't reach GitHub. Check your connection and try again.",
                                     detail: urlError.localizedDescription)
            }
        }
        if error is CancellationError { return FriendlyError("Stopped.") }
        if let decoding = error as? DecodingError {
            return FriendlyError("Something saved earlier wasn't in a shape tekcor understands. Try again.",
                                 detail: "\(decoding)")
        }
        return FriendlyError("Something went wrong. Try again.", detail: "\(error)")
    }
}

/// One JSON style for every file tekcor writes to GitHub.
enum JSONCoding {
    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }()

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    static func text<T: Encodable>(_ value: T) throws -> String {
        String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    static func value<T: Decodable>(_ type: T.Type, from text: String) throws -> T {
        try decoder.decode(type, from: Data(text.utf8))
    }
}

/// Turns a project name into a repository-safe name. ASCII only, because repository names
/// are typed back by hand now and then.
enum Slug {
    static func make(_ text: String, avoiding taken: [String] = []) -> String {
        var out = ""
        var previousWasDash = false
        for character in text.lowercased() {
            if character.isASCII && (character.isLetter || character.isNumber) {
                out.append(character)
                previousWasDash = false
            } else if !previousWasDash && !out.isEmpty {
                out.append("-")
                previousWasDash = true
            }
        }
        while out.hasSuffix("-") { out.removeLast() }
        if out.count > 40 {
            out = String(out.prefix(40))
            while out.hasSuffix("-") { out.removeLast() }
        }
        if out.isEmpty { out = "project" }

        if taken.contains(out) {
            var number = 2
            while taken.contains("\(out)-\(number)") { number += 1 }
            out = "\(out)-\(number)"
        }
        return out
    }

    static let projectRepoPrefix = "tekcor-p-"
}

enum Format {
    static func money(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        if rounded == rounded.rounded() && abs(rounded) >= 10 {
            return String(format: "$%.0f", rounded)
        }
        return String(format: "$%.2f", rounded)
    }

    static func relative(_ date: Date) -> String {
        date.formatted(.relative(presentation: .named))
    }

    static func day(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .omitted)
    }

    static func count(_ value: Int, _ singular: String, _ plural: String) -> String {
        "\(value) \(value == 1 ? singular : plural)"
    }
}
