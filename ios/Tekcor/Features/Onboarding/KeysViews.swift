import SwiftUI
import UIKit

/// One key, with Paste and Check. The check only reads what the key can already see, so it
/// costs nothing.
struct KeyFieldRow: View {
    let title: String
    let detail: String
    let placeholder: String
    @Binding var value: String
    let stored: Bool
    let check: (String) async throws -> String

    @State private var checking = false
    @State private var result: String?
    @State private var resultOK = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer(minLength: 4)
                if stored && value.isEmpty {
                    Label("Saved", systemImage: "lock.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                }
            }

            Text(detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                SecureField(stored ? "Saved. Paste a new one to replace it." : placeholder, text: $value)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.body.monospaced())
                    .frame(minHeight: 44)
                Button("Paste") {
                    if let pasted = UIPasteboard.general.string {
                        value = pasted.trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                }
                .font(.footnote.weight(.semibold))
                .buttonStyle(.bordered)
            }
            .padding(.horizontal, 12)
            .background(Color(uiColor: .tertiarySystemFill),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            HStack(alignment: .top, spacing: 10) {
                Button {
                    Task { await runCheck() }
                } label: {
                    HStack(spacing: 6) {
                        if checking { ProgressView().controlSize(.small) }
                        Text(checking ? "Checking…" : "Check this key")
                    }
                    .font(.footnote.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .disabled(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || checking)

                if let result {
                    Label(result, systemImage: resultOK ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(resultOK ? Color.green : Color.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func runCheck() async {
        checking = true
        result = nil
        defer { checking = false }
        do {
            result = try await check(value.trimmingCharacters(in: .whitespacesAndNewlines))
            resultOK = true
        } catch {
            result = Errors.friendly(error).message
            resultOK = false
        }
    }
}

/// The keys screen (Part 3, Step 1; rule 1). The same form is used on first launch and in
/// Settings, so there is only one place that writes keys.
struct KeysForm: View {
    @Environment(AppModel.self) private var model

    let buttonTitle: String
    var onSaved: () -> Void

    init(buttonTitle: String, onSaved: @escaping () -> Void = {}) {
        self.buttonTitle = buttonTitle
        self.onSaved = onSaved
    }

    @State private var oneprovider = ""
    @State private var e2bKeys = ""
    @State private var e2bSandboxes = ""

    var body: some View {
        VStack(spacing: 16) {
            Card {
                VStack(spacing: 18) {
                    KeyFieldRow(title: "OneProvider key",
                                detail: "Your AI key. Checking it reads the model list, which costs nothing.",
                                placeholder: "sk-…",
                                value: $oneprovider,
                                stored: Keychain.has(.oneproviderKey),
                                check: KeyCheck.oneprovider)
                    Divider()
                    KeyFieldRow(title: "E2B key: “keys” project",
                                detail: "From an E2B project called keys. Only this phone holds it, and your other keys are locked away with it.",
                                placeholder: "e2b_…",
                                value: $e2bKeys,
                                stored: Keychain.has(.e2bKeysProjectKey),
                                check: KeyCheck.e2b)
                    Divider()
                    KeyFieldRow(title: "E2B key: “sandboxes” project",
                                detail: "From a second E2B project called sandboxes, which holds no secrets. You can add this one later.",
                                placeholder: "e2b_…",
                                value: $e2bSandboxes,
                                stored: Keychain.has(.e2bSandboxesProjectKey),
                                check: KeyCheck.e2b)
                }
            }

            PrimaryButton(buttonTitle, enabled: canSave) {
                model.saveKeys(oneprovider: oneprovider, e2bKeys: e2bKeys, e2bSandboxes: e2bSandboxes)
                oneprovider = ""
                e2bKeys = ""
                e2bSandboxes = ""
                onSaved()
            }

            Footnote("Keys go into this phone's Keychain, saved so work can carry on while the phone is locked. They never go into a repository, a chat or a log.")
        }
    }

    private var canSave: Bool {
        let hasOneProvider = !oneprovider.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || Keychain.has(.oneproviderKey)
        let hasE2B = !e2bKeys.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || Keychain.has(.e2bKeysProjectKey)
        return hasOneProvider && hasE2B
    }
}

/// First launch, step 2.
struct KeysOnboardingView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if model.welcomeBack {
                        welcomeBackCard
                    } else {
                        Text("Two keys and you're in")
                            .font(.title3.bold())
                        Text("tekcor uses your own AI key and your own E2B account. Nobody else's balance is involved.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    KeysForm(buttonTitle: "Save and carry on")
                }
                .padding(20)
            }
            .themedScreen()
            .navigationTitle("Your keys")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var welcomeBackCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Welcome back", systemImage: "hand.wave.fill")
                .font(.headline)
                .foregroundStyle(appearance.onAccent)
            Text("Enter your OneProvider and E2B keys again")
                .font(.subheadline)
                .foregroundStyle(appearance.onAccent)
            Text("Everything else — your projects, chats and spending cap — comes back from your private tekcor-data.")
                .font(.footnote)
                .foregroundStyle(appearance.onAccent.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(appearance.mutedAccent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// The same keys screen, opened from Settings.
struct KeysScreen: View {
    var body: some View {
        ScrollView {
            KeysForm(buttonTitle: "Save keys")
                .padding(20)
        }
        .themedScreen()
        .navigationTitle("Your keys")
        .navigationBarTitleDisplayMode(.inline)
    }
}
