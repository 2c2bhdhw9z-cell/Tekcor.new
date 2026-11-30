import SwiftUI
import TekcorCore

/// First launch, step 1: sign in with GitHub (GitHub App device flow, rule 42/50).
struct SignInView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.openURL) private var openURL

    @State private var code: DeviceCode?
    @State private var status = ""
    @State private var polling: Task<Void, Never>?
    @State private var showSetup = false
    @State private var showToken = false
    @State private var pastedToken = ""
    @State private var copied = false

    @FocusState private var idFocused: Bool
    @State private var showCustomId = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 14) {
                        IconTile(systemName: "hammer.fill", size: 64)
                            .shadow(color: appearance.accentColor.opacity(0.45), radius: 20, y: 8)
                        Text("Welcome to tekcor").font(.system(.largeTitle, design: .rounded, weight: .bold))
                        Text("Describe an app, and your AI builder makes it. Your projects live in your own GitHub account, so they're always yours.")
                            .font(.body).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 24)

                    if let code {
                        codeCard(code)
                    } else {
                        if model.githubClientId == AppModel.builtInClientId && !showCustomId {
                            HStack(spacing: 12) {
                                IconTile(systemName: "checkmark.seal.fill", size: 36, tint: .green)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Ready to sign in").font(.headline)
                                    Text("Your tekcor GitHub App is already set up.").font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                                Button("Change") { showCustomId = true }
                                    .font(.subheadline.weight(.semibold)).foregroundStyle(appearance.accentText)
                                    .frame(minWidth: 44, minHeight: 44)
                            }
                            .card()
                        } else {
                            VStack(alignment: .leading, spacing: 12) {
                                Label("GitHub App Client ID", systemImage: "key.horizontal.fill")
                                    .font(.subheadline.weight(.semibold))
                                TextField("Iv23li…", text: $model.githubClientId)
                                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                                    .font(.body.monospaced())
                                    .focused($idFocused)
                                    .fieldWell(focused: idFocused)
                                    .accessibilityIdentifier("clientId")
                                if case .failure(let e) = GitHubClientID.validate(model.githubClientId), !model.githubClientId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Label(e.message, systemImage: "exclamationmark.triangle.fill")
                                        .font(.footnote).foregroundStyle(.orange)
                                }
                                Button { showSetup = true } label: {
                                    Label("How do I get this? 2 minutes, tap by tap", systemImage: "questionmark.circle.fill")
                                }
                                .font(.footnote.weight(.semibold)).foregroundStyle(appearance.accentText)
                                .frame(minHeight: 44)
                            }
                            .card()
                        }

                        Button {
                            Task { await start() }
                        } label: {
                            Label("Sign in with GitHub", systemImage: "person.badge.key.fill")
                        }
                        .buttonStyle(AccentButtonStyle(enabled: idValid))
                        .disabled(!idValid || model.busy)
                    }

                    if !status.isEmpty {
                        Label(status, systemImage: "info.circle.fill").font(.footnote).foregroundStyle(.secondary)
                    }

                    if model.busy {
                        HStack(spacing: 10) { ProgressView(); Text("Setting up your private tekcor-data…").font(.subheadline) }
                            .card(padding: 14)
                    }

                    DisclosureGroup(isExpanded: $showToken) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("If you'd rather not set up the GitHub App yet, paste a GitHub token. It stays in this phone's Keychain and is never given to your build computer if it can administer repositories.")
                                .font(.footnote).foregroundStyle(.secondary)
                            SecureField("ghp_… or github_pat_…", text: $pastedToken)
                                .textInputAutocapitalization(.never).autocorrectionDisabled()
                                .fieldWell()
                            HStack {
                                Button("Paste") { pastedToken = UIPasteboard.general.string ?? "" }
                                    .buttonStyle(PillButtonStyle())
                                Spacer()
                                Button("Use this token") {
                                    let t = pastedToken.trimmingCharacters(in: .whitespacesAndNewlines)
                                    Task { await model.signedIn(with: GitHubToken(accessToken: t, kind: "pat")) }
                                }
                                .buttonStyle(PillButtonStyle(prominent: true))
                                .disabled(pastedToken.count < 20)
                            }
                        }
                        .padding(.top, 10)
                    } label: {
                        Label("Use a GitHub token instead", systemImage: "key.fill").font(.subheadline.weight(.medium))
                    }
                    .tint(.primary)
                    .card()
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(GlowBackground())
            .sheet(isPresented: $showSetup) { GitHubAppSetupSheet() }
        }
        .onDisappear { polling?.cancel() }
    }

    private var idValid: Bool {
        if case .success = GitHubClientID.validate(model.githubClientId) { return true }
        return false
    }

    private func codeCard(_ code: DeviceCode) -> some View {
        VStack(spacing: 16) {
            Label("Enter this code on GitHub", systemImage: "number.square.fill").font(.headline)
            Text(code.userCode)
                .font(.system(size: 40, weight: .bold, design: .monospaced))
                .kerning(4)
                .textSelection(.enabled)
                .padding(.vertical, 12).padding(.horizontal, 18)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(appearance.accentColor.opacity(0.12)))
            HStack(spacing: 12) {
                Button {
                    UIPasteboard.general.string = code.userCode
                    copied = true
                } label: { Label(copied ? "Copied" : "Copy code", systemImage: copied ? "checkmark" : "doc.on.doc") }
                    .buttonStyle(SecondaryButtonStyle())
                Button {
                    UIPasteboard.general.string = code.userCode
                    if let u = URL(string: code.verificationUri) { openURL(u) }
                } label: { Label("Open GitHub", systemImage: "safari.fill") }
                    .buttonStyle(AccentButtonStyle())
            }
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Come back after you approve. tekcor finishes by itself.").font(.footnote).foregroundStyle(.secondary)
            }
            Button("Cancel") { polling?.cancel(); self.code = nil; status = "" }
                .font(.subheadline).frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 22)
    }

    private func start() async {
        status = ""
        do {
            let clientId: String
            switch GitHubClientID.validate(model.githubClientId) {
            case .success(let c): clientId = c; model.githubClientId = c
            case .failure(let e): status = e.message; return
            }
            let flow = GitHubDeviceFlow(clientId: clientId)
            let c = try await flow.start()
            code = c
            copied = false
            polling?.cancel()
            polling = Task { await poll(flow, c) }
        } catch {
            model.show(error)
        }
    }

    /// Follows GitHub's poll interval, slows down when asked, and stops when the code expires (15 min).
    private func poll(_ flow: GitHubDeviceFlow, _ c: DeviceCode) async {
        var interval = max(5, c.interval)
        let deadline = Date().addingTimeInterval(TimeInterval(c.expiresIn))
        while !Task.isCancelled && Date() < deadline {
            try? await Task.sleep(for: .seconds(interval))
            guard let r = try? await flow.poll(deviceCode: c.deviceCode, currentInterval: interval) else { continue }
            switch r {
            case .pending: continue
            case .slowDown(let n): interval = n
            case .token(let t):
                code = nil
                status = ""
                await model.signedIn(with: t)
                return
            case .expired:
                code = nil; status = "The code ran out. Tap Sign in to get a new one."; return
            case .denied:
                code = nil; status = "Sign-in was cancelled on GitHub."; return
            case .failed(let why):
                code = nil; status = "GitHub said: \(why)"; return
            }
        }
        if Date() >= deadline { code = nil; status = "The code ran out. Tap Sign in to get a new one." }
    }
}

/// Tap-by-tap steps to register tekcor's GitHub App (rule 50).
struct GitHubAppSetupSheet: View {
    @Environment(Appearance.self) private var appearance
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private let steps: [String] = [
        "Tap “Open GitHub” below. It opens the page for a new GitHub App (sign in if asked).",
        "GitHub App name: type “tekcor-” and anything after it, for example tekcor-brett.",
        "Homepage URL: type https://github.com/2c2bhdhw9z-cell/Tekcor.new",
        "Leave Callback URL empty. Make sure “Expire user authorization tokens” is ticked (8-hour sign-ins).",
        "Tick “Enable Device Flow”.",
        "Under Webhook, untick “Active”.",
        "Repository permissions: Contents → Read and write. Pages → Read-only. Actions → Read-only. Leave Administration at No access.",
        "Still under permissions, set “Repository creation” to Read and write. This is what lets tekcor make your private tekcor-data and project repos (without it GitHub says “Resource not accessible by integration”).",
        "Where can this GitHub App be installed? Choose “Only on this account”.",
        "Tap “Create GitHub App”. Copy the Client ID near the top (it starts with Iv). Not the App ID (a number) and not a fingerprint (starts with SHA256:).",
        "You don't need a private key or a client secret: skip “Generate a private key” and “Generate a new client secret”. tekcor signs in with device flow only.",
        "Tap “Install App” on the left, choose your account, pick “Only select repositories”, choose any repo for now, and tap Install. tekcor adds its own repos to this list as it makes them.",
        "Come back and paste the Client ID into tekcor, then tap Sign in with GitHub.",
    ]

    private let fixSteps: [String] = [
        "Open Developer settings → GitHub Apps → your tekcor app → Permissions & events.",
        "Set “Repository creation” to Read and write. Keep Administration at No access. Tap Save changes.",
        "Open Settings → Applications → Installed GitHub Apps → your tekcor app → Configure, tap “Review request” and accept the new permission.",
        "Back in tekcor, sign out and sign in again, so the new sign-in carries the permission.",
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(i + 1)").font(.subheadline.bold()).foregroundStyle(appearance.onAccent).frame(width: 26, height: 26)
                                .background(appearance.accentGradient, in: Circle())
                            Text(s).font(.subheadline)
                        }
                        .padding(.vertical, 4)
                    }
                } footer: {
                    Text("The client ID isn't secret. tekcor never asks for a client secret.")
                }
                Section {
                    Button("Open GitHub") { openURL(URL(string: "https://github.com/settings/apps/new")!) }
                        .fontWeight(.semibold)
                }
                Section {
                    ForEach(Array(fixSteps.enumerated()), id: \.offset) { i, s in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(i + 1)").font(.subheadline.bold()).foregroundStyle(appearance.onAccent).frame(width: 26, height: 26)
                                .background(appearance.accentGradient, in: Circle())
                            Text(s).font(.subheadline)
                        }
                        .padding(.vertical, 4)
                    }
                    Button("Open my GitHub Apps") { openURL(URL(string: "https://github.com/settings/apps")!) }
                } header: {
                    Text("Already made the app? Fix “couldn't create”")
                }
            }
            .navigationTitle("Set up the GitHub App")
            .tkOpaqueSheet()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
