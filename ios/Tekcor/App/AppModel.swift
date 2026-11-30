import Foundation
import Observation
import SwiftData
import SwiftUI

/// A small local copy of what tekcor-data holds, so the app opens instantly and can be read
/// offline. GitHub stays the truth (Part 8, STACK).
@Model
final class CacheEntry {
    @Attribute(.unique) var key: String
    var data: Data
    var updatedAt: Date

    init(key: String, data: Data, updatedAt: Date = Date()) {
        self.key = key
        self.data = data
        self.updatedAt = updatedAt
    }
}

/// A removed project's 5-second Undo window (design rule 7).
final class UndoState: Identifiable {
    let id = UUID()
    let text: String
    let action: () -> Void

    init(text: String, action: @escaping () -> Void) {
        self.text = text
        self.action = action
    }
}

private final class CancellationBox {
    var isCancelled = false
}

@MainActor
@Observable
final class AppModel {
    /// First launch runs through these in order (Part 3, Step 1).
    enum Phase: Equatable {
        case loading
        case signIn
        case keys
        case cap
        case limits
        case ready
    }

    var phase: Phase = .loading
    private(set) var demo: Bool
    let appearance: Appearance

    var user: GitHubUser?
    var token: GitHubToken?
    var permissions: GitHubPermissions = .unknown
    var permissionsKnown = false
    var welcomeBack = false

    var settings = Settings()
    var projects = ProjectsIndex()
    var messages: [String: [ChatMessage]] = [:]
    var spentThisMonth: Double = 0

    var problem: FriendlyError?
    var undo: UndoState?
    var busy = false

    var profile: SigningProfile? = SigningProfile.current()

    /// The GitHub App's client ID. Not a secret, so it lives in UserDefaults (rule 50).
    var githubClientID: String = UserDefaults.standard.string(forKey: AppModel.clientIDKey) ?? ""

    @ObservationIgnored private var modelContext: ModelContext?
    @ObservationIgnored private var accentSaveTask: Task<Void, Never>?

    static let clientIDKey = "github.clientId"

    init(demo: Bool, appearance: Appearance) {
        self.demo = demo
        self.appearance = appearance
    }

    func attach(_ context: ModelContext) {
        modelContext = context
    }

    /// Fills the app with sample projects so every screen can be looked at without signing
    /// in. Nothing is saved, and nothing reaches GitHub while this is on.
    func lookAround() {
        demo = true
        loadDemo()
    }

    // MARK: - Services

    var dataStore: TekcorData? {
        guard let token, let owner = user?.login else { return nil }
        return TekcorData(api: GitHubAPI(token: token.accessToken), owner: owner)
    }

    func rememberClientID() {
        UserDefaults.standard.set(githubClientID, forKey: Self.clientIDKey)
    }

    // MARK: - Starting up

    func start() async {
        if demo {
            loadDemo()
            return
        }
        loadCache()

        guard let stored = Keychain.get(.githubToken),
              let saved = try? JSONCoding.value(GitHubToken.self, from: stored) else {
            phase = .signIn
            return
        }
        token = saved
        await refreshIfNeeded()
        await afterSignIn()
    }

    /// Rule 42: only the phone renews the sign-in, one at a time, when under an hour is left.
    func refreshIfNeeded() async {
        guard let current = token, current.needsRefresh(), !githubClientID.isEmpty else { return }
        do {
            let fresh = try await GitHubDeviceFlow(clientID: githubClientID).refresh(current)
            store(fresh)
        } catch {
            problem = Errors.friendly(error)
        }
    }

    func signedIn(with fresh: GitHubToken) async {
        store(fresh)
        await afterSignIn()
    }

    private func store(_ fresh: GitHubToken) {
        token = fresh
        if let text = try? JSONCoding.text(fresh) {
            Keychain.set(text, for: .githubToken)
        }
    }

    private func afterSignIn() async {
        guard let token else {
            phase = .signIn
            return
        }
        let api = GitHubAPI(token: token.accessToken)
        busy = true
        defer { busy = false }
        do {
            let me = try await api.currentUser()
            user = me

            // Rule 50: show what the App was actually granted, and check it at sign-in.
            if let granted = try? await api.permissions() {
                permissions = granted
                permissionsKnown = !granted.isEmpty
            }

            let data = TekcorData(api: api, owner: me.login)
            let bootstrap = try await data.bootstrap()
            welcomeBack = (bootstrap == .found)
            if let saved = try await data.settings() { settings = saved }
            projects = try await data.projects()
            applyAppearance()
            saveCache()
            decidePhase()
        } catch {
            problem = Errors.friendly(error)
            if user == nil {
                // Nothing cached and GitHub is unreachable: stay on the sign-in screen.
                phase = .signIn
            } else {
                decidePhase()
            }
        }
    }

    func decidePhase() {
        guard token != nil else {
            phase = .signIn
            return
        }
        if !Keychain.has(.oneproviderKey) || !Keychain.has(.e2bKeysProjectKey) {
            phase = .keys
            return
        }
        if settings.monthlyCapUSD == nil {
            phase = .cap
            return
        }
        if !settings.sourceLimitsConfirmed {
            phase = .limits
            return
        }
        phase = .ready
    }

    func signOut() {
        Keychain.remove(.githubToken)
        token = nil
        user = nil
        permissions = .unknown
        permissionsKnown = false
        projects = ProjectsIndex()
        messages = [:]
        settings = Settings()
        appearance.theme = .system
        appearance.accent = Accent.defaultAccent
        phase = .signIn
    }

    // MARK: - Keys

    func saveKeys(oneprovider: String, e2bKeys: String, e2bSandboxes: String) {
        let clean = { (value: String) in value.trimmingCharacters(in: .whitespacesAndNewlines) }
        if !clean(oneprovider).isEmpty { Keychain.set(clean(oneprovider), for: .oneproviderKey) }
        if !clean(e2bKeys).isEmpty { Keychain.set(clean(e2bKeys), for: .e2bKeysProjectKey) }
        if !clean(e2bSandboxes).isEmpty { Keychain.set(clean(e2bSandboxes), for: .e2bSandboxesProjectKey) }
        welcomeBack = false
        decidePhase()
    }

    // MARK: - Settings

    func updateSettings(_ change: (inout Settings) -> Void) async {
        change(&settings)
        applyAppearance()
        saveCache()
        decidePhase()

        guard !demo, let data = dataStore else { return }
        do {
            try await data.save(settings)
        } catch {
            problem = Errors.friendly(error)
        }
    }

    func setTheme(_ theme: ThemeChoice) async {
        appearance.theme = theme
        await updateSettings { $0.theme = theme }
    }

    /// Applies at once everywhere, then saves a moment later so dragging the picker
    /// doesn't write a file per pixel.
    func setAccent(_ colour: RGB) {
        appearance.accent = colour
        settings.accentHex = colour.hex
        saveCache()

        accentSaveTask?.cancel()
        accentSaveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard let self else { return }
            if Task.isCancelled { return }
            await self.updateSettings { $0.accentHex = colour.hex }
        }
    }

    private func applyAppearance() {
        appearance.theme = settings.theme
        if let colour = RGB(hex: settings.accentHex) {
            appearance.accent = colour
        }
    }

    // MARK: - Projects

    /// Making a project makes its own private GitHub repository (rule 43) and starts its
    /// conversation with what was typed on Home.
    func createProject(request: String, mode: BuildMode) async -> Project? {
        let text = request.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        if demo {
            let name = Self.projectName(from: text)
            let slug = Slug.make(name, avoiding: projects.projects.map(\.slug))
            var project = Project(slug: slug, name: name, repo: Slug.projectRepoPrefix + slug, mode: mode)
            project.updatedAt = Date()
            projects.projects.insert(project, at: 0)
            seedConversation(project, request: text)
            return project
        }

        guard let token, let owner = user?.login else {
            problem = FriendlyError("Sign in with GitHub first.")
            return nil
        }

        busy = true
        defer { busy = false }

        let name = Self.projectName(from: text)
        let slug = Slug.make(name, avoiding: projects.projects.map(\.slug))
        let api = GitHubAPI(token: token.accessToken)
        let data = TekcorData(api: api, owner: owner)

        do {
            let created = try await api.createRepo(name: Slug.projectRepoPrefix + slug,
                                                  isPrivate: true,
                                                  description: "tekcor project: \(name)")
            var project = Project(slug: slug, name: name, repo: created.name, mode: mode)
            project.updatedAt = Date()
            projects.projects.insert(project, at: 0)
            try await data.save(projects)
            saveCache()
            seedConversation(project, request: text, data: data)
            return project
        } catch {
            problem = Errors.friendly(error)
            return nil
        }
    }

    func togglePin(_ project: Project) {
        update(project.slug) { $0.pinned.toggle() }
    }

    func rename(_ project: Project, to name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        update(project.slug) { $0.name = clean }
    }

    func setMode(_ project: Project, _ mode: BuildMode) {
        update(project.slug) { $0.mode = mode }
    }

    /// Rule 50: removing a project hides it now and archives its repository after the
    /// 5-second Undo window. Never a real delete.
    func delete(_ project: Project) {
        let index = projects.projects.firstIndex(where: { $0.slug == project.slug })
        projects.projects.removeAll { $0.slug == project.slug }
        saveCache()
        persistProjects()

        let cancellation = CancellationBox()
        let state = UndoState(text: "“\(project.name)” removed") { [weak self] in
            cancellation.isCancelled = true
            self?.restore(project, at: index)
            self?.undo = nil
        }
        undo = state

        Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            guard let self else { return }
            if self.undo?.id == state.id { self.undo = nil }
            guard !cancellation.isCancelled else { return }
            await self.archive(project)
        }
    }

    private func restore(_ project: Project, at index: Int?) {
        guard !projects.projects.contains(where: { $0.slug == project.slug }) else { return }
        if let index, index <= projects.projects.count {
            projects.projects.insert(project, at: index)
        } else {
            projects.projects.append(project)
        }
        saveCache()
        persistProjects()
    }

    private func archive(_ project: Project) async {
        guard let token, let owner = user?.login else { return }
        do {
            try await GitHubAPI(token: token.accessToken).setArchived(owner: owner, name: project.repo, true)
        } catch let failure as GitHubFailure where failure.status == 404 || failure.status == 403 {
            // Already gone, or the App can't archive: nothing for the owner to do.
        } catch {
            problem = FriendlyError("“\(project.name)” is gone from tekcor, but its repository couldn't be archived. It's still in your GitHub account.",
                                    detail: "\(error)")
        }
    }

    private func update(_ slug: String, _ change: (inout Project) -> Void) {
        guard let index = projects.projects.firstIndex(where: { $0.slug == slug }) else { return }
        change(&projects.projects[index])
        projects.projects[index].updatedAt = Date()
        saveCache()
        persistProjects()
    }

    private func persistProjects() {
        guard !demo, let data = dataStore else { return }
        let snapshot = projects
        Task { [weak self] in
            do {
                try await data.save(snapshot)
            } catch {
                self?.problem = Errors.friendly(error)
            }
        }
    }

    // MARK: - Chats

    func loadMessages(for project: Project) async {
        guard messages[project.slug] == nil else { return }
        if demo { return }
        guard let data = dataStore else {
            messages[project.slug] = []
            return
        }
        do {
            messages[project.slug] = try await data.messages(threadID: project.mainThreadID)
        } catch {
            messages[project.slug] = []
        }
    }

    /// Saves what was typed on Home as the first line of the project's conversation,
    /// with anything that looks like a key taken out first (rule 1).
    private func seedConversation(_ project: Project, request: String, data: TekcorData? = nil) {
        let message = ChatMessage(role: .owner, text: SecretScrubber.scrub(request))
        messages[project.slug] = [message]
        guard let data else { return }
        Task { [weak self] in
            do {
                try await data.append(message, threadID: project.mainThreadID)
            } catch {
                self?.problem = Errors.friendly(error)
            }
        }
    }

    // MARK: - A short project name from a sentence

    static func projectName(from request: String) -> String {
        let stopWords: Set<String> = [
            "a", "an", "the", "make", "build", "create", "me", "app", "for", "my", "to",
            "that", "i", "want", "please", "something", "with", "and", "of", "on", "new",
        ]
        let words = request
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
        let kept = words.filter { !stopWords.contains($0.lowercased()) }.prefix(3)
        let chosen = kept.isEmpty ? words.prefix(3) : kept
        let name = chosen
            .map { String($0.prefix(1)).uppercased() + String($0.dropFirst()) }
            .joined(separator: " ")
        if name.isEmpty { return "New project" }
        return String(name.prefix(40))
    }

    // MARK: - The local cache

    private func saveCache() {
        guard let context = modelContext, !demo else { return }
        put("settings", try? JSONCoding.encoder.encode(settings), in: context)
        put("projects", try? JSONCoding.encoder.encode(projects), in: context)
        try? context.save()
    }

    private func put(_ key: String, _ data: Data?, in context: ModelContext) {
        guard let data else { return }
        let descriptor = FetchDescriptor<CacheEntry>(predicate: #Predicate { $0.key == key })
        if let existing = try? context.fetch(descriptor).first {
            existing.data = data
            existing.updatedAt = Date()
        } else {
            context.insert(CacheEntry(key: key, data: data))
        }
    }

    private func loadCache() {
        guard let context = modelContext else { return }
        let entries = (try? context.fetch(FetchDescriptor<CacheEntry>())) ?? []
        for entry in entries {
            if entry.key == "settings",
               let saved = try? JSONCoding.decoder.decode(Settings.self, from: entry.data) {
                settings = saved
            }
            if entry.key == "projects",
               let saved = try? JSONCoding.decoder.decode(ProjectsIndex.self, from: entry.data) {
                projects = saved
            }
        }
        applyAppearance()
    }
}
