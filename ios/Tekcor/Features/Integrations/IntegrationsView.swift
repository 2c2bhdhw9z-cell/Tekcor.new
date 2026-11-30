import SwiftUI
import UserNotifications
import TekcorCore

/// Everything tekcor can reach: built-in services, connected servers and APIs, skills, and the phone itself.
struct IntegrationsView: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @State private var notificationsOn = false
    @State private var adding: Integration.Kind? = LaunchOptions.screen == "integrations-add-tool" ? .mcp : nil
    @State private var addingSkill = LaunchOptions.screen == "integrations-add-skill" || LaunchOptions.screen == "integrations-skill-search"
    @State private var opened: String?
    @State private var phoneOn = PhoneGroup.on
    @State private var phoneProblem: String?

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Integrations").font(.system(size: 32, weight: .semibold)).foregroundStyle(t.text.opacity(0.9))
                    Spacer()
                }
                .padding(.top, 8)
                Text("What your build computer can use. Keys are locked away and only go to the services they belong to.")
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
                services(t, .mcp, "server.rack", "No tools connected yet",
                         "Connect a service that offers tools for AI, like Linear or Notion. tekcor asks before using anything that changes things.",
                         add: "Connect a tool")

                TKCaps("Web services")
                services(t, .webapi, "network", "No services yet",
                         "Add any web API by its address. Any key is locked away and only goes to that site.",
                         add: "Add a web service")

                TKCaps("Skills")
                if !model.skills.isEmpty {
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
                addButton(t, "Add a skill") { addingSkill = true }

                TKCaps("On this iPhone")
                group(t) {
                    ForEach(PhoneGroup.allCases) { g in
                        HStack(spacing: 14) {
                            tile(g.icon, g == .calendar ? .red : g == .reminders ? .orange : .pink)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(g.title).font(.system(size: 15, weight: .medium))
                                Text(g.detail).font(.system(size: 12)).foregroundStyle(t.secondary)
                            }
                            Spacer()
                            Toggle(g.title, isOn: Binding(get: { phoneOn.contains(g) }, set: { on in Task { await setPhone(g, on) } }))
                                .labelsHidden().tint(appearance.accentColor)
                        }
                        .padding(.horizontal, 16).frame(minHeight: 64)
                        Rectangle().fill(t.hairline).frame(height: 1).padding(.leading, 62)
                    }
                    item("Notifications", "Done and needs-you alerts", "bell.badge.fill", .red, on: notificationsOn, value: notificationsOn ? "On" : "Off", last: true)
                }
                if let phoneProblem {
                    Text(phoneProblem).font(.system(size: 12)).foregroundStyle(.orange).padding(.horizontal, 4)
                }
                Text("tekcor's AI can use these only while tekcor is open on this iPhone. Reads show you what's shared first; adding anything asks first.")
                    .font(.system(size: 12)).foregroundStyle(t.secondary).padding(.horizontal, 4).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 120)
            }
            .padding(.horizontal, 18)
        }
        .scrollIndicators(.hidden)
        .sheet(item: $adding) { k in AddServiceSheet(kind: k, demoChecked: model.demo && LaunchOptions.screen == "integrations-add-tool") }
        .sheet(isPresented: $addingSkill) { AddSkillSheet(demoReview: model.demo && LaunchOptions.screen == "integrations-add-skill", demoSearch: model.demo && LaunchOptions.screen == "integrations-skill-search") }
        .sheet(item: Binding(get: { opened.map(OpenedID.init) }, set: { opened = $0?.id })) { o in IntegrationDetailSheet(id: o.id) }
        .task {
            await model.loadIntegrations()
            await model.loadSkills(nil)
            let st = await UNUserNotificationCenter.current().notificationSettings()
            notificationsOn = st.authorizationStatus == .authorized || st.authorizationStatus == .provisional || model.demo
        }
    }

    @ViewBuilder
    private func services(_ t: TK, _ kind: Integration.Kind, _ icon: String, _ title: String, _ body: String, add: String) -> some View {
        let items = model.integrations.items.filter { $0.kind == kind }
        if items.isEmpty {
            empty(t, icon, title, body)
        } else {
            group(t) {
                ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                    Button { opened = item.id } label: {
                        HStack(spacing: 14) {
                            tile(icon, kind == .mcp ? .indigo : .teal)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).font(.system(size: 15, weight: .medium)).foregroundStyle(t.text).lineLimit(1)
                                Text(item.host ?? "").font(.system(size: 12)).foregroundStyle(t.secondary).lineLimit(1)
                            }
                            Spacer()
                            Text(item.projects.isEmpty ? "Not in use" : "In \(item.projects.count) project\(item.projects.count == 1 ? "" : "s")")
                                .font(.system(size: 13)).foregroundStyle(t.secondary)
                            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(t.tertiary)
                        }
                        .padding(.horizontal, 16).frame(minHeight: 64)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if i < items.count - 1 { Rectangle().fill(t.hairline).frame(height: 1).padding(.leading, 62) }
                }
            }
        }
        addButton(t, add) { adding = kind }
    }

    private func addButton(_ t: TK, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: "plus").font(.system(size: 14, weight: .medium)).foregroundStyle(appearance.accentText)
                .padding(.horizontal, 4).frame(height: 36)
        }
        .padding(.bottom, 4)
    }

    private func setPhone(_ g: PhoneGroup, _ on: Bool) async {
        phoneProblem = nil
        if on, !model.demo, !(await PhoneTools.requestAccess(g)) {
            phoneProblem = "iOS didn't give tekcor \(g.title) access. Turn it on in the iPhone's Settings › tekcor."
            return
        }
        var s = PhoneGroup.on
        if on { s.insert(g) } else { s.remove(g) }
        PhoneGroup.on = s
        phoneOn = s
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

private struct OpenedID: Identifiable { var id: String }
extension Integration.Kind: Identifiable { public var id: String { rawValue } }
