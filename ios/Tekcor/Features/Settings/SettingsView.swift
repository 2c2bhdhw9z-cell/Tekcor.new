import SwiftUI
import TekcorCore

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @State private var showAccent = LaunchOptions.screen == "settings-accent"
    @State private var showKeys = false
    @State private var capText = ""
    @State private var confirmSignOut = false
    private let profile = SigningProfile.load()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        Text(String((model.user?.login ?? "?").prefix(1)).uppercased())
                            .font(.system(.title2, design: .rounded, weight: .bold))
                            .foregroundStyle(appearance.onAccent)
                            .frame(width: 56, height: 56)
                            .background(appearance.accentGradient, in: Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(model.user?.name ?? model.user?.login ?? "Not signed in").font(.headline)
                            Text(model.user.map { "@\($0.login) · your projects live on GitHub" } ?? "Sign in to keep projects in GitHub")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }
                Section {
                    Picker(selection: Binding(get: { appearance.theme }, set: { model.setTheme($0) })) {
                        ForEach(ThemeChoice.allCases, id: \.self) { Text($0.title).tag($0) }
                    } label: { SettingsRow("Theme", "circle.lefthalf.filled", .indigo) }
                    Button { showAccent = true } label: {
                        HStack {
                            SettingsRow("Colour", "paintpalette.fill", .pink).foregroundStyle(.primary)
                            Spacer()
                            Circle().fill(appearance.accentGradient).frame(width: 26, height: 26)
                                .overlay(Circle().strokeBorder(.white.opacity(0.3)))
                            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                        }
                        .frame(minHeight: 36)
                    }
                    .accessibilityIdentifier("colourRow")
                } header: { header("Appearance", "paintbrush.fill") }

                Section {
                    HStack {
                        SettingsRow("Monthly cap", "gauge.with.dots.needle.67percent", .green)
                        Spacer()
                        Text("$").foregroundStyle(.secondary)
                        TextField("50", text: $capText)
                            .keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90)
                            .onSubmit(saveCap)
                    }
                    HStack {
                        SettingsRow("Spent this month", "dollarsign.circle.fill", .orange)
                        Spacer()
                        Text(String(format: "$%.2f", model.spentThisMonth)).foregroundStyle(.secondary)
                    }
                    if let cap = Double(capText), cap != model.settings.monthlyCapUsd, cap > 0 {
                        Button("Save new cap", action: saveCap).fontWeight(.semibold)
                    }
                } header: { header("Spending", "creditcard.fill") } footer: {
                    Text("tekcor warns at 80% and stops all AI at 100%. Month runs in \(model.settings.timeZone).")
                }

                Section {
                    BuildComputerCard()
                    if model.buildComputer.isReady {
                        Button("Pause build computer") { Task { await model.buildComputer.pause() } }
                    }
                    Picker("Builder model", selection: Binding(
                        get: { model.settings.builderModel ?? "" },
                        set: { v in Task { await model.updateSettings("tekcor: builder model") { $0.builderModel = v.isEmpty ? nil : v } } })) {
                        Text("Pick for me").tag("")
                        ForEach(modelChoices(model.settings.builderModel), id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Cheap helper model", selection: Binding(
                        get: { model.settings.cheapModel ?? "" },
                        set: { v in Task { await model.updateSettings("tekcor: cheap model") { $0.cheapModel = v.isEmpty ? nil : v } } })) {
                        Text("Pick for me").tag("")
                        ForEach(modelChoices(model.settings.cheapModel), id: \.self) { Text($0).tag($0) }
                    }
                    Button("Refresh model list") { Task { await model.buildComputer.loadModels(model) } }
                } header: { header("Build computer & AI", "cpu.fill") } footer: {
                    Text("The builder starts on a mid-priced model; pick a top model here when you want it. Your build computer pauses itself when idle.")
                }

                SupabaseSection()

                Section {
                    keyRow(.oneproviderKey)
                    keyRow(.e2bKeysProjectKey)
                    keyRow(.e2bSandboxesProjectKey)
                    Button { showKeys = true } label: { Label("Change keys", systemImage: "key.fill") }
                } header: { header("Keys", "key.horizontal.fill") }

                Section {
                    LabeledContent("Account", value: model.user?.login ?? "Not signed in")
                    LabeledContent("Sign-in", value: model.token?.kind == "pat" ? "Pasted token" : "GitHub App")
                    if let perms = model.tokenPermissions {
                        if perms.canAdministerRepos {
                            Label("This sign-in can administer repositories, so tekcor will never hand it to your build computer.",
                                  systemImage: "exclamationmark.shield.fill")
                                .font(.footnote).foregroundStyle(.orange)
                        }
                        DisclosureGroup("What it can do") {
                            ForEach(perms.summary, id: \.self) { Text($0).font(.footnote.monospaced()) }
                        }
                    }
                    Button("Sign out of GitHub", role: .destructive) { confirmSignOut = true }
                } header: { header("GitHub", "person.crop.circle.fill") }

                Section {
                    if let p = profile {
                        LabeledContent("Profile", value: p.name)
                        LabeledContent("Team", value: p.teamName)
                        LabeledContent("App ID", value: p.appID + (p.isWildcard ? " (wildcard)" : ""))
                        if let d = p.daysLeft() {
                            LabeledContent("Certificate ends", value: "in \(d) days")
                            if d <= 30 {
                                Label("Get a new certificate, then do the Welcome back steps.", systemImage: "calendar.badge.exclamationmark")
                                    .foregroundStyle(d <= 7 ? .red : .orange).font(.footnote)
                            }
                        }
                        LabeledContent("Push notifications key", value: p.hasPush ? "Allowed" : "Not in this profile")
                        DisclosureGroup("Granted entitlements") {
                            ForEach(p.entitlements.keys.sorted(), id: \.self) { k in
                                VStack(alignment: .leading) {
                                    Text(k).font(.footnote.weight(.semibold))
                                    Text(p.entitlements[k] ?? "").font(.caption.monospaced()).foregroundStyle(.secondary)
                                }
                            }
                        }
                    } else {
                        Text("No signing profile found. That's normal in the simulator; on your iPhone it shows the profile your signing app used.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                } header: { header("Signing", "signature") }

                Section {
                    Text("iOS decides how long the live banner lasts and when background check-ins happen, so “done” and “needs you” alerts can arrive late, especially in Low Power Mode.")
                    Text("Don't swipe tekcor away while it builds. That ends the banner and the check-ins until you open it again. Your build keeps running on your build computer either way.")
                        .fontWeight(.semibold)
                } header: { header("Notifications, honestly", "bell.badge.fill") }
                    .font(.footnote)

                Section {
                    Text("1. On GitHub: Settings → Applications → Authorized GitHub Apps → revoke tekcor.")
                    Text("2. In OneProvider's cabinet: delete your key.")
                    Text("3. In E2B: rotate both keys and delete any paused build computers.")
                } header: { header("If you lose your phone", "iphone.slash") }
                    .font(.footnote)

                Section {
                    LabeledContent("Version", value: "\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"))")
                }
            }
            .scrollContentBackground(.hidden)
            .background(GlowBackground())
            .navigationTitle("Settings")
            .onAppear { capText = model.settings.monthlyCapUsd.map { String(format: "%.0f", $0) } ?? "" }
            .sheet(isPresented: $showAccent) { AccentPickerSheet() }
            .sheet(isPresented: $showKeys) {
                NavigationStack {
                    ScrollView { KeysForm(buttonTitle: "Save keys") { showKeys = false }.padding(20) }
                        .background(GlowBackground())
                        .navigationTitle("Keys")
                        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { showKeys = false } } }
                }
            }
            .confirmationDialog("Sign out of GitHub on this phone?", isPresented: $confirmSignOut, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) { model.signOut() }
            } message: {
                Text("Your projects stay in your GitHub account. Your AI and E2B keys stay in the Keychain.")
            }
        }
    }

    private func header(_ title: String, _ icon: String) -> some View {
        Label(title, systemImage: icon).font(.footnote.weight(.semibold)).textCase(nil)
    }

    private func keyRow(_ item: Keychain.Item) -> some View {
        HStack {
            Text(item.title)
            Spacer()
            if model.demo || Keychain.has(item) {
                Label("Saved", systemImage: "lock.fill").labelStyle(.titleAndIcon).font(.footnote).foregroundStyle(.green)
            } else {
                Text("Not set").font(.footnote).foregroundStyle(.secondary)
            }
        }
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

/// The colour picker, kept clean (Part 2): live preview, 8 circles with a tick, and Custom.
struct AccentPickerSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.dismiss) private var dismiss
    @State private var custom: Color = .pink

    var body: some View {
        NavigationStack {
            VStack(spacing: 28) {
                preview
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 5), spacing: 18) {
                    ForEach(Accent.presets, id: \.name) { preset in
                        Button { model.setAccent(preset.color) } label: {
                            ZStack {
                                Circle().fill(Color(preset.color)).frame(width: 46, height: 46)
                                if preset.color == appearance.accent {
                                    Image(systemName: "checkmark").font(.system(size: 17, weight: .bold))
                                        .foregroundStyle(Color(Accent.textColor(on: preset.color)))
                                }
                            }
                            .frame(minWidth: 48, minHeight: 48)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(preset.name)
                    }
                    ZStack {
                        ColorPicker("Custom", selection: $custom, supportsOpacity: false)
                            .labelsHidden()
                            .scaleEffect(1.6)
                            .frame(width: 46, height: 46)
                        if !Accent.presets.contains(where: { $0.color == appearance.accent }) {
                            Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                                .allowsHitTesting(false)
                        }
                    }
                    .accessibilityLabel("Custom colour")
                }
                Text("Custom opens Apple's colour picker, so any colour works.").font(.footnote).foregroundStyle(.secondary)
                Spacer()
            }
            .padding(24)
            .navigationTitle("Colour")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .onAppear { custom = appearance.accentColor }
            .onChange(of: custom) { _, c in model.setAccent(c.rgb) }
        }
        .presentationDetents([.large])
    }

    /// A roadmap card, "Read more" and the Send button in the chosen colour.
    private var preview: some View {
        HStack(alignment: .bottom, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: "trophy").font(.system(size: 26, weight: .ultraLight)).foregroundStyle(.white)
                Text("Scoreboard").font(.headline).foregroundStyle(.white)
                Text("A home screen listing this season's matches…").font(.caption).foregroundStyle(.white.opacity(0.6)).lineLimit(2)
                HStack {
                    Text("Read more").font(.caption.weight(.semibold)).foregroundStyle(Color(Accent.readable(appearance.accent, on: RGB(hex: "#141416")!)))
                    Spacer()
                    Image(systemName: "play.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(appearance.accentColor)
                        .frame(width: 34, height: 34).background(appearance.mutedAccent, in: Circle())
                }
            }
            .padding(14)
            .background(appearance.mutedAccent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            Image(systemName: "arrow.up").font(.system(size: 16, weight: .bold)).foregroundStyle(appearance.onAccent)
                .frame(width: 44, height: 44).background(appearance.accentGradient, in: Circle())
                .accessibilityLabel("Send preview")
        }
        .padding(16)
        .background(Color(RGB(hex: "#141416")!), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .animation(.smooth, value: appearance.accent)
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
    @Environment(\.openURL) private var openURL
    @State private var token = ""
    @State private var working = false

    var body: some View {
        Section {
            if let p = model.supabaseProject {
                HStack {
                    SettingsRow("tekcor-apps", "cylinder.split.1x2.fill", .green)
                    Spacer()
                    Text(p.status?.replacingOccurrences(of: "_", with: " ").capitalized ?? "Ready").font(.footnote).foregroundStyle(.secondary)
                }
                LabeledContent("Region", value: p.region ?? SupabaseAPI.region)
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
                Button { openURL(URL(string: "https://supabase.com/dashboard/account/tokens")!) } label: {
                    Label("Get a token from Supabase", systemImage: "arrow.up.right.square")
                }
            }
        } header: {
            Label("Apps that remember things", systemImage: "cylinder.split.1x2.fill").font(.footnote.weight(.semibold)).textCase(nil)
        } footer: {
            Text("Optional. Logins and saved data for the apps you build, all in one free Supabase project. Each app gets its own private space.")
        }
        .task { if model.supabaseProject == nil, Keychain.has(.supabaseToken) { await model.findSupabase() } }
    }
}
