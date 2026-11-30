import SwiftUI
import TekcorCore

enum WorkspaceTab: String, CaseIterable, Identifiable {
    case chat = "Chat", files = "Files", plan = "Plan", canvas = "Canvas", preview = "Preview"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .chat: return "bubble.left.and.text.bubble.right"
        case .files: return "folder"
        case .plan: return "checklist"
        case .canvas: return "square.grid.2x2"
        case .preview: return "globe"
        }
    }
}

struct WorkspaceView: View {
    let project: Project
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @State private var tab: WorkspaceTab = .chat
    @State private var showRoadmap = false
    @State private var openMilestoneId: String?
    @State private var showSkills = false
    @State private var exported: ExportedZip?
    @State private var exporting = false
    @State private var confirmPublish = false

    @Environment(\.dismiss) private var dismiss
    @Namespace private var ns

    var body: some View {
        VStack(spacing: 0) {
            header
            switch tab {
            case .preview: PreviewTab(project: project, onSent: { tab = .chat })
            case .chat: ChatTab(project: project, openMilestoneId: $openMilestoneId, showRoadmap: $showRoadmap)
            case .files: FilesTab(project: currentProject)
            case .plan: PlanTab(project: project, openMilestoneId: openMilestoneId, showRoadmap: $showRoadmap)
            case .canvas: CanvasTab(project: project)
            }
        }
        .tkPage()
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showRoadmap) {
            RoadmapBoard(project: project) { milestone in
                openMilestoneId = milestone.id
                tab = .chat
                showRoadmap = false
            }
        }
        .sheet(isPresented: $showSkills) { ProjectSkillsSheet(slug: project.slug) }
        .confirmationDialog("Publish to the web?", isPresented: $confirmPublish, titleVisibility: .visible) {
            Button("Publish") { tab = .chat; Task { await model.publish(project.slug) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("tekcor builds the app and puts it at \((model.user?.login.lowercased() ?? "you")).github.io/\(project.slug). The published app's files are public on GitHub, and your other published apps share that address.")
        }
        .sheet(item: $exported) { z in ExportSheet(zip: z) }
        .task {
            await model.loadRoadmap(project.slug)
            await model.loadPublished(project.slug)
            if model.demo {
                if LaunchOptions.screen?.hasPrefix("roadmap") == true { showRoadmap = true }
                if LaunchOptions.screen == "workspace-preview" || LaunchOptions.screen == "workspace-point" { tab = .preview }
                if LaunchOptions.screen == "workspace-plan" { tab = .plan }
                if LaunchOptions.screen == "workspace-canvas" { tab = .canvas }
                if LaunchOptions.screen == "workspace-files" { tab = .files }
                if LaunchOptions.screen == "workspace-project-skills" { showSkills = true }
                if LaunchOptions.screen == "workspace-milestone" {
                    openMilestoneId = model.roadmap(for: project.slug).milestones.first { $0.status == .inProgress }?.id
                }
            }
        }
    }

    private var currentProject: Project { model.projects.projects.first { $0.slug == project.slug } ?? project }

    /// Back, the project, a glass switch for Chat / Files / Plan / Canvas, Preview and the menu.
    private var header: some View {
        HStack(spacing: 8) {
            GlassCircle(systemName: "chevron.left", label: "Back") { dismiss() }
            Menu { menuItems } label: {
                ProjectBadge(name: currentProject.name, size: 36).frame(width: 44, height: 44)
            }
            .accessibilityLabel("Project menu")
            Spacer(minLength: 0)
            HStack(spacing: 0) {
                ForEach([WorkspaceTab.chat, .files, .plan, .canvas]) { w in
                    Button { withAnimation(.snappy) { tab = w } } label: {
                        Image(systemName: w.icon).font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(tab == w ? Color.primary : Color.secondary)
                            .frame(width: 44, height: 36)
                            .background { if tab == w { Capsule().fill(Color.primary.opacity(0.1)).matchedGeometryEffect(id: "ws", in: ns) } }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(w.rawValue)
                    .accessibilityAddTraits(tab == w ? .isSelected : [])
                }
            }
            .padding(4)
            .glassEffect(.regular, in: Capsule())
            .sensoryFeedback(.selection, trigger: tab)
            Spacer(minLength: 0)
            GlassCircle(systemName: "globe", accentGlyph: tab != .preview, label: "Preview") { withAnimation(.snappy) { tab = tab == .preview ? .chat : .preview } }
            GlassCircle(systemName: "map", label: "Roadmap") { showRoadmap = true }
                .accessibilityIdentifier("roadmapButton")
        }
        .padding(.horizontal, 14).padding(.top, 6).padding(.bottom, 8)
        .overlay(alignment: .center) { if exporting { ProgressView() } }
    }

    @ViewBuilder private var menuItems: some View {
        Text(currentProject.name)
        Button { showRoadmap = true } label: { Label("Roadmap", systemImage: "map") }
        if !model.demo {
            Button { tab = .chat; Task { await model.continueInNewChat(project.slug) } } label: {
                Label("Continue in a new chat", systemImage: "arrow.right.circle")
            }
        }
        Picker("How tekcor works", selection: Binding(get: { currentProject.mode }, set: { model.setMode(currentProject, $0) })) {
            ForEach(BuildMode.allCases, id: \.self) { Text($0 == .quick ? "Just build it" : "Plan each step first").tag($0) }
        }
        Button { model.togglePin(currentProject) } label: {
            Label(currentProject.pinned ? "Unpin" : "Pin", systemImage: "pin")
        }
        Divider()
        Button { confirmPublish = true } label: { Label(model.published[project.slug] == nil ? "Publish to the web" : "Publish again", systemImage: "paperplane") }
        if let u = model.published[project.slug] {
            Link(destination: u) { Label("Open the published app", systemImage: "safari") }
        }
        Button { showSkills = true } label: { Label("Skills", systemImage: "wand.and.stars") }
        Button {
            exporting = true
            Task {
                if let u = await model.exportZip(project.slug) { exported = ExportedZip(url: u) }
                exporting = false
            }
        } label: { Label("Download as ZIP", systemImage: "arrow.down.doc") }
        if let login = model.user?.login, let u = URL(string: "https://github.com/\(login)/\(currentProject.repo)\(currentProject.branch.map { "/tree/\($0)" } ?? "")") {
            Link(destination: u) { Label("Open on GitHub", systemImage: "arrow.up.right.square") }
        }
    }
}

struct DotGrid: View {
    var body: some View {
        SwiftUI.Canvas { ctx, size in
            let step: CGFloat = 22
            var y: CGFloat = 0
            while y < size.height {
                var x: CGFloat = 0
                while x < size.width {
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2, height: 2)), with: .color(.secondary.opacity(0.25)))
                    x += step
                }
                y += step
            }
        }
    }
}

/// A calm empty state: a glowing icon tile, a title and one line.
struct EmptyStateCard: View {
    var icon: String
    var title: String
    var text: String
    @Environment(Appearance.self) private var appearance

    var body: some View {
        VStack(spacing: 14) {
            IconTile(systemName: icon, size: 64)
                .shadow(color: appearance.accentColor.opacity(0.4), radius: 18, y: 8)
            Text(title).font(.system(.title2, design: .rounded, weight: .bold))
            Text(text).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(28)
        .card(padding: 0, radius: 28)
        .frame(maxWidth: 380)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ExportedZip: Identifiable { let url: URL; var id: String { url.path } }

/// "Own it" (step 8): the whole project as one ZIP, ready to save to Files or send anywhere.
struct ExportSheet: View {
    let zip: ExportedZip
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 18) {
            IconTile(systemName: "doc.zipper", size: 64)
            Text("Your ZIP is ready").font(.system(.title2, design: .rounded, weight: .bold))
            Text("It holds all the code plus the roadmap and Canvas list, so you can open it anywhere or bring it back into tekcor later.")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            ShareLink(item: zip.url) { Label("Save or share \(zip.url.lastPathComponent)", systemImage: "square.and.arrow.up") }
                .buttonStyle(AccentButtonStyle())
            Button("Done") { dismiss() }.frame(minHeight: 44)
        }
        .padding(28)
        .presentationDetents([.medium])
    }
}

/// Step 9: which skills this project uses. Built-in ones ship with tekcor; yours live in tekcor-data.
struct ProjectSkillsSheet: View {
    let slug: String
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if model.skills.isEmpty {
                    Section {
                        Text(model.buildComputer.isReady ? "Loading skills…" : "Skills show up after your first message.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                ForEach(["builtin", "global", "project"], id: \.self) { scope in
                    let title = scope == "builtin" ? "Built in" : scope == "global" ? "Yours, every project" : "This project only"
                    let list = model.skills.filter { $0.scope == scope }
                    if !list.isEmpty {
                        Section(title) {
                            ForEach(list) { s in
                                Toggle(isOn: Binding(get: { !(model.skills.first { $0.name == s.name }?.off ?? false) },
                                                     set: { model.setSkill(slug, s.name, on: $0) })) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("/\(s.name)").font(.subheadline.weight(.semibold).monospaced())
                                        Text(s.description).font(.caption).foregroundStyle(.secondary).lineLimit(3)
                                    }
                                }
                                .frame(minHeight: 44)
                            }
                        }
                    }
                }
                Section {
                    Text("Type / in the chat bar to use one for a single message. Switched-off skills are never offered to the AI in this project.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Skills")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .task { await model.loadSkills(slug) }
        }
    }
}
