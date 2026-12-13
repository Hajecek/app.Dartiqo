import SwiftUI

/// Potvrzení smazání mojí Story (koš vpravo dole v přehrávači): karta uprostřed s náhledem
/// mazané Story, textem a tlačítky. Během mazání točí kolečko, chyba se ukáže v kartě.
/// Leží přímo v přehrávači (ne `.sheet` ani `fullScreenCover`): zavírající se okno UIKitu
/// chytalo klepnutí a zavíralo celý přehrávač.
struct StoryDeleteModal: View {
    let story: SocialStory
    /// Mazání běží: karta nejde zavřít a tlačítko točí kolečko.
    let deleting: Bool
    /// Chyba posledního pokusu o smazání.
    let error: String?
    var onCancel: () -> Void
    var onDelete: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        ZStack {
            Color.black.opacity(shown ? 0.65 : 0)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture(perform: cancel)
                .accessibilityHidden(true)

            VStack(spacing: 20) {
                preview
                VStack(spacing: 8) {
                    Text("Smazat Story?")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                    Text(details)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))
                    Text(error ?? "Zmizí hned i všem, kdo ji ještě neviděli. Smazání nejde vrátit.")
                        .font(.system(size: 15))
                        .foregroundStyle(error == nil ? .white.opacity(0.65) : Theme.negative)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)
                }
                .multilineTextAlignment(.center)
                buttons
            }
            .padding(.horizontal, 22)
            .padding(.top, 26)
            .padding(.bottom, 22)
            .background {
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(Theme.cardInk)
                    .overlay {
                        RoundedRectangle(cornerRadius: 34, style: .continuous)
                            .strokeBorder(.white.opacity(0.09))
                    }
                    .shadow(color: .black.opacity(0.6), radius: 40, y: 16)
            }
            .padding(.horizontal, 28)
            .scaleEffect(shown || reduceMotion ? 1 : 0.9)
            .opacity(shown ? 1 : 0)
            .environment(\.colorScheme, .dark)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, cancel)
        }
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.36, dampingFraction: 0.8)) { shown = true }
        }
        .sensoryFeedback(.warning, trigger: shown) { _, now in now }
    }

    /// Zmenšená Story s červeným odznakem koše.
    private var preview: some View {
        StoryCanvas(background: .remote(story.background), layers: story.layers, playing: false)
            .frame(width: 92, height: 164)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(.white.opacity(0.15))
            }
            .overlay {
                // Během mazání náhled pohasne.
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.black.opacity(deleting ? 0.45 : 0))
            }
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: "trash.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Theme.negative, in: Circle())
                    .overlay(Circle().strokeBorder(Theme.cardInk, lineWidth: 4))
                    .offset(x: 14, y: 12)
                    .symbolEffect(.bounce, value: shown)
            }
            .rotationEffect(.degrees(reduceMotion ? 0 : -4))
            .shadow(color: .black.opacity(0.5), radius: 16, y: 8)
            .animation(.easeInOut(duration: 0.2), value: deleting)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var details: String {
        let views = story.viewCount ?? 0
        let viewsText = views == 1 ? "1 zobrazení" : "\(views) zobrazení"
        return "Přidáno \(SocialDate.relative(story.created)) · \(viewsText)"
    }

    private var buttons: some View {
        VStack(spacing: 10) {
            Button(action: onDelete) {
                ZStack {
                    Label(error == nil ? "Smazat Story" : "Zkusit znovu", systemImage: error == nil ? "trash.fill" : "arrow.clockwise")
                        .opacity(deleting ? 0 : 1)
                    if deleting { ProgressView().tint(.white) }
                }
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(Theme.negative, in: Capsule())
                .contentShape(Capsule())
            }
            .disabled(deleting)
            .accessibilityLabel(deleting ? "Mažu Story" : error == nil ? "Smazat Story" : "Zkusit znovu")
            Button(action: cancel) {
                Text("Zrušit")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(.white.opacity(0.1), in: Capsule())
                    .contentShape(Capsule())
            }
            .disabled(deleting)
            .opacity(deleting ? 0.4 : 1)
        }
        .buttonStyle(SocialTileStyle())
        .padding(.top, 4)
    }

    private func cancel() {
        guard !deleting else { return }
        withAnimation(.easeOut(duration: 0.15)) { shown = false }
        Task {
            try? await Task.sleep(for: .milliseconds(150))
            onCancel()
        }
    }
}
