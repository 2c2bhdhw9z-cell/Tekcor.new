import SwiftUI
import TekcorCore

/// Shown when a run ends with a new version saved: what changed, and where to try it.
struct ReadySheet: View {
    var project: Project
    var openPreview: () -> Void
    var publish: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("READY").font(.system(size: 13, weight: .bold)).kerning(0.3).foregroundStyle(TK.done)
                    Text(project.name).tkFont(32, weight: .heavy).foregroundStyle(t.text).lineLimit(2)
                    Text(subtitle).tkFont(15).foregroundStyle(t.secondary)
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundStyle(t.secondary)
                        .frame(width: 34, height: 34).background(Circle().fill(t.text.opacity(0.08)))
                }
                .buttonStyle(.plain).accessibilityLabel("Close")
            }
            AppPreview(project: project, radius: 24, nameSize: 26)
                .frame(maxWidth: .infinity).frame(height: 250)
                .padding(.top, 22)
            if !whatsNew.isEmpty {
                Text("What's new").tkFont(17, weight: .bold).foregroundStyle(t.text).padding(.top, 22)
                Text(whatsNew).tkFont(16).foregroundStyle(t.secondary).lineLimit(5).padding(.top, 6)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 20)
            Button(action: openPreview) {
                Label("Open preview", systemImage: "iphone")
                    .tkFont(17, weight: .semibold)
                    .foregroundStyle(t.dark ? Color.black : Color.white)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Capsule().fill(t.text))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("openPreview")
            HStack(spacing: 28) {
                Button(action: publish) { Label("Publish", systemImage: "paperplane") }
                if let login = model.user?.login, let u = URL(string: "https://github.com/\(login)/\(project.repo)\(project.branch.map { "/tree/\($0)" } ?? "")") {
                    Link(destination: u) { Label("View code", systemImage: "chevron.left.forwardslash.chevron.right") }
                }
            }
            .tkFont(15, weight: .semibold).foregroundStyle(t.secondary)
            .frame(maxWidth: .infinity, minHeight: 44).padding(.top, 8)
        }
        .padding(.horizontal, 22).padding(.top, 26).padding(.bottom, 8)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(40)
        .presentationBackground(t.sheet)
    }

    private var lastReply: ChatMessage? {
        (model.threads[model.chatKey(project.slug)] ?? []).last { $0.role == .assistant }
    }

    private var subtitle: String {
        guard let r = lastReply else { return "Built just now" }
        let sha = r.commitSha.map { " · \($0.prefix(7))" } ?? ""
        return "Built \(shortAgo(r.createdAt))\(sha)"
    }

    private var whatsNew: String {
        guard let r = lastReply else { return "" }
        return r.text.components(separatedBy: "\n\nSaved as a checkpoint").first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
}
