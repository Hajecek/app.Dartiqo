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
    fileprivate static let thumbnailK = thumbnail.width / StoryCanvasGeometry.size.width

    /// Hotové návrhy s předem spočtenými klíči pro obě nastavení animace (jsou statické).
    fileprivate struct PresetEntry {
        var preset: StoryBackgroundPreset
        var flowKey: String
        var stillKey: String
    }

    fileprivate static let presetEntries: [PresetEntry] = Theme.storyPresets.map { preset in
        var still = preset.design
        still.motion = .still
        var flow = preset.design
        flow.motion = .flow
        return PresetEntry(preset: preset, flowKey: flow.key, stillKey: still.key)
    }

    /// Popisky 5 barev; stejný text má `ColorPicker` i VoiceOver.
    private static let colorTitles = ["Barva okraje", "Barva 2", "Barva 3", "Barva 4", "Barva jádra"]

    /// Volby se zvýrazní, jen když je na plátně návrh (ne fotka ani video).
    private var designShown: Bool {
        if case .gradient = model.background { return true }
        return false
    }

    var body: some View {
        // Návrh se z klíče rozparsuje jednou za vykreslení a předá se dolů.
        let current = model.design
        let shown = designShown
        let currentKey = current.key
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Pozadí")
                    .font(.system(size: 17, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 18)
                // Řady náhledů závisí jen na svých vstupech (ne na parametrech posuvníků),
                // takže tažení posuvníku překreslí plátno a posuvník, ne 29 náhledů.
                section("Návrhy") {
                    PresetRow(
                        motion: current.motion,
                        selectedID: shown ? Self.presetEntries.first { entry in
                            (current.motion == .flow ? entry.flowKey : entry.stillKey) == currentKey
                        }?.preset.id : nil,
                        onRandom: pickRandom,
                        onPick: pickPreset
                    )
                    .equatable()
                }
                section("Styl") {
                    StyleRow(colors: current.colors, base: current.base, selected: shown ? current.style : nil, onPick: pickStyle)
                        .equatable()
                }
                if !shown {
                    Text("Na plátně je fotka nebo video. Úpravy níž se uloží k návrhu; na plátno ho dáš klepnutím na návrh, styl nebo paletu.")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 16)
                }
                section("Barvy") { colorsSection(current, shown: shown) }
                section("Upravit") { tuning(current) }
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

    // MARK: - Výběr návrhu (přepne pozadí)

    /// Náhodný návrh s aktuálním zapnutím animace.
    private func pickRandom() {
        var generator = SystemRandomNumberGenerator()
        var next = StoryBackgroundDesign.random(using: &generator)
        next.motion = model.design.motion
        choose(next)
    }

    /// Hotový návrh s aktuálním zapnutím animace.
    private func pickPreset(_ preset: StoryBackgroundPreset) {
        var next = preset.design
        next.motion = model.design.motion
        choose(next)
    }

    private func pickStyle(_ style: StoryBackgroundStyle) {
        var next = model.design
        next.style = style
        choose(next)
    }

    private func pickPalette(_ palette: StoryBackgroundPalette) {
        var next = model.design
        next.colors = palette.colors
        next.base = palette.base
        choose(next)
    }

    // MARK: - Řady náhledů

    /// Hotové návrhy; překreslí se jen při změně animace nebo výběru.
    private struct PresetRow: View, Equatable {
        var motion: StoryBackgroundMotion
        var selectedID: String?
        var onRandom: () -> Void
        var onPick: (StoryBackgroundPreset) -> Void

        static func == (a: Self, b: Self) -> Bool { a.motion == b.motion && a.selectedID == b.selectedID }

        var body: some View {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 10) {
                    Button(action: onRandom) {
                        VStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Theme.card)
                                .frame(width: StoryBackgroundPicker.thumbnail.width, height: StoryBackgroundPicker.thumbnail.height)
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

                    ForEach(StoryBackgroundPicker.presetEntries, id: \.preset.id) { entry in
                        let selected = entry.preset.id == selectedID
                        Button {
                            onPick(entry.preset)
                        } label: {
                            DesignThumbnail(design: entry.preset.design, name: entry.preset.name, selected: selected)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Návrh \(entry.preset.name)")
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    /// Náhledy stylů mají aktuální barvy a základ, ale výchozí parametry. Tažení posuvníku je tak
    /// nepřekresluje (mění se jen plátno) a styly jsou vidět v čitelné podobě.
    private struct StyleRow: View, Equatable {
        var colors: [String]
        var base: String
        var selected: StoryBackgroundStyle?
        var onPick: (StoryBackgroundStyle) -> Void

        static func == (a: Self, b: Self) -> Bool { a.colors == b.colors && a.base == b.base && a.selected == b.selected }

        var body: some View {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(StoryBackgroundStyle.allCases, id: \.self) { style in
                        let isSelected = selected == style
                        Button {
                            onPick(style)
                        } label: {
                            DesignThumbnail(
                                design: StoryBackgroundDesign(style: style, colors: colors, base: base, params: .default, motion: .still),
                                name: style.name,
                                selected: isSelected
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Styl \(style.name)")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    /// Statický náhled (fáze 0), animuje se jen plátno.
    private struct DesignThumbnail: View {
        var design: StoryBackgroundDesign
        var name: String
        var selected: Bool

        var body: some View {
            var still = design
            still.motion = .still
            return VStack(spacing: 6) {
                StoryBackgroundDesignView(design: still, k: StoryBackgroundPicker.thumbnailK, animated: false)
                    .frame(width: StoryBackgroundPicker.thumbnail.width, height: StoryBackgroundPicker.thumbnail.height)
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
                    .frame(width: StoryBackgroundPicker.thumbnail.width + 8)
            }
        }
    }

    /// Palety; překreslí se jen při změně výběru.
    private struct PaletteRow: View, Equatable {
        var selectedID: String?
        var onPick: (StoryBackgroundPalette) -> Void

        static func == (a: Self, b: Self) -> Bool { a.selectedID == b.selectedID }

        var body: some View {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Theme.storyPalettes, id: \.id) { palette in
                        let selected = palette.id == selectedID
                        Button {
                            onPick(palette)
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
    }

    // MARK: - Barvy

    private func colorsSection(_ current: StoryBackgroundDesign, shown: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            PaletteRow(
                selectedID: shown ? Theme.storyPalettes.first { $0.colors == current.colors }?.id : nil,
                onPick: pickPalette
            )
            .equatable()
            HStack(spacing: 10) {
                ForEach(0..<5, id: \.self) { index in
                    ColorPicker(Self.colorTitles[index], selection: colorBinding(index, current), supportsOpacity: false)
                        .labelsHidden()
                        .accessibilityLabel(Self.colorTitles[index])
                }
                Spacer(minLength: 0)
                Button {
                    tune(current.reversed(), haptic: true)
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
            bases(current)
        }
    }

    private func bases(_ current: StoryBackgroundDesign) -> some View {
        HStack(spacing: 10) {
            Text("Základ")
                .font(.system(size: 13, weight: .semibold))
            ForEach(Theme.storyBases, id: \.hex) { base in
                let selected = designShown && current.base == base.hex
                Button {
                    var next = current
                    next.base = base.hex
                    tune(next, haptic: true)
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
            ColorPicker("Vlastní základ", selection: baseBinding(current), supportsOpacity: false)
                .labelsHidden()
                .accessibilityLabel("Vlastní základ")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Upravit

    private func tuning(_ current: StoryBackgroundDesign) -> some View {
        VStack(spacing: 6) {
            slider("Pruhy", \.bands, current)
            slider("Výplň", \.fill, current)
            slider("Zvlnění", \.warp, current)
            slider("Rozmazání", \.blur, current)
            // Úhel −1…1 je otočení o ±180°; VoiceOver ho čte ve stupních, ne v procentech.
            slider("Úhel", \.angle, current, range: -1...1, value: "\(Int((current.params.angle * 180).rounded())) stupňů")
            slider("Zrno", \.grain, current)
            slider("Rychlost pohybu", \.motion, current)
            Toggle("Animace", isOn: animationBinding(current))
                .font(.system(size: 15, weight: .semibold))
                .tint(Theme.accentFill)
                .padding(.top, 4)
        }
        .padding(.horizontal, 16)
    }

    private func slider(
        _ title: String,
        _ path: WritableKeyPath<StoryBackgroundParams, Double>,
        _ current: StoryBackgroundDesign,
        range: ClosedRange<Double> = 0...1,
        value accessibilityText: String? = nil
    ) -> some View {
        let slider = Slider(
            value: Binding(
                get: { current.params[keyPath: path] },
                set: { value in
                    var next = model.design
                    next.params[keyPath: path] = value
                    model.tuneDesign(next)
                }
            ),
            in: range
        )
        .tint(Theme.accentFill)
        .accessibilityLabel(title)
        return HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 112, alignment: .leading)
            if let accessibilityText {
                slider.accessibilityValue(accessibilityText)
            } else {
                slider
            }
        }
    }

    // MARK: - Akce

    private func animationBinding(_ current: StoryBackgroundDesign) -> Binding<Bool> {
        Binding(
            get: { current.motion == .flow },
            set: { on in
                var next = model.design
                next.motion = on ? .flow : .still
                tune(next, haptic: true)
            }
        )
    }

    private func colorBinding(_ index: Int, _ current: StoryBackgroundDesign) -> Binding<Color> {
        Binding(
            get: { Color(storyHex: current.colors[index]) ?? .black },
            set: { color in
                var next = model.design
                next.colors[index] = color.storyHex
                model.tuneDesign(next)
            }
        )
    }

    private func baseBinding(_ current: StoryBackgroundDesign) -> Binding<Color> {
        Binding(
            get: { Color(storyHex: current.base) ?? .black },
            set: { color in
                var next = model.design
                next.base = color.storyHex
                model.tuneDesign(next)
            }
        )
    }

    /// Úprava klepnutím (Obrátit, základ, animace): nad fotkou nebo videem se jen zapamatuje.
    private func tune(_ next: StoryBackgroundDesign, haptic: Bool) {
        if haptic { tick += 1 }
        if reduceMotion {
            model.tuneDesign(next)
        } else {
            withAnimation(.easeInOut(duration: 0.2)) { model.tuneDesign(next) }
        }
    }

    /// Výslovný výběr návrhu: pozadí se přepne na návrh (i místo fotky), haptika a krátká animace zvýraznění.
    private func choose(_ next: StoryBackgroundDesign) {
        tick += 1
        if reduceMotion {
            model.setDesign(next)
        } else {
            withAnimation(.easeInOut(duration: 0.2)) { model.setDesign(next) }
        }
    }
}
