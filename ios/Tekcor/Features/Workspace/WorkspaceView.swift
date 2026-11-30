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
            case .canvas: CanvasTab()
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
                } label: { Image(systemName: "ellipsis.circle").frame(minWidth: 44, minHeight: 44) }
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
        .task {
            await model.loadRoadmap(project.slug)
            if model.demo {
                if LaunchOptions.screen == "roadmap" { showRoadmap = true }
                if LaunchOptions.screen == "workspace-preview" { tab = .preview }
                if LaunchOptions.screen == "workspace-plan" { tab = .plan }
                if LaunchOptions.screen == "workspace-canvas" { tab = .canvas }
                if LaunchOptions.screen == "workspace-milestone" {
                    openMilestoneId = model.roadmap(for: project.slug).milestones.first { $0.status == .inProgress }?.id
                }
            }
        }
    }

    private var currentProject: Project { model.projects.projects.first { $0.slug == project.slug } ?? project }
}

struct PreviewTab: View {
    let project: Project
    var body: some View {
        EmptyStateCard(icon: "iphone.gen3", title: "No preview yet",
                       text: "Your app shows here, live, once your build computer is running. Then “Open in Safari” appears too.")
    }
}

struct CanvasTab: View {
    var body: some View {
        ZStack {
            DotGrid().ignoresSafeArea(edges: .bottom)
            EmptyStateCard(icon: "square.on.square.dashed", title: "Your Canvas is empty",
                           text: "This is the project's endless board for files, pictures, PDFs, .ipa and .apk files, links and notes.")
        }
    }
}

struct DotGrid: View {
    var body: some View {
        Canvas { ctx, size in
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

struct PlanTab: View {
    let project: Project
    var openMilestoneId: String?
    @Binding var showRoadmap: Bool
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    var body: some View {
        let roadmap = model.roadmap(for: project.slug)
        List {
            Section {
                Button { showRoadmap = true } label: {
                    HStack {
                        IconTile(systemName: "map.fill", size: 38)
                        VStack(alignment: .leading) {
                            Text("Roadmap").font(.headline)
                            let done = roadmap.milestones.filter { $0.status == .done }.count
                            Text(roadmap.milestones.isEmpty ? "No milestones yet" : "\(done) of \(roadmap.milestones.count) milestones done")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.up").foregroundStyle(.secondary)
                    }
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
            if let m = roadmap.milestones.first(where: { $0.id == openMilestoneId }) ?? roadmap.milestones.first(where: { $0.status == .inProgress }) {
                Section {
                    Text(m.title).font(.headline)
                    Text(m.description).font(.subheadline).foregroundStyle(.secondary)
                } header: { Label("Open milestone", systemImage: "flag.fill").textCase(nil) }
                Section {
                    Label("What It Does, How It Looks & Works, and the Build Checklist are written here when Guided Build plans this milestone.",
                          systemImage: "doc.text")
                        .font(.subheadline).foregroundStyle(.secondary)
                } header: { Label("Plan", systemImage: "checklist").textCase(nil) }
            } else {
                Section {
                    Text("Open a milestone from the Roadmap to see its plan and checklist here.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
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
