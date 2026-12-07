import SwiftUI
import TekcorCore

/// Settings: a glass sheet opened from "…" on Home. Account first, then look, money, build computer, keys.
struct SettingsSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @State private var showLook = LaunchOptions.screen == "settings-accent"
    @State private var showKeys = false
    @State private var capText = ""
    @State private var confirmSignOut = false
    @State private var showPerms = false
    @State private var showConnections = LaunchOptions.screen == "settings-connections"
    @State private var showWipe = LaunchOptions.screen == "settings-delete-all"

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        NavigationStack {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                VStack(spacing: 6) {
                    Text(String((model.user?.name ?? model.user?.login ?? "?").prefix(1)).uppercased())
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(appearance.onAccent)
                        .frame(width: 72, height: 72)
                        .background(Circle().fill(appearance.accentColor))
                    Text(model.user?.name ?? model.user?.login ?? "Not signed in").tkFont(22, weight: .semibold)
                    Text(model.user.map { "@\($0.login) · projects live on your GitHub" } ?? "Sign in to keep projects in GitHub")
                        .tkFont(14).foregroundStyle(t.secondary)
                }
                .frame(maxWidth: .infinity).padding(.bottom, 8)

                TKCaps("Look")
                Button { showLook = true } label: {
                    TKRow {
                        HStack(spacing: 12) {
                            SettingsRow("Theme and colour", "paintpalette.fill", appearance.accentColor)
                            Spacer()
                            Text(appearance.theme.title).tkFont(14).foregroundStyle(t.secondary)
                            Circle().fill(appearance.accentColor).frame(width: 22, height: 22)
                            chevron
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("colourRow")

                TKCaps("Fuel")
                card {
                    HStack {
                        SettingsRow("Monthly cap", "fuelpump.fill", .green)
                        Spacer()
                        Text("$").foregroundStyle(t.secondary)
                        TextField("50", text: $capText)
                            .keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                            .onSubmit(saveCap)
                    }
                    divider
                    HStack {
                        SettingsRow("Spent this month", "dollarsign.circle.fill", .orange)
                        Spacer()
                        Text(String(format: "$%.2f", model.spentThisMonth)).foregroundStyle(t.secondary).monospacedDigit()
                    }
                    if let cap = Double(capText), cap != model.settings.monthlyCapUsd, cap > 0 {
                        divider
                        Button("Save new cap", action: saveCap).buttonStyle(AccentPillStyle(height: 40))
                    }
                }
                foot("tekcor warns at 80% and stops all AI at 100%. Month runs in \(model.settings.timeZone).")

                E2BCreditCard()

                TKCaps("AI")
                BuildComputerCard(alwaysShow: true)
                card {
                    menuRow("Builder model", model.settings.builderModel) { v in
                        Task { await model.updateSettings("tekcor: builder model") { $0.builderModel = v } }
                    }
                    divider
                    menuRow("Cheap helper", model.settings.cheapModel) { v in
                        Task { await model.updateSettings("tekcor: cheap model") { $0.cheapModel = v } }
                    }
                    divider
                    menuRow("Planning model", model.settings.planningModel, none: "Same as builder") { v in
                        Task { await model.updateSettings("tekcor: planning model") { $0.planningModel = v } }
                    }
                    divider
                    menuRow("Picture model", model.settings.pictureModel, none: "gpt-image-2", choices: model.pictureModels) { v in
                        Task { await model.updateSettings("tekcor: picture model") { $0.pictureModel = v } }
                    }
                    divider
                    NavigationLink { ConnectionsView() } label: {
                        HStack {
                            Text("Backup AI").tkFont(15)
                            Spacer()
                            Text(model.backupTitle).tkFont(14).foregroundStyle(t.secondary).lineLimit(1)
                            chevron
                        }
                        .frame(minHeight: 36)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("connectionsRow")
                    divider
                    HStack {
                        Button("Refresh models") { Task { await model.buildComputer.loadModels(model) } }
                        Spacer()
                        if model.buildComputer.isReady {
                            Button("Pause") { Task { await model.buildComputer.pause() } }
                        }
                    }
                    .tkFont(15, weight: .medium).foregroundStyle(appearance.accentText)
                    .frame(minHeight: 36)
                }
                foot("tekcor starts on a mid-priced model. Plans and roadmaps use the planning model. It pauses itself when you're not building.")

                SupabaseSection()

                let grants = model.integrations.items.flatMap { item in
                    item.allowed.filter { $0.until > Date() }.map { (item, $0) }
                }
                TKCaps("Allowed tools")
                if grants.isEmpty {
                    Text("When you allow a tool for 24 hours, it shows up here so you can take that back.")
                        .tkFont(13).foregroundStyle(t.secondary).padding(.horizontal, 4)
                } else {
                    card {
                        ForEach(Array(grants.enumerated()), id: \.offset) { i, pair in
                            let (item, a) = pair
                            HStack(alignment: .top, spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(item.name) · \(a.tool)").tkFont(15, weight: .medium)
                                    Text("\(projectName(a.project)) · until \(until(a.until))")
                                        .tkFont(12).foregroundStyle(t.secondary)
                                }
                                Spacer()
                                Button("Revoke") { model.revokeAllowance(integrationId: item.id, tool: a.tool, project: a.project) }
                                    .tkFont(15, weight: .semibold).foregroundStyle(.red)
                            }
                            .padding(.horizontal, 18).padding(.vertical, 12)
                            if i < grants.count - 1 { divider }
                        }
                    }
                }

                TKCaps("Keys")
                card {
                    keyRow(.oneproviderKey); divider
                    keyRow(.e2bKeysProjectKey); divider
                    keyRow(.e2bSandboxesProjectKey); divider
                    Button { showKeys = true } label: { Label("Change keys", systemImage: "key.fill") }
                        .foregroundStyle(appearance.accentText).frame(minHeight: 36)
                }

                TKCaps("GitHub")
                card {
                    line("Account", model.user?.login ?? "Not signed in"); divider
                    line("Sign-in", model.token?.kind == "pat" ? "Pasted token" : "GitHub App")
                    if let perms = model.tokenPermissions {
                        // Only a pasted token is refused for building; the GitHub App sign-in is fine as it is.
                        if model.token?.kind == "pat", perms.canAdministerRepos {
                            divider
                            Label("This pasted token can administer repositories, so tekcor never uses it for building.",
                                  systemImage: "exclamationmark.shield.fill")
                                .tkFont(13).foregroundStyle(Color.orange)
                        }
                        divider
                        DisclosureGroup("What it can do", isExpanded: $showPerms) {
                            ForEach(perms.summary, id: \.self) { Text($0).font(.footnote.monospaced()).frame(maxWidth: .infinity, alignment: .leading) }
                        }
                        .tint(t.text)
                    }
                }

                TKCaps("Backup")
                card {
                    HStack {
                        SettingsRow("Weekly backup", "externaldrive.fill", .blue)
                        Spacer()
                        if let at = model.lastWeeklyBackup {
                            Text(at.formatted(date: .abbreviated, time: .omitted)).tkFont(14).foregroundStyle(t.secondary)
                        } else {
                            Text("None yet").tkFont(14).foregroundStyle(t.secondary)
                        }
                    }
                    divider
                    Button("Back up now") {
                        Task { _ = try? await model.makeWeeklyBackup() }
                    }
                    .tkFont(15, weight: .medium).foregroundStyle(appearance.accentText).frame(minHeight: 36)
                }
                foot("Once a week tekcor saves an encrypted copy of your projects and Canvas list to Files or iCloud Drive, off the build computer.")

                Button(role: .destructive) { showWipe = true } label: {
                    Text("Delete all my data").tkFont(15, weight: .semibold).foregroundStyle(.red)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .accessibilityIdentifier("deleteAll")
                .padding(.top, 14)

                Text("tekcor \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"))")
                    .tkFont(12).foregroundStyle(t.tertiary)
                    .frame(maxWidth: .infinity).padding(.vertical, 18)
            }
            .padding(.horizontal, 16).padding(.top, 4)
        }
        .scrollIndicators(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .navigationDestination(isPresented: $showConnections) { ConnectionsView() }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Sign out") { confirmSignOut = true }
                    .tkFont(15, weight: .semibold).foregroundStyle(.red)
                    .disabled(model.user == nil)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { dismiss() } label: { Image(systemName: "xmark") }.accessibilityLabel("Close")
            }
        }
        }
        .presentationDetents([.large])
        .presentationCornerRadius(40)
        .presentationBackground(t.sheet)
        .onAppear { capText = model.settings.monthlyCapUsd.map { String(format: "%.0f", $0) } ?? "" }
        .sheet(isPresented: $showLook) { LookSheet() }
        .sheet(isPresented: $showWipe) { DeleteAllSheet() }
        .sheet(isPresented: $showKeys) {
            NavigationStack {
                ScrollView { KeysForm(buttonTitle: "Save keys") { showKeys = false }.padding(20) }
                    .background(GlowBackground())
                    .navigationTitle("Keys")
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { showKeys = false } } }
            }
        }
        .confirmationDialog("Sign out of GitHub on this phone?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) { dismiss(); model.signOut() }
        } message: {
            Text("Your projects stay in your GitHub account. Your AI and E2B keys stay in the Keychain.")
        }
    }

    private func projectName(_ slug: String) -> String {
        model.projects.projects.first { $0.slug == slug }?.name ?? slug
    }
    private func until(_ d: Date) -> String {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short
        return f.string(from: d)
    }

    private var chevron: some View {
        Image(systemName: "chevron.right").tkFont(12, weight: .semibold).foregroundStyle(.tertiary)
    }
    private var divider: some View { Rectangle().fill(Color.primary.opacity(0.07)).frame(height: 1) }

    private func card<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        let t = TK(scheme: scheme, appearance: appearance)
        return VStack(alignment: .leading, spacing: 10) { c() }
            .padding(.horizontal, 18).padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(t.raised))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(t.hairline))
    }

    private func foot(_ s: String) -> some View {
        Text(s).tkFont(12).foregroundStyle(.secondary).padding(.horizontal, 6)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func line(_ k: String, _ v: String) -> some View {
        HStack { Text(k); Spacer(); Text(v).foregroundStyle(.secondary).lineLimit(1) }.tkFont(15).frame(minHeight: 32)
    }

    private func menuRow(_ title: String, _ current: String?, none: String = "Pick for me", choices: [String]? = nil,
                         set: @escaping (String?) -> Void) -> some View {
        HStack {
            Text(title).tkFont(15)
            Spacer()
            Menu {
                Button(none) { set(nil) }
                ForEach(withCurrent(choices, current), id: \.self) { id in Button(id) { set(id) } }
            } label: {
                HStack(spacing: 4) {
                    Text(current ?? none).lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down").tkFont(11, weight: .semibold)
                }
                .tkFont(14).foregroundStyle(appearance.accentText)
            }
        }
        .frame(minHeight: 36)
    }

    private func keyRow(_ item: Keychain.Item) -> some View {
        HStack {
            Text(item.title).tkFont(15)
            Spacer()
            if item == .oneproviderKey, let b = model.keyBalance, let w = b.warning() {
                Text(b.expiresAt.map { $0 <= Date() ? "Run out" : "Runs out \($0.formatted(date: .abbreviated, time: .omitted))" } ?? "Paused")
                    .font(.footnote).foregroundStyle(.orange).accessibilityHint(w)
            } else if item == .oneproviderKey, let e = model.keyBalance?.expiresAt {
                Label("Saved · until \(e.formatted(date: .abbreviated, time: .omitted))", systemImage: "lock.fill").font(.footnote).foregroundStyle(.green)
            } else if model.demo || Keychain.has(item) {
                Label("Saved", systemImage: "lock.fill").font(.footnote).foregroundStyle(.green)
            } else {
                Text("Not set").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .frame(minHeight: 32)
    }

    private func withCurrent(_ choices: [String]?, _ current: String?) -> [String] {
        guard var ids = choices else { return modelChoices(current) }
        if let current, !ids.contains(current) { ids.insert(current, at: 0) }
        return ids
    }

    private func modelChoices(_ current: String?) -> [String] {
        var ids = model.buildComputer.models.map(\.id)
        if let current, !ids.contains(current) { ids.insert(current, at: 0) }
        return ids
    }

    private func saveCap() {
        guard let v = Double(capText.replacingOccurrences(of: ",", with: ".")), v > 0 else { return }
        Task { await model.updateSettings("tekcor: monthly cap") { $0.monthlyCapUsd = v } }
    }
}

/// A row: a plain monochrome SF Symbol, then the title (no coloured tiles; the tint argument is ignored).
struct SettingsRow: View {
    var title: String
    var icon: String
    init(_ title: String, _ icon: String, _ tint: Color = .primary) { self.title = title; self.icon = icon }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon.replacingOccurrences(of: ".fill", with: ""))
                .font(.system(size: 17, weight: .regular)).foregroundStyle(.secondary)
                .frame(width: 30, height: 30)
            Text(title)
        }
    }
}

/// Step 6: one shared Supabase project ("tekcor-apps") gives apps logins and saved data.
/// The token stays on this phone; tekcor applies each app's database changes itself.
struct SupabaseSection: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.openURL) private var openURL
    @State private var token = ""
    @State private var working = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TKCaps("Apps that remember things")
            TKRow {
                VStack(alignment: .leading, spacing: 12) {
                    if let p = model.supabaseProject {
                        HStack {
                            SettingsRow("tekcor-apps", "cylinder.split.1x2.fill", .green)
                            Spacer()
                            Text(p.status?.replacingOccurrences(of: "_", with: " ").capitalized ?? "Ready").font(.footnote).foregroundStyle(.secondary)
                        }
                        HStack { Text("Region"); Spacer(); Text(p.region ?? SupabaseAPI.region).foregroundStyle(.secondary) }.tkFont(15)
                        if p.status?.contains("PAUSED") == true || p.status == "INACTIVE" {
                            Button {
                                working = true
                                Task { await model.wakeSupabase(); working = false }
                            } label: { Label(working ? "Waking…" : "Wake tekcor-apps", systemImage: "sunrise.fill") }
                            .foregroundStyle(appearance.accentText).disabled(working)
                        }
                        KeepAliveLine()
                        if let u = model.supabaseUsage { SupabaseMeter(usage: u) }
                    } else if model.demo || Keychain.has(.supabaseToken) {
                        HStack {
                            SettingsRow("Supabase", "cylinder.split.1x2.fill", .green)
                            Spacer()
                            Label("Connected", systemImage: "lock.fill").font(.footnote).foregroundStyle(.green)
                        }
                        Button {
                            working = true
                            Task { await model.createSupabaseProject(); working = false }
                        } label: { Label(working ? "Making tekcor-apps…" : "Make the shared tekcor-apps project", systemImage: "plus.circle.fill") }
                        .foregroundStyle(appearance.accentText)
                        .disabled(working || model.demo)
                    } else {
                        SecureField("Supabase access token (sbp_…)", text: $token)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                        HStack {
                            Button("Paste") { token = UIPasteboard.general.string ?? "" }
                            Spacer()
                            Button("Connect") {
                                working = true
                                Task { await model.connectSupabase(token: token); token = ""; working = false }
                            }
                            .fontWeight(.semibold)
                            .disabled(token.count < 20 || working)
                        }
                        .foregroundStyle(appearance.accentText)
                        Button { openURL(URL(string: "https://supabase.com/dashboard/account/tokens")!) } label: {
                            Label("Get a token from Supabase", systemImage: "arrow.up.right.square")
                        }
                        .foregroundStyle(appearance.accentText)
                    }
                }
                .padding(.vertical, 4)
            }
            Text("Optional. Logins and saved data for the apps you build, all in one free Supabase project. Each app gets its own private space.")
                .tkFont(12).foregroundStyle(.secondary).padding(.horizontal, 6)
                .fixedSize(horizontal: false, vertical: true)
        }
        .task {
            if model.supabaseProject == nil, Keychain.has(.supabaseToken) { await model.findSupabase() }
            else if model.supabaseProject != nil { await model.loadSupabaseHealth() }
        }
    }
}

/// When tekcor-apps last checked in (the 6-hourly job that stops it pausing).
struct KeepAliveLine: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        if let problem = model.keepAliveProblem {
            Label(problem, systemImage: "exclamationmark.triangle.fill").tkFont(13).foregroundStyle(.orange)
                .fixedSize(horizontal: false, vertical: true)
        } else if let s = model.keepAliveStatus {
            if s.needsAttention {
                Label("The last \(s.failuresInARow) check-ins couldn't reach tekcor-apps. If it has paused, wake it.", systemImage: "exclamationmark.triangle.fill")
                    .tkFont(13).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            } else {
                HStack {
                    Text("Kept awake")
                    Spacer()
                    Text("checked in \(s.at.formatted(.relative(presentation: .named)))").foregroundStyle(.secondary)
                }
                .tkFont(15)
            }
        } else {
            HStack { Text("Kept awake"); Spacer(); Text("first check-in within 6 hours").foregroundStyle(.secondary) }.tkFont(15)
        }
    }
}

/// tekcor-apps' free-plan room: database (warns at 70%, new database changes wait at 90%) and files.
struct SupabaseMeter: View {
    let usage: SupabaseUsage
    @Environment(Appearance.self) private var appearance

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            bar("Database", usage.databaseBytes, KeepAlive.databaseLimit,
                tint: usage.level == .block ? .red : usage.level == .warn ? .orange : appearance.accentColor)
            bar("Files", usage.fileBytes, KeepAlive.storageLimit, tint: appearance.accentColor)
            if usage.level != .fine {
                Text(usage.level == .block ? "Over 90% full: new database changes wait until there's room." : "Over 70% full. The free plan holds 500 MB.")
                    .tkFont(12).foregroundStyle(usage.level == .block ? .red : .orange)
            }
        }
    }

    private func bar(_ name: String, _ used: Int64, _ limit: Int64, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(name)
                Spacer()
                Text("\(ByteCountFormatter.string(fromByteCount: used, countStyle: .decimal)) of \(ByteCountFormatter.string(fromByteCount: limit, countStyle: .decimal))")
                    .foregroundStyle(.secondary)
            }
            .tkFont(14)
            FuelBar(fraction: Double(used) / Double(max(limit, 1)), tint: tint, height: 5)
        }
        .accessibilityElement(children: .combine)
    }
}
