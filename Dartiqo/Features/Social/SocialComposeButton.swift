import SwiftUI
import Combine

/// Žádost o nový příspěvek ze spodního menu. Feed ji převezme a otevře composer.
struct SocialComposeRequest: Equatable {
    let id = UUID()
    /// S čím composer rovnou začne (nil = jen text).
    var start: SocialComposerView.Start?
}

/// Co sociální síť potřebuje vědět napříč záložkami.
@MainActor
final class SocialChrome: ObservableObject {
    static let shared = SocialChrome()
    /// Composer je otevřený a spodní menu je schované, takže ani + nemá být vidět.
    @Published var composerOpen = false
}

/// Velké žluté + uprostřed spodního menu. Klepnutí otevře nový příspěvek,
/// podržení nabídne rovnou fotku, Moment, zápas nebo anketu.
struct SocialComposeButton: View {
    var onCompose: (SocialComposerView.Start?) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Plus se při klepnutí otočí o čtvrt otáčky.
    @State private var turns = 0.0
    /// Kruh, který se po klepnutí rozběhne do stran.
    @State private var rippling = false
    @State private var glow = false

    var body: some View {
        Menu {
            Button("Anketa", systemImage: "chart.bar.fill") { tapped(.poll) }
            Button("Zápas", systemImage: "target") { tapped(.match) }
            Button("Moment", systemImage: "video.fill") { tapped(.moment) }
            Button("Fotka", systemImage: "photo.on.rectangle.angled") { tapped(.photo) }
        } label: {
            ZStack {
                // Rozbíhající se kruh po klepnutí.
                Circle()
                    .strokeBorder(Theme.brand, lineWidth: 2)
                    .scaleEffect(rippling ? 1.7 : 1)
                    .opacity(rippling ? 0 : 0.8)
                Circle()
                    .fill(Theme.brand)
                    .shadow(color: Theme.brand.opacity(glow ? 0.55 : 0.3), radius: glow ? 16 : 10, y: 4)
                Circle()
                    .strokeBorder(.white.opacity(0.45), lineWidth: 1)
                    .blendMode(.overlay)
                Image(systemName: "plus")
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundStyle(.black)
                    .rotationEffect(.degrees(turns * 90))
            }
            .frame(width: 58, height: 58)
            .contentShape(Circle())
        } primaryAction: {
            tapped(nil)
        }
        .buttonStyle(SocialPressStyle())
        .menuOrder(.fixed)
        .sensoryFeedback(.impact(weight: .medium), trigger: turns)
        .accessibilityLabel("Nový příspěvek")
        .accessibilityHint("Podržením vybereš fotku, Moment, zápas nebo anketu.")
        .onAppear {
            // Jemné dýchání záře, ať je vidět, že jde o hlavní akci.
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { glow = true }
        }
    }

    private func tapped(_ start: SocialComposerView.Start?) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.6)) { turns += 1 }
        if !reduceMotion {
            rippling = false
            withAnimation(.easeOut(duration: 0.55)) { rippling = true }
        }
        onCompose(start)
    }
}

/// Stisknuté tlačítko se zmáčkne a pustí s pružinou.
private struct SocialPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.86 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.55), value: configuration.isPressed)
    }
}
