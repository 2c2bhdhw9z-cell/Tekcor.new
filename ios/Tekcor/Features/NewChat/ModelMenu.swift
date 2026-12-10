import SwiftUI
import TekcorCore

/// The model and effort menu that opens from the chip in the chat box (a glass popover on iOS 26).
/// Picks write the same settings as the full model list: `settings.builderModel` and the per-chat thinking level.
struct ModelMenu: View {
    var slug: String?
    var showAll: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        let catalog = model.buildComputer.models.map(\.id)
        let current = model.settings.builderModel.map(Thinking.base)
        let thinking = model.settings.builderModel.map { Thinking.choices(for: $0, catalog: catalog) } ?? []
        let chosen = model.thinking(slug)?.label
        VStack(alignment: .leading, spacing: 4) {
            Text("Model").tkFont(13, weight: .semibold).foregroundStyle(t.secondary).padding(.horizontal, 12).padding(.top, 4)
            ForEach(shortlist(current)) { m in
                Button { pick(m.id) } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ModelName.pretty(m.id)).tkFont(16, weight: .medium).foregroundStyle(t.text)
                            Text(detail(m)).tkFont(13).foregroundStyle(t.secondary)
                        }
                        Spacer(minLength: 8)
                        if m.id == current {
                            Image(systemName: "checkmark").font(.system(size: 11, weight: .heavy))
                                .foregroundStyle(t.dark ? Color.black : Color.white)
                                .frame(width: 22, height: 22).background(Circle().fill(t.text))
                        }
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(m.id == current ? .isSelected : [])
            }
            Button(action: showAll) {
                HStack {
                    Text("All models").tkFont(15).foregroundStyle(t.text)
                    Spacer()
                    Image(systemName: "chevron.right").tkFont(12, weight: .semibold).foregroundStyle(t.tertiary)
                }
                .padding(.horizontal, 12).frame(height: 40).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("allModels")
            if !thinking.isEmpty {
                Rectangle().fill(t.hairline).frame(height: 0.5).padding(.horizontal, 12).padding(.vertical, 6)
                Text(thinking.contains { $0.effort != nil } ? "Effort" : "Thinking")
                    .tkFont(13, weight: .semibold).foregroundStyle(t.secondary).padding(.horizontal, 12)
                HStack(spacing: 2) {
                    ForEach(thinking, id: \.label) { c in
                        let on = c.label == chosen
                        Button { model.setThinking(c.label, for: slug) } label: {
                            Text(c.label).tkFont(13, weight: on ? .semibold : .medium)
                                .foregroundStyle(on ? t.text : t.secondary)
                                .lineLimit(1).minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity, minHeight: 34)
                                .background {
                                    if on {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous).fill(t.text.opacity(0.14))
                                            .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                                    }
                                }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(3)
                .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(t.text.opacity(0.06)))
                .padding(.horizontal, 8).padding(.top, 2)
                .accessibilityIdentifier("effortPicker")
            }
        }
        .padding(.vertical, 12).padding(.horizontal, 6)
        .frame(width: 300)
    }

    /// The model in use and the others from the same maker, up to three, in the AI service's order.
    private func shortlist(_ current: String?) -> [ProviderModel] {
        let listed = Set(Thinking.listed(model.buildComputer.models.map(\.id)))
        let all = model.buildComputer.models.filter { $0.supportsTools != false && listed.contains($0.id) }
        guard let current, let mine = all.first(where: { $0.id == current }) else { return Array(all.prefix(3)) }
        let maker = ModelName.maker(mine.id, ownedBy: mine.ownedBy)
        let others = all.filter { $0.id != current && ModelName.maker($0.id, ownedBy: $0.ownedBy) == maker }
        return [mine] + others.prefix(2)
    }

    private func detail(_ m: ProviderModel) -> String {
        let maker = ModelName.maker(m.id, ownedBy: m.ownedBy)
        guard let p = m.price else { return maker }
        let per = p.input + p.output * 0.25
        return "\(maker) · " + (per < 1 ? "Low cost" : per < 6 ? "Medium cost" : "High cost")
    }

    private func pick(_ id: String) {
        Task { await model.updateSettings("tekcor: builder model") { $0.builderModel = Thinking.base(id) } }
    }
}
