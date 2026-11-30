import Foundation
import ActivityKit

/// Starts, updates and ends the Lock Screen / Dynamic Island card for each running build.
/// Updates come from the build computer's live events, so they flow while tekcor is open or
/// in its background time; the card shows the build's own clock either way.
@MainActor
final class LiveBuilds {
    private var activities: [String: Activity<BuildActivityAttributes>] = [:]   // job id -> card

    var allowed: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    func start(job: String, slug: String, project: String) {
        guard allowed, activities[job] == nil else { return }
        let state = BuildActivityAttributes.ContentState(phase: "Building", line: "Starting…", startedAt: Date(), finished: false)
        do {
            activities[job] = try Activity.request(attributes: BuildActivityAttributes(projectName: project, slug: slug),
                                                   content: .init(state: state, staleDate: Date().addingTimeInterval(30 * 60)))
        } catch {
            // Live Activities switched off for tekcor in Settings: the chat still shows everything.
        }
    }

    func update(job: String, line: String, needsYou: Bool = false) {
        guard let a = activities[job], !line.isEmpty else { return }
        var s = a.content.state
        s.line = line
        s.phase = needsYou ? "Needs you" : "Building"
        Task { await a.update(.init(state: s, staleDate: Date().addingTimeInterval(30 * 60))) }
    }

    func finish(job: String, ok: Bool, line: String) {
        guard let a = activities.removeValue(forKey: job) else { return }
        var s = a.content.state
        s.phase = ok ? "Done" : "Didn't work"
        s.line = line
        s.finished = true
        Task { await a.end(.init(state: s, staleDate: nil), dismissalPolicy: .after(Date().addingTimeInterval(15 * 60))) }
    }
}
