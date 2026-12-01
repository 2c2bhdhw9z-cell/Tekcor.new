import SwiftUI
import TekcorCore

struct ChatTab: View {
    let project: Project
    @Binding var openMilestoneId: String?
    @Binding var showRoadmap: Bool
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @State private var draft = ""
    @State private var attachments: [Attachment] = []
    @State private var skill: String?
    @State private var showContext = LaunchOptions.screen == "workspace-context"
    @State private var goBackTo: ChatMessage?

    var body: some View {
        let milestone = model.roadmap(for: project.slug).milestones.first { $0.id == openMilestoneId }
        VStack(spacing: 0) {
            if let milestone {
                HStack(spacing: 8) {
                    Text("ROADMAP MILESTONE").font(.caption2.weight(.bold)).kerning(0.8).foregroundStyle(appearance.accentText)
                    Text(milestone.title).font(.caption.weight(.semibold)).lineLimit(1)
                    Spacer()
                    Button { openMilestoneId = nil } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                        .frame(minWidth: 44, minHeight: 32)
                }
                .padding(.horizontal, 16).padding(.vertical, 6)
                .background(appearance.accentColor.opacity(0.10))
            }
            if model.chats(project.slug).count > 1 { ChatSwitcher(slug: project.slug).padding(.top, 2) }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    let msgs = model.threads[model.chatKey(project.slug)] ?? []
                    if msgs.isEmpty {
                        Text("Describe what you want, and tekcor plans and builds it here.")
                            .font(.subheadline).foregroundStyle(.secondary).padding(.top, 40).frame(maxWidth: .infinity)
                    }
                    ForEach(msgs) { m in
                        MessageRow(message: m, slug: project.slug, canGoBack: model.currentChat(project.slug)?.isFork != true,
                                   fork: { Task { await model.forkChat(project.slug, from: m) } },
                                   goBack: { goBackTo = m })
                    }
                    let count = model.roadmap(for: project.slug).milestones.count
                    if count > 0 {
                        RoadmapEventRow(text: "\(count) milestones on the", link: "roadmap") { showRoadmap = true }
                    }
                    if model.buildComputer.runningJob[project.slug] != nil {
                        WorkingCard(slug: project.slug)
                    }
                    if !buildComputerReady { BuildComputerCard() }
                }
                .padding(16)
            }
            .defaultScrollAnchor(.bottom)
            if let milestone {
                Text(milestone.description)
                    .font(.footnote).lineLimit(2)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .foregroundStyle(appearance.onAccent)
                    .background(appearance.accentColor.opacity(0.9), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 12)
            }
            if draft.hasPrefix("/") {
                SkillPicker(query: String(draft.dropFirst())) { picked in
                    skill = picked
                    draft = ""
                }
                .padding(.horizontal, 12).padding(.bottom, 6)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if let skill {
                HStack(spacing: 6) {
                    Image(systemName: "wand.and.stars").font(.caption.weight(.bold))
                    Text("Using the skill “\(skill)”").font(.caption.weight(.semibold))
                    Button { self.skill = nil } label: { Image(systemName: "xmark.circle.fill") }
                        .frame(minWidth: 32, minHeight: 32).accessibilityLabel("Stop using \(skill)")
                }
                .foregroundStyle(appearance.accentText)
                .padding(.horizontal, 12).padding(.vertical, 4)
                .background(appearance.accentColor.opacity(0.14), in: Capsule())
                .padding(.bottom, 4)
            }
            Composer(draft: $draft, attachments: $attachments, placeholder: "Ask for a change…",
                     canSend: model.buildComputer.runningJob[project.slug] == nil && !draft.hasPrefix("/"),
                     memory: contextUsed, onMemory: { showContext = true }, slug: project.slug) {
                let text = draft
                let use = skill
                let photos = attachments.photos, files = attachments.files
                draft = ""
                skill = nil
                attachments = []
                Task { await model.sendChat(text, slug: project.slug, milestoneId: openMilestoneId, skill: use, images: photos, files: files) }
            }
            .padding(.horizontal, 12).padding(.bottom, 8)
            .popover(isPresented: $showContext, arrowEdge: .bottom) {
                ContextPopover(fraction: contextUsed, parts: contextBreakdown, sumUp: {
                    showContext = false
                    Task { await model.sendChat("Sum up this chat so far in a short note we can keep building from.", slug: project.slug, milestoneId: openMilestoneId) }
                }, continueChat: {
                    showContext = false
                    Task { await model.continueInNewChat(project.slug) }
                })
                .presentationCompactAdaptation(.popover)
            }
        }
        .confirmationDialog("Go back to this point?", isPresented: Binding(get: { goBackTo != nil }, set: { if !$0 { goBackTo = nil } }), titleVisibility: .visible) {
            Button("Go back") { if let m = goBackTo { Task { await model.goBack(project.slug, to: m) } }; goBackTo = nil }
            Button("Cancel", role: .cancel) { goBackTo = nil }
        } message: {
            Text("The app's files go back to how they were after this reply. It's saved as a new checkpoint, so later work isn't lost and you can go forward again.")
        }
        .overlay { if model.busy { ProgressView().padding(20).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16)) } }
        .animation(.snappy, value: draft.hasPrefix("/"))
        .onAppear {
            if model.demo, LaunchOptions.screen == "workspace-skills" { draft = "/" }
            if model.demo, LaunchOptions.screen == "workspace-markup", attachments.isEmpty {
                draft = "Make this button bigger"
                let size = CGSize(width: 390, height: 700)
                let img = UIGraphicsImageRenderer(size: size).image { ctx in
                    UIColor(white: 0.1, alpha: 1).setFill(); ctx.fill(CGRect(origin: .zero, size: size))
                    UIColor(white: 0.2, alpha: 1).setFill()
                    for i in 0..<4 { UIBezierPath(roundedRect: CGRect(x: 24, y: 120 + CGFloat(i) * 110, width: 342, height: 90), cornerRadius: 18).fill() }
                    UIColor(red: 0.72, green: 0.82, blue: 0.51, alpha: 1).setFill()
                    UIBezierPath(roundedRect: CGRect(x: 140, y: 600, width: 110, height: 36), cornerRadius: 18).fill()
                    ("Scores" as NSString).draw(at: CGPoint(x: 24, y: 60), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 30), .foregroundColor: UIColor.white])
                }
                attachments = [Composer.attachment(jpeg: img.jpegData(compressionQuality: 0.8) ?? Data(), image: img)]
            }
            if model.demo, LaunchOptions.screen == "workspace-photos", attachments.isEmpty {
                draft = "Make the header match these"
                attachments = [UIColor.systemTeal, .systemOrange, .systemPurple].map { c in
                    let img = UIGraphicsImageRenderer(size: CGSize(width: 120, height: 120)).image { ctx in
                        c.setFill(); ctx.fill(CGRect(x: 0, y: 0, width: 120, height: 120))
                    }
                    return Attachment(jpeg: img.jpegData(compressionQuality: 0.8) ?? Data(), thumb: img)
                }
            }
        }
        .task {
            await model.loadThread(project.slug)
            await model.loadSkills(project.slug)
            await model.loadContextParts(project.slug)
        }
    }

    private var buildComputerReady: Bool { model.buildComputer.isReady }

    /// How close this chat is to its summing-up point (rule 46), estimated from the text so far.
    private var contextUsed: Double {
        if model.demo, LaunchOptions.screen == "workspace-context" { return 0.72 }
        let text = (model.threads[model.chatKey(project.slug)] ?? []).map(\.text).joined(separator: "\n")
        let used = Compaction.estimateTokens(text) + (model.contextParts[project.slug].map { $0.reduce(0) { $0 + $1.tokens } } ?? 6_000)
        return Compaction.meterFill(used: used, point: Compaction.point(context: nil, replyBudget: 16_000))
    }

    /// The chat itself plus each part the build computer reported, biggest first.
    private var contextBreakdown: [ContextPart] {
        let text = (model.threads[model.chatKey(project.slug)] ?? []).map(\.text).joined(separator: "\n")
        let chat = model.demo && LaunchOptions.screen == "workspace-context" ? 54_000 : Compaction.estimateTokens(text)
        let parts = [ContextPart(id: "messages", tokens: chat)] + (model.contextParts[project.slug] ?? [])
        return parts.filter { $0.tokens > 0 }.sorted { $0.tokens > $1.tokens }
    }
}

/// Tapping the context ring: how full the AI's memory is, and a way to make room.
struct ContextPopover: View {
    var fraction: Double
    var parts: [ContextPart] = []
    var sumUp: () -> Void
    var continueChat: (() -> Void)? = nil
    @Environment(Appearance.self) private var appearance

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ContextRing(fraction: fraction, size: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Chat memory").tkFont(15, weight: .semibold)
                    Text("\(Int((fraction * 100).rounded()))% of this chat's memory used").tkFont(12).foregroundStyle(.secondary)
                }
            }
            if parts.count > 1 {
                let total = max(1, parts.reduce(0) { $0 + $1.tokens })
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(parts) { p in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(p.label).tkFont(12)
                                Spacer()
                                Text("\(Int((Double(p.tokens) / Double(total) * 100).rounded()))%").tkFont(12).foregroundStyle(.secondary).monospacedDigit()
                            }
                            FuelBar(fraction: Double(p.tokens) / Double(total), tint: appearance.accentColor, height: 4)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                Text("Shares of what's sent with each message. Everything but the chat comes along every time.")
                    .tkFont(11).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
            }
            Text("Long chats fill up. Summing up keeps what matters and makes room.")
                .tkFont(12).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Button(action: sumUp) { Text("Sum up now").frame(maxWidth: .infinity) }
                .buttonStyle(AccentPillStyle(height: 40))
            if let continueChat {
                Button(action: continueChat) {
                    Text("Continue in a new chat").tkFont(15, weight: .semibold).frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.plain)
                .background(Capsule().fill(Color.primary.opacity(0.08)))
            }
        }
        .padding(18)
        .frame(width: 290)
    }
}

struct MessageRow: View {
    let message: ChatMessage
    var slug: String = ""
    var canGoBack = true
    var fork: (() -> Void)? = nil
    var goBack: (() -> Void)? = nil
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @State private var showSummary = false

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        switch message.role {
        case .system: notice(t)
        case .summary: summary(t)
        default:
            HStack {
                if message.role == .owner {
                    Spacer(minLength: 56)
                    Text(message.text)
                        .tkFont(16)
                        .padding(.horizontal, 16).padding(.vertical, 11)
                        .foregroundStyle(t.text)
                        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(t.raised))
                        .contextMenu { menu }
                } else {
                    Text(Self.rich(message.text))
                        .tkFont(16).lineSpacing(3)
                        .foregroundStyle(t.text)
                        .contextMenu { menu }
                    Spacer(minLength: 24)
                }
            }
        }
    }

    /// The AI's replies may carry simple markdown and links (like a published app's address).
    static func rich(_ s: String) -> AttributedString {
        let opts = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        if var a = try? AttributedString(markdown: s, options: opts) {
            // Plain addresses become tappable too.
            if let det = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
                let plain = String(a.characters)
                for m in det.matches(in: plain, range: NSRange(plain.startIndex..., in: plain)) {
                    guard let url = m.url, let r = Range(m.range, in: plain),
                          let lo = AttributedString.Index(r.lowerBound, within: a), let hi = AttributedString.Index(r.upperBound, within: a) else { continue }
                    if a[lo..<hi].link == nil { a[lo..<hi].link = url }
                }
            }
            return a
        }
        return AttributedString(s)
    }

    @ViewBuilder private var menu: some View {
        Button { UIPasteboard.general.string = message.text } label: { Label("Copy", systemImage: "doc.on.doc") }
        ShareLink(item: message.text) { Label("Share", systemImage: "square.and.arrow.up") }
        if let fork, !model.demo { Button(action: fork) { Label("Fork from here", systemImage: "arrow.triangle.branch") } }
        if message.commitSha != nil, canGoBack, let goBack, !model.demo {
            Button(action: goBack) { Label("Go back to this point", systemImage: "clock.arrow.circlepath") }
        }
    }

    /// "Continued in …" / "Forked from …": tap to open the linked chat.
    private func notice(_ t: TK) -> some View {
        let chat = model.currentChat(slug)
        let target = message.text.hasPrefix("Continued in") ? chat?.continuedIn : message.text.hasPrefix("Forked from") ? chat?.forkedFrom : nil
        return Button { if let target { Task { await model.openChat(slug, target) } } } label: {
            HStack(spacing: 6) {
                Image(systemName: message.text.hasPrefix("Forked") ? "arrow.triangle.branch" : message.text.hasPrefix("Went back") ? "clock.arrow.circlepath" : "arrow.right.circle")
                Text(message.text).multilineTextAlignment(.center)
                if target != nil { Image(systemName: "chevron.right").tkFont(10, weight: .semibold) }
            }
            .tkFont(13).foregroundStyle(t.secondary)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain).disabled(target == nil)
    }

    /// The carried-over summary at the top of a continued chat.
    private func summary(_ t: TK) -> some View {
        let parts = message.text.components(separatedBy: "\n\n")
        let head = parts.first ?? ""
        let body = parts.dropFirst().joined(separator: "\n\n")
        let from = model.currentChat(slug)?.continuedFrom
        return VStack(alignment: .leading, spacing: 8) {
            Button { if let from { Task { await model.openChat(slug, from) } } } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.left.circle")
                    Text(head)
                    Spacer(minLength: 0)
                }
                .tkFont(13, weight: .semibold).foregroundStyle(t.secondary)
            }
            .buttonStyle(.plain).disabled(from == nil)
            if !body.isEmpty {
                Text(body).tkFont(13).foregroundStyle(t.text.opacity(0.8)).lineLimit(showSummary ? nil : 3)
                Button(showSummary ? "Show less" : "Read the summary") { withAnimation(.snappy) { showSummary.toggle() } }
                    .tkFont(13, weight: .semibold).foregroundStyle(appearance.accentText)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(t.raised.opacity(0.6)))
    }
}

/// Picks which of the project's chats is on screen (shown once a project has more than one).
struct ChatSwitcher: View {
    let slug: String
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @State private var renaming = false
    @State private var name = ""

    var body: some View {
        let current = model.currentChat(slug)
        Menu {
            ForEach(model.chats(slug)) { c in
                Button { Task { await model.openChat(slug, c.id) } } label: {
                    if c.id == model.chatKey(slug) { Label(c.title, systemImage: "checkmark") }
                    else { Label(c.title, systemImage: c.isFork ? "arrow.triangle.branch" : "bubble.left") }
                }
            }
            Divider()
            Button { name = current?.title ?? ""; renaming = true } label: { Label("Rename this chat", systemImage: "pencil") }
            Button(role: .destructive) { model.deleteChat(slug, model.chatKey(slug)) } label: { Label("Delete this chat", systemImage: "trash") }
        } label: {
            HStack(spacing: 6) {
                if current?.isFork == true { Image(systemName: "arrow.triangle.branch").tkFont(12, weight: .semibold) }
                Text(current?.title ?? "First chat").tkFont(13, weight: .semibold).lineLimit(1)
                Image(systemName: "chevron.down").tkFont(10, weight: .bold)
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 14).frame(height: 32)
            .glassEffect(.regular.interactive(), in: Capsule())
        }
        .accessibilityLabel("Chats")
        .alert("Rename chat", isPresented: $renaming) {
            TextField("Name", text: $name)
            Button("Save") { model.renameChat(slug, model.chatKey(slug), to: name) }
            Button("Cancel", role: .cancel) {}
        }
    }
}

/// UI-event rows ("5 milestones added to roadmap") are part of the screen, never the transcript (rule 26).
struct RoadmapEventRow: View {
    var text: String
    var link: String
    var open: () -> Void
    @Environment(Appearance.self) private var appearance

    var body: some View {
        Button(action: open) {
            HStack(spacing: 8) {
                Image(systemName: "map.fill").foregroundStyle(appearance.accentColor)
                Text(text).foregroundStyle(.secondary)
                Text(link).fontWeight(.semibold).foregroundStyle(.primary)
                Image(systemName: "chevron.right").tkFont(11, weight: .semibold).foregroundStyle(.tertiary)
            }
            .tkFont(14)
            .padding(.horizontal, 16).frame(minHeight: 44)
            .glassEffect(.regular.interactive(), in: Capsule())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }
}

/// Live progress of one change, with Ask First cards (Approve / Not now) and Stop.
struct WorkingCard: View {
    let slug: String
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    var body: some View {
        let job = model.buildComputer.runningJob[slug]
        let evs = (model.buildComputer.events[slug] ?? []).filter { $0.jobId == job }
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                ProgressView()
                Text("Building…").font(.subheadline.weight(.semibold))
                Spacer()
                Button("Stop") { Task { await model.stopChat(slug: slug) } }.frame(minWidth: 44, minHeight: 44)
            }
            ForEach(evs.suffix(6)) { ev in
                if ev.type == "needs_answer" {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(ev.text).font(.footnote)
                        HStack {
                            Button("Approve") { Task { await model.buildComputer.answer(ev, approve: true) } }
                                .buttonStyle(AccentButtonStyle())
                            Button("Not now") { Task { await model.buildComputer.answer(ev, approve: false) } }
                                .frame(minHeight: 44)
                        }
                    }
                } else {
                    Text(ev.text).font(.caption.monospaced()).foregroundStyle(.secondary).lineLimit(2)
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.primary.opacity(0.06)))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
    }
}

/// Shown until the build computer is running. It sets itself up on the first request; progress shows here.
struct BuildComputerCard: View {
    /// In a chat the card only shows while getting ready or after a problem; Settings shows it always.
    var alwaysShow = false
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @State private var showDetails = false

    var body: some View {
        let bc = model.buildComputer
        switch bc.status {
        case .working(let step):
            HStack(spacing: 12) {
                ProgressView()
                VStack(alignment: .leading, spacing: 2) {
                    Text("Getting ready to build").tkFont(15, weight: .semibold)
                    Text(step.components(separatedBy: "\n").first ?? step).tkFont(13).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .modifier(CardChrome())
        case .failed(let why):
            VStack(alignment: .leading, spacing: 12) {
                Text("Couldn't get ready to build").tkFont(15, weight: .semibold)
                Text(plain(why)).tkFont(14).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Button { Task { await model.retryBuildComputer() } } label: { Text("Try again").frame(maxWidth: .infinity) }
                    .buttonStyle(AccentPillStyle(height: 44))
                DisclosureGroup("Details", isExpanded: $showDetails) {
                    Text(bc.failureDetail ?? why).tkFont(12, design: .monospaced).foregroundStyle(.secondary)
                        .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
                }
                .tkFont(13, weight: .medium).tint(.secondary)
            }
            .modifier(CardChrome())
        case .ready:
            if alwaysShow {
                HStack {
                    Label("Ready to build", systemImage: "checkmark.circle.fill").foregroundStyle(TK.done).tkFont(15, weight: .medium)
                    Spacer()
                }
                .modifier(CardChrome())
            }
        case .notSetUp:
            if alwaysShow {
                VStack(alignment: .leading, spacing: 10) {
                    if let b = bc.blocker(for: model) {
                        Text(b).tkFont(14).foregroundStyle(.secondary)
                    } else {
                        Text("Gets ready by itself when you send a message.").tkFont(14).foregroundStyle(.secondary)
                        Button("Get ready now") { Task { await model.retryBuildComputer() } }
                            .tkFont(15, weight: .semibold).foregroundStyle(appearance.accentText)
                    }
                }
                .modifier(CardChrome())
            }
        }
    }

    /// Keep service names out of the headline; the full text stays under Details.
    private func plain(_ s: String) -> String {
        let first = s.components(separatedBy: "\n").first ?? s
        let technical = ["E2B", "sandbox", "template", "HTTP", "Secret"]
        return technical.contains(where: { first.localizedCaseInsensitiveContains($0) }) ? "Something went wrong while starting up. Try again; if it keeps happening, open Details." : first
    }
}

private struct CardChrome: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.primary.opacity(0.06)))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
    }
}

/// Typing "/" in the chat bar lists the skills that are switched on for this project (step 9).
struct SkillPicker: View {
    var query: String
    var pick: (String) -> Void
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    var body: some View {
        let q = query.lowercased()
        let list = model.skills.filter { !$0.off && (q.isEmpty || $0.name.contains(q) || $0.description.lowercased().contains(q)) }
        VStack(alignment: .leading, spacing: 0) {
            Label("Skills", systemImage: "wand.and.stars").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                .padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 6)
            if list.isEmpty {
                Text(model.skills.isEmpty ? "Skills show up after your first message." : "No skill matches “\(query)”.")
                    .font(.footnote).foregroundStyle(.secondary).padding(14)
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(list) { s in
                        Button { pick(s.name) } label: {
                            HStack(spacing: 12) {
                                Image(systemName: s.scope == "builtin" ? "sparkles" : "person.crop.square")
                                    .font(.system(size: 16, weight: .regular)).foregroundStyle(.secondary)
                                    .frame(width: 32, height: 32)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("/\(s.name)").font(.subheadline.weight(.semibold).monospaced()).foregroundStyle(.primary)
                                    Text(s.description).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .frame(minHeight: 52)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxHeight: 260)
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.primary.opacity(0.06)))
    }
}
