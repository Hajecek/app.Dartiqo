import PhotosUI
import SwiftUI

/// Panel „Pozadí“ v builderu: hotové návrhy, styl, barvy, úpravy a výběr z galerie.
/// Každá změna se hned ukáže na plátně.
struct StoryBackgroundPicker: View {
    var model: StoryBuilderModel
    @Binding var pickerItem: PhotosPickerItem?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Haptika jen u klepnutí na volbu, ne při tažení posuvníku.
    @State private var tick = 0

    static let thumbnail = CGSize(width: 60, height: 106)

    private var design: StoryBackgroundDesign { model.design }
    /// Volby se zvýrazní, jen když je na plátně návrh (ne fotka ani video).
    private var designShown: Bool {
        if case .gradient = model.background { return true }
        return false
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Pozadí")
                    .font(.system(size: 17, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 18)
                section("Návrhy") { presets }
                section("Styl") { styles }
                section("Barvy") { colorsSection }
                section("Upravit") { tuning }
                PhotosPicker(selection: $pickerItem, matching: .any(of: [.images, .videos]), photoLibrary: .shared()) {
                    Label("Vybrat z galerie", systemImage: "photo.on.rectangle")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Theme.card, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
        .background(Theme.background)
        .sensoryFeedback(.selection, trigger: tick)
        // Vybraná fotka nebo video: panel se zavře, builder je načte.
        .onChange(of: pickerItem) { _, item in
            if item != nil { dismiss() }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)
            content()
        }
    }

    // MARK: - Návrhy

    private var presets: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 10) {
                Button {
                    var generator = SystemRandomNumberGenerator()
                    choose(keepingMotion(.random(using: &generator)))
                } label: {
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Theme.card)
                            .frame(width: Self.thumbnail.width, height: Self.thumbnail.height)
                            .overlay {
                                Image(systemName: "shuffle")
                                    .font(.system(size: 20, weight: .semibold))
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.stroke, lineWidth: 1)
                            }
                        Text("Náhodně")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Náhodný návrh")

                ForEach(Theme.storyPresets, id: \.id) { preset in
                    let candidate = keepingMotion(preset.design)
                    let selected = designShown && candidate.key == design.key
                    Button {
                        choose(candidate)
                    } label: {
                        thumbnail(candidate, name: preset.name, selected: selected)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Návrh \(preset.name)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Styly

    private var styles: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 10) {
                ForEach(StoryBackgroundStyle.allCases, id: \.self) { style in
                    let selected = designShown && design.style == style
                    let candidate = withStyle(style)
                    Button {
                        choose(candidate)
                    } label: {
                        thumbnail(candidate, name: style.name, selected: selected)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Styl \(style.name)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
    }

    /// Statický náhled (čas 0), animuje se jen plátno.
    private func thumbnail(_ design: StoryBackgroundDesign, name: String, selected: Bool) -> some View {
        var still = design
        still.motion = .still
        return VStack(spacing: 6) {
            StoryBackgroundDesignView(design: still, k: Self.thumbnail.width / StoryCanvasGeometry.size.width, animated: false)
                .frame(width: Self.thumbnail.width, height: Self.thumbnail.height)
                .clipShape(.rect(cornerRadius: 10))
                .overlay {
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(selected ? Theme.accent : Theme.stroke, lineWidth: selected ? 2.5 : 1)
                }
            Text(name)
                .font(.system(size: 11, weight: selected ? .bold : .medium))
                .foregroundStyle(selected ? .primary : .secondary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: Self.thumbnail.width + 8)
        }
    }

    // MARK: - Barvy

    private var colorsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            palettes
            HStack(spacing: 10) {
                ForEach(0..<5, id: \.self) { index in
                    ColorPicker("Barva \(index + 1)", selection: colorBinding(index), supportsOpacity: false)
                        .labelsHidden()
                        .accessibilityLabel(index == 0 ? "Barva okraje" : index == 4 ? "Barva jádra" : "Barva \(index + 1)")
                }
                Spacer(minLength: 0)
                Button {
                    choose(design.reversed())
                } label: {
                    Label("Obrátit", systemImage: "arrow.left.arrow.right")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .background(Theme.card, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Obrátit barvy")
            }
            .padding(.horizontal, 16)
            bases
        }
    }

    private var palettes: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Theme.storyPalettes, id: \.id) { palette in
                    let selected = designShown && design.colors == palette.colors
                    Button {
                        var next = design
                        next.colors = palette.colors
                        next.base = palette.base
                        choose(next)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 0) {
                                ForEach(Array(palette.colors.enumerated()), id: \.offset) { _, hex in
                                    Rectangle().fill(Color(storyHex: hex) ?? .black)
                                }
                            }
                            .frame(width: 96, height: 28)
                            .clipShape(.rect(cornerRadius: 8))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(selected ? Theme.accent : Theme.stroke, lineWidth: selected ? 2.5 : 1)
                            }
                            Text(palette.name)
                                .font(.system(size: 11, weight: selected ? .bold : .medium))
                                .foregroundStyle(selected ? .primary : .secondary)
                                .lineLimit(1)
                                .frame(width: 96, alignment: .leading)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Paleta \(palette.name)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var bases: some View {
        HStack(spacing: 10) {
            Text("Základ")
                .font(.system(size: 13, weight: .semibold))
            ForEach(Theme.storyBases, id: \.hex) { base in
                let selected = designShown && design.base == base.hex
                Button {
                    var next = design
                    next.base = base.hex
                    choose(next)
                } label: {
                    Circle()
                        .fill(Color(storyHex: base.hex) ?? .black)
                        .frame(width: 30, height: 30)
                        .overlay {
                            Circle().strokeBorder(selected ? Theme.accent : Theme.stroke, lineWidth: selected ? 2.5 : 1)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Základ \(base.name)")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
            ColorPicker("Vlastní základ", selection: baseBinding, supportsOpacity: false)
                .labelsHidden()
                .accessibilityLabel("Vlastní základ")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Upravit

    private var tuning: some View {
        VStack(spacing: 6) {
            slider("Pruhy", \.bands)
            slider("Výplň", \.fill)
            slider("Zvlnění", \.warp)
            slider("Rozmazání", \.blur)
            slider("Úhel", \.angle, range: -1...1)
            slider("Zrno", \.grain)
            slider("Rychlost pohybu", \.motion)
            Toggle("Animace", isOn: animationBinding)
                .font(.system(size: 15, weight: .semibold))
                .tint(Theme.accentFill)
                .padding(.top, 4)
        }
        .padding(.horizontal, 16)
    }

    private func slider(_ title: String, _ path: WritableKeyPath<StoryBackgroundParams, Double>, range: ClosedRange<Double> = 0...1) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 112, alignment: .leading)
            Slider(
                value: Binding(
                    get: { design.params[keyPath: path] },
                    set: { value in
                        var next = design
                        next.params[keyPath: path] = value
                        model.setDesign(next)
                    }
                ),
                in: range
            )
            .tint(Theme.accentFill)
            .accessibilityLabel(title)
        }
    }

    // MARK: - Akce

    private var animationBinding: Binding<Bool> {
        Binding(
            get: { design.motion == .flow },
            set: { on in
                var next = design
                next.motion = on ? .flow : .still
                choose(next)
            }
        )
    }

    private func colorBinding(_ index: Int) -> Binding<Color> {
        Binding(
            get: { Color(storyHex: design.colors[index]) ?? .black },
            set: { color in
                var next = design
                next.colors[index] = color.storyHex
                model.setDesign(next)
            }
        )
    }

    private var baseBinding: Binding<Color> {
        Binding(
            get: { Color(storyHex: design.base) ?? .black },
            set: { color in
                var next = design
                next.base = color.storyHex
                model.setDesign(next)
            }
        )
    }

    /// Hotový návrh s aktuálním zapnutím animace.
    private func keepingMotion(_ preset: StoryBackgroundDesign) -> StoryBackgroundDesign {
        var next = preset
        next.motion = design.motion
        return next
    }

    private func withStyle(_ style: StoryBackgroundStyle) -> StoryBackgroundDesign {
        var next = design
        next.style = style
        return next
    }

    /// Klepnutí na volbu: nový návrh, haptika a krátká animace zvýraznění.
    private func choose(_ next: StoryBackgroundDesign) {
        tick += 1
        if reduceMotion {
            model.setDesign(next)
        } else {
            withAnimation(.easeInOut(duration: 0.2)) { model.setDesign(next) }
        }
    }
}
