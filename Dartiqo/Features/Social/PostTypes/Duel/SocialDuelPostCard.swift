import SwiftUI

/// Výsledek Daily Duelu ve feedu: výzva, oba hráči a jejich výsledky (snímek, který sestavil server).
struct SocialDuelPostCard: View {
    let duel: SocialDuelPost

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: SocialDuelChallenge.icon(duel.challenge.key))
                    .foregroundStyle(Theme.brand)
                Text("DAILY DUEL")
                    .font(.caption.weight(.heavy))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                if duel.walkover {
                    Text("Kontumačně")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.orange)
                }
            }
            Text(duel.challenge.title)
                .font(.title2.weight(.heavy))
                .foregroundStyle(.white)
            VStack(spacing: 8) {
                row(duel.author, winner: duel.winner == "author")
                row(duel.opponent, winner: duel.winner == "opponent")
            }
            if duel.winner == "draw" {
                Label("Remíza", systemImage: "equal.circle.fill")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.18), Color(white: 0.09)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.brand.opacity(0.3)))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibility)
    }

    private func row(_ line: SocialDuelPost.Line, winner: Bool) -> some View {
        HStack(spacing: 10) {
            SocialAvatar(author: line.player, size: 34)
            Text(line.player.first.isEmpty ? line.player.displayName : line.player.first)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
            if winner {
                Image(systemName: "crown.fill").font(.caption).foregroundStyle(Theme.gold)
            }
            Spacer()
            Text(line.display ?? "Nedohrál")
                .font(.headline.weight(.heavy).monospacedDigit())
                .foregroundStyle(winner ? Theme.brand : .white.opacity(line.display == nil ? 0.45 : 0.85))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.white.opacity(winner ? 0.1 : 0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var accessibility: String {
        let a = "\(duel.author.player.displayName) \(duel.author.display ?? "nedohrál")"
        let b = "\(duel.opponent.player.displayName) \(duel.opponent.display ?? "nedohrál")"
        return "Daily Duel \(duel.challenge.title): \(a), \(b)"
    }
}
