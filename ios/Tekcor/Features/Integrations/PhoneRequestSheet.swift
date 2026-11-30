import SwiftUI
import PhotosUI
import EventKit

/// The owner approves each phone read: the dates and calendars for a calendar read, or picks photos.
struct PhoneRequestSheet: View {
    let request: PhoneRequest
    var answer: (Bool, String?, String?, [[String: String]]?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var picked: [PhotosPickerItem] = []
    @State private var busy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(title).font(.system(size: 17, weight: .semibold))
                Spacer()
                Button("Don't share") { answer(false, nil, "The owner said no on the phone.", nil); dismiss() }
            }
            Text(detail).font(.system(size: 15)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if request.tool == "phone_calendar_events" {
                let cals = PhoneTools.store.calendars(for: .event).map(\.title)
                if !cals.isEmpty {
                    Text("From: \(cals.joined(separator: ", "))").font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(3)
                }
                Text("Only each event's title, times and calendar name are shared.").font(.system(size: 12)).foregroundStyle(.tertiary)
            }
            if request.tool == "phone_photos_pick" {
                PhotosPicker(selection: $picked, maxSelectionCount: request.limit, matching: .images) {
                    Label(picked.isEmpty ? "Pick \(request.limit == 1 ? "a photo" : "up to \(request.limit) photos")" : "\(picked.count) picked", systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                Text("Saved into the project as JPEGs, without location data.").font(.system(size: 12)).foregroundStyle(.tertiary)
            }
            Button {
                Task { await share() }
            } label: { Text(busy ? "Sharing…" : "Share").frame(maxWidth: .infinity) }
            .buttonStyle(AccentPillStyle(height: 44))
            .disabled(busy || (request.tool == "phone_photos_pick" && picked.isEmpty))
            Spacer(minLength: 0)
        }
        .padding(20)
        .interactiveDismissDisabled(busy)
    }

    private var title: String {
        switch request.tool {
        case "phone_calendar_events": return "Share your calendar?"
        case "phone_reminders_list": return "Share your reminders?"
        default: return "Pick photos for tekcor"
        }
    }

    private var detail: String {
        switch request.tool {
        case "phone_calendar_events":
            guard let range = PhoneTools.calendarRange(request) else { return "tekcor wants to read your calendar." }
            let (a, b) = range
            return "tekcor wants to read your events from \(a.formatted(date: .abbreviated, time: .omitted)) to \(b.addingTimeInterval(-1).formatted(date: .abbreviated, time: .omitted))."
        case "phone_reminders_list":
            return (request.inputBools["include_done"] ?? false) ? "tekcor wants to read all your reminders, including done ones." : "tekcor wants to read the reminders you haven't done yet."
        default:
            return "For \(request.input["reason"] ?? "your app")."
        }
    }

    private func share() async {
        busy = true
        defer { busy = false }
        if request.tool == "phone_photos_pick" {
            var files: [[String: String]] = []
            var total = 0
            for (i, item) in picked.enumerated() {
                guard let raw = try? await item.loadTransferable(type: Data.self), let jpg = PhoneTools.jpeg(raw) else { continue }
                // The build computer takes up to 5 MB per message.
                if total + jpg.count * 4 / 3 > 4_500_000 { break }
                total += jpg.count * 4 / 3
                files.append(["name": "photo-\(i + 1)", "b64": jpg.base64EncodedString()])
            }
            answer(true, nil, nil, files)
        } else {
            let r = await PhoneTools.run(request)
            answer(r.ok, r.result, r.error, nil)
        }
        dismiss()
    }
}
