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
    private let profile = SigningProfile.load()

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Button("Sign out") { confirmSignOut = true }
                        .font(.system(size: 15, weight: .semibold)).foregroundStyle(.red)
                        .padding(.horizontal, 16).frame(minHeight: 40)
                        .glassEffect(.regular.interactive(), in: Capsule())
                        .disabled(model.user == nil)
                    Spacer()
                    GlassCircle(systemName: "xmark", label: "Close") { dismiss() }
                }
                VStack(spacing: 6) {
                    Text(String((model.user?.name ?? model.user?.login ?? "?").prefix(1)).uppercased())
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(appearance.onAccent)
                        .frame(width: 72, height: 72)
                        .background(Circle().fill(appearance.accentColor))
                    Text(model.user?.name ?? model.user?.login ?? "Not signed in").font(.system(size: 22, weight: .semibold))
                    Text(model.user.map { "@\($0.login) · projects live on your GitHub" } ?? "Sign in to keep projects in GitHub")
                        .font(.system(size: 14)).foregroundStyle(t.secondary)
                }
                .frame(maxWidth: .infinity).padding(.bottom, 8)

                TKCaps("Look")
                Button { showLook = true } label: {
                    TKRow {
                        HStack(spacing: 12) {
                            SettingsRow("Theme and colour", "paintpalette.fill", appearance.accentColor)
                            Spacer()
                            Text(appearance.theme.title).font(.system(size: 14)).foregroundStyle(t.secondary)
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
                    HStack {
                        Button("Refresh models") { Task { await model.buildComputer.loadModels(model) } }
                        Spacer()
                        if model.buildComputer.isReady {
                            Button("Pause") { Task { await model.buildComputer.pause() } }
                        }
                    }
                    .font(.system(size: 15, weight: .medium)).foregroundStyle(appearance.accentText)
                    .frame(minHeight: 36)
                }
                foot("tekcor starts on a mid-priced model. It pauses itself when you're not building.")

                SupabaseSection()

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
                        if perms.canAdministerRepos {
                            divider
                            Label("This sign-in can administer repositories, so tekcor never uses it for building.",
                                  systemImage: "exclamationmark.shield.fill")
                                .font(.system(size: 13)).foregroundStyle(.orange)
                        }
                        divider
                        DisclosureGroup("What it can do", isExpanded: $showPerms) {
                            ForEach(perms.summary, id: \.self) { Text($0).font(.footnote.monospaced()).frame(maxWidth: .infinity, alignment: .leading) }
                        }
                        .tint(t.text)
                    }
                }

                TKCaps("Signing")
                card {
                    if let p = profile {
                        line("Profile", p.name); divider
                        line("Team", p.teamName); divider
                        line("App ID", p.appID + (p.isWildcard ? " (wildcard)" : ""))
                        if let d = p.daysLeft() {
                            divider
                            line("Certificate ends", "in \(d) days")
                            if d <= 30 {
                                Label("Get a new certificate, then do the Welcome back steps.", systemImage: "calendar.badge.exclamationmark")
                                    .foregroundStyle(d <= 7 ? .red : .orange).font(.footnote)
                            }
                        }
                        divider
                        line("Push notifications", p.hasPush ? "Allowed" : "Not in this profile")
                    } else {
                        Text("No signing profile found. That's normal in the simulator; on your iPhone it shows the profile your signing app used.")
                            .font(.system(size: 14)).foregroundStyle(t.secondary)
                    }
                }

                TKCaps("Notifications, honestly")
                card {
                    Text("iOS decides how long the live banner lasts and when background check-ins happen, so “done” and “needs you” alerts can arrive late, especially in Low Power Mode.")
                    Text("Don't swipe tekcor away while it builds. That ends the banner and the check-ins until you open it again. Your build keeps going either way.")
                        .fontWeight(.semibold)
                }
                .font(.system(size: 14))

                TKCaps("If you lose your phone")
                card {
                    Text("1. On GitHub: Settings → Applications → Authorized GitHub Apps → revoke tekcor.")
                    Text("2. In OneProvider's cabinet: delete your key.")
                    Text("3. In E2B: replace both keys.")
                }
                .font(.system(size: 14))

                Text("tekcor \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"))")
                    .font(.system(size: 12)).foregroundStyle(t.tertiary)
                    .frame(maxWidth: .infinity).padding(.vertical, 18)
            }
            .padding(.horizontal, 16).padding(.top, 16)
        }
        .scrollIndicators(.hidden)
        .presentationDetents([.large])
        .presentationCornerRadius(40)
        .presentationBackground(t.sheet)
        .onAppear { capText = model.settings.monthlyCapUsd.map { String(format: "%.0f", $0) } ?? "" }
        .sheet(isPresented: $showLook) { LookSheet() }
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

    private var chevron: some View {
        Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(.tertiary)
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
        Text(s).font(.system(size: 12)).foregroundStyle(.secondary).padding(.horizontal, 6)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func line(_ k: String, _ v: String) -> some View {
        HStack { Text(k); Spacer(); Text(v).foregroundStyle(.secondary).lineLimit(1) }.font(.system(size: 15)).frame(minHeight: 32)
    }

    private func menuRow(_ title: String, _ current: String?, set: @escaping (String?) -> Void) -> some View {
        HStack {
            Text(title).font(.system(size: 15))
            Spacer()
            Menu {
                Button("Pick for me") { set(nil) }
                ForEach(modelChoices(current), id: \.self) { id in Button(id) { set(id) } }
            } label: {
                HStack(spacing: 4) {
                    Text(current ?? "Pick for me").lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down").font(.system(size: 11, weight: .semibold))
                }
                .font(.system(size: 14)).foregroundStyle(appearance.accentText)
            }
        }
        .frame(minHeight: 36)
    }

    private func keyRow(_ item: Keychain.Item) -> some View {
        HStack {
            Text(item.title).font(.system(size: 15))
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

/// A Settings-app style row: a small coloured tile with an SF Symbol, then the title.
struct SettingsRow: View {
    var title: String
    var icon: String
    var tint: Color
    init(_ title: String, _ icon: String, _ tint: Color) { self.title = title; self.icon = icon; self.tint = tint }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(tint.gradient, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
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
                        HStack { Text("Region"); Spacer(); Text(p.region ?? SupabaseAPI.region).foregroundStyle(.secondary) }.font(.system(size: 15))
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
                .font(.system(size: 12)).foregroundStyle(.secondary).padding(.horizontal, 6)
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
            Label(problem, systemImage: "exclamationmark.triangle.fill").font(.system(size: 13)).foregroundStyle(.orange)
                .fixedSize(horizontal: false, vertical: true)
        } else if let s = model.keepAliveStatus {
            if s.needsAttention {
                Label("The last \(s.failuresInARow) check-ins couldn't reach tekcor-apps. If it has paused, wake it.", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 13)).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            } else {
                HStack {
                    Text("Kept awake")
                    Spacer()
                    Text("checked in \(s.at.formatted(.relative(presentation: .named)))").foregroundStyle(.secondary)
                }
                .font(.system(size: 15))
            }
        } else {
            HStack { Text("Kept awake"); Spacer(); Text("first check-in within 6 hours").foregroundStyle(.secondary) }.font(.system(size: 15))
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
                    .font(.system(size: 12)).foregroundStyle(usage.level == .block ? .red : .orange)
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
            .font(.system(size: 14))
            FuelBar(fraction: Double(used) / Double(max(limit, 1)), tint: tint, height: 5)
        }
        .accessibilityElement(children: .combine)
    }
}
