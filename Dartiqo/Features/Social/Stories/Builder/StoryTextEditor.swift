import SwiftUI

/// Úprava textové vrstvy přes plátno: pole vypadá stejně jako hotová vrstva,
/// kolem něj zarovnání, podklad, fonty, barvy a velikost.
struct StoryTextEditor: View {
    var model: StoryBuilderModel
    var id: String
    var k: CGFloat

    @FocusState private var focused: Bool

    private static let fonts: [(SocialStoryText.Font, String)] = [
        (.classic, "Klasik"), (.bold, "Tučné"), (.mono, "Mono"), (.serif, "Patkové"), (.rounded, "Oblé"),
    ]
    static let sizeRange: ClosedRange<Double> = 32...160

    private var text: SocialStoryText? {
        guard case .text(let text)? = model.layers.first(where: { $0.id == id })?.content else { return nil }
        return text
    }

    var body: some View {
        ZStack {
            // Klepnutí mimo pole úpravu ukončí.
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { model.finishEditing() }
            if let text {
                field(text)
                VStack(spacing: 0) {
                    topBar(text)
                    Spacer()
                    VStack(spacing: 12) {
                        fontRow(text)
                        colorRow(text)
                    }
                    .padding(.bottom, 10)
                }
                HStack {
                    sizeSlider(text)
                    Spacer()
                }
            }
        }
        .onAppear { focused = true }
    }

    // MARK: - Pole

    private func field(_ text: SocialStoryText) -> some View {
        TextField("", text: textBinding, axis: .vertical)
            .focused($focused)
            .font(text.storyFont(k: k))
            .foregroundStyle(text.storyColor)
            .tint(text.storyColor)
            .multilineTextAlignment(text.storyTextAlignment)
            // Pole zůstane ve viditelné části plátna i u širšího zalomení, jinak by kurzor ujel z obrazovky.
            .frame(width: min(text.width, StoryCanvasGeometry.maxSafeTextWidth) * k, alignment: text.storyFrameAlignment)
            .storyTextBackground(text, k: k)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel("Text Story")
    }

    private var textBinding: Binding<String> {
        Binding(
            get: { text?.text ?? "" },
            set: { new in model.updateText(id) { $0.text = new } }
        )
    }

    // MARK: - Horní lišta

    private func topBar(_ text: SocialStoryText) -> some View {
        HStack(spacing: 10) {
            Button {
                model.updateText(id) { $0.align = Self.nextAlign($0.align) }
            } label: {
                circleIcon(Self.alignIcon(text.align))
            }
            .accessibilityLabel("Zarovnání")
            .accessibilityValue(Self.alignName(text.align))
            Button {
                model.updateText(id) { $0.background = Self.nextBackground($0.background) }
            } label: {
                circleIcon(Self.backgroundIcon(text.background))
            }
            .accessibilityLabel("Podklad textu")
            .accessibilityValue(Self.backgroundName(text.background))
            Spacer()
            Button {
                model.finishEditing()
            } label: {
                Text("Hotovo")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 18)
                    .frame(height: 44)
                    .background(Theme.brand, in: Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func circleIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(.black.opacity(0.4), in: Circle())
    }

    // MARK: - Fonty a barvy

    private func fontRow(_ text: SocialStoryText) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Self.fonts, id: \.0) { font, name in
                    let selected = text.font == font
                    Button {
                        model.updateText(id) { $0.font = font }
                    } label: {
                        Text(name)
                            .font(Self.previewFont(font))
                            .foregroundStyle(selected ? .black : .white)
                            .padding(.horizontal, 14)
                            .frame(height: 34)
                            .background(selected ? Color.white : Color.black.opacity(0.4), in: Capsule())
                    }
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
        .sensoryFeedback(.selection, trigger: text.font)
    }

    private func colorRow(_ text: SocialStoryText) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Theme.storyTextColors, id: \.hex) { swatch in
                    let hex = swatch.hex
                    let selected = text.color.uppercased() == hex
                    Button {
                        model.updateText(id) { $0.color = hex }
                    } label: {
                        Circle()
                            .fill(Color(storyHex: hex) ?? .white)
                            .frame(width: 28, height: 28)
                            .overlay(Circle().strokeBorder(.white.opacity(0.5), lineWidth: 1))
                            .padding(3)
                            .overlay(Circle().strokeBorder(.white, lineWidth: selected ? 2.5 : 0))
                    }
                    .accessibilityLabel("Barva \(swatch.name)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
        .sensoryFeedback(.selection, trigger: text.color)
    }

    // MARK: - Velikost

    private func sizeSlider(_ text: SocialStoryText) -> some View {
        let length: CGFloat = 220
        return Slider(
            value: Binding(
                get: { min(max(text.size, Self.sizeRange.lowerBound), Self.sizeRange.upperBound) },
                set: { new in model.updateText(id) { $0.size = new.rounded() } }
            ),
            in: Self.sizeRange
        )
        .tint(.white)
        .frame(width: length)
        .rotationEffect(.degrees(-90))
        .frame(width: 44, height: length)
        .padding(.leading, 8)
        .accessibilityLabel("Velikost písma")
    }

    // MARK: - Cykly stylu

    static func nextAlign(_ align: SocialStoryText.Align) -> SocialStoryText.Align {
        switch align {
        case .left: .center
        case .center: .right
        case .right: .left
        }
    }

    static func nextBackground(_ background: SocialStoryText.Background) -> SocialStoryText.Background {
        switch background {
        case .none: .solid
        case .solid: .translucent
        case .translucent: .none
        }
    }

    private static func alignIcon(_ align: SocialStoryText.Align) -> String {
        switch align {
        case .left: "text.alignleft"
        case .center: "text.aligncenter"
        case .right: "text.alignright"
        }
    }

    private static func alignName(_ align: SocialStoryText.Align) -> String {
        switch align {
        case .left: "Vlevo"
        case .center: "Na střed"
        case .right: "Vpravo"
        }
    }

    private static func backgroundIcon(_ background: SocialStoryText.Background) -> String {
        switch background {
        case .none: "character"
        case .solid: "character.textbox"
        case .translucent: "square.on.square.dashed"
        }
    }

    private static func backgroundName(_ background: SocialStoryText.Background) -> String {
        switch background {
        case .none: "Bez podkladu"
        case .solid: "Plný"
        case .translucent: "Průsvitný"
        }
    }

    /// Náhled písma v kapsli (stejná mapa jako vrstva, pevná velikost).
    private static func previewFont(_ font: SocialStoryText.Font) -> Font {
        SocialStoryText(text: "", font: font, color: "#FFFFFF", background: .none, align: .center, size: 15, width: 0)
            .storyFont(k: 1)
    }
}
