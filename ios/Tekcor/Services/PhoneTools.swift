import Foundation
import EventKit
import UIKit

/// On this iPhone (rule 73): the build computer asks, the owner approves here, the phone runs it
/// with EventKit and answers with the fewest fields. Photos go through Apple's picker (no library access).
enum PhoneGroup: String, CaseIterable, Identifiable {
    case calendar, reminders, photos
    var id: String { rawValue }
    var title: String {
        switch self {
        case .calendar: return "Calendar"
        case .reminders: return "Reminders"
        case .photos: return "Photos"
        }
    }
    var detail: String {
        switch self {
        case .calendar: return "Read events you approve, add events after asking"
        case .reminders: return "Read reminders you approve, add after asking"
        case .photos: return "Only the photos you pick"
        }
    }
    var icon: String {
        switch self {
        case .calendar: return "calendar"
        case .reminders: return "checklist"
        case .photos: return "photo.on.rectangle"
        }
    }

    static var on: Set<PhoneGroup> {
        get { Set((UserDefaults.standard.stringArray(forKey: "phone.on") ?? []).compactMap(PhoneGroup.init)) }
        set { UserDefaults.standard.set(newValue.map(\.rawValue).sorted(), forKey: "phone.on") }
    }
}

struct PhoneRequest: Identifiable, Equatable {
    var id: String
    var tool: String
    var input: [String: String]
    var inputBools: [String: Bool]
    var limit: Int

    init?(_ obj: [String: Any]) {
        guard let id = obj["requestId"] as? String, let tool = obj["tool"] as? String else { return nil }
        self.id = id; self.tool = tool
        let raw = obj["input"] as? [String: Any] ?? [:]
        input = raw.compactMapValues { $0 as? String }
        inputBools = raw.compactMapValues { $0 as? Bool }
        limit = max(1, min(5, (raw["limit"] as? Int) ?? 1))
    }
    init(demo tool: String) {
        id = "demo"; self.tool = tool; inputBools = [:]; limit = 1
        input = tool == "phone_photos_pick" ? ["reason": "a photo for the home page"] : ["from": "2026-12-01", "to": "2026-12-07"]
    }

    /// Adds happen after the build computer's own approval card, so the phone just runs them.
    var needsSheet: Bool { tool == "phone_calendar_events" || tool == "phone_reminders_list" || tool == "phone_photos_pick" }
}

@MainActor
enum PhoneTools {
    static let store = EKEventStore()

    static func date(_ s: String?) -> Date? {
        guard let s else { return nil }
        let f = ISO8601DateFormatter()
        for opts: ISO8601DateFormatter.Options in [[.withInternetDateTime], [.withInternetDateTime, .withFractionalSeconds], [.withFullDate]] {
            f.formatOptions = opts
            if let d = f.date(from: s) { return d }
        }
        let local = DateFormatter()
        local.locale = Locale(identifier: "en_US_POSIX")
        for p in ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd"] {
            local.dateFormat = p
            if let d = local.date(from: s) { return d }
        }
        return nil
    }

    /// Asks iOS the first time a switch goes on. Returns whether access was given.
    static func requestAccess(_ g: PhoneGroup) async -> Bool {
        switch g {
        case .calendar: return (try? await store.requestFullAccessToEvents()) ?? false
        case .reminders: return (try? await store.requestFullAccessToReminders()) ?? false
        case .photos: return true
        }
    }

    static func calendarRange(_ r: PhoneRequest) -> (Date, Date)? {
        guard let a = date(r.input["from"]), let b0 = date(r.input["to"]) else { return nil }
        // A bare end date means the whole of that day.
        let b = r.input["to"]?.count == 10 ? Calendar.current.date(byAdding: .day, value: 1, to: b0) ?? b0 : b0
        return (a, b)
    }

    static func run(_ r: PhoneRequest) async -> (ok: Bool, result: String?, error: String?) {
        let f = DateFormatter()
        f.dateFormat = "EEE d MMM yyyy HH:mm"
        f.locale = Locale(identifier: "en_GB")
        switch r.tool {
        case "phone_calendar_events":
            guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return (false, nil, "Calendar access is off in iOS Settings for tekcor.") }
            guard let range = calendarRange(r) else { return (false, nil, "Those dates didn't make sense.") }
            let (a, b) = range
            let events = store.events(matching: store.predicateForEvents(withStart: a, end: b, calendars: nil))
            let lines = events.prefix(200).map { e in
                "\(e.isAllDay ? "All day \(f.string(from: e.startDate).prefix(15))" : "\(f.string(from: e.startDate)) to \(f.string(from: e.endDate))") · \(e.title ?? "(no title)") · \(e.calendar.title)"
            }
            return (true, lines.isEmpty ? "No events in that range." : lines.joined(separator: "\n"), nil)
        case "phone_calendar_add":
            guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return (false, nil, "Calendar access is off in iOS Settings for tekcor.") }
            guard let s = date(r.input["start"]), let e = date(r.input["end"]) else { return (false, nil, "Those dates didn't make sense.") }
            let ev = EKEvent(eventStore: store)
            ev.title = r.input["title"]; ev.startDate = s; ev.endDate = e; ev.isAllDay = r.inputBools["all_day"] ?? false
            ev.notes = r.input["notes"]
            ev.calendar = store.defaultCalendarForNewEvents
            do { try store.save(ev, span: .thisEvent); return (true, "Added “\(ev.title ?? "")” on \(f.string(from: s)) to \(ev.calendar?.title ?? "your calendar").", nil) }
            catch { return (false, nil, "iOS didn't save the event: \(error.localizedDescription)") }
        case "phone_reminders_list":
            guard EKEventStore.authorizationStatus(for: .reminder) == .fullAccess else { return (false, nil, "Reminders access is off in iOS Settings for tekcor.") }
            let includeDone = r.inputBools["include_done"] ?? false
            let pred = includeDone ? store.predicateForReminders(in: nil)
                : store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
            let items: [EKReminder] = await withCheckedContinuation { c in
                _ = store.fetchReminders(matching: pred) { c.resume(returning: $0 ?? []) }
            }
            let lines = items.prefix(200).map { m in
                let due = m.dueDateComponents.flatMap { Calendar.current.date(from: $0) }.map { " · due \(f.string(from: $0))" } ?? ""
                return "\(m.isCompleted ? "[done] " : "")\(m.title ?? "(no title)")\(due) · \(m.calendar.title)"
            }
            return (true, lines.isEmpty ? "No reminders." : lines.joined(separator: "\n"), nil)
        case "phone_reminders_add":
            guard EKEventStore.authorizationStatus(for: .reminder) == .fullAccess else { return (false, nil, "Reminders access is off in iOS Settings for tekcor.") }
            let m = EKReminder(eventStore: store)
            m.title = r.input["title"]
            if let d = date(r.input["due"]) { m.dueDateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: d) }
            m.calendar = store.defaultCalendarForNewReminders()
            do { try store.save(m, commit: true); return (true, "Added the reminder “\(m.title ?? "")”.", nil) }
            catch { return (false, nil, "iOS didn't save the reminder: \(error.localizedDescription)") }
        default:
            return (false, nil, "This iPhone doesn't know that tool.")
        }
    }

    /// Re-encoding drops the photo's location and other metadata; 2048 px keeps the upload small.
    static func jpeg(_ data: Data) -> Data? {
        guard let img = UIImage(data: data) else { return nil }
        let maxSide: CGFloat = 2048
        let s = min(1, maxSide / max(img.size.width, img.size.height))
        let size = CGSize(width: (img.size.width * s).rounded(), height: (img.size.height * s).rounded())
        let fmt = UIGraphicsImageRendererFormat.default()
        fmt.scale = 1
        let out = UIGraphicsImageRenderer(size: size, format: fmt).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        return out.jpegData(compressionQuality: 0.78)
    }
}
