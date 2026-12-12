import SwiftUI
import TekcorCore

/// The model menu that opens from the chip in the chat box (a glass popover on iOS 26).
/// Shows the full model list directly. Tapping a model swaps it with the current pick:
/// the tapped model becomes the current model and takes the current model's spot in the
/// list. Long-press a row to choose where it goes (top, up, down, bottom). The custom
/// order is stored locally on the device.
/// The effort (thinking level) control is not in this picker: it sits next to the model
/// chip in the composer (see `EffortMenu` in Composer.swift).
struct ModelMenu: View {
    var slug: String?
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @State private var order: [String] = ModelMenu.loadOrder()

    private static let orderKey = "tekcor.allModelsOrder.v1"

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        let current = model.settings.builderModel.map(Thinking.base)
        VStack(alignment: .leading, spacing: 4) {
            Text("Model").tkFont(13, weight: .semibold).foregroundStyle(t.secondary).padding(.horizontal, 12).padding(.top, 4)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 4) {
                    ForEach(allModels) { m in
                        Button { swap(m.id, current: current) } label: { ModelRow(m: m, current: current) }
                            .buttonStyle(.plain)
                            .contextMenu {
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
        }
        .padding(.vertical, 12).padding(.horizontal, 6)
        .frame(width: 300)
    }

    /// Every pickable model, in the user's custom order first, then the AI service's order.
    private var allModels: [ProviderModel] {
        let listed = Set(Thinking.listed(model.buildComputer.models.map(\.id)))
        let models = model.buildComputer.models.filter { $0.supportsTools != false && listed.contains($0.id) }
        let ids = models.map(\.id)
        let known = order.filter { ids.contains($0) }
        let rest = ids.filter { !known.contains($0) }
        return (known + rest).compactMap { id in models.first(where: { $0.id == id }) }
    }

    /// Tap: the tapped model becomes current and swaps places with the current model.
    private func swap(_ id: String, current: String?) {
        var o = order
        if let current, let i = o.firstIndex(of: id), let j = o.firstIndex(of: current) {
            o.swapAt(i, j)
            save(o)
        } else if !o.contains(id) {
            o.insert(id, at: 0)
            save(o)
        }
        Task { await model.updateSettings("tekcor: builder model") { $0.builderModel = Thinking.base(id) } }
    }

    private func move(_ id: String, to index: Int) {
        var o = order
        guard let from = o.firstIndex(of: id) else { return }
        o.remove(at: from)
        o.insert(id, at: max(0, min(index, o.count)))
        save(o)
    }
    private func moveUp(_ id: String) { if let i = order.firstIndex(of: id) { move(id, to: i - 1) } }
    private func moveDown(_ id: String) { if let i = order.firstIndex(of: id) { move(id, to: i + 1) } }

    private func save(_ o: [String]) {
        order = o
        UserDefaults.standard.set(o, forKey: ModelMenu.orderKey)
    }

    private static func loadOrder() -> [String] {
        UserDefaults.standard.stringArray(forKey: orderKey) ?? []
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
