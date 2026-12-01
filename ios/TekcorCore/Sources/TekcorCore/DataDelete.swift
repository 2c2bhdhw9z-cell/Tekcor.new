import Foundation

extension GitHubAPI {
    /// Removes every file under the given folders in one commit (the git data API), so a whole project or
    /// chat goes at once. Returns how many files went. Nothing to remove: no commit.
    @discardableResult
    public func deleteFolders(owner: String, repo: String, folders: [String], message: String) async throws -> Int {
        let prefixes = folders.map { $0.hasSuffix("/") ? $0 : $0 + "/" }.filter { $0.count > 1 && !$0.contains("..") }
        guard !prefixes.isEmpty else { return 0 }
        struct Repo: Decodable { var defaultBranch: String }
        struct Ref: Decodable { struct O: Decodable { var sha: String }; var object: O }
        struct Commit: Decodable { struct T: Decodable { var sha: String }; var tree: T }
        struct Tree: Decodable { struct E: Decodable { var path: String; var type: String }; var tree: [E] }
        struct Sha: Decodable { var sha: String }
        let branch = try Self.decode(Repo.self, try await request("GET", "/repos/\(owner)/\(repo)"), "open \(repo)").defaultBranch
        for _ in 0..<3 {
            let head = try Self.decode(Ref.self, try await request("GET", "/repos/\(owner)/\(repo)/git/ref/heads/\(branch)"), "read \(repo)").object.sha
            let treeSha = try Self.decode(Commit.self, try await request("GET", "/repos/\(owner)/\(repo)/git/commits/\(head)"), "read \(repo)").tree.sha
            let all = try Self.decode(Tree.self, try await request("GET", "/repos/\(owner)/\(repo)/git/trees/\(treeSha)?recursive=1"), "read \(repo)").tree
            let gone = all.filter { e in e.type == "blob" && prefixes.contains { e.path.hasPrefix($0) } }.map(\.path)
            guard !gone.isEmpty else { return 0 }
            let entries: [[String: Any]] = gone.map { ["path": $0, "mode": "100644", "type": "blob", "sha": NSNull()] }
            let newTree = try Self.decode(Sha.self, try await request("POST", "/repos/\(owner)/\(repo)/git/trees", body: ["base_tree": treeSha, "tree": entries]), "remove files").sha
            let commit = try Self.decode(Sha.self, try await request("POST", "/repos/\(owner)/\(repo)/git/commits", body: ["message": message, "tree": newTree, "parents": [head]]), "remove files").sha
            let moved = try await request("PATCH", "/repos/\(owner)/\(repo)/git/refs/heads/\(branch)", body: ["sha": commit, "force": false])
            if moved.ok { return gone.count }
            if moved.status != 422 { throw FriendlyError("GitHub couldn't remove the files.", detail: moved.text) }
            // Someone saved in between: start again from the new head.
        }
        throw FriendlyError("Another save got there first and tekcor couldn't remove the files.", action: "Try again")
    }
}

extension TekcorDataRepo {
    @discardableResult
    public func updateChats(_ slug: String, _ message: String, _ change: (inout ChatsFile) -> Void) async throws -> ChatsFile {
        try await api.update(ChatsFile.self, owner: owner, repo: Self.name, path: "projects/\(slug)/chats.json", message: message, initial: ChatsFile(), change: change)
    }

    /// A project's data really goes: its folder, every chat's messages, and its line in the index.
    public func removeProject(_ slug: String, chatIds: [String]) async throws -> ProjectsIndex {
        let ids = Set(chatIds + [slug])
        try await api.deleteFolders(owner: owner, repo: Self.name, folders: ["projects/\(slug)"] + ids.sorted().map { "threads/\($0)" },
                                    message: "tekcor: delete project \(slug)")
        return try await updateProjects("tekcor: delete \(slug)") { idx in idx.projects.removeAll { $0.slug == slug } }
    }

    /// One chat goes: its messages, and its line in the project's chat list (the first chat stays listed, empty).
    public func removeChat(_ slug: String, id: String) async throws {
        try await api.deleteFolders(owner: owner, repo: Self.name, folders: ["threads/\(id)"], message: "tekcor: delete chat \(id)")
        if id != slug { try await updateChats(slug, "tekcor: delete chat \(id)") { $0.chats.removeAll { $0.id == id } } }
    }
}
