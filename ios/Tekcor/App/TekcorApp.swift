import SwiftData
import SwiftUI

@main
struct TekcorApp: App {
    @State private var appearance: Appearance
    @State private var model: AppModel
    private let container: ModelContainer

    init() {
        let appearance = Appearance()
        _appearance = State(initialValue: appearance)
        _model = State(initialValue: AppModel(demo: LaunchOptions.demo, appearance: appearance))

        let configuration = ModelConfiguration(isStoredInMemoryOnly: LaunchOptions.demo)
        if let container = try? ModelContainer(for: CacheEntry.self, configurations: configuration) {
            self.container = container
        } else if let memory = try? ModelContainer(for: CacheEntry.self,
                                                  configurations: ModelConfiguration(isStoredInMemoryOnly: true)) {
            self.container = memory
        } else {
            fatalError("tekcor couldn't open its local cache.")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appearance)
                .environment(model)
                .modelContainer(container)
                .tint(appearance.accentColor)
                .preferredColorScheme(LaunchOptions.forcedScheme ?? appearance.palette.scheme)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context

    var body: some View {
        ZStack(alignment: .bottom) {
            content
                .animation(.smooth, value: model.phase)

            if let undo = model.undo {
                UndoToast(text: undo.text, undo: undo.action)
                    .padding(.bottom, 28)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.smooth, value: model.undo?.id)
        .alert(model.problem?.message ?? "Something went wrong.",
               isPresented: Binding(get: { model.problem != nil },
                                    set: { if !$0 { model.problem = nil } })) {
            Button("OK") { model.problem = nil }
        }
        .task {
            model.attach(context)
            await model.start()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView().controlSize(.large)
        case .signIn:
            SignInView()
        case .keys:
            KeysOnboardingView()
        case .cap:
            CapOnboardingView()
        case .limits:
            NavigationStack { SourceLimitsView() }
        case .ready:
            MainTabs()
        }
    }
}

struct MainTabs: View {
    private enum Choice: Hashable {
        case projects
        case settings
    }

    @State private var choice: Choice

    init() {
        _choice = State(initialValue: LaunchOptions.screen == "settings" || LaunchOptions.screen == "colour"
                        ? .settings : .projects)
    }

    var body: some View {
        TabView(selection: $choice) {
            Tab("Projects", systemImage: "square.grid.2x2", value: Choice.projects) {
                HomeView()
            }
            Tab("Settings", systemImage: "gearshape", value: Choice.settings) {
                SettingsView()
            }
        }
    }
}
