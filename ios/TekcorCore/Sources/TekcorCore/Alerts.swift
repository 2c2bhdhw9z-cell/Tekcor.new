import Foundation

/// What tekcor tells you when you're not looking (rule 29): the words and buttons of each local notification.
public struct AlertPlan: Equatable, Sendable {
    public enum Kind: String, Sendable { case done, failed, needsYou = "needs_you", spend, followUp = "follow_up" }
    public var kind: Kind
    public var title: String
    public var body: String
    /// Notifications group per project.
    public var thread: String
    public var id: String

    public init(kind: Kind, title: String, body: String, thread: String, id: String) {
        self.kind = kind; self.title = title; self.body = body; self.thread = thread; self.id = id
    }

    public static func done(project: String, slug: String, job: String, text: String) -> AlertPlan {
        AlertPlan(kind: .done, title: "\(project): done", body: short(text, or: "Your change is built."), thread: slug, id: "done-\(job)")
    }

    public static func failed(project: String, slug: String, job: String, text: String) -> AlertPlan {
        AlertPlan(kind: .failed, title: "\(project): didn't work", body: short(text, or: "The build didn't work.") + " You can go back to the last working version.",
                  thread: slug, id: "failed-\(job)")
    }

    public static func needsYou(project: String, slug: String, requestId: String, action: String, deletesData: Bool) -> AlertPlan {
        AlertPlan(kind: .needsYou, title: "\(project) needs you", body: deletesData
                  ? "tekcor wants to \(action). Deleting data can only be approved inside tekcor."
                  : "tekcor wants to \(action). Approve or not now.", thread: slug, id: "ask-\(requestId)")
    }

    public static func approvedFollowUp(project: String, slug: String, requestId: String, ok: Bool, approved: Bool) -> AlertPlan {
        let body = ok ? (approved ? "Approved, building again." : "Not now. tekcor skipped that and carries on.")
                      : "Couldn't reach your build computer: open tekcor to approve."
        return AlertPlan(kind: .followUp, title: project, body: body, thread: slug, id: "answer-\(requestId)")
    }

    public static func spend(spent: Double, cap: Double, month: String) -> AlertPlan {
        AlertPlan(kind: .spend, title: "80% of this month's fuel used",
                  body: String(format: "$%.2f of $%.0f spent. tekcor stops all AI at 100%%.", spent, cap), thread: "fuel", id: "spend-\(month)")
    }

    static func short(_ s: String, or fallback: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return fallback }
        return t.count > 160 ? String(t.prefix(157)) + "…" : t
    }
}

/// The 80% fuel alert fires once a month, when spending crosses 80% of the cap.
public enum SpendAlert {
    public static func crossed(before: Double, after: Double, cap: Double?) -> Bool {
        guard let cap, cap > 0 else { return false }
        return before < cap * 0.8 && after >= cap * 0.8
    }
}

/// The signing certificate's end date: warnings 30, 7 and 1 day ahead (plan, Part 4).
public enum CertificateWarning {
    public static func message(daysLeft: Int?) -> String? {
        guard let d = daysLeft, d <= 30 else { return nil }
        if d < 0 { return "Your signing certificate has ended. Get a new certificate, then do the Welcome back steps." }
        let when = d == 0 ? "today" : d == 1 ? "tomorrow" : "in \(d) days"
        return "Your signing certificate ends \(when). Get a new certificate, then do the Welcome back steps."
    }
    /// Which warning step (30, 7, 1) the day count is in, so a dismissed one comes back at the next step.
    public static func step(daysLeft: Int) -> Int { daysLeft <= 1 ? 1 : daysLeft <= 7 ? 7 : 30 }
}

/// What the background check-in found for one running job (GET /jobs/:id).
public enum CheckIn: Equatable, Sendable {
    case running, done(String), failed(String), waiting(requestId: String, actionHash: String, action: String, deletesData: Bool), gone

    public static func read(_ job: [String: Any]?) -> CheckIn {
        guard let job else { return .gone }
        if let w = job["waiting"] as? [String: Any], let r = w["requestId"] as? String, let h = w["actionHash"] as? String {
            return .waiting(requestId: r, actionHash: h, action: w["action"] as? String ?? "make a change", deletesData: w["deletesData"] as? Bool ?? false)
        }
        switch job["status"] as? String {
        case "done": return .done((job["message"] as? String) ?? (job["text"] as? String) ?? "")
        case "failed": return .failed(job["error"] as? String ?? "")
        default: return .running
        }
    }
}

/// "Paused: monthly cap reached" → Raise cap and carry on. How much to suggest and what to resume.
public enum CapPause {
    public static func suggestedCap(current: Double) -> Double { (current * 1.5 / 5).rounded(.up) * 5 }
    /// A guided run (next step / Build All) resumes from its saved step; a chat carries on with a short note.
    public static func resumesJob(path: String) -> Bool { path.hasPrefix("/specs/") }
    public static let carryOn = "Carry on from where you stopped."
}
