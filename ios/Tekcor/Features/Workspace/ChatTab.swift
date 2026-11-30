import SwiftUI
import TekcorCore

struct ChatTab: View {
    let project: Project
    @Binding var openMilestoneId: String?
    @Binding var showRoadmap: Bool
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @State private var draft = ""
    @State private var mode: BuildMode = .guided
    @State private var skill: String?
    @State private var showContext = LaunchOptions.screen == "workspace-context"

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
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    let msgs = model.threads[project.slug] ?? []
                    if msgs.isEmpty {
                        Text("Describe what you want, and tekcor plans and builds it here.")
                            .font(.subheadline).foregroundStyle(.secondary).padding(.top, 40).frame(maxWidth: .infinity)
                    }
                    ForEach(msgs) { MessageRow(message: $0) }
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
            Composer(draft: $draft, mode: $mode, placeholder: "Ask for a change… (type / for skills)",
                     canSend: model.buildComputer.runningJob[project.slug] == nil && !draft.hasPrefix("/"),
                     context: contextUsed, onContext: { showContext = true },
                     onPlus: { draft = "/" }) {
                let text = draft
                let use = skill
                draft = ""
                skill = nil
                Task { await model.sendChat(text, slug: project.slug, milestoneId: openMilestoneId, skill: use) }
            }
            .padding(.horizontal, 12).padding(.bottom, 8)
            .popover(isPresented: $showContext, arrowEdge: .bottom) {
                ContextPopover(fraction: contextUsed) {
                    showContext = false
                    Task { await model.sendChat("Sum up this chat so far in a short note we can keep building from.", slug: project.slug, milestoneId: openMilestoneId) }
                }
                .presentationCompactAdaptation(.popover)
            }
        }
        .animation(.snappy, value: draft.hasPrefix("/"))
        .onAppear {
            mode = project.mode
            if model.demo, LaunchOptions.screen == "workspace-skills" { draft = "/" }
        }
        .task {
            await model.loadThread(project.slug)
            await model.loadSkills(project.slug)
        }
    }

    private var buildComputerReady: Bool { model.buildComputer.isReady }

    /// How close this chat is to its summing-up point (rule 46), estimated from the text so far.
    private var contextUsed: Double {
        let text = (model.threads[project.slug] ?? []).map(\.text).joined(separator: "\n")
        let used = Compaction.estimateTokens(text) + 6_000   // rules, notes and the skill list ride along
        return Compaction.meterFill(used: used, point: Compaction.point(context: nil, replyBudget: 16_000))
    }
}

/// Tapping the context ring: how full the AI's memory is, and a way to make room.
struct ContextPopover: View {
    var fraction: Double
    var sumUp: () -> Void
    @Environment(Appearance.self) private var appearance

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ContextRing(fraction: fraction, size: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("AI memory").font(.system(size: 15, weight: .semibold))
                    Text("\(Int((fraction * 100).rounded()))% of this chat's memory used").font(.system(size: 12)).foregroundStyle(.secondary)
                }
            }
            Text("Long chats fill the AI's memory. Summing up keeps what matters and frees the rest.")
                .font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Button(action: sumUp) { Text("Sum up now").frame(maxWidth: .infinity) }
                .buttonStyle(AccentPillStyle(height: 40))
        }
        .padding(18)
        .frame(width: 290)
    }
}

struct MessageRow: View {
    let message: ChatMessage
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        HStack {
            if message.role == .owner {
                Spacer(minLength: 56)
                Text(message.text)
                    .font(.system(size: 16))
                    .padding(.horizontal, 16).padding(.vertical, 11)
                    .foregroundStyle(t.text)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(t.raised))
                    .textSelection(.enabled)
            } else {
                Text(message.text)
                    .font(.system(size: 16)).lineSpacing(3)
                    .foregroundStyle(t.text)
                    .textSelection(.enabled)
                Spacer(minLength: 24)
            }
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
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(.tertiary)
            }
            .font(.system(size: 14))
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
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    var body: some View {
        let bc = model.buildComputer
        VStack(alignment: .leading, spacing: 10) {
            Label("AI building runs on your own build computer (an E2B sandbox).", systemImage: "cpu")
                .font(.footnote.weight(.semibold))
            switch bc.status {
            case .working(let step):
                HStack { ProgressView(); Text(step).font(.footnote) }
            case .failed(let why):
                Text(why).font(.footnote).foregroundStyle(.secondary)
                Button("Try again") { Task { await model.retryBuildComputer() } }.buttonStyle(AccentButtonStyle())
            default:
                if let b = bc.blocker(for: model) {
                    Text(b).font(.footnote).foregroundStyle(.secondary)
                } else {
                    Text("It sets itself up when you send a request (a few minutes the first time). Nothing to do on GitHub.").font(.footnote).foregroundStyle(.secondary)
                    Button("Start it now") { Task { await model.retryBuildComputer() } }.buttonStyle(SecondaryButtonStyle())
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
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
                Text(model.skills.isEmpty ? "Skills show here once your build computer is running." : "No skill matches “\(query)”.")
                    .font(.footnote).foregroundStyle(.secondary).padding(14)
            }
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(list.prefix(8)) { s in
                        Button { pick(s.name) } label: {
                            HStack(spacing: 12) {
                                IconTile(systemName: s.scope == "builtin" ? "sparkles" : "person.crop.square", size: 32,
                                         tint: s.scope == "builtin" ? nil : .indigo)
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
