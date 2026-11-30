import Foundation

/// Sample data for the screenshot tests. Nothing here touches GitHub, the Keychain or the
/// network: it exists so every screen can be photographed before a build is handed over.
extension AppModel {
    func loadDemo() {
        user = GitHubUser(login: "2c2bhdhw9z-cell", name: "Owner", avatarURL: nil)
        token = GitHubToken(accessToken: "demo", refreshToken: nil, expiresAt: nil, kind: "demo")
        permissions = GitHubPermissions(values: [
            "contents": "write",
            "administration": "write",
            "metadata": "read",
            "pages": "read",
            "actions": "read",
        ])
        permissionsKnown = true
        spentThisMonth = 12.40

        var sample = Settings()
        sample.monthlyCapUSD = 50
        sample.sourceLimitsConfirmed = true
        settings = sample

        projects = ProjectsIndex(projects: [
            Project(slug: "club-scores", name: "Club Scores", repo: "tekcor-p-club-scores",
                    pinned: true, mainThreadID: "thread-club",
                    updatedAt: Date().addingTimeInterval(-3600)),
            Project(slug: "grocery-list", name: "Grocery List", repo: "tekcor-p-grocery-list",
                    mode: .quick, mainThreadID: "thread-grocery",
                    updatedAt: Date().addingTimeInterval(-86_400)),
            Project(slug: "pixel-runner", name: "Pixel Runner", repo: "tekcor-p-pixel-runner",
                    mainThreadID: "thread-pixel",
                    updatedAt: Date().addingTimeInterval(-3 * 86_400)),
        ])

        messages = [
            "club-scores": [
                ChatMessage(parentID: nil, role: .owner,
                            text: "Make an app for my five-a-side club to keep scores and player stats.",
                            at: Date().addingTimeInterval(-3_600)),
            ],
            "grocery-list": [
                ChatMessage(parentID: nil, role: .owner,
                            text: "A shopping list I can tick off in the shop.",
                            at: Date().addingTimeInterval(-86_400)),
            ],
            "pixel-runner": [
                ChatMessage(parentID: nil, role: .owner,
                            text: "A simple game where you jump over blocks.",
                            at: Date().addingTimeInterval(-3 * 86_400)),
            ],
        ]

        appearance.theme = settings.theme
        if let colour = RGB(hex: settings.accentHex) { appearance.accent = colour }

        switch LaunchOptions.screen {
        case "signin":
            phase = .signIn
        case "keys":
            phase = .keys
        case "cap":
            settings.monthlyCapUSD = nil
            phase = .cap
        case "limits":
            phase = .limits
        default:
            phase = .ready
        }
    }

    /// The project the screenshot tests open, if the screen asked for a workspace.
    var demoWorkspaceProject: Project? {
        projects.pinned.first ?? projects.recent.first
    }
}
