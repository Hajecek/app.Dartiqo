import SwiftUI

/// Panel zespodu „Co přidáš?“: dlaždice s druhy příspěvků ve dvou sloupcích.
/// Otevírá ho Přidat ve spodní liště a + v hlavičce feedu.
struct SocialTypePickerSheet: View {
    /// Počet rozepsaných konceptů. Řádek „Koncepty (N)“ se ukáže jen když je > 0.
    /// Hook pro Task 11: až bude `SocialDraftStore`, předá se sem `SocialDraftStore.shared.drafts.count`.
    var drafts: Int = 0
    /// Klepnutí na řádek konceptů (Task 11).
    var onDrafts: () -> Void = {}
    var onPick: (SocialPostKind) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var picked: SocialPostKind?

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Co přidáš?")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.top, 22)
                if drafts > 0 {
                    draftsRow
                }
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(SocialPostTypes.creatable) { info in
                        Button {
                            picked = info.kind
                            onPick(info.kind)
                            dismiss()
                        } label: {
                            tile(info)
                        }
                        .buttonStyle(SocialTypeTileStyle())
                        .accessibilityLabel(info.title)
                        .accessibilityHint(info.subtitle)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .scrollBounceBehavior(.basedOnSize)
        .sensoryFeedback(.selection, trigger: picked)
        .background(Color(white: 0.07))
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(white: 0.07))
        .preferredColorScheme(.dark)
    }

    private func tile(_ info: SocialPostTypeInfo) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: info.icon)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(info.tint)
                .frame(width: 46, height: 46)
                .background(info.tint.opacity(0.16), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(info.title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                Text(info.subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(.white.opacity(0.08))
        }
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var draftsRow: some View {
        Button(action: onDrafts) {
            HStack(spacing: 12) {
                Image(systemName: "doc.text")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white.opacity(0.8))
                    .accessibilityHidden(true)
                Text("Koncepty (\(drafts))")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white.opacity(0.4))
                    .accessibilityHidden(true)
            }
            .padding(14)
            .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(SocialTypeTileStyle())
    }
}

/// Stisk dlaždice: lehce se zmenší. S omezeným pohybem jen ztmavne.
private struct SocialTypeTileStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
