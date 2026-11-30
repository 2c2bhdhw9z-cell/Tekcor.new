import SwiftUI

/// The colour picker, kept as clean as the one the owner uses in FreeMilk: one calm sheet,
/// a live preview at the top, a row of ready-made circles with a tick, and a Custom circle
/// that opens Apple's own picker (Part 2, DESIGN).
struct AccentPickerSheet: View {
    @Environment(Appearance.self) private var appearance
    @Environment(\.dismiss) private var dismiss

    /// Called with every change, so the colour applies everywhere at once.
    var onChange: (RGB) -> Void

    init(onChange: @escaping (RGB) -> Void) {
        self.onChange = onChange
    }

    @State private var custom: Color = Color(Accent.defaultAccent)
    @State private var customTaken = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    preview
                    circles
                    Text("Your colour is used for buttons, play buttons, “Read more” and anything else that should stand out. You pick the theme separately.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(20)
            }
            .background(appearance.palette.background)
            .navigationTitle("Colour")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .font(.body.weight(.semibold))
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear {
            guard !customTaken else { return }
            customTaken = true
            if !Accent.isPreset(appearance.accent) { custom = Color(appearance.accent) }
        }
        .onChange(of: custom) { _, newValue in
            let picked = newValue.rgb
            guard picked.hex != appearance.accent.hex else { return }
            choose(picked)
        }
    }

    // MARK: Preview

    private var preview: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "square.stack.3d.up")
                    .font(.system(size: 15, weight: .light))
                    .foregroundStyle(appearance.onAccent)
                Text("Roadmap card")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(appearance.onAccent)
                Spacer()
                Image(systemName: "play.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(appearance.onAccent)
                    .frame(width: 30, height: 30)
                    .background(Color.black.opacity(0.18), in: Circle())
            }
            Text("A home screen with this season's matches and their scores.")
                .font(.subheadline)
                .foregroundStyle(appearance.onAccent)
            HStack(spacing: 4) {
                Text("Read more")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(appearance.onAccent)
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(appearance.onAccent)
                Spacer()
                HStack(spacing: 6) {
                    Text("Send")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(appearance.onAccent)
                    Image(systemName: "arrow.up")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(appearance.onAccent)
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 30)
                .background(Color.black.opacity(0.18), in: Capsule())
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(appearance.mutedAccent, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .animation(.smooth, value: appearance.accent)
    }

    // MARK: The circles

    private var circles: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pick a colour")
                .font(.subheadline.weight(.semibold))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(Accent.presets, id: \.hex) { preset in
                        CircleChoice(colour: Color(preset), chosen: appearance.accent.hex == preset.hex)
                            .onTapGesture { choose(preset) }
                    }
                    customCircle
                }
                .padding(.horizontal, 2)
                .padding(.vertical, 4)
            }
        }
    }

    private var customCircle: some View {
        let chosen = !Accent.isPreset(appearance.accent)
        return VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(
                        AngularGradient(
                            colors: [.red, .orange, .yellow, .green, .blue, .purple, .red],
                            center: .center
                        )
                    )
                    .frame(width: 44, height: 44)
                if chosen {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.35), radius: 1)
                }
                ColorPicker("Your own colour", selection: $custom, supportsOpacity: false)
                    .labelsHidden()
                    .frame(width: 44, height: 44)
                    .opacity(0.02)
            }
            .frame(width: 44, height: 44)
            .overlay { Circle().strokeBorder(Color.primary.opacity(0.12), lineWidth: chosen ? 0 : 1) }
            Text("Custom")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(width: 52)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Custom colour")
    }

    private func choose(_ colour: RGB) {
        appearance.accent = colour
        onChange(colour)
    }
}

private struct CircleChoice: View {
    let colour: Color
    let chosen: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(colour)
                .frame(width: 44, height: 44)
            if chosen {
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color(Accent.text(on: colour.rgb)))
            }
        }
        .frame(width: 44, height: 44)
        .overlay { Circle().strokeBorder(Color.primary.opacity(0.12), lineWidth: 1) }
        .contentShape(Circle())
        .accessibilityLabel("Colour")
        .accessibilityAddTraits(chosen ? [.isSelected] : [])
    }
}
