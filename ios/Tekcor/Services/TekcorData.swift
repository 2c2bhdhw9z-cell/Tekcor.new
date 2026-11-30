import Foundation

/// Removes anything that looks like a key before any text is saved to tekcor-data or shown
/// in a chat (rule 1). Deliberately blunt: a false positive costs a sentence, a miss costs a key.
enum SecretScrubber {
    private static let patterns = [
        #"(?i)\b(?:sk|pk|rk|op)-[A-Za-z0-9_\-]{12,}"#,
        #"(?i)\be2b_[A-Za-z0-9]{8,}"#,
        #"\bgh[pousr]_[A-Za-z0-9]{20,}"#,
        #"\bgithub_pat_[A-Za-z0-9_]{20,}"#,
        #"\bsbp_[A-Za-z0-9]{20,}"#,
        #"(?i)\b[a-z0-9]{32,}\b"#,
    ]

    static func scrub(_ text: String) -> String {
        var out = text
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let range = NSRange(out.startIndex..<out.endIndex, in: out)
            out = regex.stringByReplacingMatches(in: out, options: [], range: range, withTemplate: "[a key was removed]")
        }
        return out
    }
}

/// Everything tekcor keeps in its private tekcor-data repository (rule 43).
/// The phone writes over REST, one file at a time, and re-applies after a rejected save.
struct TekcorData {
    let api: GitHubAPI
    let owner: String

    static let repoName = "tekcor-data"
    static let repoDescription = "tekcor's own data: settings, the project list and chats"

    enum Bootstrap: Equatable {
        /// tekcor-data was missing, so this is a first sign-in.
        case created
        /// tekcor-data was already there: a re-install, so show the welcome-back flow (rule 60).
        case found
    }

    func bootstrap() async throws -> Bootstrap {
        let existing = try await api.repo(owner: owner, name: Self.repoName)
        if existing != nil {
            return .found
        }
        _ = try await api.createRepo(name: Self.repoName, isPrivate: true, description: Self.repoDescription)
        return .created
    }

    // MARK: Settings

    func settings() async throws -> Settings? {
        guard let file = try await api.file(owner: owner, repo: Self.repoName, path: "settings.json"),
              !file.text.isEmpty else { return nil }
        return try JSONCoding.value(Settings.self, from: file.text)
    }

    func save(_ settings: Settings) async throws {
        let text = try JSONCoding.text(settings)
        try await write(path: "settings.json", text: text, message: "tekcor: settings")
    }

    // MARK: The project list

    func projects() async throws -> ProjectsIndex {
        guard let file = try await api.file(owner: owner, repo: Self.repoName, path: "projects.json"),
              !file.text.isEmpty else { return ProjectsIndex() }
        return (try? JSONCoding.value(ProjectsIndex.self, from: file.text)) ?? ProjectsIndex()
    }

    func save(_ index: ProjectsIndex) async throws {
        let text = try JSONCoding.text(index)
        try await write(path: "projects.json", text: text, message: "tekcor: projects")
    }

    // MARK: Chats

    func messages(threadID: String) async throws -> [ChatMessage] {
        let path = "threads/\(threadID)/0001.jsonl"
        guard let file = try await api.file(owner: owner, repo: Self.repoName, path: path),
              !file.text.isEmpty else { return [] }
        return file.text
            .split(separator: "\n")
            .compactMap { try? JSONCoding.value(ChatMessage.self, from: String($0)) }
    }

    /// Appends one line, re-reading the file if someone else wrote in between (rule 43).
    func append(_ message: ChatMessage, threadID: String) async throws {
        let path = "threads/\(threadID)/0001.jsonl"
        let line = try JSONCoding.text(message)
        var lastFailure: GitHubFailure?

        for _ in 1...3 {
            let existing = try await api.file(owner: owner, repo: Self.repoName, path: path)
            var text = existing?.text ?? ""
            if !text.isEmpty && !text.hasSuffix("\n") { text += "\n" }
            text += line + "\n"
            do {
                try await api.putFile(owner: owner, repo: Self.repoName, path: path,
                                      message: "tekcor: message", text: text, sha: existing?.sha)
                return
            } catch let failure as GitHubFailure where failure.status == 409 || failure.status == 422 {
                lastFailure = failure
                continue
            }
        }
        if let lastFailure { throw lastFailure }
        throw FriendlyError("Couldn't save that message. Try again.")
    }

    // MARK: Writing one file

    /// Reads the file's current version, writes, and tries once more if it changed underneath.
    private func write(path: String, text: String, message: String) async throws {
        for attempt in 1...2 {
            let existing = try await api.file(owner: owner, repo: Self.repoName, path: path)
            do {
                try await api.putFile(owner: owner, repo: Self.repoName, path: path,
                                      message: message, text: text, sha: existing?.sha)
                return
            } catch let failure as GitHubFailure where attempt == 1 && (failure.status == 409 || failure.status == 422) {
                continue
            }
        }
    }
}
