import SwiftUI
import SwiftData
import TekcorCore

@main
struct TekcorApp: App {
    @State private var appearance: Appearance
    @State private var model: AppModel
    private let container: ModelContainer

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
                .tint(appearance.accentColor)
                .preferredColorScheme(forcedScheme ?? appearance.palette.scheme)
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
                case .keys: KeysOnboardingView()
                case .cap: CapOnboardingView()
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
        .sheet(item: Binding(get: { model.repoBlocked.map { RepoHelpItem(error: $0) } }, set: { if $0 == nil { model.repoBlocked = nil } })) { item in
            RepoHelpSheet(error: item.error)
        }
        .task {
            model.attach(context)
            await model.start()
        }
    }
}

struct MainTabs: View {
    @Environment(AppModel.self) private var model
    @State private var tab: String = LaunchOptions.screen == "settings" || LaunchOptions.screen?.hasPrefix("settings") == true ? "settings" : "home"

    var body: some View {
        TabView(selection: $tab) {
            Tab("Projects", systemImage: "square.grid.2x2", value: "home") { HomeView() }
            Tab("Settings", systemImage: "gearshape", value: "settings") { SettingsView() }
        }
    }
}
