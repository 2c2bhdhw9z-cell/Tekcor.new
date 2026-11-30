import SwiftUI
import TekcorCore

enum WorkspaceTab: String, CaseIterable, Identifiable {
    case preview = "Preview", chat = "Chat", plan = "Plan", canvas = "Canvas"
    var id: String { rawValue }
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

    var body: some View {
        VStack(spacing: 0) {
            Picker("Workspace", selection: $tab) {
                ForEach(WorkspaceTab.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)

            switch tab {
            case .preview: PreviewTab(project: project)
            case .chat: ChatTab(project: project, openMilestoneId: $openMilestoneId, showRoadmap: $showRoadmap)
            case .plan: PlanTab(project: project, openMilestoneId: openMilestoneId, showRoadmap: $showRoadmap)
            case .canvas: CanvasTab(project: project)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(currentProject.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { showRoadmap = true } label: { Label("Roadmap", systemImage: "map") }
                    Picker("Build mode", selection: Binding(get: { currentProject.mode }, set: { model.setMode(currentProject, $0) })) {
                        ForEach(BuildMode.allCases, id: \.self) { Text("\($0.title) Build").tag($0) }
                    }
                    Button { model.togglePin(currentProject) } label: {
                        Label(currentProject.pinned ? "Unpin" : "Pin", systemImage: "pin")
                    }
                    Divider()
                    Button { showSkills = true } label: { Label("Skills", systemImage: "wand.and.stars") }
                    if model.buildComputer.isReady {
                        Button {
                            exporting = true
                            Task {
                                if let u = await model.exportZip(project.slug) { exported = ExportedZip(url: u) }
                                exporting = false
                            }
                        } label: { Label("Download as ZIP", systemImage: "arrow.down.doc") }
                    }
                    if let login = model.user?.login, let u = URL(string: "https://github.com/\(login)/\(currentProject.repo)\(currentProject.branch.map { "/tree/\($0)" } ?? "")") {
                        Link(destination: u) { Label("Open on GitHub", systemImage: "arrow.up.right.square") }
                    }
                } label: {
                    Group {
                        if exporting { ProgressView() } else { Image(systemName: "ellipsis.circle") }
                    }
                    .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("Project menu")
            }
        }
        .sheet(isPresented: $showRoadmap) {
            RoadmapBoard(project: project) { milestone in
                openMilestoneId = milestone.id
                tab = .chat
                showRoadmap = false
            }
        }
        .sheet(isPresented: $showSkills) { ProjectSkillsSheet(slug: project.slug) }
        .sheet(item: $exported) { z in ExportSheet(zip: z) }
        .task {
            await model.loadRoadmap(project.slug)
            if model.demo {
                if LaunchOptions.screen == "roadmap" { showRoadmap = true }
                if LaunchOptions.screen == "workspace-preview" { tab = .preview }
                if LaunchOptions.screen == "workspace-plan" { tab = .plan }
                if LaunchOptions.screen == "workspace-canvas" { tab = .canvas }
                if LaunchOptions.screen == "workspace-project-skills" { showSkills = true }
                if LaunchOptions.screen == "workspace-milestone" {
                    openMilestoneId = model.roadmap(for: project.slug).milestones.first { $0.status == .inProgress }?.id
                }
            }
        }
    }

    private var currentProject: Project { model.projects.projects.first { $0.slug == project.slug } ?? project }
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
                        Text(model.buildComputer.isReady ? "Loading skills…" : "Skills show here once your build computer is running.")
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
