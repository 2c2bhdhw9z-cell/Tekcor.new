import SwiftUI
import TekcorCore

/// tekcor's theme selector: a carousel of large glass cards, each a live mini Home in that theme
/// and the current colour, then colour circles. Every change applies to the whole app at once.
struct LookSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @State private var custom: Color = .green
    @State private var picked: ThemeChoice?

    var body: some View {
        let t = TK(scheme: scheme, appearance: appearance)
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                Text("Look").font(.system(size: 17, weight: .semibold))
                HStack { Spacer(); GlassCircle(systemName: "checkmark", accentGlyph: true, label: "Done") { dismiss() } }
            }
            .padding(.horizontal, 18).padding(.top, 18)

            TKCaps("Theme").padding(.horizontal, 20).padding(.top, 8)
            ScrollView(.horizontal) {
                LazyHStack(spacing: 14) {
                    ForEach(ThemeChoice.allCases, id: \.self) { th in
                        ThemeCard(theme: th, selected: appearance.theme == th, accent: appearance.accent, system: scheme)
                            .onTapGesture {
                                withAnimation(.smooth) { model.setTheme(th) }
                                picked = th
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(th.title)
                            .accessibilityAddTraits(appearance.theme == th ? [.isButton, .isSelected] : .isButton)
                            .scrollTransition(.interactive, axis: .horizontal) { v, phase in
                                v.scaleEffect(phase.isIdentity ? 1 : 0.94).opacity(phase.isIdentity ? 1 : 0.8)
                            }
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, 20).padding(.vertical, 10)
            }
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.viewAligned)
            .frame(height: 330)
            .sensoryFeedback(.selection, trigger: picked)

            TKCaps("Colour").padding(.horizontal, 20)
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(Accent.presets, id: \.name) { preset in
                        Button { withAnimation(.smooth) { model.setAccent(preset.color) } } label: {
                            ColourDot(color: Color(preset.color), selected: preset.color == appearance.accent,
                                      tick: Color(Accent.textColor(on: preset.color)), ring: t.text)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(preset.name)
                        .accessibilityAddTraits(preset.color == appearance.accent ? .isSelected : [])
                    }
                    ZStack {
                        ColorPicker("Custom", selection: $custom, supportsOpacity: false)
                            .labelsHidden().scaleEffect(1.5).frame(width: 50, height: 50)
                        if !Accent.presets.contains(where: { $0.color == appearance.accent }) {
                            Circle().strokeBorder(t.text, lineWidth: 2).frame(width: 56, height: 56).allowsHitTesting(false)
                        }
                    }
                    .frame(width: 56, height: 56)
                    .accessibilityLabel("Custom colour")
                }
                .padding(.horizontal, 20).padding(.vertical, 8)
            }
            .scrollIndicators(.hidden)
            .sensoryFeedback(.selection, trigger: appearance.accent)
            Text("Custom opens Apple's colour picker, so any colour works. Text on the colour turns black or white to stay readable.")
                .font(.system(size: 12)).foregroundStyle(t.secondary)
                .padding(.horizontal, 24).padding(.top, 4)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .presentationDetents([.large])
        .presentationCornerRadius(40)
        .presentationBackground(t.sheet)
        .onAppear { custom = appearance.accentColor }
        .onChange(of: custom) { _, c in
            if c.rgb != appearance.accent { model.setAccent(c.rgb) }
        }
    }
}

private struct ColourDot: View {
    var color: Color
    var selected: Bool
    var tick: Color
    var ring: Color
    var body: some View {
        ZStack {
            Circle().fill(color).frame(width: 46, height: 46)
            if selected {
                Circle().strokeBorder(ring, lineWidth: 2).frame(width: 56, height: 56)
                Image(systemName: "checkmark").font(.system(size: 16, weight: .bold)).foregroundStyle(tick)
            }
        }
        .frame(width: 56, height: 56)
        .contentShape(Circle())
    }
}

/// One theme as a 180 × 300 glass card holding a small live Home.
struct ThemeCard: View {
    var theme: ThemeChoice
    var selected: Bool
    var accent: RGB
    var system: ColorScheme

    var body: some View {
        let dark = theme == .dark || (theme == .system && system == .dark)
        let page: Color = {
            switch theme {
            case .softMatcha: return Color(RGB(hex: "#EAF0E1")!)
            case .warmPaper: return Color(RGB(hex: "#F4ECDD")!)
            default: return dark ? .black : .white
            }
        }()
        let surface: Color = {
            switch theme {
            case .softMatcha: return Color(RGB(hex: "#F6F9F1")!)
            case .warmPaper: return Color(RGB(hex: "#FBF6EC")!)
            default: return dark ? Color(white: 0.112) : Color(red: 0.957, green: 0.957, blue: 0.965)
            }
        }()
        let text: Color = {
            switch theme {
            case .softMatcha: return Color(RGB(hex: "#22301F")!)
            case .warmPaper: return Color(RGB(hex: "#3A2F22")!)
            default: return dark ? Color(white: 0.93) : Color(white: 0.07)
            }
        }()
        let a = Color(accent)
        VStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 4) {
                    Spacer()
                    Capsule().fill(text.opacity(0.1)).frame(width: 30, height: 14)
                    Circle().fill(text.opacity(0.1)).frame(width: 14, height: 14)
                }
                FuelArc(fraction: 0.72, size: 26, lineWidth: 2.5, tint: a, showsPercent: false).padding(.top, 14)
                Text("Hello").font(.system(size: 16, weight: .semibold)).foregroundStyle(text.opacity(0.88))
                Spacer(minLength: 0)
                ForEach(0..<2, id: \.self) { i in
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 3).fill(i == 0 ? a : text.opacity(0.25)).frame(width: 12, height: 12)
                        Capsule().fill(text.opacity(0.2)).frame(width: i == 0 ? 54 : 40, height: 6)
                    }
                    RoundedRectangle(cornerRadius: 7).fill(surface).frame(height: 20)
                        .overlay(alignment: .leading) { Capsule().fill(text.opacity(0.18)).frame(width: 60, height: 5).padding(.leading, 8) }
                }
                HStack {
                    Capsule().fill(text.opacity(0.1)).frame(width: 66, height: 22)
                    Spacer()
                    Capsule().fill(a).frame(width: 36, height: 22)
                }
                .padding(.top, 4)
            }
            .padding(12)
            .frame(width: 156, height: 236)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(page))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(text.opacity(0.08)))
            HStack(spacing: 6) {
                Text(theme.title).font(.system(size: 15, weight: .semibold))
                if selected {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(a).transition(.scale.combined(with: .opacity))
                }
            }
            .frame(height: 22)
        }
        .padding(12)
        .frame(width: 180, height: 300)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(selected ? a : .clear, lineWidth: 3))
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .animation(.smooth, value: selected)
    }
}
