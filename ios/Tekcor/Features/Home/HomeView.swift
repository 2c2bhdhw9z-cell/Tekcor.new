import SwiftUI
import UniformTypeIdentifiers
import TekcorCore

struct HomeView: View {
    @Binding var path: NavigationPath
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @State private var renaming: Project?
    @State private var newName = ""
    @State private var deleting: Project?
    @State private var importing = LaunchOptions.screen == "home-import"
    @State private var settings = LaunchOptions.screen?.hasPrefix("settings") == true
    @State private var prompt = ""
    @State private var attachments: [Attachment] = []
    @State private var creating = false

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        let list = model.projects.visible.filter(\.pinned) + model.projects.visible.filter { !$0.pinned }
        let hero = heroProject(list)
        let rest = list.filter { $0.slug != hero?.slug }
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                warnings
                if list.isEmpty {
                    Text("Describe an app below. Rocket plans it, builds it and keeps it on your GitHub.")
                        .tkFont(15).foregroundStyle(t.secondary)
                        .padding(.top, 14).padding(.horizontal, 4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let hero {
                    Button { path.append(hero) } label: { HeroCard(project: hero) }
                        .buttonStyle(.plain)
                        .contextMenu { projectMenu(hero) }
                        .padding(.top, 8)
                        .accessibilityIdentifier("heroCard")
                }
                if !rest.isEmpty {
                    HStack(alignment: .firstTextBaseline) {
                        Text(hero == nil ? "Your projects" : "Recent").tkFont(20, weight: .bold)
                        Spacer()
                        Text("\(list.count) app\(list.count == 1 ? "" : "s")").tkFont(15).foregroundStyle(t.secondary)
                    }
                    .padding(.top, 26).padding(.bottom, 12).padding(.horizontal, 4)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        ForEach(rest) { p in
                            Button { path.append(p) } label: { AppTile(project: p) }
                                .buttonStyle(.plain)
                                .contextMenu { projectMenu(p) }
                                .accessibilityLabel("Open \(p.name)")
                        }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .safeAreaBar(edge: .bottom) {
            Composer(draft: $prompt, attachments: $attachments, placeholder: "Describe a new app", canSend: !creating) { Task { await make() } }
                .overlay { if creating { ProgressView().controlSize(.large) } }
                .padding(.horizontal, 12).padding(.bottom, 6)
        }
        .navigationTitle("Your apps")
        .navigationBarTitleDisplayMode(.large)
        .toolbar { ToolbarItemGroup(placement: .topBarTrailing) { topBar(t) } }
        .sheet(isPresented: $importing) {
            ImportSheet { p in importing = false; path.append(p) }
        }
        .sheet(isPresented: $settings) { SettingsSheet() }
        .alert("Rename project", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Name", text: $newName)
            Button("Save") { if let r = renaming { model.rename(r, to: newName) }; renaming = nil }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
        .confirmationDialog(deleting.map { "Delete “\($0.name)”?" } ?? "", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
            Button("Delete project", role: .destructive) { if let p = deleting { model.delete(p) }; deleting = nil }
            Button("Cancel", role: .cancel) { deleting = nil }
        } message: {
            Text("Its chats, roadmap and Canvas are removed from Rocket. The app's own GitHub repository is archived, not deleted, so the code is never lost.")
        }
        .onAppear(perform: openDemoScreen)
        .task {
            await model.loadKeyBalance()
            await model.dailySpendCheck()
            await model.refreshE2BCredit()
        }
        .onChange(of: model.openRequest) { _, slug in
            guard let slug, let p = model.projects.projects.first(where: { $0.slug == slug }) else { return }
            model.openRequest = nil
            path = NavigationPath()
            path.append(p)
        }
    }

    /// The app that's building now; otherwise the one with a milestone in progress.
    private func heroProject(_ list: [Project]) -> Project? {
        list.first { model.buildComputer.runningJob[$0.slug] != nil }
            ?? list.first { p in model.roadmap(for: p.slug).milestones.contains { $0.status == .inProgress } }
    }

    @ViewBuilder private var warnings: some View {
        if let warning = model.keyBalance?.warning() {
            Button { settings = true } label: {
                Label(warning, systemImage: "key.fill")
                    .tkFont(13).foregroundStyle(.orange)
                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            }
            .buttonStyle(.plain)
            .padding(.top, 6).padding(.bottom, 4).padding(.horizontal, 4)
        }
        ForEach([model.e2bCredit.warning, model.spendGap].compactMap { $0 }, id: \.self) { w in
            Button { settings = true } label: {
                Label(w, systemImage: "exclamationmark.circle")
                    .tkFont(13).foregroundStyle(.orange)
                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            }
            .buttonStyle(.plain)
            .padding(.top, 6).padding(.bottom, 4).padding(.horizontal, 4)
        }
        CertificateBanner().padding(.top, 6).padding(.bottom, 4)
    }

    /// The fuel chip (opens Connections) and your initial (Settings, Connections, Bring in a project).
    @ViewBuilder private func topBar(_ t: TK) -> some View {
        Button { path.append(MainRoute.integrations) } label: {
            HStack(spacing: 6) {
                Image(systemName: "fuelpump.fill")
                Text(fuelLeft).monospacedDigit()
            }
            .tkFont(15, weight: .semibold)
            .foregroundStyle(t.text)
        }
        .accessibilityLabel("Fuel left: \(fuelLeft). Opens Connections")
        Menu {
            Button { settings = true } label: { Label("Settings", systemImage: "gearshape") }
            Button { path.append(MainRoute.integrations) } label: { Label("Connections", systemImage: "puzzlepiece.extension") }
            Button { importing = true } label: { Label("Bring in a project", systemImage: "tray.and.arrow.down") }
        } label: {
            Text(initial)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(t.dark ? Color.black : Color.white)
                .frame(width: 32, height: 32)
                .background(Circle().fill(t.text))
        }
        .accessibilityLabel("Settings")
        .accessibilityIdentifier("settingsButton")
    }

    private var initial: String {
        String((model.user?.name ?? model.user?.login ?? "?").prefix(1)).uppercased()
    }

    private var fuelLeft: String {
        model.prepaidFuel.lastSeen.map { String(format: "$%.2f", $0) } ?? "Fuel"
    }

    @ViewBuilder
    private func projectMenu(_ p: Project) -> some View {
        Button { path.append(p) } label: { Label("Open", systemImage: "arrow.up.right") }
        Button { model.togglePin(p) } label: { Label(p.pinned ? "Unpin" : "Pin", systemImage: "pin") }
        Button { newName = p.name; renaming = p } label: { Label("Rename", systemImage: "pencil") }
        Button(role: .destructive) { deleting = p } label: { Label("Delete", systemImage: "trash") }
    }

    /// Same as New chat: the project is made at once and the request goes to the build computer.
    private func make() async {
        let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        creating = true
        defer { creating = false }
        let photos = attachments.photos, files = attachments.files
        if let p = await model.createProject(name: HomeView.name(from: text), mode: .quick, firstMessage: model.demo ? text : nil) {
            prompt = ""
            attachments = []
            path.append(p)
            if !model.demo { Task { await model.sendChat(text, slug: p.slug, milestoneId: nil, images: photos, files: files) } }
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
        guard model.demo, path.isEmpty, let s = LaunchOptions.screen, s.hasPrefix("workspace") || s.hasPrefix("roadmap"),
              let p = model.projects.visible.first else { return }
        path.append(p)
    }
}

/// The app that's building (or has a milestone in progress): its preview, the steps and progress.
struct HeroCard: View {
    var project: Project
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        let tint = AppTint.color(project.slug)
        let running = model.buildComputer.runningJob[project.slug] != nil
        let steps = ProjectSteps(project: project, model: model)
        HStack(alignment: .top, spacing: 16) {
            AppPreview(project: project, radius: 18, nameSize: 15)
                .frame(width: 118, height: 236)
            VStack(alignment: .leading, spacing: 0) {
                StatusLabel(text: running ? "Building" : "In progress", tint: tint)
                Text(project.name).tkFont(24, weight: .bold).foregroundStyle(t.text)
                    .lineLimit(2).padding(.top, 8)
                if let now = steps.current {
                    Text(now).tkFont(14).foregroundStyle(t.secondary).lineLimit(2).padding(.top, 2)
                }
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(steps.items.prefix(4).enumerated()), id: \.offset) { _, s in
                        HStack(spacing: 10) {
                            StepMark(state: s.kind, tint: tint)
                            Text(s.title).tkFont(15, weight: s.kind == .working ? .semibold : .regular)
                                .foregroundStyle(s.kind == .todo ? t.secondary : t.text).lineLimit(1)
                        }
                    }
                }
                .padding(.top, 16)
                Spacer(minLength: 14)
                if !steps.items.isEmpty {
                    SegmentBar(parts: steps.items.map { $0.kind == .done ? 1 : $0.kind == .working ? 0.5 : 0 }, tint: tint)
                    Text(steps.summary).tkFont(13).foregroundStyle(t.secondary).monospacedDigit().padding(.top, 8)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 236, alignment: .topLeading)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(radius: 28)
    }
}

/// A project's steps for the hero and live cards: its roadmap milestones, or the build's live lines.
struct ProjectSteps {
    struct Item { var title: String; var kind: StepMark.Kind }
    var items: [Item] = []
    var current: String?
    var summary = ""

    @MainActor
    init(project: Project, model: AppModel) {
        let milestones = model.roadmap(for: project.slug).milestones.sorted { $0.position < $1.position }
        let job = model.buildComputer.runningJob[project.slug]
        let lines = (model.buildComputer.events[project.slug] ?? []).filter { $0.jobId == job && $0.type != "needs_answer" }.map(\.text)
        if !milestones.isEmpty {
            items = milestones.map { Item(title: $0.title, kind: $0.status == .done ? .done : $0.status == .inProgress ? .working : .todo) }
            // Keep the step in progress in view: start just before it when the list is long.
            if let i = items.firstIndex(where: { $0.kind == .working }), i > 2 { items = Array(items.dropFirst(i - 2)) }
            let done = milestones.filter { $0.status == .done }.count
            summary = "\(done) of \(milestones.count) done"
            current = job != nil ? lines.last : milestones.first { $0.status == .inProgress }?.description
        } else if job != nil {
            let recent = Array(lines.suffix(4))
            items = recent.enumerated().map { Item(title: $0.element, kind: $0.offset == recent.count - 1 ? .working : .done) }
            summary = "Working"
        }
    }
}

/// One app in the Home grid: its preview, then its name and when it last changed.
struct AppTile: View {
    var project: Project
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        let running = model.buildComputer.runningJob[project.slug] != nil
        VStack(alignment: .leading, spacing: 0) {
            AppPreview(project: project, radius: 0, nameSize: 19)
                .frame(height: 190)
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(project.name).tkFont(16, weight: .semibold).foregroundStyle(t.text).lineLimit(1)
                    Text(running ? "Building…" : "Edited \(shortAgo(project.updatedAt))")
                        .tkFont(13).foregroundStyle(running ? AppTint.color(project.slug) : t.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                if project.pinned { Image(systemName: "pin.fill").tkFont(11).foregroundStyle(t.tertiary) }
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .cardSurface(radius: 24)
    }
}

/// The Home fuel gauge: a flat accent arc with the percent left inside.
struct FuelHeader: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    var body: some View {
        let fuel = model.prepaidFuel
        let tint: Color = (fuel.fraction ?? 1) <= 0.1 ? .orange : appearance.accentColor
        HStack(spacing: 12) {
            if let f = fuel.fraction {
                FuelArc(fraction: f, size: 56, lineWidth: 5, tint: tint, showsPercent: true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Fuel").tkFont(13, weight: .semibold)
                Text(fuel.label.map { "\($0) on OneProvider" } ?? "Your OneProvider balance shows here once Rocket can read it.")
                    .tkFont(12).foregroundStyle(.secondary).monospacedDigit()
            }
        }
        .padding(.leading, 12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Fuel: " + (fuel.label ?? "balance not read yet"))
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
    var size: CGFloat = 42
    @Environment(Appearance.self) private var appearance

    /// A plain initial: primary text on a neutral fill with a hairline, no colours.
    var body: some View {
        Text(String(name.prefix(1)).uppercased())
            .font(.system(size: size * 0.42, weight: .semibold, design: .rounded))
            .foregroundStyle(.primary)
            .frame(width: size, height: size)
            .background(Circle().fill(Color.primary.opacity(0.07)))
            .overlay(Circle().strokeBorder(Color.primary.opacity(0.1)))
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

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Bring in a project").tkFont(24, weight: .semibold)
                    Spacer()
                    GlassCircle(systemName: "xmark", label: "Close") { dismiss() }
                }
                .padding(.bottom, 4)
                Text("From a ZIP file or one of your GitHub repos.").tkFont(15).foregroundStyle(t.secondary)
                Picker("From", selection: $source) { ForEach(Source.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                    .pickerStyle(.segmented)
                    .padding(.top, 6)
                VStack(alignment: .leading, spacing: 0) {
                    TextField("Name (optional)", text: $name)
                        .tkFont(16).padding(.horizontal, 16).frame(minHeight: 54)
                    Rectangle().fill(t.hairline).frame(height: 1).padding(.leading, 16)
                    if source == .zip {
                        Button { picking = true } label: {
                            HStack {
                                Image(systemName: zip == nil ? "folder" : "doc.zipper").foregroundStyle(appearance.accentColor)
                                Text(zip?.name ?? "Choose a ZIP").foregroundStyle(t.text)
                                Spacer()
                                Image(systemName: "chevron.right").tkFont(12, weight: .semibold).foregroundStyle(t.tertiary)
                            }
                            .tkFont(16).padding(.horizontal, 16).frame(minHeight: 54).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    } else {
                        TextField("github.com/you/repo", text: $url)
                            .tkFont(16)
                            .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                            .padding(.horizontal, 16).frame(minHeight: 54)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(t.surface))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(t.hairline))
                Button {
                    working = true
                    Task {
                        let p = await model.importProject(name: finalName, zip: source == .zip ? zip?.data : nil,
                                                          githubURL: source == .github ? githubURL : nil)
                        working = false
                        if let p { done(p) }
                    }
                } label: {
                    Group { if working { ProgressView().tint(appearance.onAccent) } else { Text("Bring it in") } }
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(AccentPillStyle(height: 52))
                .disabled(!ready || working)
                .padding(.top, 8)
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .presentationCornerRadius(40)
        .presentationBackground(t.sheet)
        .sheet(isPresented: $picking) {
            // Every file shows; a folder comes in zipped, anything that isn't a ZIP is explained.
            DocumentPicker(multiple: false) { picked in
                guard let f = picked.first else { return }
                guard (f.name as NSString).pathExtension.lowercased() == "zip" else {
                    model.problem = FriendlyError("Pick a ZIP of the app, or its folder.", action: "OK"); return
                }
                if f.data.count > 100 * 1024 * 1024 { model.problem = FriendlyError("That ZIP is over 100 MB.", action: "OK"); return }
                zip = (f.name, f.data)
                if name.isEmpty { name = ((f.name as NSString).deletingPathExtension).replacingOccurrences(of: "-", with: " ").capitalized }
            }
            .ignoresSafeArea()
        }
    }

    /// Accepts "owner/repo", "github.com/owner/repo" or a full https address.
    private var githubURL: String {
        var u = url.trimmingCharacters(in: .whitespaces)
        if u.hasPrefix("http://") { u = "https://" + u.dropFirst(7) }
        if !u.hasPrefix("https://") { u = u.hasPrefix("github.com/") ? "https://" + u : "https://github.com/" + u }
        return u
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
            let u = githubURL.lowercased()
            return u.hasPrefix("https://github.com/") && u.split(separator: "/").count >= 4
        }
    }
}

/// The signing certificate ends soon (read from tekcor's own profile): an inline note 30, 7 and 1 day ahead.
/// Dismissing hides it until the next step.
struct CertificateBanner: View {
    @State private var days: Int? = LaunchOptions.screen == "home-cert-expiring" ? 6 : SigningProfile.load()?.daysLeft()
    @AppStorage("certWarnDismissedStep") private var dismissedStep = 0

    var body: some View {
        if let days, let text = CertificateWarning.message(daysLeft: days), dismissedStep != CertificateWarning.step(daysLeft: days) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(.orange)
                Text(text).tkFont(13).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Button { dismissedStep = CertificateWarning.step(daysLeft: days) } label: {
                    Image(systemName: "xmark").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                }
                .frame(minWidth: 32, minHeight: 32).accessibilityLabel("Hide")
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityIdentifier("certificateBanner")
        }
    }
}
