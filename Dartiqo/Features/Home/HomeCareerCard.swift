import SwiftUI

/// Rozehraná kariéra na domovské obrazovce. Ukáže se jen přihlášenému hráči, který nějakou kariéru má,
/// a klepnutí rovnou otevře tu naposledy hranou (server je řadí od poslední hrané).
struct HomeCareerCard: View {
    let career: CareerSummary
    /// Po zavření kariéry se karta načte znovu (datum, sezóna, stav).
    var reload: () async -> Void
    @EnvironmentObject private var appStore: AppStore
    @State private var open: CareerSummary?

    var body: some View {
        Button {
            appStore.tapHaptic(.medium)
            open = career
        } label: {
            card(career)
        }
        .buttonStyle(HomeCareerPressStyle())
        .accessibilityHint("Otevře naposledy hranou kariéru")
        .fullScreenCover(item: $open) { item in
            CareerShellView(careerID: item.id)
                .environmentObject(appStore)
                .onDisappear { Task { await reload() } }
        }
    }

    /// Naposledy hraná kariéra přihlášeného hráče, nebo nil. Při chybě sítě vrátí `current`, ať karta neblikne.
    static func latest(current: CareerSummary?) async -> CareerSummary? {
        guard DartiqoAccount.shared.isSignedIn, let api = CareerAPI() else { return nil }
        guard let list = try? await api.careers() else { return current }
        return list.first
    }

    private func card(_ c: CareerSummary) -> some View {
        HStack(spacing: 14) {
            CareerAvatar(name: "\(c.player?.firstName ?? "") \(c.player?.lastName ?? "")", isUser: true, size: 52)
                .overlay(Circle().strokeBorder(Color.black.opacity(0.15), lineWidth: 1))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 11, weight: .bold))
                    Text(label(c).uppercased())
                        .font(.system(size: 11, weight: .bold))
                        .kerning(1)
                        .lineLimit(1)
                }
                .foregroundStyle(Theme.onAccent.opacity(0.6))
                Text(c.name)
                    .font(.system(size: 20, weight: .heavy).width(.expanded))
                    .kerning(-0.4)
                    .foregroundStyle(Theme.onAccent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(verbatim: "\(CareerText.date(c.currentGameDate)) · sezóna \(c.currentSeason)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.onAccent.opacity(0.65))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 8)
            Image(systemName: c.gameStatus == "in_match" ? "target" : "play.fill")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.brand)
                .frame(width: 46, height: 46)
                .background(Color.black, in: Circle())
                .accessibilityHidden(true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.brand, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func label(_ c: CareerSummary) -> String {
        switch c.gameStatus {
        case "in_match": "Rozehraný zápas"
        case "idle": "Pokračovat v kariéře"
        default: "Čeká na rozhodnutí"
        }
    }
}

private struct HomeCareerPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}
