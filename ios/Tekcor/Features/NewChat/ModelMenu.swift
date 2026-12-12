import SwiftUI
import TekcorCore

/// The model menu that opens from the chip in the chat box (a glass popover on iOS 26).
/// Two pages: the first screen (shortlist) and "All models" swapped in right there
/// (back chevron on the left).
/// In the All models list, tapping a model makes it the current pick (it swaps with the
/// current model). Long-press a row to choose where it goes: move it to the first screen,
/// or reorder it in the list (top / up / down / bottom). Both orders are stored locally.
/// The effort (thinking level) control is not in this picker: it sits next to the model
/// chip in the composer (see `EffortMenu` in Composer.swift).
struct ModelMenu: View {
    var slug: String?
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @State private var showingAll = false
    @State private var order: [String] = UserDefaults.standard.stringArray(forKey: "tekcor.allModelsOrder.v1") ?? []
    @State private var pinned: [String] = UserDefaults.standard.stringArray(forKey: "tekcor.shortlist.v1") ?? []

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
                    .accessibilityLabel("Back to first screen")
                    Spacer()
                }
                .padding(.horizontal, 12).padding(.top, 4)
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(allModels) { m in
                            Button { pick(m.id) } label: { ModelRow(m: m, current: current) }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button("Move to first screen") { pin(m.id) }
                                    Button("Move to top") { move(m.id, to: 0) }
                                    Button("Move up") { moveUp(m.id) }
                                    Button("Move down") { moveDown(m.id) }
                                    Button("Move to bottom") { move(m.id, to: allModels.count - 1) }
                                }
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
                        .contextMenu {
                            if pinned.contains(m.id) {
                                Button("Remove from first screen") { unpin(m.id) }
                            }
                        }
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

    /// Every pickable model, in the custom order first, then the AI service's order.
    private var allModels: [ProviderModel] {
        let listed = Set(Thinking.listed(model.buildComputer.models.map(\.id)))
        let models = model.buildComputer.models.filter { $0.supportsTools != false && listed.contains($0.id) }
        let ids = models.map(\.id)
        let known = order.filter { ids.contains($0) }
        let rest = ids.filter { !known.contains($0) }
        return (known + rest).compactMap { id in models.first(where: { $0.id == id }) }
    }

    /// The first screen: the current model, then pinned models, filled up to three with
    /// other models from the same maker, in the AI service's order.
    private func shortlist(_ current: String?) -> [ProviderModel] {
        let listed = Set(Thinking.listed(model.buildComputer.models.map(\.id)))
        let all = model.buildComputer.models.filter { $0.supportsTools != false && listed.contains($0.id) }
        let byId = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        var ids: [String] = []
        if let current, byId[current] != nil { ids.append(current) }
        for p in pinned where p != current && byId[p] != nil && !ids.contains(p) { ids.append(p) }
        if let current, let mine = byId[current] {
            let maker = ModelName.maker(mine.id, ownedBy: mine.ownedBy)
            let others = all.filter { $0.id != current && !ids.contains($0.id) && ModelName.maker($0.id, ownedBy: $0.ownedBy) == maker }
            for o in others where ids.count < 3 { ids.append(o.id) }
        } else {
            for m in all where ids.count < 3 && !ids.contains(m.id) { ids.append(m.id) }
        }
        return ids.prefix(3).compactMap { byId[$0] }
    }

    /// Tap: the tapped model becomes the current pick (swaps with the current model).
    private func pick(_ id: String) {
        Task { await model.updateSettings("tekcor: builder model") { $0.builderModel = Thinking.base(id) } }
    }

    private func pin(_ id: String) {
        guard !pinned.contains(id) else { return }
        pinned.append(id)
        UserDefaults.standard.set(pinned, forKey: "tekcor.shortlist.v1")
    }

    private func unpin(_ id: String) {
        pinned.removeAll { $0 == id }
        UserDefaults.standard.set(pinned, forKey: "tekcor.shortlist.v1")
    }

    private func move(_ id: String, to index: Int) {
        var o = order
        guard let from = o.firstIndex(of: id) else { return }
        o.remove(at: from)
        o.insert(id, at: max(0, min(index, o.count)))
        order = o
        UserDefaults.standard.set(o, forKey: "tekcor.allModelsOrder.v1")
    }
    private func moveUp(_ id: String) { if let i = order.firstIndex(of: id) { move(id, to: i - 1) } }
    private func moveDown(_ id: String) { if let i = order.firstIndex(of: id) { move(id, to: i + 1) } }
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
