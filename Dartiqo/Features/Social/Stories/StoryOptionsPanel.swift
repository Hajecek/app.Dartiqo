import SwiftUI

/// Panel ⋯ u mojí Story: vyjede zespodu přímo v přehrávači (ne systémová nabídka ani další okno).
/// Nabízí „Kdo viděl“ a „Smazat Story“; smazání se potvrdí na místě a během mazání ukáže průběh.
/// Ne `.sheet`: zavírající se sheet UIKitu chytal klepnutí a zavíral celý přehrávač.
struct StoryOptionsPanel: View {
    enum Stage: Equatable { case options, confirmDelete }

    @Binding var stage: Stage?
    let viewCount: Int
    let created: Date
    /// Mazání běží: panel nejde zavřít a tlačítko točí kolečko.
    let deleting: Bool
    /// Chyba posledního pokusu o smazání.
    let error: String?
    var onViewers: () -> Void
    var onDelete: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture(perform: close)
                .accessibilityHidden(true)

            VStack(spacing: 0) {
                Capsule()
                    .fill(.white.opacity(0.25))
                    .frame(width: 36, height: 5)
                    .padding(.top, 10)
                    .padding(.bottom, 14)
                Group {
                    switch stage {
                    case .confirmDelete: confirm
                    default: options
                    }
                }
                .transition(reduceMotion ? .opacity : .asymmetric(
                    insertion: .opacity.combined(with: .scale(scale: 0.96, anchor: .bottom)),
                    removal: .opacity))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity)
            // Plný podklad chytá dotyky, takže klepnutí na panel ho nezavře.
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                    .fill(Theme.cardInk)
                    .overlay {
                        UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                            .strokeBorder(.white.opacity(0.08))
                    }
                    .ignoresSafeArea(edges: .bottom)
            }
            .gesture(DragGesture(minimumDistance: 20).onEnded { value in
                if value.translation.height > 60 { close() }
            })
            .environment(\.colorScheme, .dark)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, close)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.86), value: stage)
        .sensoryFeedback(.warning, trigger: stage) { _, now in now == .confirmDelete }
    }

    // MARK: - Volby

    private var options: some View {
        VStack(spacing: 10) {
            Text("Tvoje Story · \(SocialDate.relative(created))")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white.opacity(0.5))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)
                .padding(.bottom, 2)
            row(icon: "eye.fill", tint: .white, title: "Kdo viděl",
                detail: viewCount == 1 ? "1 zobrazení" : "\(viewCount) zobrazení", action: onViewers)
            row(icon: "trash.fill", tint: Theme.negative, title: "Smazat Story",
                detail: "Zmizí hned všem", destructive: true) {
                stage = .confirmDelete
            }
        }
    }

    private func row(icon: String, tint: Color, title: String, detail: String,
                     destructive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 42, height: 42)
                    .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(destructive ? Theme.negative : .white)
                    Text(detail)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.5))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white.opacity(0.25))
            }
            .padding(12)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(SocialTileStyle())
    }

    // MARK: - Potvrzení

    private var confirm: some View {
        VStack(spacing: 16) {
            Image(systemName: "trash.fill")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Theme.negative)
                .frame(width: 60, height: 60)
                .background(Theme.negative.opacity(0.15), in: Circle())
                .overlay(Circle().strokeBorder(Theme.negative.opacity(0.3)))
                .symbolEffect(.bounce, value: stage == .confirmDelete)
            VStack(spacing: 6) {
                Text("Smazat Story?")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                Text(error ?? "Story zmizí hned i všem, kdo ji ještě neviděli. Nejde to vrátit.")
                    .font(.system(size: 15))
                    .foregroundStyle(error == nil ? .white.opacity(0.6) : Theme.negative)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            VStack(spacing: 10) {
                Button(action: onDelete) {
                    ZStack {
                        Text(error == nil ? "Smazat" : "Zkusit znovu").opacity(deleting ? 0 : 1)
                        if deleting { ProgressView().tint(.white) }
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Theme.negative, in: Capsule())
                }
                .disabled(deleting)
                .accessibilityLabel(deleting ? "Mažu Story" : error == nil ? "Smazat" : "Zkusit znovu")
                Button {
                    stage = .options
                } label: {
                    Text("Zpět")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(.white.opacity(0.1), in: Capsule())
                }
                .disabled(deleting)
            }
            .buttonStyle(SocialTileStyle())
        }
        .padding(.top, 4)
    }

    private func close() {
        guard !deleting else { return }
        stage = nil
    }
}

#Preview {
    @Previewable @State var stage: StoryOptionsPanel.Stage? = .options
    ZStack {
        Color.blue.ignoresSafeArea()
        if stage != nil {
            StoryOptionsPanel(stage: $stage, viewCount: 12, created: .now.addingTimeInterval(-3600),
                              deleting: false, error: nil, onViewers: {}, onDelete: {})
        }
    }
}
