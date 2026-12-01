import Foundation

/// The private tekcor-data repository: settings, projects, chats, roadmaps, usage (rule 43).
public struct TekcorDataRepo: Sendable {
    public static let name = "tekcor-data"
    public var api: GitHubAPI
    public var owner: String

    public init(api: GitHubAPI, owner: String) { self.api = api; self.owner = owner }

    public enum Bootstrap: Equatable, Sendable {
        case created
        /// tekcor-data already existed: "Welcome back: enter your keys again" (rule 60).
        case welcomeBack
    }

    /// Never re-creates tekcor-data or resets the cap.
    public func bootstrap() async throws -> Bootstrap {
        if try await api.repo(owner: owner, name: Self.name) != nil {
            // Made by hand (the fallback when GitHub won't let tekcor create it): fill it in, no Welcome back.
            if try await api.getFile(owner: owner, repo: Self.name, path: "settings.json") != nil { return .welcomeBack }
            try await fillNewRepo()
            return .created
        }
        let repo = try await api.createPrivateRepo(name: Self.name, description: "tekcor's private data: settings, projects, chats, roadmaps, usage.")
        try? await api.addRepoToInstallations(repoId: repo.id)
        try await fillNewRepo()
        return .created
    }

    private func fillNewRepo() async throws {
        _ = try await api.update(Settings.self, owner: owner, repo: Self.name, path: "settings.json",
                                 message: "tekcor: first settings", initial: Settings()) { _ in }
        _ = try await api.update(ProjectsIndex.self, owner: owner, repo: Self.name, path: "projects/index.json",
                                 message: "tekcor: projects index", initial: ProjectsIndex()) { _ in }
    }

    public func settings() async throws -> Settings {
        guard let f = try await api.getFile(owner: owner, repo: Self.name, path: "settings.json") else { return Settings() }
        return (try? JSONCoding.decoder.decode(Settings.self, from: f.content)) ?? Settings()
    }

    @discardableResult
    public func updateSettings(_ message: String, _ change: (inout Settings) -> Void) async throws -> Settings {
        try await api.update(Settings.self, owner: owner, repo: Self.name, path: "settings.json", message: message,
                             initial: Settings(), change: change)
    }

    /// The index, minus anything deleted (deleted.json wins over a stale write from anywhere).
    public func projects() async throws -> ProjectsIndex {
        guard let f = try await api.getFile(owner: owner, repo: Self.name, path: "projects/index.json") else { return ProjectsIndex() }
        var idx = (try? JSONCoding.decoder.decode(ProjectsIndex.self, from: f.content)) ?? ProjectsIndex()
        let gone = Set(try await deleted().projects)
        idx.projects.removeAll { gone.contains($0.slug) }
        return idx
    }

    @discardableResult
    public func updateProjects(_ message: String, _ change: (inout ProjectsIndex) -> Void) async throws -> ProjectsIndex {
        try await api.update(ProjectsIndex.self, owner: owner, repo: Self.name, path: "projects/index.json", message: message,
                             initial: ProjectsIndex(), change: change)
    }

    public func roadmap(_ slug: String) async throws -> Roadmap {
        guard let f = try await api.getFile(owner: owner, repo: Self.name, path: "projects/\(slug)/roadmap.json") else { return Roadmap() }
        return (try? JSONCoding.decoder.decode(Roadmap.self, from: f.content)) ?? Roadmap()
    }

    @discardableResult
    public func updateRoadmap(_ slug: String, _ message: String, _ change: (inout Roadmap) -> Void) async throws -> Roadmap {
        try await api.update(Roadmap.self, owner: owner, repo: Self.name, path: "projects/\(slug)/roadmap.json",
                             message: message, initial: Roadmap(), change: change)
    }

    /// Create a project: a private repo tekcor-p-<slug> plus an entry in the index.
    public func createProject(name: String) async throws -> Project {
        let taken = try await api.userRepoNames()
        // A deleted project's name is never reused (its tombstone would hide the new one).
        let known = try await projects().projects.map { Slug.repoName(for: $0.slug) } + (try await deleted().projects.map { Slug.repoName(for: $0) })
        var slug = Slug.make(name)
        let repoName = Slug.uniqueRepoName(base: Slug.repoName(for: slug), taken: taken.union(known))
        slug = String(repoName.dropFirst("tekcor-p-".count))
        let project: Project
        do {
            let repo = try await api.createPrivateRepo(name: repoName, description: "A tekcor project: \(name)")
            try? await api.addRepoToInstallations(repoId: repo.id)
            project = Project(slug: slug, name: name, repo: repoName)
        } catch is GitHubAPI.RepoCreationError {
            // GitHub won't let this sign-in make repositories: keep the project on its own
            // branch of tekcor-data instead. Needs nothing beyond Contents access. Never fails the owner.
            let branch = "project/\(slug)"
            if try await !api.branchExists(owner: owner, repo: Self.name, branch: branch) {
                try await api.createOrphanBranch(owner: owner, repo: Self.name, branch: branch,
                                                 files: ["README.md": "# \(name)\n\nA tekcor project.\n"],
                                                 message: "tekcor: start \(name)")
            }
            project = Project(slug: slug, name: name, repo: Self.name, branch: branch)
        }
        try await updateProjects("tekcor: add project \(slug)") { idx in
            idx.projects.removeAll { $0.slug == slug }
            idx.projects.append(project)
        }
        return project
    }
}
