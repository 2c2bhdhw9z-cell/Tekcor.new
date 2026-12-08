import SwiftUI
import SwiftData
import TekcorCore

@main
struct TekcorApp: App {
    @State private var appearance: Appearance
    @State private var model: AppModel
    private let container: ModelContainer
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let appearance = Appearance()
        _appearance = State(initialValue: appearance)
        _model = State(initialValue: AppModel(demo: LaunchOptions.demo, appearance: appearance))
        let config = ModelConfiguration(isStoredInMemoryOnly: LaunchOptions.demo)
        container = (try? ModelContainer(for: CacheEntry.self, configurations: config))
            ?? (try! ModelContainer(for: CacheEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        BackgroundWork.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appearance)
                .environment(model)
                .modelContainer(container)
                .tint(appearance.accentText)
                .onAppear { WindowTint.apply(appearance) }
                .onChange(of: appearance.accent) { WindowTint.apply(appearance) }
                .preferredColorScheme(forcedScheme ?? appearance.palette.scheme)
                .onOpenURL { model.handle(url: $0) }
                .closesKeyboardEverywhere()
                .onChange(of: scenePhase) { _, phase in
                    // Leaving with a build running: ask iOS for a check-in later (it decides when).
                    if phase == .background, !model.buildComputer.runningJob.isEmpty { BackgroundWork.schedule() }
                    // Back from approving in Safari: ask GitHub for the token right away.
                    if phase == .active { model.checkSignInNow() }
                    // Back from the background: pick up any run that ended while the connection was asleep.
                    if phase == .active, !model.demo, !model.buildComputer.runningJob.isEmpty { Task { await model.buildComputer.catchUp(model) } }
                }
        }
    }

    private var forcedScheme: ColorScheme? {
        switch LaunchOptions.appearance {
        case "dark": return .dark
        case "light": return .light
        default: return nil
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch model.phase {
                case .loading: ProgressView().controlSize(.large)
                case .signIn: SignInView()
                case .signedInProblem: SignedInProblemView()
                case .keys: KeysOnboardingView()
                case .limits: SourceLimitsView()
                case .ready: MainTabs()
                }
            }
            .animation(.smooth, value: model.phase)

            if let undo = model.pendingUndo {
                UndoToast(text: undo.text, undo: undo.undo).padding(.bottom, 90)
            }
        }
        .alert(model.problem?.message ?? "", isPresented: Binding(get: { model.problem != nil }, set: { if !$0 { model.problem = nil } })) {
            Button(model.problem?.action ?? "OK") { model.problem = nil }
        } message: {
            if let d = model.problem?.detail, !d.isEmpty, !(model.problem?.message ?? "").contains(d) {
                Text(SecretScrubber.scrub(String(d.prefix(300))))
            }
        }
        .sheet(item: Binding(get: { model.phoneRequest }, set: { if $0 == nil, let r = model.phoneRequest { model.answerPhone(r, ok: false, result: nil, error: "The owner closed the request on the phone.", files: nil) } })) { r in
            PhoneRequestSheet(request: r) { ok, result, error, files in model.answerPhone(r, ok: ok, result: result, error: error, files: files) }
                .presentationDetents([.medium])
        }
        .sheet(item: Binding(get: { model.phase == .ready ? model.incomingFile : nil }, set: { if $0 == nil { model.incomingFile = nil } })) { f in
            CopyToTekcorSheet(file: f)
        }
        .sheet(item: Binding(get: { model.repoBlocked.map { RepoHelpItem(error: $0) } }, set: { if $0 == nil { model.repoBlocked = nil } })) { item in
            RepoHelpSheet(error: item.error)
        }
        .task {
            model.attach(context)
            await model.start()
        }
    }
}

/// Home and Integrations share one glass bar at the bottom with the accent New pill beside it.
enum MainTab: String { case projects, integrations }

struct MainTabs: View {
    @Environment(AppModel.self) private var model
    @State private var tab: MainTab = (LaunchOptions.screen ?? "").hasPrefix("integrations") ? .integrations : .projects
    @State private var newChat = LaunchOptions.screen == "new-chat"
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            ZStack(alignment: .bottom) {
                Group {
                    switch tab {
                    case .projects: HomeView(path: $path)
                    case .integrations: IntegrationsView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // Room so the last row scrolls fully above the floating bar (the screens add it to
                // their scroll content themselves, which works for every kind of scroll view).
                .environment(\.floatingBarClearance, 150)
                WithTK { t in
                    LinearGradient(colors: [t.page.opacity(0), t.page.opacity(0.92), t.page], startPoint: .top, endPoint: .bottom)
                        .frame(height: 120).ignoresSafeArea().allowsHitTesting(false)
                }
                BottomBar(tab: $tab) { newChat = true }
            }
            .tkPage()
            .navigationDestination(for: Project.self) { WorkspaceView(project: $0) }
        }
        .fullScreenCover(isPresented: $newChat) {
            NewChatView { p in
                newChat = false
                tab = .projects
                path.append(p)
            }
        }
    }
}

/// The glass capsule (Projects / Integrations) and the accent New pill.
struct BottomBar: View {
    @Binding var tab: MainTab
    var new: () -> Void
    @Environment(Appearance.self) private var appearance
    @Namespace private var ns

    var body: some View {
        HStack(alignment: .bottom) {
            HStack(spacing: 0) {
                segment(.projects, "Projects", "square.grid.2x2.fill")
                segment(.integrations, "Integrations", "puzzlepiece.extension.fill")
            }
            .padding(4)
            .glassEffect(.regular, in: Capsule())
            Spacer()
            Button(action: new) {
                Label("New", systemImage: "square.and.pencil")
                    .tkFont(17, weight: .semibold)
                    .foregroundStyle(appearance.onAccent)
                    .padding(.horizontal, 22)
                    .frame(height: 60)
                    .background(Capsule().fill(appearance.accentColor))
                    .shadow(color: appearance.accentColor.opacity(0.35), radius: 16, y: 6)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("newButton")
            .sensoryFeedback(.impact(weight: .light), trigger: tab)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 4)
    }

    private func segment(_ t: MainTab, _ title: String, _ icon: String) -> some View {
        Button {
            withAnimation(.snappy) { tab = t }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).tkFont(20, weight: .semibold)
                    .foregroundStyle(tab == t ? appearance.accentColor : Color.primary)
                Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(.primary)
            }
            .frame(width: 96, height: 54)
            .background {
                if tab == t { Capsule().fill(Color.primary.opacity(0.08)).matchedGeometryEffect(id: "seg", in: ns) }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: tab)
        .accessibilityLabel(title)
        .accessibilityAddTraits(tab == t ? .isSelected : [])
    }
}

/// UIKit-presented screens (Files picker, share sheet, alerts, menus) follow the window's tint, not
/// SwiftUI's, so the window gets the readable accent too; otherwise they fall back to system blue.
@MainActor
enum WindowTint {
    static func apply(_ appearance: Appearance) {
        let c = UIColor(appearance.accentText)
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for w in scene.windows { w.tintColor = c }
        }
    }
}

/// How much space at the bottom of a tab's scroll content keeps the last row above the floating bar.
private struct FloatingBarClearanceKey: EnvironmentKey { static let defaultValue: CGFloat = 0 }
extension EnvironmentValues {
    var floatingBarClearance: CGFloat {
        get { self[FloatingBarClearanceKey.self] }
        set { self[FloatingBarClearanceKey.self] = newValue }
    }
}

/// Put at the end of a tab's scroll content.
struct FloatingBarClearance: View {
    @Environment(\.floatingBarClearance) private var clearance
    var body: some View { Color.clear.frame(height: clearance).accessibilityHidden(true) }
}
