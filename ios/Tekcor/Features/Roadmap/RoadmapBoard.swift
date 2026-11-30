import SwiftUI
import TekcorCore

/// The Roadmap board (Part 3 Step 2, DESIGN): always dark, cards zig-zag down a dotted path.
struct RoadmapBoard: View {
    let project: Project
    var onPlay: (Milestone) -> Void
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.dismiss) private var dismiss
    @State private var editing: Milestone?
    @State private var adding = false
    @State private var undo: PendingUndo?
    @State private var expanded: Set<String> = []
    @State private var planText = ""
    @State private var undoPlan: (milestone: Milestone, branch: String, explain: String)?

    static let green = Color(RGB(hex: "#3CD25A")!)
    @ScaledMetric private var inset: CGFloat = 56

    var body: some View {
        let cards = model.roadmap(for: project.slug).ordered
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(spacing: 0) {
                        HStack(alignment: .center) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Roadmap").font(.system(size: 30, weight: .semibold)).foregroundStyle(.white)
                                Text("\(project.name) · \(cards.filter { $0.status == .done }.count) of \(cards.count) done")
                                    .font(.system(size: 14)).foregroundStyle(.white.opacity(0.5))
                            }
                            Spacer()
                            GlassCircle(systemName: "xmark", label: "Close") { dismiss() }
                        }
                        .padding(.top, 20).padding(.bottom, 22)
                        if model.buildComputer.runningJob[project.slug] != nil {
                            HStack(spacing: 10) {
                                ProgressView().tint(.white)
                                Text("tekcor is working on your roadmap…").font(.subheadline.weight(.medium)).foregroundStyle(.white)
                            }
                            .padding(14).frame(maxWidth: .infinity)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .padding(.bottom, 16)
                        }
                        if cards.isEmpty { planCard }
                        ForEach(Array(cards.enumerated()), id: \.element.id) { i, m in
                            card(m, index: i)
                                .padding(.leading, i.isMultiple(of: 2) ? 0 : inset)
                                .padding(.trailing, i.isMultiple(of: 2) ? inset : 0)
                            if i < cards.count - 1 {
                                DottedConnector(fromLeft: i.isMultiple(of: 2), done: m.status == .done)
                                    .frame(height: 40)
                            }
                        }
                        Button { adding = true } label: {
                            Image(systemName: "plus").font(.system(size: 26, weight: .medium)).foregroundStyle(.white)
                                .frame(width: 62, height: 62)
                        }
                        .glassEffect(.regular.interactive(), in: Circle())
                        .buttonStyle(.plain)
                        .padding(.top, 28)
                        .accessibilityLabel("Add a milestone")
                        if !cards.isEmpty {
                            Button { Task { await model.moreIdeas(project.slug) } } label: {
                                Label("More Ideas", systemImage: "lightbulb.max.fill")
                            }
                            .buttonStyle(AccentPillStyle())
                            .disabled(model.buildComputer.runningJob[project.slug] != nil)
                            .padding(.top, 16)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 120)
                }
                if let undo {
                    UndoToast(text: undo.text, undo: undo.undo).environment(\.colorScheme, .dark).padding(.bottom, 20)
                }
            }
            .background(Color(RGB(hex: "#121214")!).ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $editing) { m in
                MilestoneEditor(milestone: m) { updated in
                    model.updateRoadmap(project.slug, "tekcor: edit milestone") { r in
                        if let i = r.milestones.firstIndex(where: { $0.id == updated.id }) {
                            var u = updated
                            if u.status == .done && r.milestones[i].status != .done { u.doneBy = .owner }
                            if u.description != r.milestones[i].description && !u.mockupPaths.isEmpty { u.mockupStale = true }
                            u.updatedAt = Date()
                            r.milestones[i] = u
                        }
                    }
                }
            }
            .confirmationDialog("Undo this milestone?", isPresented: Binding(get: { undoPlan != nil }, set: { if !$0 && undoPlan != nil { cancelUndoPlan() } }), titleVisibility: .visible) {
                Button("Undo it", role: .destructive) {
                    if let u = undoPlan { undoPlan = nil; Task { await model.finishMilestoneUndo(project.slug, u.milestone, branch: u.branch, approve: true) } }
                }
                Button("Keep it", role: .cancel) { cancelUndoPlan() }
            } message: { Text(undoPlan?.explain ?? "") }
            .sheet(isPresented: $adding) {
                MilestoneEditor(milestone: Milestone(position: (cards.last?.position ?? -1) + 1, title: "", description: "")) { new in
                    model.updateRoadmap(project.slug, "tekcor: add milestone") { $0.milestones.append(new) }
                }
            }
        }
        .environment(\.colorScheme, .dark)
        .presentationDetents([.large])
        .presentationCornerRadius(40)
        .presentationBackground(Color(RGB(hex: "#121214")!))
    }

    @ViewBuilder
    private func card(_ m: Milestone, index: Int) -> some View {
        let current = m.status == .inProgress
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: UIImage(systemName: m.iconName) != nil ? m.iconName : "circle.dashed")
                    .font(.system(size: 40, weight: .ultraLight))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48, alignment: .leading)
                Spacer()
                CircleIconButton(systemName: "pencil", size: 40, tint: .white, background: .white.opacity(0.10)) { editing = m }
                    .accessibilityLabel("Edit \(m.title)")
                CircleIconButton(systemName: "trash", size: 40, tint: .white, background: .white.opacity(0.10)) { delete(m) }
                    .accessibilityLabel("Delete \(m.title)")
            }
            Text(m.title).font(.system(size: 20, weight: .semibold)).foregroundStyle(.white)
            ClampedText(text: m.description, expanded: expanded.contains(m.id), accent: appearance.accentColor) {
                expanded.insert(m.id)
            }
            if m.mockupStale {
                Label("Picture out of date", systemImage: "photo.badge.exclamationmark").font(.caption).foregroundStyle(.orange)
            }
            HStack {
                if m.status == .done && m.branch != "main" {
                    Text("done on fork \(m.branch)").font(.caption).foregroundStyle(.white.opacity(0.6))
                }
                Spacer()
                statusButton(m)
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color(RGB(hex: "#232325")!)))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .strokeBorder(current ? appearance.accentColor.opacity(0.9) : Color.white.opacity(0.07), lineWidth: current ? 2 : 1))
        .shadow(color: current ? appearance.accentColor.opacity(0.25) : .clear, radius: 18)
        .contentShape(RoundedRectangle(cornerRadius: 26))
        .contextMenu {
            Button { editing = m } label: { Label("Edit", systemImage: "pencil") }
            if m.status != .done {
                Button { play(m) } label: { Label("Start", systemImage: "play.fill") }
                Button { Task { await model.playMilestone(project.slug, m, mode: .guided, bugfix: true) } } label: {
                    Label("Fix a bug here (Guided)", systemImage: "ladybug")
                }
            }
            if !m.commitShas.isEmpty {
                Button(role: .destructive) {
                    Task { if let u = await model.prepareMilestoneUndo(project.slug, m) { undoPlan = (m, u.branch, u.explain) } }
                } label: { Label("Undo this milestone", systemImage: "arrow.uturn.backward") }
            }
            Button(role: .destructive) { delete(m) } label: { Label("Delete", systemImage: "trash") }
        }
        .draggable(m.id) {
            Text(m.title).padding(12).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
        .dropDestination(for: String.self) { ids, _ in
            guard let id = ids.first, id != m.id else { return false }
            move(id, to: m.position)
            return true
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func statusButton(_ m: Milestone) -> some View {
        if m.status == .done {
            Button { uncheck(m) } label: {
                Image(systemName: "checkmark").font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 52, height: 52).background(Self.green, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Done. Tap to mark not started")
        } else {
            Button { play(m) } label: {
                Image(systemName: "play.fill").font(.system(size: 20, weight: .bold)).foregroundStyle(appearance.accentColor)
                    .frame(width: 52, height: 52).background(appearance.mutedAccent, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Start \(m.title)")
        }
    }

    // MARK: Actions

    /// Play: set in_progress and reopen this milestone's one chat (rule 23). One builds at a time (rule 24).
    private func play(_ m: Milestone) {
        let other = model.roadmap(for: project.slug).milestones.first { $0.status == .inProgress && $0.id != m.id }
        model.updateRoadmap(project.slug, "tekcor: start milestone") { r in
            guard let i = r.milestones.firstIndex(where: { $0.id == m.id }) else { return }
            if other == nil { r.milestones[i].status = .inProgress }
            if r.milestones[i].threadId == nil { r.milestones[i].threadId = UUID().uuidString.lowercased() }
        }
        if other == nil, model.buildComputer.isReady {
            let mode = model.project(project.slug)?.mode ?? project.mode
            Task { await model.playMilestone(project.slug, m, mode: mode) }
        }
        onPlay(m)
    }

    private func cancelUndoPlan() {
        guard let u = undoPlan else { return }
        undoPlan = nil
        Task { await model.finishMilestoneUndo(project.slug, u.milestone, branch: u.branch, approve: false) }
    }

    /// Empty roadmap: describe the app and tekcor drafts the milestones (step 4).
    private var planCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                IconTile(systemName: "map.fill", size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Plan with AI").font(.title3.weight(.semibold)).foregroundStyle(.white)
                    Text("Say what the app should do. tekcor drafts the milestones; you edit any of them.")
                        .font(.subheadline).foregroundStyle(.white.opacity(0.65))
                }
            }
            TextField("e.g. a scoreboard for my five-a-side club", text: $planText, axis: .vertical)
                .lineLimit(2...5)
                .foregroundStyle(.white)
                .padding(14)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            Button {
                let t = planText
                planText = ""
                Task { await model.planWithAI(project.slug, message: t) }
            } label: { Label("Draft my roadmap", systemImage: "sparkles") }
            .buttonStyle(AccentButtonStyle(enabled: !planText.trimmingCharacters(in: .whitespaces).isEmpty))
            .disabled(planText.trimmingCharacters(in: .whitespaces).isEmpty || model.buildComputer.runningJob[project.slug] != nil)
            Text("Or tap + to add one yourself.").font(.footnote).foregroundStyle(.white.opacity(0.5))
                .frame(maxWidth: .infinity)
        }
        .padding(18)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.top, 20).padding(.bottom, 8)
    }

    /// Tapping a green tick: back to not started, code untouched, 5-second Undo.
    private func uncheck(_ m: Milestone) {
        let before = m
        model.updateRoadmap(project.slug, "tekcor: uncheck milestone") { r in
            if let i = r.milestones.firstIndex(where: { $0.id == m.id }) { r.milestones[i].status = .pending; r.milestones[i].doneBy = nil }
        }
        showUndo("“\(m.title)” marked not started") {
            model.updateRoadmap(project.slug, "tekcor: undo uncheck") { r in
                if let i = r.milestones.firstIndex(where: { $0.id == before.id }) { r.milestones[i] = before }
            }
        }
    }

    private func delete(_ m: Milestone) {
        model.updateRoadmap(project.slug, "tekcor: delete milestone") { $0.milestones.removeAll { $0.id == m.id } }
        showUndo("“\(m.title)” removed") {
            model.updateRoadmap(project.slug, "tekcor: undo delete") { r in
                if !r.milestones.contains(where: { $0.id == m.id }) { r.milestones.append(m) }
            }
        }
    }

    private func move(_ id: String, to position: Int) {
        model.updateRoadmap(project.slug, "tekcor: reorder milestones") { r in
            var list = r.ordered
            guard let from = list.firstIndex(where: { $0.id == id }), let to = list.firstIndex(where: { $0.position == position }) else { return }
            let item = list.remove(at: from)
            list.insert(item, at: to)
            for (i, var m) in list.enumerated() { m.position = i; list[i] = m }
            r.milestones = list
        }
    }

    private func showUndo(_ text: String, _ action: @escaping () -> Void) {
        let u = PendingUndo(text: text) { action(); undo = nil }
        withAnimation { undo = u }
        Task {
            try? await Task.sleep(for: .seconds(5))
            if undo?.id == u.id { withAnimation { undo = nil } }
        }
    }
}

/// Description clamped to 4 lines, with an accent "Read more" only when it's actually cut off.
struct ClampedText: View {
    var text: String
    var expanded: Bool
    var accent: Color
    var onMore: () -> Void
    @State private var fullHeight: CGFloat = 0
    @State private var clampedHeight: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(expanded ? nil : 4)
                .background(GeometryReader { g in Color.clear.onAppear { clampedHeight = g.size.height }.onChange(of: g.size.height) { _, h in clampedHeight = h } })
                .background(
                    Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true).hidden()
                        .background(GeometryReader { g in Color.clear.onAppear { fullHeight = g.size.height }.onChange(of: g.size.height) { _, h in fullHeight = h } })
                )
            if !expanded && fullHeight > clampedHeight + 1 {
                Button("Read more", action: onMore).font(.subheadline.weight(.semibold)).foregroundStyle(accent)
                    .frame(minHeight: 32)
            }
        }
    }
}

/// Diagonal dotted path: 2 pt round dots 10 pt apart, green under finished cards.
struct DottedConnector: View {
    var fromLeft: Bool
    var done: Bool

    var body: some View {
        SwiftUI.Canvas { ctx, size in
            let start = CGPoint(x: fromLeft ? size.width * 0.38 : size.width * 0.62, y: 0)
            let end = CGPoint(x: fromLeft ? size.width * 0.62 : size.width * 0.38, y: size.height)
            let len = hypot(end.x - start.x, end.y - start.y)
            let n = max(1, Int(len / 10))
            for i in 0...n {
                let t = CGFloat(i) / CGFloat(n)
                let p = CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t)
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - 1, y: p.y - 1, width: 2, height: 2)),
                         with: .color(done ? RoadmapBoard.green : .white.opacity(0.45)))
            }
        }
        .accessibilityHidden(true)
    }
}

/// The small "Milestone" panel: Title, Icon, Description and Status.
struct MilestoneEditor: View {
    @State var milestone: Milestone
    var save: (Milestone) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Title") { TextField("Short and concrete", text: $milestone.title) }
                Section("Icon") {
                    HStack {
                        Image(systemName: UIImage(systemName: milestone.iconName) != nil ? milestone.iconName : "circle.dashed")
                            .font(.system(size: 28, weight: .light)).frame(width: 44)
                        TextField("SF Symbol name, e.g. trophy", text: $milestone.iconName)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                    }
                }
                Section("Description") {
                    TextField("What it does, what you'll see, what done means", text: $milestone.description, axis: .vertical)
                        .lineLimit(3...10)
                }
                Section("Status") {
                    Picker("Status", selection: $milestone.status) {
                        Text("Not started").tag(MilestoneStatus.pending)
                        Text("In progress").tag(MilestoneStatus.inProgress)
                        Text("Done").tag(MilestoneStatus.done)
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("Milestone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(milestone); dismiss() }
                        .disabled(milestone.title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
