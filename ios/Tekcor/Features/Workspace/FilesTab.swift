import SwiftUI
import TekcorCore

/// The project's files, read straight from GitHub (folders first). Tap a file to read it.
struct FilesTab: View {
    let project: Project
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @State private var path: [String] = []
    @State private var entries: [RepoEntry] = []
    @State private var loading = false
    @State private var problem: String?
    @State private var open: OpenFile?

    struct OpenFile: Identifiable { var id: String { path }; var path: String; var text: String }

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.triangle.branch").foregroundStyle(appearance.accentColor)
                    Text(project.branch ?? "main").font(.system(size: 14, weight: .semibold)).lineLimit(1)
                }
                .padding(.horizontal, 14).frame(minHeight: 36)
                .glassEffect(.regular, in: Capsule())
                ScrollView(.horizontal) {
                    HStack(spacing: 4) {
                        crumb(project.name, depth: 0)
                        ForEach(Array(path.enumerated()), id: \.offset) { i, p in
                            Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold)).foregroundStyle(t.tertiary)
                            crumb(p, depth: i + 1)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                VStack(spacing: 0) {
                    if loading && entries.isEmpty {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 120)
                    } else if let problem {
                        Text(problem).font(.system(size: 14)).foregroundStyle(t.secondary).padding(18)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else if entries.isEmpty {
                        Text("No files yet. Ask for a change in Chat and tekcor writes them here.")
                            .font(.system(size: 14)).foregroundStyle(t.secondary).padding(18)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    ForEach(Array(entries.enumerated()), id: \.element.id) { i, e in
                        if i > 0 { Rectangle().fill(t.hairline).frame(height: 1).padding(.leading, 54) }
                        Button { tap(e) } label: { row(e, t) }.buttonStyle(.plain)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(t.surface))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(t.hairline))
            }
            .padding(16)
        }
        .refreshable { await load() }
        .task(id: path) { await load() }
        .sheet(item: $open) { f in FileViewer(file: f) }
    }

    private func crumb(_ title: String, depth: Int) -> some View {
        Button { path = Array(path.prefix(depth)) } label: {
            Text(title).font(.system(size: 13, weight: depth == path.count ? .semibold : .regular))
                .foregroundStyle(depth == path.count ? Color.primary : Color.secondary)
                .frame(minHeight: 32)
        }
        .buttonStyle(.plain)
    }

    private func row(_ e: RepoEntry, _ t: TK) -> some View {
        HStack(spacing: 14) {
            Image(systemName: e.isFolder ? "folder.fill" : icon(e.name))
                .font(.system(size: 17))
                .foregroundStyle(e.isFolder ? appearance.accentColor : t.secondary)
                .frame(width: 24)
            Text(e.name).font(.system(size: 16)).foregroundStyle(t.text).lineLimit(1)
            Spacer()
            if let s = e.size, !e.isFolder { Text(size(s)).font(.system(size: 12)).foregroundStyle(t.tertiary) }
            if e.isFolder { Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(t.tertiary) }
        }
        .padding(.horizontal, 16).frame(minHeight: 52)
        .contentShape(Rectangle())
    }

    private func icon(_ name: String) -> String {
        let ext = (name as NSString).pathExtension.lowercased()
        switch ext {
        case "png", "jpg", "jpeg", "gif", "webp", "svg": return "photo"
        case "md", "txt": return "doc.text"
        case "json", "yml", "yaml", "toml": return "curlybraces"
        default: return "chevron.left.forwardslash.chevron.right"
        }
    }

    private func size(_ b: Int) -> String { b < 1024 ? "\(b) B" : String(format: "%.1f KB", Double(b) / 1024) }

    private func tap(_ e: RepoEntry) {
        if e.isFolder { path.append(e.name); return }
        Task {
            if model.demo { open = OpenFile(path: e.path, text: DemoData.fileText(e.path)); return }
            guard let api = model.api, let owner = model.user?.login else { return }
            do {
                let f = try await api.getFile(owner: owner, repo: project.repo, path: e.path, ref: project.branch)
                let text = f.flatMap { String(data: $0.content, encoding: .utf8) } ?? "This file isn't text, so it can't be shown here."
                open = OpenFile(path: e.path, text: text)
            } catch { problem = (error as? FriendlyError)?.message ?? "Couldn't open that file. Pull to try again." }
        }
    }

    private func load() async {
        problem = nil
        let dir = path.joined(separator: "/")
        if model.demo { entries = DemoData.files(dir); return }
        guard let api = model.api, let owner = model.user?.login else { problem = "Sign in to GitHub to see files."; return }
        loading = true
        defer { loading = false }
        do { entries = try await api.listDirectory(owner: owner, repo: project.repo, path: dir, ref: project.branch) }
        catch { problem = (error as? FriendlyError)?.message ?? "Couldn't list the files. Pull to try again." }
    }
}

struct FileViewer: View {
    let file: FilesTab.OpenFile
    @Environment(\.dismiss) private var dismiss
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        VStack(spacing: 0) {
            HStack {
                Text((file.path as NSString).lastPathComponent).font(.system(size: 17, weight: .semibold)).lineLimit(1)
                Spacer()
                GlassCircle(systemName: "xmark", label: "Close") { dismiss() }
            }
            .padding(16)
            ScrollView([.vertical, .horizontal]) {
                Text(file.text).font(.system(size: 13, design: .monospaced)).foregroundStyle(t.text)
                    .textSelection(.enabled).padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .presentationCornerRadius(40)
        .presentationBackground(t.sheet)
    }
}
