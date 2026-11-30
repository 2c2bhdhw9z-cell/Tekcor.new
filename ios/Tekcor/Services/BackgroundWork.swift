import Foundation
import BackgroundTasks
import UserNotifications

/// Background check-ins (rule 29). iOS decides when these run; tekcor says so plainly in Settings.
enum BackgroundWork {
    static var permitted: [String] {
        Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String] ?? []
    }

    static var refreshId: String? { permitted.first { $0.hasSuffix(".refresh") } }

    /// Registering an identifier that isn't in Info.plist crashes, so only register what's listed.
    static func register() {
        guard let id = refreshId else { return }
        _ = BGTaskScheduler.shared.register(forTaskWithIdentifier: id, using: nil) { task in
            // Step 1: nothing to poll yet. Later steps read the job file in tekcor-data here.
            task.setTaskCompleted(success: true)
            schedule()
        }
    }

    static func schedule() {
        guard let id = refreshId else { return }
        let req = BGAppRefreshTaskRequest(identifier: id)
        req.earliestBeginDate = Date(timeIntervalSinceNow: 30 * 60)
        try? BGTaskScheduler.shared.submit(req)
    }

    static func requestNotificationPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }
}
