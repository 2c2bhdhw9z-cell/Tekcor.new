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
                LazyVStack(alignment: .leading, spacing: 12) {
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
            ChatBar(draft: $draft, mode: $mode, canSend: buildComputerReady && model.buildComputer.runningJob[project.slug] == nil) {
                let text = draft
                draft = ""
                Task { await model.sendChat(text, slug: project.slug, milestoneId: openMilestoneId) }
            }
        }
        .onAppear { mode = project.mode }
    }

    private var buildComputerReady: Bool { model.buildComputer.isReady }
}

struct MessageRow: View {
    let message: ChatMessage
    @Environment(Appearance.self) private var appearance

    var body: some View {
        HStack {
            if message.role == .owner { Spacer(minLength: 40) }
            Text(message.text)
                .font(.body)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .foregroundStyle(message.role == .owner ? appearance.onAccent : .primary)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(message.role == .owner ? AnyShapeStyle(appearance.accentGradient) : AnyShapeStyle(Color(uiColor: .secondarySystemGroupedBackground))))
                .textSelection(.enabled)
            if message.role != .owner { Spacer(minLength: 40) }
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
        HStack(spacing: 4) {
            Image(systemName: "map").font(.caption)
            Text(text).font(.footnote)
            Button(link, action: open).font(.footnote.weight(.semibold)).foregroundStyle(appearance.accentText)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 32)
    }
}

/// One rounded chat bar: attach, Quick/Guided switch, a mini fuel gauge, Send (Part 2, rule 2).
struct ChatBar: View {
    @Binding var draft: String
    @Binding var mode: BuildMode
    var canSend: Bool
    var send: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Ask for a change…", text: $draft, axis: .vertical)
                .lineLimit(1...5)
                .accessibilityIdentifier("chatField")
            HStack(spacing: 10) {
                ModePill(mode: $mode)
                Spacer()
                FuelGauge(spent: model.spentThisMonth, cap: model.settings.monthlyCapUsd, compact: true)
                Button(action: send) {
                    Image(systemName: "arrow.up").font(.system(size: 16, weight: .bold))
                        .foregroundStyle(sendEnabled ? appearance.onAccent : Color.secondary)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(sendEnabled ? AnyShapeStyle(appearance.accentGradient) : AnyShapeStyle(Color(uiColor: .tertiarySystemFill))))
                        .shadow(color: sendEnabled ? appearance.accentColor.opacity(0.4) : .clear, radius: 8, y: 3)
                }
                .buttonStyle(.plain)
                .disabled(!sendEnabled)
                .accessibilityLabel("Send")
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private var sendEnabled: Bool { canSend && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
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
        .padding(12)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

/// Shown until the build computer is running; one tap sets it up.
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
                Button("Try again") { Task { await bc.setUp(model) } }.buttonStyle(AccentButtonStyle())
            default:
                if let b = bc.blocker(for: model) {
                    Text(b).font(.footnote).foregroundStyle(.secondary)
                } else {
                    Button("Set up build computer") { Task { await bc.setUp(model) } }.buttonStyle(AccentButtonStyle())
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}
