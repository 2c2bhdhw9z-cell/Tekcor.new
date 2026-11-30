import Foundation

// The shapes saved in the private tekcor-data repository (rule 43).
// JSON uses snake_case keys, e.g. settings.monthly_cap_usd.

public enum ThemeChoice: String, Codable, CaseIterable, Sendable {
    case system, light, dark, softMatcha = "soft_matcha", warmPaper = "warm_paper"

    public var title: String {
        switch self {
        case .system: return "Automatic"
        case .light: return "Light"
        case .dark: return "Dark"
        case .softMatcha: return "Soft Matcha"
        case .warmPaper: return "Warm Paper"
        }
    }
}

public enum BuildMode: String, Codable, CaseIterable, Sendable {
    case quick, guided
    public var title: String { self == .quick ? "Quick" : "Guided" }
}

public enum RunMode: String, Codable, CaseIterable, Sendable {
    case autoRun = "auto_run", askFirst = "ask_first"
    public var title: String { self == .autoRun ? "Auto-Run" : "Ask First" }
}

public struct Settings: Codable, Equatable, Sendable {
    public var schemaVersion: Int = 1
    /// No default (rule 7). No AI call runs while this is nil.
    public var monthlyCapUsd: Double?
    public var timeZone: String = TimeZone.current.identifier
    public var theme: ThemeChoice = .system
    public var accentHex: String = Accent.defaultAccent.hex
    public var compactionCeiling: Int = 120_000
    public var buildAllLimitUsd: Double = 15
    public var runMode: RunMode = .askFirst
    public var sourceLimitsConfirmed: Bool = false
    public var createdAt: Date = Date()

    public init() {}
}

public struct Project: Codable, Equatable, Identifiable, Hashable, Sendable {
    public var id: String { slug }
    public var slug: String
    public var name: String
    public var repo: String
    public var pinned: Bool
    public var archived: Bool
    public var createdAt: Date
    public var updatedAt: Date
    public var mode: BuildMode

    public init(slug: String, name: String, repo: String, pinned: Bool = false, archived: Bool = false,
                createdAt: Date = Date(), updatedAt: Date = Date(), mode: BuildMode = .guided) {
        self.slug = slug; self.name = name; self.repo = repo; self.pinned = pinned
        self.archived = archived; self.createdAt = createdAt; self.updatedAt = updatedAt; self.mode = mode
    }
}

public struct ProjectsIndex: Codable, Equatable, Sendable {
    public var projects: [Project] = []
    public init(projects: [Project] = []) { self.projects = projects }

    /// Pinned first, then most recently changed. Archived ones are hidden.
    public var visible: [Project] {
        projects.filter { !$0.archived }.sorted {
            if $0.pinned != $1.pinned { return $0.pinned }
            return $0.updatedAt > $1.updatedAt
        }
    }
}

public enum MilestoneStatus: String, Codable, CaseIterable, Sendable {
    case pending, inProgress = "in_progress", done
}

public enum DoneBy: String, Codable, Sendable { case system, owner }

/// Rule 21.
public struct Milestone: Codable, Equatable, Identifiable, Hashable, Sendable {
    public var id: String
    public var position: Int
    public var title: String
    public var description: String
    public var glyphWords: String
    public var iconName: String
    public var status: MilestoneStatus
    public var doneBy: DoneBy?
    public var threadId: String?
    public var specSlug: String?
    public var mockupBrief: String?
    public var mockupPaths: [String]
    public var mockupStale: Bool
    public var commitShas: [String]
    public var branch: String
    public var updatedAt: Date

    public init(id: String = UUID().uuidString.lowercased(), position: Int, title: String, description: String,
                glyphWords: String = "", iconName: String = "circle.dashed", status: MilestoneStatus = .pending,
                doneBy: DoneBy? = nil, threadId: String? = nil, specSlug: String? = nil, mockupBrief: String? = nil,
                mockupPaths: [String] = [], mockupStale: Bool = false, commitShas: [String] = [],
                branch: String = "main", updatedAt: Date = Date()) {
        self.id = id; self.position = position; self.title = title; self.description = description
        self.glyphWords = glyphWords; self.iconName = iconName; self.status = status; self.doneBy = doneBy
        self.threadId = threadId; self.specSlug = specSlug; self.mockupBrief = mockupBrief
        self.mockupPaths = mockupPaths; self.mockupStale = mockupStale; self.commitShas = commitShas
        self.branch = branch; self.updatedAt = updatedAt
    }
}

public struct Roadmap: Codable, Equatable, Sendable {
    public var milestones: [Milestone] = []
    public init(milestones: [Milestone] = []) { self.milestones = milestones }

    public var ordered: [Milestone] { milestones.sorted { $0.position < $1.position } }
    public var allDone: Bool { !milestones.isEmpty && milestones.allSatisfy { $0.status == .done } }
}

public enum Role: String, Codable, Sendable { case owner, assistant, tool, summary, system }
public enum Provenance: String, Codable, Sendable { case owner, agent, external }

/// Messages form a tree (rule 5): parent_id lets forks share history.
public struct ChatMessage: Codable, Equatable, Identifiable, Hashable, Sendable {
    public var id: String
    public var threadId: String
    public var parentId: String?
    public var role: Role
    public var provenance: Provenance
    public var text: String
    public var commitSha: String?
    public var createdAt: Date

    public init(id: String = UUID().uuidString.lowercased(), threadId: String, parentId: String?, role: Role,
                provenance: Provenance, text: String, commitSha: String? = nil, createdAt: Date = Date()) {
        self.id = id; self.threadId = threadId; self.parentId = parentId; self.role = role
        self.provenance = provenance; self.text = text; self.commitSha = commitSha; self.createdAt = createdAt
    }
}

public struct ChatThread: Codable, Equatable, Identifiable, Hashable, Sendable {
    public var id: String
    public var projectSlug: String
    public var title: String
    public var milestoneId: String?
    public var continuedFrom: String?
    public var continuedIn: String?
    public var branch: String
    public var createdAt: Date

    public init(id: String = UUID().uuidString.lowercased(), projectSlug: String, title: String,
                milestoneId: String? = nil, continuedFrom: String? = nil, continuedIn: String? = nil,
                branch: String = "main", createdAt: Date = Date()) {
        self.id = id; self.projectSlug = projectSlug; self.title = title; self.milestoneId = milestoneId
        self.continuedFrom = continuedFrom; self.continuedIn = continuedIn; self.branch = branch; self.createdAt = createdAt
    }
}

public enum JSONCoding {
    public static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()

    public static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        d.dateDecodingStrategy = .iso8601
        return d
    }()
}
