import SwiftUI
import UIKit

/// The big money field, used by the first-launch cap screen and by Settings.
struct CapAmountField: View {
    @Binding var text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("$")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
            TextField("50", text: $text)
                .keyboardType(.decimalPad)
                .font(.system(size: 52, weight: .bold, design: .rounded))
                .frame(maxWidth: 180)
                .accessibilityIdentifier("capField")
            Text("a month")
                .font(.headline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

extension String {
    /// A cap has to be a real, positive amount. There is no default (rule 7).
    var capAmount: Double? {
        let cleaned = replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Double(cleaned), value > 0, value <= 100_000 else { return nil }
        return value
    }
}

/// First launch, step 3: the monthly spending cap, with no default.
struct CapOnboardingView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    @State private var text = ""
    @State private var saving = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Your monthly spending cap")
                        .font(.title2.bold())
                    Text("Nothing that costs money runs until this is set. You can change it any time in Settings.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    CapAmountField(text: $text)

                    Text("A good start is $50. The builder begins on a mid-priced AI model; a top model is something you choose for one job.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    PrimaryButton("Set my cap", enabled: amount != nil, busy: saving) {
                        guard let amount else { return }
                        saving = true
                        Task {
                            await model.updateSettings { $0.monthlyCapUSD = amount }
                            saving = false
                        }
                    }
                }
                .padding(20)
            }
            .themedScreen()
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var amount: Double? { text.capAmount }
}

/// The same field, as a sheet from Settings.
struct CapEditorSheet: View {
    @Environment(Appearance.self) private var appearance
    @Environment(\.dismiss) private var dismiss

    let onSave: (Double) -> Void

    @State private var text: String

    init(startingValue: Double?, onSave: @escaping (Double) -> Void) {
        _text = State(initialValue: startingValue.map { String(format: "%.0f", $0) } ?? "")
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                CapAmountField(text: $text)
                Text("tekcor stops before it spends past this. AI use, card pictures and E2B time all count towards it.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                PrimaryButton("Save cap", enabled: text.capAmount != nil) {
                    if let amount = text.capAmount { onSave(amount) }
                    dismiss()
                }
            }
            .padding(20)
            .background(appearance.palette.background)
            .navigationTitle("Monthly cap")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
