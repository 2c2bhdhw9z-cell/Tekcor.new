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

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    VStack(spacing: 10) {
                        Image(systemName: "point.topleft.down.to.point.bottomright.curvepath.fill")
                            .font(.system(size: 54, weight: .light))
                            .foregroundStyle(appearance.accentColor)
                            .padding(.top, 30)
                        Text("Welcome to tekcor").font(.largeTitle.bold())
                        Text("Your projects live in your own GitHub account, so they're always yours.")
                            .multilineTextAlignment(.center).foregroundStyle(.secondary)
                    }

                    if let code {
                        codeCard(code)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("tekcor's GitHub App client ID").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                            TextField("Iv23li…", text: $model.githubClientId)
                                .textInputAutocapitalization(.never).autocorrectionDisabled()
                                .font(.body.monospaced())
                                .padding(14)
                                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                                .accessibilityIdentifier("clientId")
                            if case .failure(let e) = GitHubClientID.validate(model.githubClientId), !model.githubClientId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Label(e.message, systemImage: "exclamationmark.triangle.fill")
                                    .font(.footnote).foregroundStyle(.orange)
                            }
                            Button("How do I get this? (2 minutes, tap by tap)") { showSetup = true }
                                .font(.footnote.weight(.semibold))
                        }
                        Button {
                            Task { await start() }
                        } label: {
                            Label("Sign in with GitHub", systemImage: "person.badge.key.fill")
                        }
                        .buttonStyle(AccentButtonStyle(enabled: !model.githubClientId.isEmpty))
                        .disabled(model.githubClientId.isEmpty || model.busy)
                    }

                    if !status.isEmpty {
                        Text(status).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }

                    DisclosureGroup(isExpanded: $showToken) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("If you'd rather not set up the GitHub App yet, paste a GitHub token. It stays in this phone's Keychain and is never given to your build computer if it can administer repositories.")
                                .font(.footnote).foregroundStyle(.secondary)
                            SecureField("ghp_… or github_pat_…", text: $pastedToken)
                                .textInputAutocapitalization(.never).autocorrectionDisabled()
                                .padding(14)
                                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                            HStack {
                                Button("Paste") { pastedToken = UIPasteboard.general.string ?? "" }
                                Spacer()
                                Button("Use this token") {
                                    let t = pastedToken.trimmingCharacters(in: .whitespacesAndNewlines)
                                    Task { await model.signedIn(with: GitHubToken(accessToken: t, kind: "pat")) }
                                }
                                .disabled(pastedToken.count < 20)
                                .fontWeight(.semibold)
                            }
                        }
                        .padding(.top, 8)
                    } label: {
                        Text("Use a GitHub token instead").font(.subheadline.weight(.medium))
                    }
                    .padding(16)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))

                    if model.busy { ProgressView("Setting up your private tekcor-data…") }
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .sheet(isPresented: $showSetup) { GitHubAppSetupSheet() }
        }
        .onDisappear { polling?.cancel() }
    }

    private func codeCard(_ code: DeviceCode) -> some View {
        VStack(spacing: 14) {
            Text("Enter this code on GitHub").font(.headline)
            Text(code.userCode)
                .font(.system(size: 38, weight: .bold, design: .monospaced))
                .kerning(4)
                .textSelection(.enabled)
            HStack(spacing: 12) {
                Button {
                    UIPasteboard.general.string = code.userCode
                    copied = true
                } label: { Label(copied ? "Copied" : "Copy code", systemImage: copied ? "checkmark" : "doc.on.doc") }
                    .buttonStyle(.bordered).controlSize(.large)
                Button {
                    UIPasteboard.general.string = code.userCode
                    if let u = URL(string: code.verificationUri) { openURL(u) }
                } label: { Label("Open GitHub", systemImage: "safari") }
                    .buttonStyle(.borderedProminent).controlSize(.large)
            }
            Text("Come back here after you approve. tekcor finishes by itself.")
                .font(.footnote).foregroundStyle(.secondary)
            Button("Cancel") { polling?.cancel(); self.code = nil; status = "" }.font(.footnote)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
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
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private let steps: [String] = [
        "Tap “Open GitHub” below. It opens the page for a new GitHub App (sign in if asked).",
        "GitHub App name: type “tekcor-” and anything after it, for example tekcor-brett.",
        "Homepage URL: type https://github.com/2c2bhdhw9z-cell/Tekcor.new",
        "Leave Callback URL empty. Make sure “Expire user authorization tokens” is ticked (8-hour sign-ins).",
        "Tick “Enable Device Flow”.",
        "Under Webhook, untick “Active”.",
        "Repository permissions: Contents → Read and write. Pages → Read-only. Actions → Read-only. Leave Administration at No access. If you see “Repository creation”, set it to Read and write.",
        "Where can this GitHub App be installed? Choose “Only on this account”.",
        "Tap “Create GitHub App”. Copy the Client ID near the top (it starts with Iv). Not the App ID (a number) and not a fingerprint (starts with SHA256:).",
        "You don't need a private key or a client secret: skip “Generate a private key” and “Generate a new client secret”. tekcor signs in with device flow only.",
        "Tap “Install App” on the left, choose your account, pick “Only select repositories”, choose any repo for now, and tap Install. tekcor adds its own repos to this list as it makes them.",
        "Come back and paste the Client ID into tekcor, then tap Sign in with GitHub.",
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(i + 1)").font(.subheadline.bold()).frame(width: 26, height: 26)
                                .background(Color.accentColor.opacity(0.18), in: Circle())
                            Text(s).font(.subheadline)
                        }
                        .padding(.vertical, 4)
                    }
                } footer: {
                    Text("The client ID isn't secret. tekcor never asks for a client secret.")
                }
                Section {
                    Button("Open GitHub") { openURL(URL(string: "https://github.com/settings/apps/new")!) }
                }
            }
            .navigationTitle("Set up the GitHub App")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
