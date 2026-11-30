import Foundation

struct GitHubUser: Decodable, Hashable {
    var login: String
    var name: String?
    var avatarURL: String?

    enum CodingKeys: String, CodingKey {
        case login
        case name
        case avatarURL = "avatar_url"
    }
}

struct GitHubRepoInfo: Decodable, Hashable {
    var name: String
    var fullName: String
    var isPrivate: Bool
    var defaultBranch: String

    enum CodingKeys: String, CodingKey {
        case name
        case fullName = "full_name"
        case isPrivate = "private"
        case defaultBranch = "default_branch"
    }
}

/// One file as GitHub's contents API returns it.
struct GitHubFile: Hashable {
    var sha: String
    var text: String
}

/// The permissions the signed-in GitHub App was granted (rule 50 shows these in Settings).
struct GitHubPermissions: Equatable {
    var values: [String: String]

    static let unknown = GitHubPermissions(values: [:])

    var isEmpty: Bool { values.isEmpty }

    /// Rule 50: the build computer's token must never be able to administer repositories.
    /// At step 1 the phone holds the token that creates them, so this is shown, not refused.
    var canAdministerRepos: Bool {
        values["administration"] == "write"
    }

    struct Row: Identifiable, Hashable {
        let name: String
        let level: String

        var id: String { name }
    }

    var ordered: [Row] {
        values
            .map { Row(name: $0.key, level: $0.value) }
            .sorted { $0.name < $1.name }
    }
}

struct GitHubFailure: Error {
    let status: Int
    let message: String
    let doing: String?

    var friendly: FriendlyError {
        let action = doing.map { " while trying to \($0)" } ?? ""
        switch status {
        case 401:
            return FriendlyError("Your GitHub sign-in has expired. Sign in again.", detail: "401 \(message)")
        case 403:
            return FriendlyError("GitHub didn't allow this\(action). If this is about making a project, the GitHub App needs the Administration permission.",
                                 detail: "403 \(message)")
        case 404:
            return FriendlyError("GitHub couldn't find that\(action).", detail: "404 \(message)")
        case 409, 422:
            return FriendlyError("Something changed at the same moment. Try again.", detail: "\(status) \(message)")
        case 429:
            return FriendlyError("GitHub is busy. Try again in a minute.", detail: "429 \(message)")
        default:
            if (500..<600).contains(status) {
                return FriendlyError("GitHub had a problem. Try again in a minute.", detail: "\(status) \(message)")
            }
            return FriendlyError("GitHub didn't allow this\(action).", detail: "\(status) \(message)")
        }
    }
}

/// Every call tekcor makes to GitHub, and nothing else. Rule 2's fixed list, but on the phone.
struct GitHubAPI {
    var token: String

    static let apiBase = URL(string: "https://api.github.com")!

    struct Reply {
        var status: Int
        var data: Data
    }

    func send(_ method: String, path: String, query: [URLQueryItem] = [], json: [String: Any]? = nil) async throws -> Reply {
        var components = URLComponents(url: Self.apiBase, resolvingAgainstBaseURL: false)
        components?.path = path
        if !query.isEmpty { components?.queryItems = query }
        guard let url = components?.url else { throw FriendlyError.generic }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 30
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("tekcor", forHTTPHeaderField: "User-Agent")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        if let json {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: json)
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw FriendlyError("GitHub didn't answer properly. Try again.")
        }
        return Reply(status: http.statusCode, data: data)
    }

    // MARK: Who is signed in

    func currentUser() async throws -> GitHubUser {
        let reply = try await send("GET", path: "/user")
        try check(reply)
        return try JSONCoding.decoder.decode(GitHubUser.self, from: reply.data)
    }

    /// Reads the App's granted permissions. A failure here never blocks signing in.
    func permissions() async throws -> GitHubPermissions {
        let reply = try await send("GET", path: "/user/installations")
        guard (200..<300).contains(reply.status) else { return .unknown }

        struct Installation: Decodable {
            let permissions: [String: String]?
        }
        struct Wrapper: Decodable {
            let installations: [Installation]?
        }
        let wrapper = try JSONCoding.decoder.decode(Wrapper.self, from: reply.data)
        var merged: [String: String] = [:]
        for installation in wrapper.installations ?? [] {
            for (name, level) in installation.permissions ?? [:] {
                merged[name] = level
            }
        }
        return GitHubPermissions(values: merged)
    }

    // MARK: Repositories

    func repo(owner: String, name: String) async throws -> GitHubRepoInfo? {
        let reply = try await send("GET", path: "/repos/\(owner)/\(name)")
        if reply.status == 404 { return nil }
        try check(reply)
        return try JSONCoding.decoder.decode(GitHubRepoInfo.self, from: reply.data)
    }

    func createRepo(name: String, isPrivate: Bool, description: String) async throws -> GitHubRepoInfo {
        let json: [String: Any] = [
            "name": name,
            "private": isPrivate,
            "description": description,
            "auto_init": true,
            "has_issues": false,
            "has_wiki": false,
            "has_projects": false,
        ]
        let reply = try await send("POST", path: "/user/repos", json: json)
        try check(reply, doing: "make the repository \(name)")
        return try JSONCoding.decoder.decode(GitHubRepoInfo.self, from: reply.data)
    }

    /// Rule 50: deleting a project archives its repository; a real delete is a separate action.
    func setArchived(owner: String, name: String, _ archived: Bool) async throws {
        let reply = try await send("PATCH", path: "/repos/\(owner)/\(name)", json: ["archived": archived])
        try check(reply, doing: "archive the repository \(name)")
    }

    // MARK: Files

    func file(owner: String, repo: String, path: String) async throws -> GitHubFile? {
        let reply = try await send("GET", path: "/repos/\(owner)/\(repo)/contents/\(path)")
        if reply.status == 404 { return nil }
        try check(reply)

        struct Payload: Decodable {
            let sha: String
            let content: String?
        }
        let payload = try JSONCoding.decoder.decode(Payload.self, from: reply.data)
        let data = payload.content.flatMap { Data(base64Encoded: $0, options: .ignoreUnknownCharacters) }
        let text = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
        return GitHubFile(sha: payload.sha, text: text)
    }

    func putFile(owner: String, repo: String, path: String, message: String, text: String, sha: String?) async throws {
        var json: [String: Any] = [
            "message": message,
            "content": Data(text.utf8).base64EncodedString(),
        ]
        if let sha { json["sha"] = sha }
        let reply = try await send("PUT", path: "/repos/\(owner)/\(repo)/contents/\(path)", json: json)
        try check(reply, doing: "save \(path)")
    }

    // MARK: Checking answers

    private func check(_ reply: Reply, doing what: String? = nil) throws {
        guard (200..<300).contains(reply.status) else {
            let object = (try? JSONSerialization.jsonObject(with: reply.data)) as? [String: Any]
            let serverMessage = (object?["message"] as? String) ?? "no reason given"
            throw GitHubFailure(status: reply.status, message: serverMessage, doing: what)
        }
    }
}
