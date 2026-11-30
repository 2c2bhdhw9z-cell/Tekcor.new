import SwiftUI
import UIKit

/// First launch, step 1: sign in with GitHub through tekcor's GitHub App (rules 42 and 50).
struct SignInView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.openURL) private var openURL

    @State private var code: DeviceCode?
    @State private var status = ""
    @State private var waiting = false
    @State private var copied = false
    @State private var showSetup = false
    @State private var flowTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    hero

                    Card(padding: 18) {
                        VStack(alignment: .leading, spacing: 14) {
                            if let code {
                                codeSection(code)
                            } else {
                                startSection
                            }
                        }
                    }

                    lookAroundSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 28)
            }
            .themedScreen()
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showSetup) {
                GitHubSetupSheet()
            }
            .onDisappear { flowTask?.cancel() }
        }
    }

    // MARK: The top

    private var hero: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(appearance.accentTint)
                    .frame(width: 92, height: 92)
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 40, weight: .regular))
                    .foregroundStyle(appearance.accentColor)
            }
            .padding(.top, 20)

            VStack(spacing: 6) {
                Text("tekcor")
                    .font(.largeTitle.bold())
                Text("Build an app from your phone,\none piece at a time.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Signing in

    private var canStart: Bool {
        !model.githubClientID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !waiting
    }

    private var startSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text("tekcor's GitHub App client ID")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                TextField("Iv23li…", text: Binding(get: { model.githubClientID },
                                                   set: { model.githubClientID = $0 }))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.body.monospaced())
                    .padding(14)
                    .background(Color(uiColor: .tertiarySystemFill),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityIdentifier("clientId")
                Button("How do I get this?") { showSetup = true }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(appearance.accentColor)
                    .frame(minHeight: 34)
            }

            PrimaryButton("Sign in with GitHub", enabled: canStart, busy: waiting) { begin() }

            if !status.isEmpty {
                Text(status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func codeSection(_ deviceCode: DeviceCode) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Type this code on GitHub")
                .font(.subheadline.weight(.semibold))

            Text(deviceCode.userCode)
                .font(.system(size: 32, weight: .bold, design: .monospaced))
                .tracking(3)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color(uiColor: .tertiarySystemFill),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityIdentifier("deviceCode")

            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = deviceCode.userCode
                    copied = true
                } label: {
                    Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)

                Button {
                    openURL(GitHubDeviceFlow.verificationPage)
                } label: {
                    Label("Open GitHub", systemImage: "safari")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(appearance.accentColor)
            }

            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Waiting for you to approve it on GitHub.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Button("Cancel") { cancel() }
                .font(.footnote)
                .foregroundStyle(appearance.accentColor)
                .frame(minHeight: 36)
        }
    }

    // MARK: Looking around

    private var lookAroundSection: some View {
        VStack(spacing: 10) {
            Button {
                model.lookAround()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Look around with sample data")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(appearance.accentColor)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(appearance.accentTint,
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("lookAround")

            Footnote("Sample data is just for looking: nothing is saved and nothing reaches GitHub. Sign in when you want to make a real project.")
                .multilineTextAlignment(.center)
        }
    }

    // MARK: The device flow

    private func begin() {
        model.rememberClientID()
        waiting = true
        copied = false
        status = "Asking GitHub for a code…"
        flowTask?.cancel()
        flowTask = Task {
            do {
                let flow = GitHubDeviceFlow(clientID: model.githubClientID)
                let requested = try await flow.requestCode()
                code = requested
                status = "The code stops working after 15 minutes."
                let fresh = try await flow.waitForToken(requested)
                code = nil
                status = ""
                waiting = false
                await model.signedIn(with: fresh)
            } catch is CancellationError {
                waiting = false
            } catch {
                code = nil
                status = ""
                waiting = false
                model.problem = Errors.friendly(error)
            }
        }
    }

    private func cancel() {
        flowTask?.cancel()
        flowTask = nil
        code = nil
        status = ""
        waiting = false
    }
}

/// Tap-by-tap steps for registering the GitHub App (rule 50). Nothing here is a button that
/// does the work for you: the GitHub App has to be made in your own GitHub account.
struct GitHubSetupSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Make tekcor's GitHub App once")
                        .font(.title3.bold())
                    Text("About five minutes, in GitHub's own settings. At the end you have a client ID to paste here.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            step(1, "Open GitHub in Safari and sign in. Go to Settings, then Developer settings, then GitHub Apps, then New GitHub App.")
                            step(2, "Name it “tekcor”, and give it any home page address, such as https://github.com/you.")
                            step(3, "Turn Webhook off (the switch at “Active”).")
                            step(4, "Under Repository permissions give: Contents read and write, Administration read and write, Metadata read, Pages read, Actions read. Leave everything else as No access.")
                            step(5, "Under Where can this GitHub App be installed, choose Only on this account.")
                            step(6, "Tick Enable device flow inside the OAuth options.")
                            step(7, "Tap Create GitHub App. The page now shows a Client ID: it looks like Iv23li…")
                            step(8, "Tap Install App on the left, install it on your account, and choose Only select repositories with just the repositories you want tekcor to see.")
                            step(9, "Copy the Client ID into tekcor.")
                        }
                    }

                    Text("tekcor asks for Administration only because the phone creates each project's own private repository. The build computer gets a much narrower sign-in at build step 2, and tekcor refuses to run if that one could administer repositories.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    PrimaryButton("Done") { dismiss() }
                }
                .padding(20)
            }
            .themedScreen()
            .navigationTitle("GitHub App")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.caption.bold())
                .frame(width: 22, height: 22)
                .background(Color.accentColor.opacity(0.18), in: Circle())
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
