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
    @State private var phoneExpanded = false
    @State private var showSkills = false

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Integrations").tkFont(32, weight: .semibold).foregroundStyle(t.text.opacity(0.9))
                    Spacer()
                }
                .padding(.top, 8)
                Text("What your build computer can use. Keys are locked away and only go to the services they belong to.")
                    .tkFont(14).foregroundStyle(t.secondary).fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 6)

                TKCaps("Built in")
                group(t) {
                    item("GitHub", "Projects, history and files", "chevron.left.forwardslash.chevron.right",
                         on: model.user != nil, value: model.user.map { "@\($0.login)" })
                    item("AI models", "OneProvider key", "sparkles", on: model.demo || Keychain.has(.oneproviderKey))
                    item("Building", "Where tekcor writes and runs your code", "hammer",
                         on: model.demo || Keychain.has(.e2bSandboxesProjectKey), value: model.buildComputer.isReady ? "Running" : nil)
                    item("Supabase", "Logins and saved data", "cylinder.split.1x2",
                         on: model.demo || Keychain.has(.supabaseToken), last: true)
                }

                TKCaps("Connected tools")
                services(t, .mcp, "server.rack", add: "Connect a tool…")
                footnote(t, "Services that offer tools for AI, like Linear or Notion. tekcor asks before using anything that changes things.")

                TKCaps("Web services")
                services(t, .webapi, "network", add: "Add a web service…")
                footnote(t, "Any web API by its address. A key is locked away and only goes to that site.")

                TKCaps("Skills")
                group(t) {
                    addRow(t, "Add a skill…") { addingSkill = true }
                    divider(t)
                    Button { showSkills = true } label: {
                        HStack(spacing: 14) {
                            glyph(t, "wand.and.stars")
                            Text("Skills").tkFont(15, weight: .medium).foregroundStyle(t.text)
                            Spacer()
                            Text(skillCount).tkFont(13).foregroundStyle(t.secondary)
                            Image(systemName: "chevron.right").tkFont(12, weight: .semibold).foregroundStyle(t.tertiary)
                        }
                        .padding(.horizontal, 16).frame(minHeight: 52).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                TKCaps("On this iPhone")
                group(t) {
                    let rows = phoneRows
                    let shown = phoneExpanded ? rows : Array(rows.prefix(2))
                    ForEach(shown) { r in
                        phoneRow(t, r)
                        divider(t)
                    }
                    Button { withAnimation(.snappy) { phoneExpanded.toggle() } } label: {
                        HStack {
                            Text(phoneExpanded ? "Less" : "More (\(rows.filter(\.on).count) on)").tkFont(15).foregroundStyle(t.text)
                            Spacer()
                            Image(systemName: phoneExpanded ? "chevron.up" : "chevron.down").tkFont(12, weight: .semibold).foregroundStyle(t.tertiary)
                        }
                        .padding(.horizontal, 16).frame(minHeight: 48).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                if let phoneProblem {
                    Text(phoneProblem).tkFont(12).foregroundStyle(.orange).padding(.horizontal, 4)
                }
                footnote(t, "tekcor's AI can use these only while tekcor is open on this iPhone. Reads show you what's shared first; adding anything asks first.")
                Spacer(minLength: 120)
            }
            .padding(.horizontal, 18)
        }
        .scrollIndicators(.hidden)
        .hidesBottomBarOnScroll()
        .sheet(isPresented: $showSkills) { SkillsListSheet() }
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

    private var skillCount: String {
        let builtin = model.skills.filter { $0.scope == "builtin" }.count, own = model.skills.count - builtin
        if model.skills.isEmpty { return "None yet" }
        return own == 0 ? "\(builtin) built in" : "\(builtin) built in · \(own) yours"
    }

    private struct PhoneRow: Identifiable { var id: String; var title: String; var icon: String; var on: Bool; var group: PhoneGroup? }
    private var phoneRows: [PhoneRow] {
        PhoneGroup.allCases.map { PhoneRow(id: $0.rawValue, title: $0.title, icon: $0.icon, on: phoneOn.contains($0), group: $0) }
            + [PhoneRow(id: "notifications", title: "Notifications", icon: "bell.badge", on: notificationsOn, group: nil)]
    }

    @ViewBuilder
    private func phoneRow(_ t: TK, _ r: PhoneRow) -> some View {
        HStack(spacing: 14) {
            glyph(t, r.icon)
            if let g = r.group {
                VStack(alignment: .leading, spacing: 2) {
                    Text(g.title).tkFont(15, weight: .medium)
                    Text(g.detail).tkFont(12).foregroundStyle(t.secondary)
                }
                Spacer()
                Toggle(g.title, isOn: Binding(get: { phoneOn.contains(g) }, set: { on in Task { await setPhone(g, on) } }))
                    .labelsHidden()
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Notifications").tkFont(15, weight: .medium)
                    Text("Done and needs-you alerts").tkFont(12).foregroundStyle(t.secondary)
                }
                Spacer()
                Text(notificationsOn ? "On" : "Off").tkFont(13).foregroundStyle(t.secondary)
            }
        }
        .padding(.horizontal, 16).frame(minHeight: 60)
    }

    @ViewBuilder
    private func services(_ t: TK, _ kind: Integration.Kind, _ icon: String, add: String) -> some View {
        let items = model.integrations.items.filter { $0.kind == kind }
        group(t) {
            ForEach(items) { item in
                Button { opened = item.id } label: {
                    HStack(spacing: 14) {
                        glyph(t, icon)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name).tkFont(15, weight: .medium).foregroundStyle(t.text).lineLimit(1)
                            Text(item.host ?? "").tkFont(12).foregroundStyle(t.secondary).lineLimit(1)
                        }
                        Spacer()
                        Text(item.projects.isEmpty ? "Not in use" : "In \(item.projects.count) project\(item.projects.count == 1 ? "" : "s")")
                            .tkFont(13).foregroundStyle(t.secondary)
                        Image(systemName: "chevron.right").tkFont(12, weight: .semibold).foregroundStyle(t.tertiary)
                    }
                    .padding(.horizontal, 16).frame(minHeight: 60)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                divider(t)
            }
            addRow(t, add) { adding = kind }
        }
    }

    private func addRow(_ t: TK, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                glyph(t, "plus")
                Text(title).tkFont(15).foregroundStyle(t.text)
                Spacer()
            }
            .padding(.horizontal, 16).frame(minHeight: 52).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func footnote(_ t: TK, _ text: String) -> some View {
        Text(text).tkFont(12).foregroundStyle(t.secondary).padding(.horizontal, 4).padding(.bottom, 4)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func divider(_ t: TK) -> some View { Rectangle().fill(t.hairline).frame(height: 1).padding(.leading, 58) }

    /// A plain monochrome symbol in a fixed column, so the row text lines up.
    private func glyph(_ t: TK, _ icon: String) -> some View {
        Image(systemName: icon).font(.system(size: 17, weight: .regular)).foregroundStyle(t.text.opacity(0.8))
            .frame(width: 28, height: 28)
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

    @ViewBuilder
    private func item(_ title: String, _ sub: String, _ icon: String, on: Bool, value: String? = nil, last: Bool = false) -> some View {
        WithTK { t in
            HStack(spacing: 14) {
                glyph(t, icon)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).tkFont(15, weight: .medium)
                    Text(sub).tkFont(12).foregroundStyle(t.secondary)
                }
                Spacer()
                HStack(spacing: 6) {
                    Circle().fill(on ? TK.done : t.tertiary).frame(width: 7, height: 7)
                    Text(value ?? (on ? "Connected" : "Not set")).tkFont(13).foregroundStyle(t.secondary)
                }
            }
            .padding(.horizontal, 16).frame(minHeight: 60)
            .accessibilityElement(children: .combine)
            if !last { divider(t) }
        }
    }
}

/// Every skill tekcor can use (built in and yours), opened from Integrations › Skills.
struct SkillsListSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                let groups: [(String, [SkillInfo])] = [("Yours", model.skills.filter { $0.scope != "builtin" }), ("Built in", model.skills.filter { $0.scope == "builtin" })]
                ForEach(groups, id: \.0) { g in
                    if !g.1.isEmpty {
                        Section("\(g.0) · \(g.1.count)") {
                            ForEach(g.1) { s in
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(s.name).tkFont(15, weight: .medium).lineLimit(1)
                                        Spacer()
                                        if s.scope != "builtin" { Text(s.scope.capitalized).tkFont(11, weight: .semibold).foregroundStyle(.secondary) }
                                    }
                                    Text(s.description).tkFont(12).foregroundStyle(.secondary).lineLimit(3)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }
                if model.skills.isEmpty { Text("Skills show up once your build computer has started.").foregroundStyle(.secondary) }
            }
            .navigationTitle("Skills")
            .tkOpaqueSheet()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

private struct OpenedID: Identifiable { var id: String }
extension Integration.Kind: Identifiable { public var id: String { rawValue } }
