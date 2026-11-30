import Foundation

/// The two ways a project is built (Part 3, Step 1).
enum BuildMode: String, Codable, CaseIterable, Identifiable, Hashable {
    case quick
    case guided

    var id: String { rawValue }

    var title: String {
        switch self {
        case .quick: return "Quick Build"
        case .guided: return "Guided Build"
        }
    }

    var shortTitle: String {
        switch self {
        case .quick: return "Quick"
        case .guided: return "Guided"
        }
    }

    var explanation: String {
        switch self {
        case .quick:
            return "Just does it, for small things."
        case .guided:
            return "Plans first, then builds."
        }
    }
}

/// What lives in tekcor-data/settings.json (Part 5, rule 43).
/// Written by hand so a settings file from an older build still opens.
struct Settings: Codable, Hashable {
    /// No default: nothing that costs money runs until this is set (rule 7).
    var monthlyCapUSD: Double?
    var sourceLimitsConfirmed: Bool = false
    var theme: ThemeChoice = .system
    var accentHex: String = Accent.defaultAccent.hex
    var timeZoneID: String = TimeZone.current.identifier
    var createdAt: Date = Date()

    init() {}

    enum CodingKeys: String, CodingKey {
        case monthlyCapUSD
        case sourceLimitsConfirmed
        case theme
        case accentHex
        case timeZoneID
        case createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        monthlyCapUSD = try container.decodeIfPresent(Double.self, forKey: .monthlyCapUSD)
        sourceLimitsConfirmed = try container.decodeIfPresent(Bool.self, forKey: .sourceLimitsConfirmed) ?? false
        theme = try container.decodeIfPresent(ThemeChoice.self, forKey: .theme) ?? .system
        accentHex = try container.decodeIfPresent(String.self, forKey: .accentHex) ?? Accent.defaultAccent.hex
        timeZoneID = try container.decodeIfPresent(String.self, forKey: .timeZoneID) ?? TimeZone.current.identifier
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }
}

/// One project = one private GitHub repository, plus its index entry here.
struct Project: Codable, Identifiable, Hashable {
    var slug: String
    var name: String
    var repo: String
    var mode: BuildMode
    var pinned: Bool
    var mainThreadID: String
    var createdAt: Date
    var updatedAt: Date

    /// The slug is the identity, so renaming a project never breaks anything.
    var id: String { slug }

    init(slug: String,
         name: String,
         repo: String,
         mode: BuildMode = .guided,
         pinned: Bool = false,
         mainThreadID: String? = nil,
         createdAt: Date = Date(),
         updatedAt: Date = Date()) {
        self.slug = slug
        self.name = name
        self.repo = repo
        self.mode = mode
        self.pinned = pinned
        self.mainThreadID = mainThreadID ?? UUID().uuidString
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var initial: String {
        String(name.prefix(1)).uppercased()
    }
}

struct ProjectsIndex: Codable, Hashable {
    var projects: [Project]

    init(projects: [Project] = []) {
        self.projects = projects
    }

    var pinned: [Project] {
        projects.filter(\.pinned).sorted { $0.updatedAt > $1.updatedAt }
    }

    var recent: [Project] {
        projects.filter { !$0.pinned }.sorted { $0.updatedAt > $1.updatedAt }
    }

    var isEmpty: Bool { projects.isEmpty }

    func project(slug: String) -> Project? {
        projects.first { $0.slug == slug }
    }
}

/// One line of threads/<id>/0001.jsonl (rule 43). The tree comes with forks at a later step;
/// the parent link is already stored so nothing has to be rewritten then.
struct ChatMessage: Codable, Identifiable, Hashable {
    enum Role: String, Codable {
        case owner
        case agent
        case system
    }

    var id: String
    var parentID: String?
    var role: Role
    var text: String
    var at: Date

    init(id: String = UUID().uuidString,
         parentID: String? = nil,
         role: Role,
         text: String,
         at: Date = Date()) {
        self.id = id
        self.parentID = parentID
        self.role = role
        self.text = text
        self.at = at
    }
}
