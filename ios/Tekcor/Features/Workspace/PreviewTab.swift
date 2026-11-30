import SwiftUI
import WebKit
import TekcorCore

/// The live preview (step 2/rule 2): the app running on its own preview computer, in a web view.
struct PreviewTab: View {
    let project: Project
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.openURL) private var openURL
    @State private var reload = 0

    var body: some View {
        let url = model.previewURLs[project.slug]
        VStack(spacing: 0) {
            if let url {
                HStack(spacing: 10) {
                    Image(systemName: "lock.fill").font(.caption).foregroundStyle(.green)
                    Text(url.host ?? "").font(.caption.monospaced()).lineLimit(1).truncationMode(.middle)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button { reload += 1 } label: { Image(systemName: "arrow.clockwise") }
                        .frame(minWidth: 44, minHeight: 36).accessibilityLabel("Reload")
                    Button { openURL(url) } label: { Label("Open in Safari", systemImage: "safari") }
                        .buttonStyle(PillButtonStyle())
                }
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(.bar)
                WebPreview(url: url, reload: reload)
                    .clipShape(RoundedRectangle(cornerRadius: 0))
            } else if let state = model.previewState[project.slug] {
                VStack(spacing: 16) {
                    if state.hasSuffix("…") { ProgressView().controlSize(.large) }
                    Text(state).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    if !state.hasSuffix("…") {
                        Button { Task { await model.startPreview(project.slug) } } label: { Label("Try again", systemImage: "arrow.clockwise") }
                            .buttonStyle(AccentButtonStyle()).frame(maxWidth: 240)
                    }
                }
                .padding(30)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 0) {
                    EmptyStateCard(icon: "iphone.gen3", title: model.buildComputer.isReady ? "See it live" : "No preview yet",
                                   text: model.buildComputer.isReady
                                    ? "Start a preview to try your app here as you build it. It pauses itself when you're not looking."
                                    : "Your app shows here, live, once your build computer is running.")
                    if model.buildComputer.isReady {
                        Button { Task { await model.startPreview(project.slug) } } label: { Label("Start preview", systemImage: "play.fill") }
                            .buttonStyle(AccentButtonStyle()).frame(maxWidth: 280).padding(.bottom, 40)
                    }
                }
            }
        }
        .task(id: model.buildComputer.isReady) {
            if model.buildComputer.isReady, model.previewURLs[project.slug] == nil, model.previewState[project.slug] == nil {
                await model.startPreview(project.slug)
            }
        }
        .onChange(of: model.jobTick[project.slug]) { _, _ in reload += 1 }
    }
}

/// WKWebView wrapper. Only the preview's own address loads here; links elsewhere open in Safari.
struct WebPreview: UIViewRepresentable {
    var url: URL
    var reload: Int

    func makeCoordinator() -> Coordinator { Coordinator(home: url) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let v = WKWebView(frame: .zero, configuration: config)
        v.navigationDelegate = context.coordinator
        v.allowsBackForwardNavigationGestures = true
        v.load(URLRequest(url: url))
        context.coordinator.lastReload = reload
        return v
    }

    func updateUIView(_ v: WKWebView, context: Context) {
        if context.coordinator.home != url { context.coordinator.home = url; v.load(URLRequest(url: url)) }
        else if context.coordinator.lastReload != reload { context.coordinator.lastReload = reload; v.reload() }
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        var home: URL
        var lastReload = 0
        init(home: URL) { self.home = home }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard let u = navigationAction.request.url else { return .cancel }
            if u.host == home.host || u.scheme == "about" { return .allow }
            await UIApplication.shared.open(u)
            return .cancel
        }
    }
}
