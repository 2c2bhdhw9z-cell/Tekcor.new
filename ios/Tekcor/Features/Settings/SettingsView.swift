import SwiftUI

/// Settings: account, keys, spending, appearance, and what this build actually allows.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.dismiss) private var dismiss

    @State private var showColourPicker = false
    @State private var showCapEditor = false
    @State private var confirmingSignOut = false

    var body: some View {
        NavigationStack {
            List {
                accountSection
                spendingSection
                appearanceSection
                buildSection
                safetySection
            }
            .themedScreen()
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .font(.body.weight(.semibold))
                }
            }
            .sheet(isPresented: $showColourPicker) {
                AccentPickerSheet { colour in
                    model.setAccent(colour)
                }
            }
            .sheet(isPresented: $showCapEditor) {
                CapEditorSheet(startingValue: model.settings.monthlyCapUSD) { amount in
                    Task { await model.updateSettings { $0.monthlyCapUSD = amount } }
                }
            }
            .confirmationDialog("Sign out of GitHub?", isPresented: $confirmingSignOut, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) { model.signOut() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your projects stay in your GitHub account, and your keys stay on this phone.")
            }
            .onAppear(perform: openColourIfAsked)
        }
    }

    // MARK: Account

    private var accountSection: some View {
        Section("Account") {
            HStack(spacing: 12) {
                ProjectBadge(initial)
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.user?.login ?? "Not signed in")
                        .font(.body.weight(.medium))
                    Text("GitHub")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(minHeight: 48)

            if let owner = model.user?.login {
                LabeledContent("Your data", value: "\(owner)/\(TekcorData.repoName)")
            }

            NavigationLink {
                KeysScreen()
            } label: {
                HStack {
                    Text("Keys")
                    Spacer()
                    Text(keysSummary)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Button("Sign out") { confirmingSignOut = true }
                .foregroundStyle(.red)
                .frame(minHeight: 44)
        }
    }

    private var initial: String {
        String((model.user?.login ?? "?").prefix(1)).uppercased()
    }

    private var keysSummary: String {
        let saved = [Keychain.has(.oneproviderKey), Keychain.has(.e2bKeysProjectKey)]
            .filter { $0 }.count
        return "\(saved) of 2 saved"
    }

    // MARK: Spending

    private var spendingSection: some View {
        Section("Spending") {
            FuelGauge(spent: model.spentThisMonth, cap: model.settings.monthlyCapUSD)
                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))

            Button {
                showCapEditor = true
            } label: {
                HStack {
                    Text("Monthly cap")
                        .foregroundStyle(appearance.palette.text)
                    Spacer()
                    Text(model.settings.monthlyCapUSD.map { Format.money($0) } ?? "Not set")
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)

            LabeledContent("Used this month", value: Format.money(model.spentThisMonth))

            NavigationLink {
                SourceLimitsView()
            } label: {
                HStack {
                    Text("Hard limits at the source")
                    Spacer()
                    Text(model.settings.sourceLimitsConfirmed ? "Set" : "Not set")
                        .font(.footnote)
                        .foregroundStyle(model.settings.sourceLimitsConfirmed ? Color.secondary : Color.orange)
                }
            }
        }
    }

    // MARK: Appearance

    private var appearanceSection: some View {
        Section {
            ForEach(ThemeChoice.allCases) { theme in
                Button {
                    Task { await model.setTheme(theme) }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(theme.title)
                                .foregroundStyle(appearance.palette.text)
                            Text(theme.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if model.settings.theme == theme {
                            Image(systemName: "checkmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(appearance.accentColor)
                        }
                    }
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }

            Button {
                showColourPicker = true
            } label: {
                HStack {
                    Text("Colour")
                        .foregroundStyle(appearance.palette.text)
                    Spacer()
                    Circle()
                        .fill(appearance.accentColor)
                        .frame(width: 24, height: 24)
                        .overlay { Circle().strokeBorder(Color.black.opacity(0.10)) }
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
        } header: {
            Text("Appearance")
        } footer: {
            Text("Theme and colour are separate choices. The colour changes everywhere at once.")
        }
    }

    // MARK: This build

    private var buildSection: some View {
        Section("This build") {
            LabeledContent("Version", value: appVersion)
            LabeledContent("Bundle ID", value: Bundle.main.bundleIdentifier ?? "unknown")
            LabeledContent("Background tasks", value: backgroundIdentifiers.isEmpty
                           ? "none listed"
                           : backgroundIdentifiers.joined(separator: ", "))
            signingRow
            permissionsRow
        }
    }

    private var appVersion: String {
        let short = (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0"
        let build = (Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "1"
        return "\(short) (\(build))"
    }

    private var backgroundIdentifiers: [String] {
        (Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String]) ?? []
    }

    @ViewBuilder
    private var signingRow: some View {
        if let profile = model.profile {
            NavigationLink {
                EntitlementsScreen(profile: profile)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Signing certificate")
                        .foregroundStyle(appearance.palette.text)
                    Text(profile.appIdentifier)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let expires = profile.expires, let days = profile.daysLeft {
                        Text(days < 30
                             ? "Ends \(Format.day(expires)), in \(days) days"
                             : "Ends \(Format.day(expires))")
                            .font(.caption)
                            .foregroundStyle(days < 30 ? Color.orange : Color.secondary)
                    }
                    Text("Push: \(profile.apsEnvironment ?? "not allowed by this certificate")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(minHeight: 44)
            }
        } else {
            VStack(alignment: .leading, spacing: 3) {
                Text("Signing certificate")
                    .foregroundStyle(appearance.palette.text)
                Text("This is the unsigned build from GitHub. Sign it in your signing app, and your certificate's own details and entitlements appear here.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(minHeight: 44)
        }
    }

    @ViewBuilder
    private var permissionsRow: some View {
        if model.permissionsKnown {
            NavigationLink {
                PermissionsScreen(permissions: model.permissions)
            } label: {
                HStack {
                    Text("GitHub permissions")
                    Spacer()
                    Text(model.permissions.canAdministerRepos ? "can make projects" : "narrow")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 3) {
                Text("GitHub permissions")
                    .foregroundStyle(appearance.palette.text)
                Text("tekcor couldn't read what this sign-in is allowed to do.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Safety

    private var safetySection: some View {
        Section("If you lose your phone") {
            Text("Remove tekcor's GitHub App in GitHub's settings, delete your OneProvider key in its cabinet, then make a new E2B key. Your projects stay in your GitHub account.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func openColourIfAsked() {
        guard model.demo, LaunchOptions.screen == "colour" else { return }
        showColourPicker = true
    }
}

/// Everything the owner's certificate allows, in plain words (rule 49).
struct EntitlementsScreen: View {
    let profile: SigningProfile

    var body: some View {
        List {
            Section("App ID") {
                Text(profile.appIdentifier)
                    .font(.footnote.monospaced())
            }
            Section("Team") {
                Text(profile.teamID)
                    .font(.footnote.monospaced())
            }
            if let expires = profile.expires {
                Section("Ends") {
                    Text("\(Format.day(expires))\(profile.daysLeft.map { " (\($0) days)" } ?? "")")
                        .font(.footnote)
                }
            }
            Section("Entitlements") {
                if profile.entitlements.isEmpty {
                    Text("This certificate allows nothing beyond the app itself.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                ForEach(profile.entitlements) { entitlement in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entitlement.name)
                            .font(.caption.weight(.semibold))
                        Text(entitlement.value)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .themedScreen()
        .navigationTitle("What this certificate allows")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// What the signed-in GitHub App may do (rule 50).
struct PermissionsScreen: View {
    let permissions: GitHubPermissions

    var body: some View {
        List {
            Section {
                ForEach(permissions.ordered) { row in
                    LabeledContent(row.name.capitalized, value: row.level)
                }
            } footer: {
                Text(permissions.canAdministerRepos
                     ? "This sign-in can make and archive repositories, which is what lets tekcor create your projects. The build computer gets a much narrower sign-in at build step 2."
                     : "tekcor needs Administration to make a project's repository. If making a project fails, add that permission to the GitHub App.")
            }
        }
        .themedScreen()
        .navigationTitle("GitHub permissions")
        .navigationBarTitleDisplayMode(.inline)
    }
}
