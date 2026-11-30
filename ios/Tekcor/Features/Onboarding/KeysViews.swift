import SwiftUI
import TekcorCore

/// One key field with Paste and Check (Check reads the model list or E2B's list: it costs nothing).
struct KeyField: View {
    var title: String
    var placeholder: String
    var help: String
    @Binding var value: String
    var stored: Bool
    var check: (String) async throws -> String

    @State private var result: String?
    @State private var ok = false
    @State private var checking = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                if stored && value.isEmpty {
                    Label("Saved", systemImage: "lock.fill").font(.caption.weight(.semibold)).foregroundStyle(.green)
                }
            }
            Text(help).font(.footnote).foregroundStyle(.secondary)
            HStack {
                SecureField(stored ? "Saved in Keychain. Paste to replace." : placeholder, text: $value)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .frame(minHeight: 44)
                Button("Paste") { value = (UIPasteboard.general.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
                    .buttonStyle(.bordered)
            }
            .padding(.horizontal, 12)
            .background(Color(uiColor: .tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12))
            HStack {
                Button {
                    Task {
                        checking = true
                        defer { checking = false }
                        do { result = try await check(value); ok = true }
                        catch { result = (error as? FriendlyError)?.message ?? "That didn't work."; ok = false }
                    }
                } label: { checking ? AnyView(ProgressView()) : AnyView(Text("Check this key")) }
                    .disabled(value.isEmpty || checking)
                    .font(.subheadline.weight(.semibold))
                if let result {
                    Label(result, systemImage: ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.footnote).foregroundStyle(ok ? .green : .orange)
                }
            }
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}

struct KeysForm: View {
    @Environment(AppModel.self) private var model
    @State private var oneprovider = ""
    @State private var e2bKeys = ""
    @State private var e2bSandboxes = ""
    var buttonTitle: String
    var onSaved: () -> Void = {}

    var body: some View {
        VStack(spacing: 14) {
            KeyField(title: "OneProvider key", placeholder: "sk-…",
                     help: "Your AI key. tekcor reads the model list to check it, which costs nothing.",
                     value: $oneprovider, stored: Keychain.has(.oneproviderKey)) { key in
                let models = try await ModelCatalog(baseURL: "https://api.oneprovider.dev/v1", key: key).fetch()
                return "Works: \(models.count) models"
            }
            KeyField(title: "E2B key: keys project", placeholder: "e2b_…",
                     help: "From an E2B project called “keys”. Only this phone holds it. tekcor uses it to lock your other keys away as E2B Secrets and to start your build computer.",
                     value: $e2bKeys, stored: Keychain.has(.e2bKeysProjectKey)) { key in
                try await E2BAPI(apiKey: key).check()
                return "Works"
            }
            KeyField(title: "E2B key: sandboxes project (optional now)", placeholder: "e2b_…",
                     help: "From a second E2B project called “sandboxes” that holds no secrets. Your build computer uses it to start previews. You can add it later in Settings.",
                     value: $e2bSandboxes, stored: Keychain.has(.e2bSandboxesProjectKey)) { key in
                try await E2BAPI(apiKey: key).check()
                return "Works"
            }
            Button(buttonTitle) {
                model.saveKeys(oneprovider: oneprovider, e2bKeys: e2bKeys, e2bSandboxes: e2bSandboxes)
                oneprovider = ""; e2bKeys = ""; e2bSandboxes = ""
                onSaved()
            }
            .buttonStyle(AccentButtonStyle(enabled: canSave))
            .disabled(!canSave)
        }
    }

    private var canSave: Bool {
        (!oneprovider.isEmpty || Keychain.has(.oneproviderKey)) && (!e2bKeys.isEmpty || Keychain.has(.e2bKeysProjectKey))
    }
}

/// First launch, step 2.
struct KeysOnboardingView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if model.welcomeBack {
                        Label("Welcome back: enter your OneProvider and E2B keys again", systemImage: "hand.wave.fill")
                            .font(.headline)
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.accentColor.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
                        Text("Everything else (your projects, roadmaps, chats and spending cap) comes back from your private tekcor-data.")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else {
                        Text("Your keys go into this phone's Keychain. They never go into any repository, chat or log.")
                            .foregroundStyle(.secondary)
                    }
                    KeysForm(buttonTitle: "Save keys")
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Your keys")
        }
    }
}

/// First launch, step 3: the monthly cap has no default (rule 7).
struct CapOnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("No AI runs until you set this. You can change it any time in Settings.")
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("$").font(.system(size: 44, weight: .bold, design: .rounded)).foregroundStyle(.secondary)
                    TextField("50", text: $text)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .focused($focused)
                        .accessibilityIdentifier("capField")
                    Text("a month").font(.title3).foregroundStyle(.secondary)
                }
                .padding(20)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                Text("A good start is $50. The builder starts on a mid-priced model; a top model is something you choose per job.")
                    .font(.footnote).foregroundStyle(.secondary)
                Spacer()
                Button("Set my cap") {
                    guard let v = value else { return }
                    Task { await model.updateSettings("tekcor: monthly cap") { $0.monthlyCapUsd = v } }
                }
                .buttonStyle(AccentButtonStyle(enabled: value != nil))
                .disabled(value == nil)
            }
            .padding(20)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Monthly spending cap")
        }
    }

    private var value: Double? {
        guard let v = Double(text.replacingOccurrences(of: ",", with: ".")), v > 0, v < 100_000 else { return nil }
        return v
    }
}

/// First launch, step 4: hard limits at the source, tap by tap (rule 55).
struct SourceLimitsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Set two limits with the companies themselves. Then even a bug in tekcor can't spend more.")
                        .font(.subheadline)
                }
                Section("1. OneProvider key limit") {
                    step(1, "Open OneProvider's cabinet and go to your API keys.")
                    step(2, "Tap your key, then set its spend limit.")
                    step(3, "This limit is for the key's whole life, not each month. tekcor's own monthly cap is the real monthly control, so set this a bit above a few months of your cap.")
                    Button("Open OneProvider") { openURL(URL(string: "https://oneprovider.dev")!) }
                }
                Section("2. E2B spending limit") {
                    step(1, "Open the E2B dashboard and go to Billing (or Usage).")
                    step(2, "Set a spending limit a little above what you expect tekcor to use, so tekcor's own stop always fires first.")
                    step(3, "If E2B ever stops because of it, tekcor tells you and your build carries on once E2B works again.")
                    Button("Open E2B") { openURL(URL(string: "https://e2b.dev/dashboard")!) }
                }
                Section {
                    Button("I've set both limits") {
                        Task { await model.updateSettings("tekcor: source limits set") { $0.sourceLimitsConfirmed = true } }
                    }
                    .fontWeight(.semibold)
                }
            }
            .navigationTitle("Hard limits")
        }
    }

    private func step(_ n: Int, _ s: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(n)").font(.footnote.bold()).frame(width: 22, height: 22).background(Color.accentColor.opacity(0.18), in: Circle())
            Text(s).font(.subheadline)
        }
    }
}
