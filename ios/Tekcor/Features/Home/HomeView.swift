import SwiftUI
import TekcorCore

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @State private var path = NavigationPath()
    @State private var prompt = ""
    @State private var mode: BuildMode = .guided
    @State private var renaming: Project?
    @State private var newName = ""
    @State private var creating = false

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    FuelGauge(spent: model.spentThisMonth, cap: model.settings.monthlyCapUsd)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 4, trailing: 4))
                    composer
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                }
                let pinned = model.projects.visible.filter(\.pinned)
                let recent = model.projects.visible.filter { !$0.pinned }
                if !pinned.isEmpty {
                    Section("Pinned") { ForEach(pinned) { row($0) } }
                }
                Section(pinned.isEmpty ? "Projects" : "Recent") {
                    if recent.isEmpty && pinned.isEmpty {
                        Text("No projects yet. Describe one above to start.")
                            .foregroundStyle(.secondary).font(.subheadline)
                    }
                    ForEach(recent) { row($0) }
                }
            }
            .listStyle(.insetGrouped)
            .themedBackground()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("tekcor")
            .navigationDestination(for: Project.self) { WorkspaceView(project: $0) }
            .alert("Rename project", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("Name", text: $newName)
                Button("Save") { if let r = renaming { model.rename(r, to: newName) }; renaming = nil }
                Button("Cancel", role: .cancel) { renaming = nil }
            }
            .onAppear(perform: openDemoScreen)
        }
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("What do you want to make?", text: $prompt, axis: .vertical)
                .lineLimit(2...6)
                .font(.title3)
                .accessibilityIdentifier("homePrompt")
            HStack(spacing: 10) {
                ModePill(mode: $mode)
                Spacer()
                FuelGauge(spent: model.spentThisMonth, cap: model.settings.monthlyCapUsd, compact: true)
                Button {
                    Task { await make() }
                } label: {
                    Group {
                        if creating { ProgressView().tint(appearance.onAccent) }
                        else { Image(systemName: "arrow.up").font(.system(size: 17, weight: .bold)) }
                    }
                    .foregroundStyle(appearance.onAccent)
                    .frame(width: 44, height: 44)
                    .background(appearance.accentColor.opacity(canMake ? 1 : 0.35), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canMake)
                .accessibilityLabel("Make it")
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Color.primary.opacity(0.06)))
    }

    private var canMake: Bool { !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !creating }

    private func row(_ p: Project) -> some View {
        NavigationLink(value: p) {
            HStack(spacing: 12) {
                ProjectBadge(name: p.name)
                VStack(alignment: .leading, spacing: 2) {
                    Text(p.name).font(.body.weight(.medium))
                    Text("\(p.mode.title) Build · \(p.updatedAt.formatted(.relative(presentation: .named)))")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if p.pinned { Image(systemName: "pin.fill").font(.caption).foregroundStyle(appearance.accentColor) }
            }
            .frame(minHeight: 48)
        }
        .swipeActions(edge: .leading) {
            Button { model.togglePin(p) } label: { Label(p.pinned ? "Unpin" : "Pin", systemImage: p.pinned ? "pin.slash" : "pin") }
                .tint(appearance.accentColor)
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) { model.delete(p) } label: { Label("Delete", systemImage: "trash") }
            Button { newName = p.name; renaming = p } label: { Label("Rename", systemImage: "pencil") }
        }
        .contextMenu {
            Button { model.togglePin(p) } label: { Label(p.pinned ? "Unpin" : "Pin", systemImage: "pin") }
            Button { newName = p.name; renaming = p } label: { Label("Rename", systemImage: "pencil") }
            Button(role: .destructive) { model.delete(p) } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func make() async {
        let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        creating = true
        defer { creating = false }
        if let p = await model.createProject(name: Self.name(from: text), mode: mode, firstMessage: text) {
            prompt = ""
            path.append(p)
        }
    }

    /// A short project name from the first words of the request; rename any time.
    static func name(from text: String) -> String {
        let stop: Set<String> = ["a", "an", "the", "make", "build", "create", "me", "app", "for", "my", "to", "that", "i", "want", "please"]
        let words = text.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        let keep = words.filter { !stop.contains($0.lowercased()) }.prefix(3)
        let name = (keep.isEmpty ? words.prefix(3) : keep).map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
        return name.isEmpty ? "New app" : name
    }

    private func openDemoScreen() {
        guard model.demo, path.isEmpty, let s = LaunchOptions.screen, s.hasPrefix("workspace") || s == "roadmap",
              let p = model.projects.visible.first else { return }
        path.append(p)
    }
}

struct ModePill: View {
    @Binding var mode: BuildMode
    @Environment(Appearance.self) private var appearance

    var body: some View {
        HStack(spacing: 2) {
            ForEach(BuildMode.allCases, id: \.self) { m in
                Button {
                    withAnimation(.snappy) { mode = m }
                } label: {
                    Text(m.title)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14)
                        .frame(minHeight: 36)
                        .foregroundStyle(mode == m ? appearance.onAccent : .primary)
                        .background(mode == m ? appearance.accentColor : Color.clear, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
        .sensoryFeedback(.selection, trigger: mode)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Build mode")
    }
}

struct ProjectBadge: View {
    var name: String
    @Environment(Appearance.self) private var appearance

    var body: some View {
        Text(String(name.prefix(1)).uppercased())
            .font(.headline)
            .foregroundStyle(appearance.accentColor)
            .frame(width: 40, height: 40)
            .background(appearance.accentColor.opacity(0.16), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
