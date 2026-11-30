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
                    VStack(alignment: .leading, spacing: 4) {
                        Text(greeting).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                        Text("What shall we make?").font(.system(.title, design: .rounded, weight: .bold))
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 6, trailing: 4))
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
                    Section { ForEach(pinned) { row($0) } } header: { sectionHeader("Pinned", "pin.fill") }
                }
                Section {
                    if recent.isEmpty && pinned.isEmpty {
                        HStack(spacing: 12) {
                            IconTile(systemName: "sparkles", size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("No projects yet").font(.headline)
                                Text("Describe one above to start.").font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                    ForEach(recent) { row($0) }
                } header: { sectionHeader(pinned.isEmpty ? "Projects" : "Recent", "square.stack.3d.up.fill") }
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.interactively)
            .background(GlowBackground())
            .scrollContentBackground(.hidden)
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
                    .foregroundStyle(canMake ? appearance.onAccent : Color.secondary)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(canMake ? AnyShapeStyle(appearance.accentGradient) : AnyShapeStyle(Color(uiColor: .tertiarySystemFill))))
                    .shadow(color: canMake ? appearance.accentColor.opacity(0.4) : .clear, radius: 8, y: 3)
                }
                .buttonStyle(.plain)
                .disabled(!canMake)
                .accessibilityLabel("Make it")
            }
        }
        .padding(18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(appearance.accentColor.opacity(0.25), lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 16, y: 6)
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        let first = model.user?.name?.split(separator: " ").first.map(String.init) ?? model.user?.login
        let base = h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"
        return first.map { "\(base), \($0)" } ?? base
    }

    private func sectionHeader(_ title: String, _ icon: String) -> some View {
        Label(title, systemImage: icon).font(.footnote.weight(.semibold)).foregroundStyle(.secondary).textCase(nil)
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
                        .background(Capsule().fill(mode == m ? AnyShapeStyle(appearance.accentGradient) : AnyShapeStyle(Color.clear)))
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

    /// Each project gets its own steady colour, picked from its name.
    private var tint: Color {
        let colors: [Color] = [.pink, .orange, .yellow, .green, .teal, .blue, .indigo, .purple]
        let n = name.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
        return colors[n % colors.count]
    }

    var body: some View {
        Text(String(name.prefix(1)).uppercased())
            .font(.system(.headline, design: .rounded, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 42, height: 42)
            .background(tint.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
