import SwiftUI

/// Pruh druhů nad dokem nového příspěvku: ikona a název každého druhu z `SocialPostTypes.creatable`
/// v barvě druhu, vybraný je podbarvený. Když se nevejde, jde posunout do strany.
struct SocialComposerTypeBar: View {
    let selected: SocialPostKind
    /// Okraj vedle sloupce s textem. Řada začíná zarovnaná s ním, ale posouvá se přes celé okno.
    var side: CGFloat = 0
    let onSelect: (SocialPostKind) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(SocialPostTypes.creatable) { info in
                        chip(info)
                            .id(info.kind)
                    }
                }
                .padding(.horizontal, 16 + side)
            }
            .scrollIndicators(.hidden)
            .onChange(of: selected) { _, kind in
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { proxy.scrollTo(kind, anchor: .center) }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Druh příspěvku")
    }

    private func chip(_ info: SocialPostTypeInfo) -> some View {
        let isSelected = info.kind == selected
        return Button { onSelect(info.kind) } label: {
            HStack(spacing: 6) {
                Image(systemName: info.icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(info.tint)
                    .accessibilityHidden(true)
                Text(info.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.7))
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(isSelected ? info.tint.opacity(0.22) : .white.opacity(0.06), in: Capsule())
            .overlay(Capsule().strokeBorder(isSelected ? info.tint.opacity(0.7) : .white.opacity(0.08), lineWidth: isSelected ? 1.5 : 1))
            .contentShape(Capsule())
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityLabel(info.title)
        .accessibilityHint(info.subtitle)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
