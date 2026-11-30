import SwiftUI
import UniformTypeIdentifiers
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
    @State private var importing = LaunchOptions.screen == "home-import"

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(greeting).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                            .lineLimit(1).minimumScaleFactor(0.8)
                        Text("What shall we make?").font(.system(.title, design: .rounded, weight: .bold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4))
                    FuelGauge(spent: model.spentThisMonth, cap: model.settings.monthlyCapUsd)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 6, trailing: 0))
                    composer
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 4, trailing: 0))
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
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { importing = true } label: { Image(systemName: "square.and.arrow.down") }
                        .frame(minWidth: 44, minHeight: 44)
                        .accessibilityLabel("Bring in a project")
                }
            }
            .sheet(isPresented: $importing) {
                ImportSheet { p in importing = false; path.append(p) }
            }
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
        // The project is made right away; the request goes to the build computer, which sets itself up if needed.
        if let p = await model.createProject(name: Self.name(from: text), mode: mode, firstMessage: model.demo ? text : nil) {
            prompt = ""
            path.append(p)
            if !model.demo { Task { await model.sendChat(text, slug: p.slug, milestoneId: nil) } }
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

/// Step 8: bring in a project from a ZIP or a GitHub address. The build computer unpacks it with
/// strict checks; its own rules, hooks and workflows are switched off until the owner looks at them.
struct ImportSheet: View {
    var done: (Project) -> Void
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.dismiss) private var dismiss
    enum Source: String, CaseIterable { case zip = "ZIP file", github = "GitHub" }
    @State private var source: Source = .zip
    @State private var name = ""
    @State private var url = ""
    @State private var zip: (name: String, data: Data)?
    @State private var picking = false
    @State private var working = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ScreenHeader(icon: "square.and.arrow.down.fill", title: "Bring in a project",
                                 subtitle: "From a ZIP in Files, or a public GitHub repository. tekcor checks it first and keeps a copy in your own GitHub.")
                    Picker("From", selection: $source) { ForEach(Source.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                        .pickerStyle(.segmented)
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Name", systemImage: "character.cursor.ibeam").font(.subheadline.weight(.semibold))
                        TextField("My imported app", text: $name).fieldWell()
                        if source == .zip {
                            Button { picking = true } label: {
                                Label(zip?.name ?? "Choose a ZIP", systemImage: zip == nil ? "folder" : "doc.zipper")
                            }
                            .buttonStyle(SecondaryButtonStyle())
                            Text("Up to 100 MB. Links and files that would land outside the project are refused.")
                                .font(.caption).foregroundStyle(.secondary)
                        } else {
                            Label("GitHub address", systemImage: "link").font(.subheadline.weight(.semibold))
                            TextField("https://github.com/owner/repo", text: $url)
                                .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled().fieldWell()
                        }
                    }
                    .card()
                    Button {
                        working = true
                        Task {
                            let p = await model.importProject(name: finalName, zip: source == .zip ? zip?.data : nil,
                                                              githubURL: source == .github ? url.trimmingCharacters(in: .whitespaces) : nil)
                            working = false
                            if let p { done(p) }
                        }
                    } label: {
                        if working { ProgressView().tint(appearance.onAccent) } else { Label("Bring it in", systemImage: "arrow.down.circle.fill") }
                    }
                    .buttonStyle(AccentButtonStyle(enabled: ready && !working))
                    .disabled(!ready || working)
                    if !model.buildComputer.isReady && !model.demo {
                        Label("Your build computer unpacks it; tekcor starts it first if needed.", systemImage: "cpu")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .padding(20)
            }
            .background(GlowBackground())
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .fileImporter(isPresented: $picking, allowedContentTypes: [.zip]) { result in
                guard case .success(let u) = result else { return }
                let ok = u.startAccessingSecurityScopedResource()
                defer { if ok { u.stopAccessingSecurityScopedResource() } }
                guard let d = try? Data(contentsOf: u) else { return }
                if d.count > 100 * 1024 * 1024 { model.problem = FriendlyError("That ZIP is over 100 MB.", action: "OK"); return }
                zip = (u.lastPathComponent, d)
                if name.isEmpty { name = u.deletingPathExtension().lastPathComponent.replacingOccurrences(of: "-", with: " ").capitalized }
            }
        }
    }

    private var finalName: String {
        let n = name.trimmingCharacters(in: .whitespaces)
        if !n.isEmpty { return n }
        return url.split(separator: "/").last.map { String($0).replacingOccurrences(of: ".git", with: "") } ?? "Imported app"
    }

    private var ready: Bool {
        switch source {
        case .zip: return zip != nil
        case .github:
            let u = url.trimmingCharacters(in: .whitespaces).lowercased()
            return u.hasPrefix("https://github.com/") && u.split(separator: "/").count >= 4
        }
    }
}
