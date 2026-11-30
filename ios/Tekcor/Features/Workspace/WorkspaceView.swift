import SwiftUI

enum WorkspaceTab: String, CaseIterable, Identifiable, Hashable {
    case preview
    case chat
    case plan
    case canvas

    var id: String { rawValue }

    var title: String {
        switch self {
        case .preview: return "Preview"
        case .chat: return "Chat"
        case .plan: return "Plan"
        case .canvas: return "Canvas"
        }
    }

    static func fromLaunchOptions() -> WorkspaceTab {
        switch LaunchOptions.screen {
        case "workspaceChat": return .chat
        case "workspacePlan": return .plan
        case "workspaceCanvas": return .canvas
        default: return .preview
        }
    }
}

/// The workspace: Preview / Chat / Plan / Canvas across the top (DESIGN). At this build step
/// each tab tells the truth about what exists: the project's saved messages, and otherwise
/// nothing yet. No control here pretends to work.
struct WorkspaceView: View {
    let slug: String

    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance

    @State private var tab: WorkspaceTab

    init(slug: String) {
        self.slug = slug
        _tab = State(initialValue: WorkspaceTab.fromLaunchOptions())
    }

    private var project: Project? { model.projects.project(slug: slug) }

    var body: some View {
        Group {
            if let project {
                VStack(spacing: 12) {
                    tabPicker
                    ScrollView {
                        VStack(spacing: 14) {
                            panel(for: project)
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 28)
                    }
                }
                .themedScreen()
            } else {
                EmptyState(systemImage: "questionmark.folder",
                           title: "This project isn't here",
                           message: "It was removed. Go back and pick another project.")
                    .themedScreen()
            }
        }
        .navigationTitle(project?.name ?? "Project")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let project { await model.loadMessages(for: project) }
        }
    }

    /// Four words with the chosen one underlined: no capsule, so the tab strip reads as
    /// part of the page rather than a control bolted on top of it.
    private var tabPicker: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 22) {
                    ForEach(WorkspaceTab.allCases) { choice in
                        Button {
                            withAnimation(.snappy) { tab = choice }
                        } label: {
                            VStack(spacing: 5) {
                                Text(choice.title)
                                    .font(.subheadline.weight(tab == choice ? .bold : .medium))
                                    .foregroundStyle(tab == choice ? appearance.palette.text
                                                                   : appearance.palette.secondaryText)
                                Capsule()
                                    .fill(tab == choice ? appearance.accentColor : Color.clear)
                                    .frame(height: 2)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(tab == choice ? [.isSelected] : [])
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 6)
            }
            Rectangle()
                .fill(appearance.palette.hairline)
                .frame(height: 1)
        }
    }

    @ViewBuilder
    private func panel(for project: Project) -> some View {
        switch tab {
        case .preview:
            panelCard {
                EmptyState(art: .preview,
                           title: "Nothing to preview yet",
                           message: "Your app appears here once it has been built. Nothing has been built for \(project.name) yet.")
            }
        case .chat:
            chatPanel(project)
        case .plan:
            panelCard {
                EmptyState(art: .plan,
                           title: "No plan yet",
                           message: "A plan appears here while a milestone is being built. This project has no milestones yet.")
            }
        case .canvas:
            panelCard {
                EmptyState(art: .canvas,
                           title: "Nothing on the canvas",
                           message: "The files, screenshots and notes you keep for this project will live here.")
            }
        }
    }

    private func panelCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        Card(padding: 6) { content() }
    }

    @ViewBuilder
    private func chatPanel(_ project: Project) -> some View {
        let saved = model.messages[project.slug] ?? []

        if saved.isEmpty {
            panelCard {
                EmptyState(art: .chat,
                           title: "No messages yet",
                           message: "This project's conversation appears here.")
            }
        } else {
            VStack(spacing: 10) {
                ForEach(saved) { message in
                    MessageBubble(message: message)
                }
            }
        }
        Footnote("The AI isn't connected yet, so nothing here is answered. It arrives with build step 3.")
            .padding(.horizontal, 4)
    }
}

struct MessageBubble: View {
    let message: ChatMessage

    @Environment(Appearance.self) private var appearance

    private var isOwner: Bool { message.role == .owner }

    var body: some View {
        HStack(spacing: 0) {
            if isOwner { Spacer(minLength: 44) }
            VStack(alignment: .leading, spacing: 6) {
                Text(message.text)
                    .font(.body)
                    .foregroundStyle(isOwner ? appearance.onAccent : appearance.palette.text)
                    .fixedSize(horizontal: false, vertical: true)
                Text(message.at.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(isOwner ? appearance.onAccent.opacity(0.75) : Color.secondary)
            }
            .padding(14)
            .background(isOwner ? appearance.accentColor : appearance.palette.surface,
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            if !isOwner { Spacer(minLength: 44) }
        }
    }
}
