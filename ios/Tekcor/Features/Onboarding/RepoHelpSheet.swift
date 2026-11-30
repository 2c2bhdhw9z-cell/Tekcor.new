import SwiftUI
import TekcorCore

struct RepoHelpItem: Identifiable {
    let error: GitHubAPI.RepoCreationError
    var id: String { error.name + "\(error.status)" }
}

/// GitHub wouldn't create a repo. Shows GitHub's own words, the one-time fix, and a do-it-yourself fallback.
struct RepoHelpSheet: View {
    let error: GitHubAPI.RepoCreationError
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "lock.trianglebadge.exclamationmark.fill")
                            .font(.system(size: 28)).foregroundStyle(.orange)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("GitHub said no").font(.title2.bold())
                            Text("HTTP \(error.status): \(error.githubMessage)")
                                .font(.footnote.monospaced()).foregroundStyle(.secondary).textSelection(.enabled)
                        }
                    }

                    if error.reason == .nameTaken {
                        StepCard(number: 1, title: "Let tekcor see \(error.name)",
                                 text: "Open Installed GitHub Apps, tap Configure next to your tekcor app, add \(error.name) under “Only select repositories”, and tap Save.")
                        Button { openURL(URL(string: "https://github.com/settings/installations")!) } label: {
                            Label("Open Installed GitHub Apps", systemImage: "arrow.up.right.square")
                        }.buttonStyle(AccentButtonStyle())
                    } else {
                        Text("Fix it once (2 minutes)").font(.headline)
                        StepCard(number: 1, title: "Give your GitHub App “Repository creation”",
                                 text: "Open Developer settings → GitHub Apps → your tekcor app → Permissions & events. Under Repository permissions, set “Repository creation” to Read and write. Leave Administration at No access. Tap Save changes.")
                        Button { openURL(URL(string: "https://github.com/settings/apps")!) } label: {
                            Label("Open my GitHub Apps", systemImage: "arrow.up.right.square")
                        }.buttonStyle(AccentButtonStyle())
                        StepCard(number: 2, title: "Accept the new permission",
                                 text: "GitHub asks the installed app to accept the change. Open Installed GitHub Apps, tap Configure on your tekcor app, then “Review request” → Accept new permissions.")
                        Button { openURL(URL(string: "https://github.com/settings/installations")!) } label: {
                            Label("Open Installed GitHub Apps", systemImage: "arrow.up.right.square")
                        }.buttonStyle(SecondaryButtonStyle())
                        StepCard(number: 3, title: "Come back and tap Try again", text: "If it still says no, sign out in tekcor and sign in again so GitHub issues a sign-in with the new permission.")

                        Divider().padding(.vertical, 4)
                        Text("Or make \(error.name) yourself").font(.headline)
                        Text("Create a private repository named exactly \(error.name), add it to your tekcor app's repository list under Installed GitHub Apps → Configure, then come back and tap Try again. tekcor fills it in.")
                            .font(.subheadline).foregroundStyle(.secondary)
                        Button {
                            openURL(URL(string: "https://github.com/new?name=\(error.name)&visibility=private")!)
                        } label: { Label("Create \(error.name) on GitHub", systemImage: "plus.square.on.square") }
                            .buttonStyle(SecondaryButtonStyle())
                    }

                    Button {
                        dismiss()
                        Task { await model.retryAfterRepoHelp() }
                    } label: { Label("Try again", systemImage: "arrow.clockwise") }
                        .buttonStyle(AccentButtonStyle())
                        .padding(.top, 6)
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Can't create \(error.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct StepCard: View {
    var number: Int
    var title: String
    var text: String
    @Environment(Appearance.self) private var appearance

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.subheadline.bold()).foregroundStyle(appearance.onAccent)
                .frame(width: 28, height: 28)
                .background(appearance.accentGradient, in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
