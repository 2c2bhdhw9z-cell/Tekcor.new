import SwiftUI
import UserNotifications
import TekcorCore

/// Everything tekcor can reach: built-in services, connected servers and APIs, skills, and the phone itself.
struct IntegrationsView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @State private var adding = false
    @State private var notificationsOn = false

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Integrations").font(.system(size: 32, weight: .semibold)).foregroundStyle(t.text.opacity(0.9))
                    Spacer()
                    GlassCircle(systemName: "plus", accentGlyph: true, label: "Connect a service") { adding = true }
                }
                .padding(.top, 8)
                Text("What your build computer can use. Secrets stay in your Keychain and go only to the services they belong to.")
                    .font(.system(size: 14)).foregroundStyle(t.secondary).fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 6)

                TKCaps("Built in")
                group(t) {
                    item("GitHub", "Projects, history and files", "chevron.left.forwardslash.chevron.right", .gray,
                         on: model.user != nil, value: model.user.map { "@\($0.login)" })
                    item("AI models", "OneProvider key", "sparkles", .purple, on: model.demo || Keychain.has(.oneproviderKey))
                    item("Building", "Where tekcor writes and runs your code", "hammer.fill", .blue,
                         on: model.demo || Keychain.has(.e2bSandboxesProjectKey), value: model.buildComputer.isReady ? "Running" : nil)
                    item("Supabase", "Logins and saved data", "cylinder.split.1x2.fill", .green,
                         on: model.demo || Keychain.has(.supabaseToken), last: true)
                }

                TKCaps("Connected tools")
                empty(t, "server.rack", "No tools connected yet",
                      "Ask in any chat, like “connect my Linear”. tekcor adds it here and asks before using it.")

                TKCaps("Web services")
                empty(t, "network", "No services yet",
                      "Paste a service's docs link in a chat. Any key stays on this phone and only goes to that site.")

                TKCaps("Skills")
                if model.skills.isEmpty {
                    empty(t, "wand.and.stars", "Skills show up after your first message", "Built-in skills teach tekcor how to build web apps, games and more.")
                } else {
                    group(t) {
                        ForEach(Array(model.skills.enumerated()), id: \.element.id) { i, s in
                            HStack(spacing: 14) {
                                tile("wand.and.stars", appearance.accentColor)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.name).font(.system(size: 15, weight: .medium)).lineLimit(1)
                                    Text(s.description).font(.system(size: 12)).foregroundStyle(t.secondary).lineLimit(2)
                                }
                                Spacer()
                                Text(s.scope.capitalized).font(.system(size: 11, weight: .semibold)).foregroundStyle(t.secondary)
                                    .padding(.horizontal, 8).frame(height: 22).background(Capsule().fill(t.text.opacity(0.07)))
                            }
                            .padding(.horizontal, 16).frame(minHeight: 64)
                            if i < model.skills.count - 1 { Rectangle().fill(t.hairline).frame(height: 1).padding(.leading, 62) }
                        }
                    }
                }

                TKCaps("On this iPhone")
                group(t) {
                    item("Notifications", "Done and needs-you alerts", "bell.badge.fill", .red, on: notificationsOn, value: notificationsOn ? "On" : "Off", last: true)
                }
                Spacer(minLength: 120)
            }
            .padding(.horizontal, 18)
        }
        .scrollIndicators(.hidden)
        .task {
            await model.loadSkills(nil)
            let st = await UNUserNotificationCenter.current().notificationSettings()
            notificationsOn = st.authorizationStatus == .authorized || st.authorizationStatus == .provisional || model.demo
        }
        .alert("Connect a service", isPresented: $adding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Open a project and ask in the chat, for example “connect the Stripe API” or “connect my Notion”. tekcor sets it up and asks before using it.")
        }
    }

    private func group<C: View>(_ t: TK, @ViewBuilder _ c: () -> C) -> some View {
        VStack(spacing: 0) { c() }
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(t.surface))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(t.hairline))
    }

    private func tile(_ icon: String, _ c: Color) -> some View {
        Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
            .frame(width: 32, height: 32).background(c.gradient, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    @ViewBuilder
    private func item(_ title: String, _ sub: String, _ icon: String, _ c: Color, on: Bool, value: String? = nil, last: Bool = false) -> some View {
        WithTK { t in
            HStack(spacing: 14) {
                tile(icon, c)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 15, weight: .medium))
                    Text(sub).font(.system(size: 12)).foregroundStyle(t.secondary)
                }
                Spacer()
                HStack(spacing: 6) {
                    Circle().fill(on ? TK.done : t.tertiary).frame(width: 7, height: 7)
                    Text(value ?? (on ? "Connected" : "Not set")).font(.system(size: 13)).foregroundStyle(t.secondary)
                }
            }
            .padding(.horizontal, 16).frame(minHeight: 64)
            .accessibilityElement(children: .combine)
            if !last { Rectangle().fill(t.hairline).frame(height: 1).padding(.leading, 62) }
        }
    }

    private func empty(_ t: TK, _ icon: String, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.system(size: 18)).foregroundStyle(t.tertiary).frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 15, weight: .medium))
                Text(body).font(.system(size: 13)).foregroundStyle(t.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(t.text.opacity(0.1), style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
    }
}
