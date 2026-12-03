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
    @State private var renamingChat: (slug: String, id: String)?
    @State private var chatName = ""
    @State private var importing = LaunchOptions.screen == "home-import"
    @State private var settings = LaunchOptions.screen?.hasPrefix("settings") == true

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                FuelHeader().padding(.top, 8)
                if let warning = model.keyBalance?.warning() {
                    Button { settings = true } label: {
                        Label(warning, systemImage: "key.fill")
                            .tkFont(13).foregroundStyle(.orange)
                            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 10).padding(.leading, 13).padding(.trailing, 24)
                }
                ForEach([model.e2bCredit.warning, model.spendGap].compactMap { $0 }, id: \.self) { w in
                    Button { settings = true } label: {
                        Label(w, systemImage: "exclamationmark.circle")
                            .tkFont(13).foregroundStyle(.orange)
                            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 10).padding(.leading, 13).padding(.trailing, 24)
                }
                CertificateBanner()
                    .padding(.top, 10).padding(.horizontal, 4)
                let list = model.projects.visible.filter(\.pinned) + model.projects.visible.filter { !$0.pinned }
                if list.isEmpty {
                    Text("Tap New and describe an app. tekcor plans it, builds it and keeps it on your GitHub.")
                        .tkFont(15).foregroundStyle(t.secondary)
                        .padding(.top, 14).padding(.leading, 13).padding(.trailing, 40)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(alignment: .leading, spacing: 22) {
                        ForEach(list) { projectBlock($0, t) }
                    }
                    .padding(.top, 28)
                }
            }
            .padding(.horizontal, 18)
        }
        .scrollIndicators(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .navigationTitle(greeting)
        .navigationBarTitleDisplayMode(.large)
        .toolbar { ToolbarItemGroup(placement: .topBarTrailing) { topBar } }
        .sheet(isPresented: $importing) {
            ImportSheet { p in importing = false; path.append(p) }
        }
        .sheet(isPresented: $settings) { SettingsSheet() }
        .alert("Rename project", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Name", text: $newName)
            Button("Save") { if let r = renaming { model.rename(r, to: newName) }; renaming = nil }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
        .alert("Rename chat", isPresented: Binding(get: { renamingChat != nil }, set: { if !$0 { renamingChat = nil } })) {
            TextField("Name", text: $chatName)
            Button("Save") { if let c = renamingChat { model.renameChat(c.slug, c.id, to: chatName) }; renamingChat = nil }
            Button("Cancel", role: .cancel) { renamingChat = nil }
        }
        .confirmationDialog(deleting.map { "Delete “\($0.name)”?" } ?? "", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
            Button("Delete project", role: .destructive) { if let p = deleting { model.delete(p) }; deleting = nil }
            Button("Cancel", role: .cancel) { deleting = nil }
        } message: {
            Text("Its chats, roadmap and Canvas are removed from tekcor. The app's own GitHub repository is archived, not deleted, so the code is never lost.")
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

    private var topBar: some View {
        Group {
            Button { settings = true } label: {
                HStack(spacing: 6) {
                    Image(systemName: "fuelpump.fill").foregroundStyle(appearance.accentColor)
                    Text(fuelLeft).monospacedDigit()
                }
                .tkFont(15, weight: .semibold)
            }
            .accessibilityLabel("Fuel left this month: \(fuelLeft)")
            Button { importing = true } label: { Image(systemName: "tray.and.arrow.down") }
                .accessibilityLabel("Bring in a project")
            Button { settings = true } label: { Image(systemName: "ellipsis") }
                .accessibilityLabel("Settings")
                .accessibilityIdentifier("settingsButton")
        }
    }

    private var fuelLeft: String {
        guard let cap = model.settings.monthlyCapUsd else { return "Set cap" }
        return String(format: "$%.0f", max(0, cap - model.spentThisMonth))
    }

    private var greeting: String {
        let first = model.user?.name?.split(separator: " ").first.map(String.init) ?? model.user?.login
        return first.map { "Hello, \($0)" } ?? "Hello"
    }

    @ViewBuilder
    private func projectBlock(_ p: Project, _ t: TK) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Menu {
                Button { path.append(p) } label: { Label("Open", systemImage: "arrow.up.right") }
                Button { model.togglePin(p) } label: { Label(p.pinned ? "Unpin" : "Pin", systemImage: "pin") }
                Button { newName = p.name; renaming = p } label: { Label("Rename", systemImage: "pencil") }
                Button(role: .destructive) { deleting = p } label: { Label("Delete", systemImage: "trash") }
            } label: {
                HStack(spacing: 12) {
                    ProjectBadge(name: p.name, size: 36)
                    Text(p.name).tkFont(16, weight: .semibold).foregroundStyle(t.text)
                    Image(systemName: "chevron.down").tkFont(11, weight: .semibold).foregroundStyle(t.tertiary)
                    if p.pinned { Image(systemName: "pin.fill").tkFont(11).foregroundStyle(appearance.accentColor) }
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(p.name) project menu")
            .contextMenu { projectMenu(p) }
            .swipeToDelete("Delete project") { deleting = p }
            Button { path.append(p) } label: {
                Label("New chat", systemImage: "plus").tkFont(15, weight: .medium)
                    .foregroundStyle(appearance.accentText)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.horizontal, 16)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(t.surface))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(t.hairline))
            }
            .buttonStyle(.plain)
            // No chats left (one was deleted, whole): no chat row at all, only New chat above.
            if !model.chats(p.slug).isEmpty {
                Button { path.append(p) } label: {
                    HStack {
                        Text(lastLine(p)).tkFont(15).foregroundStyle(t.text).lineLimit(1)
                        Spacer(minLength: 12)
                        Text(ago(p.updatedAt)).tkFont(12).foregroundStyle(t.tertiary)
                    }
                    .frame(minHeight: 44).padding(.horizontal, 16)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(t.surface))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(t.hairline))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open \(p.name)")
                .contextMenu { chatMenu(p) }
                .swipeToDelete("Delete chat") { model.deleteChat(p.slug, model.chatKey(p.slug)) }
            }
        }
    }

    @ViewBuilder
    private func projectMenu(_ p: Project) -> some View {
        Button { path.append(p) } label: { Label("Open", systemImage: "arrow.up.right") }
        Button { model.togglePin(p) } label: { Label(p.pinned ? "Unpin" : "Pin", systemImage: "pin") }
        Button { newName = p.name; renaming = p } label: { Label("Rename", systemImage: "pencil") }
        Button(role: .destructive) { deleting = p } label: { Label("Delete", systemImage: "trash") }
    }

    @ViewBuilder
    private func chatMenu(_ p: Project) -> some View {
        let key = model.chatKey(p.slug)
        Button { path.append(p) } label: { Label("Open", systemImage: "arrow.up.right") }
        Button { chatName = model.currentChat(p.slug)?.title ?? ""; renamingChat = (p.slug, key) } label: { Label("Rename", systemImage: "pencil") }
        Button(role: .destructive) { model.deleteChat(p.slug, key) } label: { Label("Delete", systemImage: "trash") }
    }

    private func lastLine(_ p: Project) -> String {
        // A chat you named shows its name.
        if let c = model.currentChat(p.slug), !["First chat", "New chat"].contains(c.title) { return c.title }
        if let m = (model.threads[model.chatKey(p.slug)] ?? []).last(where: { $0.role == .owner }) { return m.text }
        return "\(p.mode.title) Build"
    }

    private func ago(_ d: Date) -> String {
        let s = max(0, Date().timeIntervalSince(d))
        if s < 60 { return "now" }
        if s < 3600 { return "\(Int(s / 60))m ago" }
        if s < 86400 { return "\(Int(s / 3600))h ago" }
        return "\(Int(s / 86400))d ago"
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

/// The Home fuel gauge: a flat accent arc with the percent left inside.
struct FuelHeader: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    var body: some View {
        let cap = model.settings.monthlyCapUsd
        let left = cap.map { max(0, 1 - model.spentThisMonth / max($0, 0.01)) } ?? 0
        let state = Spending.capState(spent: model.spentThisMonth, cap: cap)
        let tint: Color = { switch state { case .warning: return .orange; case .stopped: return .red; default: return appearance.accentColor } }()
        HStack(spacing: 12) {
            FuelArc(fraction: left, size: 56, lineWidth: 5, tint: tint, showsPercent: cap != nil)
            VStack(alignment: .leading, spacing: 2) {
                Text("Fuel").tkFont(13, weight: .semibold)
                Text(cap.map { String(format: "$%.0f of $%.0f left", max(0, $0 - model.spentThisMonth), $0) } ?? "Set a monthly cap")
                    .tkFont(12).foregroundStyle(.secondary).monospacedDigit()
            }
        }
        .padding(.leading, 12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cap.map { String(format: "$%.2f left of $%.0f this month", max(0, $0 - model.spentThisMonth), $0) } ?? "Set a monthly cap to start")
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
