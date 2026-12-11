import SwiftUI
import TekcorCore

/// The model menu that opens from the chip in the chat box (a glass popover on iOS 26).
/// Two pages: the shortlist, and "All models" swapped in right there (back chevron on the
/// left), so any listed model can be picked without leaving the popover.
/// The effort (thinking level) control is no longer in this picker: it sits next to the
/// model chip in the composer (see `EffortMenu` in Composer.swift).
struct ModelMenu: View {
    var slug: String?
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @State private var showingAll = false

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        let current = model.settings.builderModel.map(Thinking.base)
        VStack(alignment: .leading, spacing: 4) {
            if showingAll {
                HStack(spacing: 6) {
                    Button { withAnimation(.snappy) { showingAll = false } } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left").tkFont(13, weight: .semibold)
                            Text("All models").tkFont(13, weight: .semibold)
                        }
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(t.secondary)
                    .accessibilityIdentifier("allModelsBack")
                    .accessibilityLabel("Back to shortlist")
                    Spacer()
                }
                .padding(.horizontal, 12).padding(.top, 4)
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(allModels) { m in
                            Button { pick(m.id) } label: { ModelRow(m: m, current: current) }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(m.id == current ? .isSelected : [])
                        }
                    }
                }
                .frame(maxHeight: 380)
            } else {
                Text("Model").tkFont(13, weight: .semibold).foregroundStyle(t.secondary).padding(.horizontal, 12).padding(.top, 4)
                ForEach(shortlist(current)) { m in
                    Button { pick(m.id) } label: { ModelRow(m: m, current: current) }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(m.id == current ? .isSelected : [])
                }
                Button { withAnimation(.snappy) { showingAll = true } } label: {
                    HStack {
                        Text("All models").tkFont(15).foregroundStyle(t.text)
                        Spacer()
                        Image(systemName: "chevron.right").tkFont(12, weight: .semibold).foregroundStyle(t.tertiary)
                    }
                    .padding(.horizontal, 12).frame(height: 40).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("allModels")
            }
        }
        .padding(.vertical, 12).padding(.horizontal, 6)
        .frame(width: 300)
    }

    /// Every model worth picking, in the AI service's order.
    private var allModels: [ProviderModel] {
        let listed = Set(Thinking.listed(model.buildComputer.models.map(\.id)))
        return model.buildComputer.models.filter { $0.supportsTools != false && listed.contains($0.id) }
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

    private func pick(_ id: String) {
        Task { await model.updateSettings("tekcor: builder model") { $0.builderModel = Thinking.base(id) } }
    }
}

/// One model row in the menu: name and cost, checkmark when it is the current model.
private struct ModelRow: View {
    let m: ProviderModel
    let current: String?
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(ModelName.pretty(m.id)).tkFont(16, weight: .medium).foregroundStyle(t.text)
                Text(detail).tkFont(13).foregroundStyle(t.secondary)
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

    private var detail: String {
        let maker = ModelName.maker(m.id, ownedBy: m.ownedBy)
        guard let p = m.price else { return maker }
        let per = p.input + p.output * 0.25
        return "\(maker) · " + (per < 1 ? "Low cost" : per < 6 ? "Medium cost" : "High cost")
    }
}
