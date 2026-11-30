import SwiftUI
import UIKit

/// Home: one composer, the fuel gauge, and the project list (Part 3, Step 1).
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    @State private var path = NavigationPath()
    @State private var prompt = ""
    @State private var mode: BuildMode = .guided
    @State private var creating = false
    @State private var renaming: Project?
    @State private var newName = ""

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    FuelGauge(spent: model.spentThisMonth, cap: model.settings.monthlyCapUSD)
                        .padding(.horizontal, 2)
                    composer
                    projectsSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
            .themedScreen()
            .navigationTitle("tekcor")
            .navigationDestination(for: String.self) { slug in
                WorkspaceView(slug: slug)
            }
            .alert("Rename project", isPresented: Binding(get: { renaming != nil },
                                                          set: { if !$0 { renaming = nil } })) {
                TextField("Name", text: $newName)
                Button("Save") {
                    if let project = renaming { model.rename(project, to: newName) }
                    renaming = nil
                }
                Button("Cancel", role: .cancel) { renaming = nil }
            }
            .onAppear(perform: openWorkspaceIfAsked)
        }
    }

    // MARK: Composer

    private var composer: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("What do you want to make?", text: $prompt, axis: .vertical)
                .lineLimit(1...6)
                .font(.title3)
                .accessibilityIdentifier("homePrompt")

            HStack(spacing: 10) {
                BuildModePill(mode: $mode)
                Spacer(minLength: 6)
                FuelGauge(spent: model.spentThisMonth, cap: model.settings.monthlyCapUSD, compact: true)
                Button {
                    Task { await make() }
                } label: {
                    ZStack {
                        if creating {
                            ProgressView().tint(canMake ? appearance.onAccent : appearance.palette.secondaryText)
                        } else {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 17, weight: .bold))
                        }
                    }
                    .foregroundStyle(canMake ? appearance.onAccent : appearance.palette.secondaryText)
                    .frame(width: 46, height: 46)
                    .background(canMake ? appearance.accentColor : Color(uiColor: .tertiarySystemFill),
                                in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canMake)
                .accessibilityLabel("Make it")
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(appearance.palette.hairline)
        }
    }

    private var canMake: Bool {
        !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !creating
    }

    // MARK: Projects

    @ViewBuilder
    private var projectsSection: some View {
        let pinned = model.projects.pinned
        let recent = model.projects.recent

        if model.projects.isEmpty {
            EmptyState(systemImage: "square.stack.3d.up",
                       title: "No projects yet",
                       message: "Describe what you want to make above. Every project gets its own private repository in your GitHub account.")
        } else {
            if !pinned.isEmpty {
                sectionHeader("Pinned")
                ForEach(pinned) { project in row(project) }
            }
            sectionHeader(pinned.isEmpty ? "Projects" : "Recent")
            ForEach(recent) { project in row(project) }
            if recent.isEmpty {
                Footnote("Everything you have is pinned.")
            }
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 4)
            .padding(.top, 2)
    }

    private func row(_ project: Project) -> some View {
        HStack(spacing: 6) {
            Button {
                path.append(project.slug)
            } label: {
                HStack(spacing: 12) {
                    ProjectBadge(project.initial)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(project.name)
                            .font(.body.weight(.medium))
                            .foregroundStyle(appearance.palette.text)
                        Text("\(project.mode.title) · \(Format.relative(project.updatedAt))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 4)
                    if project.pinned {
                        Image(systemName: "pin.fill")
                            .font(.caption)
                            .foregroundStyle(appearance.accentColor)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Menu {
                Button {
                    model.togglePin(project)
                } label: {
                    Label(project.pinned ? "Unpin" : "Pin", systemImage: project.pinned ? "pin.slash" : "pin")
                }
                Button {
                    newName = project.name
                    renaming = project
                } label: {
                    Label("Rename", systemImage: "pencil")
                }
                Divider()
                Button(role: .destructive) {
                    model.delete(project)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .accessibilityLabel("More for \(project.name)")
        }
        .padding(.leading, 14)
        .padding(.trailing, 4)
        .padding(.vertical, 6)
        .background(appearance.palette.surface,
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(appearance.palette.hairline)
        }
    }

    // MARK: Actions

    private func make() async {
        let request = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !request.isEmpty else { return }
        creating = true
        defer { creating = false }
        if let project = await model.createProject(request: request, mode: mode) {
            prompt = ""
            path.append(project.slug)
        }
    }

    /// The screenshot tests open a workspace directly.
    private func openWorkspaceIfAsked() {
        guard model.demo, path.isEmpty,
              let screen = LaunchOptions.screen, screen.hasPrefix("workspace"),
              let project = model.demoWorkspaceProject else { return }
        path.append(project.slug)
    }
}

struct BuildModePill: View {
    @Binding var mode: BuildMode
    @Environment(Appearance.self) private var appearance

    var body: some View {
        HStack(spacing: 2) {
            ForEach(BuildMode.allCases) { option in
                Button {
                    withAnimation(.snappy) { mode = option }
                } label: {
                    Text(option.shortTitle)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14)
                        .frame(minHeight: 36)
                        .foregroundStyle(mode == option ? appearance.onAccent : Color.primary)
                        .background(mode == option ? appearance.accentColor : Color.clear, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.title)
                .accessibilityAddTraits(mode == option ? [.isSelected] : [])
            }
        }
        .padding(3)
        .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
        .sensoryFeedback(.selection, trigger: mode)
    }
}
