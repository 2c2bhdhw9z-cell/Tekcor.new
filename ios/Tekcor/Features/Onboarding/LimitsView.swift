import SwiftUI

/// First launch, step 4: the two hard limits at the companies themselves (rule 55).
/// tekcor walks through them because they are the only limits that hold even if tekcor
/// itself gets something wrong.
struct SourceLimitsView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.openURL) private var openURL

    @State private var saving = false

    var body: some View {
        List {
            Section {
                Text("Set two limits with the companies themselves. Then even a mistake in tekcor can't spend more than you agreed.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Section("1. OneProvider key limit") {
                StepRow(number: 1, text: "Open OneProvider's cabinet and find your API key.")
                StepRow(number: 2, text: "Tap the key, then set its spend limit.")
                StepRow(number: 3, text: "This limit lasts the key's whole life, not each month. tekcor's own cap is the monthly control, so set this a few months higher.")
                Button("Open OneProvider") {
                    openURL(URL(string: "https://oneprovider.dev")!)
                }
            }

            Section("2. E2B spending limit") {
                StepRow(number: 1, text: "Open the E2B dashboard, then Billing.")
                StepRow(number: 2, text: "Set a spending limit a little above what you expect tekcor to use, so tekcor's own stop happens first.")
                StepRow(number: 3, text: "If E2B stops because of it, tekcor says so, and your saved job carries on once E2B works again.")
                Button("Open E2B") {
                    openURL(URL(string: "https://e2b.dev/dashboard")!)
                }
            }

            Section {
                Button {
                    saving = true
                    Task {
                        await model.updateSettings { $0.sourceLimitsConfirmed = true }
                        saving = false
                    }
                } label: {
                    HStack {
                        Text("I've set both limits")
                            .fontWeight(.semibold)
                        Spacer()
                        if saving { ProgressView().controlSize(.small) }
                    }
                    .frame(minHeight: 44)
                }
                .disabled(saving)
            }
        }
        .themedScreen()
        .navigationTitle("Hard limits")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct StepRow: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.caption.bold())
                .frame(width: 22, height: 22)
                .background(Color.accentColor.opacity(0.18), in: Circle())
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
    }
}
