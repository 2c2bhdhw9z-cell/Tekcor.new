import SwiftUI

/// The colour picker: one calm sheet, a live card at the top drawn the way the app draws
/// everything else, and a row of ready-made chips with a Custom chip at the end that opens
/// Apple's own picker (Part 2, DESIGN).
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
                    chips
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

    /// The sample card is a real card in the app's own colours, with the accent only where
    /// the app would use it: the play button, “Read more” and Send.
    private var preview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(appearance.accentColor)
                Text("ROADMAP CARD")
                    .font(.caption2.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(appearance.palette.secondaryText)
                Spacer()
                Image(systemName: "play.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(appearance.onAccent)
                    .frame(width: 30, height: 30)
                    .background(appearance.accentColor, in: Circle())
            }
            Text("A home screen with this season's matches and their scores.")
                .font(.headline)
                .foregroundStyle(appearance.palette.text)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 4) {
                Text("Read more")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(appearance.accentColor)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(appearance.accentColor)
                Spacer()
                HStack(spacing: 5) {
                    Text("Send")
                        .font(.footnote.weight(.bold))
                    Image(systemName: "arrow.up")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundStyle(appearance.onAccent)
                .padding(.horizontal, 12)
                .frame(minHeight: 30)
                .background(appearance.accentColor, in: Capsule())
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(appearance.palette.surface,
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(appearance.palette.hairline)
        }
        .animation(.smooth, value: appearance.accent)
    }

    // MARK: The chips

    private var chips: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pick a colour")
                .font(.subheadline.weight(.semibold))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5),
                      spacing: 14) {
                ForEach(Accent.presets, id: \.hex) { preset in
                    SwatchChoice(colour: Color(preset), chosen: appearance.accent.hex == preset.hex)
                        .onTapGesture { choose(preset) }
                }
                customChip
            }
        }
    }

    private var customChip: some View {
        let chosen = !Accent.isPreset(appearance.accent)
        return ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AngularGradient(colors: [.red, .orange, .yellow, .green, .blue, .purple, .red],
                                      center: .center))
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
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(chosen ? 0 : 0.12), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Custom colour")
    }

    private func choose(_ colour: RGB) {
        appearance.accent = colour
        onChange(colour)
    }
}

private struct SwatchChoice: View {
    let colour: Color
    let chosen: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(colour)
                .frame(width: 44, height: 44)
            if chosen {
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color(Accent.text(on: colour.rgb)))
            }
        }
        .frame(width: 44, height: 44)
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityLabel("Colour")
        .accessibilityAddTraits(chosen ? [.isSelected] : [])
    }
}
