import Foundation
import TekcorCore

/// Demo mode: launched with -demo by the screenshot tests. No network, no keys.
enum LaunchOptions {
    static var args: [String] { ProcessInfo.processInfo.arguments }
    static var demo: Bool { args.contains("-demo") }
    static func value(_ name: String) -> String? {
        guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    static var screen: String? { value("-screen") }
    static var appearance: String? { value("-appearance") }
    static var phase: String? { value("-phase") }
}

extension AppModel {
    func loadDemo() {
        user = GitHubUser(login: "2c2bhdhw9z-cell", id: 1, name: "Brett", avatarUrl: nil)
        token = GitHubToken(accessToken: "demo", kind: "app")
        var s = Settings()
        s.monthlyCapUsd = 50
        s.sourceLimitsConfirmed = true
        settings = s
        spentThisMonth = 12.40
        let now = Date()
        projects = ProjectsIndex(projects: [
            Project(slug: "club-scores", name: "Club Scores", repo: "tekcor-p-club-scores", pinned: true,
                    updatedAt: now.addingTimeInterval(-3600)),
            Project(slug: "grocery-list", name: "Grocery List", repo: "tekcor-p-grocery-list",
                    updatedAt: now.addingTimeInterval(-86400), mode: .quick),
            Project(slug: "pixel-runner", name: "Pixel Runner", repo: "tekcor-p-pixel-runner",
                    updatedAt: now.addingTimeInterval(-3 * 86400)),
        ])
        roadmaps["club-scores"] = Roadmap(milestones: [
            Milestone(position: 0, title: "Scoreboard home screen",
                      description: "A home screen listing this season's matches with the score of each. Tapping a match opens its details. Done when the list shows real saved matches, not placeholder rows.",
                      glyphWords: "trophy cup", iconName: "trophy", status: .done, doneBy: .system, commitShas: ["a1b2c3d"]),
            Milestone(position: 1, title: "Add a match",
                      description: "A + button opens a form for the two teams, the date and the final score. Saving adds it to the list at once. Done when a saved match is still there after reopening the app.",
                      glyphWords: "plus sign", iconName: "plus.circle", status: .done, doneBy: .system, commitShas: ["d4e5f6a"]),
            Milestone(position: 2, title: "Player stats",
                      description: "Each player gets a page with goals, assists and matches played, worked out from the saved matches. Done when the numbers match the matches entered; nothing is faked with sample numbers.",
                      glyphWords: "bar chart", iconName: "chart.bar", status: .inProgress, threadId: "t1",
                      mockupBrief: "Player page"),
            Milestone(position: 3, title: "Member logins",
                      description: "Club members sign in with an email code, and only members can add or edit matches. Done when a signed-out visitor can read scores but cannot change them.",
                      glyphWords: "key", iconName: "key"),
            Milestone(position: 4, title: "Share a result",
                      description: "A share button on each match makes a tidy picture of the score to send to the group chat.",
                      glyphWords: "paper plane", iconName: "paperplane"),
        ])
        threads["club-scores"] = [
            ChatMessage(threadId: "club-scores", parentId: nil, role: .owner, provenance: .owner,
                        text: "Make an app for my five-a-side club to keep scores and player stats."),
            ChatMessage(threadId: "club-scores", parentId: nil, role: .assistant, provenance: .agent,
                        text: "Got it. I've looked around and written a plan in five pieces, starting with the scoreboard."),
        ]
        switch LaunchOptions.phase {
        case "signIn": phase = .signIn
        case "keys": phase = .keys
        case "cap": settings.monthlyCapUsd = nil; phase = .cap
        case "limits": phase = .limits
        default: phase = .ready
        }
    }
}
