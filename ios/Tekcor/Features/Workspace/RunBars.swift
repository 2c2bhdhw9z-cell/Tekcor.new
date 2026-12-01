import SwiftUI
import TekcorCore

/// "Live progress stopped. Your build is still running." Stopping always needs a deliberate tap.
struct LiveStoppedBar: View {
    let slug: String
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @State private var confirmStop = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Live progress stopped. Your build is still running.", systemImage: "antenna.radiowaves.left.and.right.slash")
                .font(.caption.weight(.semibold))
            HStack(spacing: 16) {
                Button("Stop build", role: .destructive) { confirmStop = true }
                    .font(.caption.weight(.semibold)).frame(minHeight: 32)
                Button("Keep going") { model.liveStopped[slug] = nil }
                    .font(.caption.weight(.semibold)).foregroundStyle(appearance.accentText).frame(minHeight: 32)
                    .accessibilityIdentifier("keepGoing")
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .confirmationDialog("Stop this build?", isPresented: $confirmStop, titleVisibility: .visible) {
            Button("Stop build", role: .destructive) { Task { await model.stopLiveBuild(slug) } }
        } message: {
            Text("What's done so far stays saved.")
        }
    }
}

/// Raise cap and carry on: a new monthly cap, then the paused run resumes from its saved step.
struct RaiseCapSheet: View {
    let slug: String?
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Monthly cap")
                        Spacer()
                        Text("$").foregroundStyle(.secondary)
                        TextField("75", text: $text).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90)
                            .accessibilityIdentifier("newCap")
                    }
                } footer: {
                    Text(String(format: "$%.2f spent this month. tekcor carries on from the saved step.", model.spentThisMonth))
                }
            }
            .navigationTitle("Raise cap")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(slug == nil ? "Save" : "Carry on") {
                        guard let v = Double(text.replacingOccurrences(of: ",", with: ".")), v > (model.settings.monthlyCapUsd ?? 0) else { return }
                        dismiss()
                        Task { await model.raiseCapAndCarryOn(slug, to: v) }
                    }
                    .disabled((Double(text.replacingOccurrences(of: ",", with: ".")) ?? 0) <= (model.settings.monthlyCapUsd ?? 0))
                }
            }
            .onAppear { text = String(format: "%.0f", CapPause.suggestedCap(current: model.settings.monthlyCapUsd ?? 20)) }
        }
        .tkOpaqueSheet()
    }
}

/// Auto-Run or Ask First (rule: Ask First asks before changing Rules or plans, deleting files, or adding add-ons;
/// deleting data and paying always ask).
struct RunModePicker: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Picker("How tekcor works", selection: Binding(get: { model.settings.runMode }, set: { m in
            Task { await model.updateSettings("tekcor: \(m.title)") { $0.runMode = m } }
        })) {
            Text(RunMode.askFirst.title).tag(RunMode.askFirst)
            Text(RunMode.autoRun.title).tag(RunMode.autoRun)
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("runMode")
    }
}
