import SwiftUI
import UIKit

/// Home: the fuel strip, one composer, and the projects as tiles (Part 3, Step 1).
/// Settings hangs off the gear at the top right, so the page has no tab bar under it.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    @State private var path = NavigationPath()
    @State private var prompt = ""
    @State private var mode: BuildMode = .guided
    @State private var creating = false
    @State private var renaming: Project?
    @State private var newName = ""
    @State private var showingSettings = LaunchOptions.screen == "settings"
        || LaunchOptions.screen == "colour"

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    FuelGauge(spent: model.spentThisMonth,
                              cap: model.settings.monthlyCapUSD,
                              style: .ticks)
                    composer
                    projectsSection
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 34)
            }
            .scrollDismissesKeyboard(.interactively)
            .themedScreen()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { slug in
                WorkspaceView(slug: slug)
            }
            .fullScreenCover(isPresented: $showingSettings) {
                SettingsView()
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

    // MARK: The top of the page

    /// The wordmark sits on the page with the gear beside it, so the page needs no tab bar
    /// under it and no title bar over it.
    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            Text("tekcor")
                .font(.system(size: 28, weight: .heavy))
                .tracking(-0.7)
                .foregroundStyle(appearance.palette.text)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            Button {
                showingSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(appearance.palette.secondaryText)
                    .frame(width: 40, height: 40)
                    .background(appearance.palette.surface, in: Circle())
                    .overlay { Circle().strokeBorder(appearance.palette.hairline) }
            }
            .accessibilityLabel("Settings")
        }
        .padding(.top, 4)
    }

    // MARK: Composer

    private var composer: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("What do you want to make?", text: $prompt, axis: .vertical)
                .lineLimit(1...6)
                .font(.title3.weight(.medium))
                .accessibilityIdentifier("homePrompt")

            Rectangle()
                .fill(appearance.palette.hairline)
                .frame(height: 1)

            HStack(spacing: 12) {
                modeChoice
                Spacer(minLength: 6)
                sendButton
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(appearance.palette.surface,
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(appearance.palette.hairline)
        }
    }

    /// Quick and Guided as two plain words with the chosen one underlined.
    private var modeChoice: some View {
        HStack(spacing: 16) {
            ForEach(BuildMode.allCases) { option in
                Button {
                    withAnimation(.snappy) { mode = option }
                } label: {
                    VStack(spacing: 4) {
                        Text(option.shortTitle)
                            .font(.subheadline.weight(mode == option ? .bold : .medium))
                            .foregroundStyle(mode == option ? appearance.palette.text
                                                           : appearance.palette.secondaryText)
                        Capsule()
                            .fill(mode == option ? appearance.accentColor : Color.clear)
                            .frame(height: 2)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.title)
                .accessibilityAddTraits(mode == option ? [.isSelected] : [])
            }
        }
        .sensoryFeedback(.selection, trigger: mode)
    }

    private var canMake: Bool {
        !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !creating
    }

    private var sendButton: some View {
        Button {
            Task { await make() }
        } label: {
            ZStack {
                if creating {
                    ProgressView().tint(canMake ? appearance.onAccent : appearance.palette.secondaryText)
                } else {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                }
            }
            .foregroundStyle(canMake ? appearance.onAccent : appearance.palette.secondaryText)
            .frame(width: 44, height: 44)
            .background(canMake ? appearance.accentColor : Color(uiColor: .tertiarySystemFill),
                        in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!canMake)
        .accessibilityLabel("Make it")
    }

    // MARK: Projects, as tiles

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
                groupLabel("Pinned")
                grid(pinned)
            }
            groupLabel(pinned.isEmpty ? "Projects" : "Recent")
            grid(recent)
            if recent.isEmpty {
                Footnote("Everything you have is pinned.")
            }
        }
    }

    private func groupLabel(_ title: String) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(appearance.palette.secondaryText)
            .padding(.top, 2)
    }

    private func grid(_ projects: [Project]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14),
                            GridItem(.flexible(), spacing: 14)],
                  alignment: .leading, spacing: 20) {
            ForEach(projects) { project in
                tile(project)
            }
        }
    }

    private func tile(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                path.append(project.slug)
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(appearance.accentTint)
                        .frame(height: 108)
                    Text(project.initial)
                        .font(.system(size: 42, weight: .heavy, design: .rounded))
                        .foregroundStyle(appearance.accentColor)
                }
                .overlay(alignment: .topTrailing) {
                    menu(for: project)
                        .padding(6)
                }
            }
            .buttonStyle(.plain)

            HStack(spacing: 5) {
                Text(project.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(appearance.palette.text)
                    .lineLimit(1)
                if project.pinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(appearance.accentColor)
                }
            }
            Text("\(project.mode.title) · \(Format.relative(project.updatedAt))")
                .font(.caption)
                .foregroundStyle(appearance.palette.secondaryText)
                .lineLimit(1)
        }
    }

    private func menu(for project: Project) -> some View {
        Menu {
            Button {
                model.togglePin(project)
            } label: {
                Label(project.pinned ? "Unpin" : "Pin",
                      systemImage: project.pinned ? "pin.slash" : "pin")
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
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(appearance.palette.secondaryText)
                .frame(width: 30, height: 30)
                .background(appearance.palette.surface, in: Circle())
                .contentShape(Circle())
        }
        .accessibilityLabel("More for \(project.name)")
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
