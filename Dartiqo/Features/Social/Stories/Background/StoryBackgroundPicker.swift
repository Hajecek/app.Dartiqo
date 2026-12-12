import PhotosUI
import SwiftUI

/// Panel „Pozadí“ v builderu: styl, paleta, animace a výběr z galerie. Výběr se hned ukáže na plátně.
struct StoryBackgroundPicker: View {
    var model: StoryBuilderModel
    @Binding var pickerItem: PhotosPickerItem?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let thumbnail = CGSize(width: 60, height: 106)

    private var design: StoryBackgroundDesign { model.design }
    /// Styl a paleta se zvýrazní, jen když je na plátně návrh (ne fotka ani video).
    private var designShown: Bool {
        if case .gradient = model.background { return true }
        return false
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Pozadí")
                    .font(.system(size: 17, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 18)
                section("Styl") { styles }
                section("Paleta") { palettes }
                VStack(spacing: 10) {
                    Toggle("Animace", isOn: animationBinding)
                        .font(.system(size: 15, weight: .semibold))
                        .tint(Theme.accentFill)
                    PhotosPicker(selection: $pickerItem, matching: .any(of: [.images, .videos]), photoLibrary: .shared()) {
                        Label("Vybrat z galerie", systemImage: "photo.on.rectangle")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(Theme.card, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
        .background(Theme.background)
        .sensoryFeedback(.selection, trigger: model.background) { old, new in
            if case .gradient = new { return old != new }
            return false
        }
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

    // MARK: - Styly

    private var styles: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(StoryBackgroundStyle.allCases, id: \.self) { style in
                    let selected = designShown && design.style == style
                    Button {
                        apply { $0.style = style }
                    } label: {
                        VStack(spacing: 6) {
                            // Náhledy jsou statické (čas 0), animuje se jen plátno.
                            StoryBackgroundDesignView(
                                design: StoryBackgroundDesign(style: style, palette: design.palette, motion: .still),
                                k: Self.thumbnail.width / StoryCanvasGeometry.size.width,
                                animated: false
                            )
                            .frame(width: Self.thumbnail.width, height: Self.thumbnail.height)
                            .clipShape(.rect(cornerRadius: 10))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10)
                                    .strokeBorder(selected ? Theme.accent : Theme.stroke, lineWidth: selected ? 2.5 : 1)
                            }
                            Text(style.name)
                                .font(.system(size: 11, weight: selected ? .bold : .medium))
                                .foregroundStyle(selected ? .primary : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Styl \(style.name)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Palety

    private var palettes: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Theme.storyPalettes, id: \.id) { palette in
                    let selected = designShown && design.palette.id == palette.id
                    Button {
                        apply { $0.palette = palette }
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

    // MARK: - Akce

    private var animationBinding: Binding<Bool> {
        Binding(
            get: { design.motion == .flow },
            set: { on in apply { $0.motion = on ? .flow : .still } }
        )
    }

    /// Změna návrhu z aktuálního (i když je na plátně fotka, panel vychází z posledního návrhu).
    private func apply(_ change: (inout StoryBackgroundDesign) -> Void) {
        var next = design
        change(&next)
        if reduceMotion {
            model.setDesign(next)
        } else {
            withAnimation(.easeInOut(duration: 0.2)) { model.setDesign(next) }
        }
    }
}
