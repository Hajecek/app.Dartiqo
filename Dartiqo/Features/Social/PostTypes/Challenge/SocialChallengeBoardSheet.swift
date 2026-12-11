import SwiftUI

/// Celý žebříček výzvy: načítání, prázdno a chyba se „Zkusit znovu“. Klepnutí na hráče otevře jeho profil.
struct SocialChallengeBoardSheet: View {
    enum Phase: Equatable {
        case loading
        case loaded(SocialChallengeBoard)
        case failed(String)
    }

    let postID: String
    let challenge: SocialChallenge
    let onClose: () -> Void
    let onProfile: (SocialAuthor) -> Void
    /// Náhled: hotový stav bez sítě.
    var preset: Phase? = nil

    @State private var phase: Phase = .loading

    var body: some View {
        SocialComposerPickerSheet(title: SocialChallengeCopy.title + " · " + challenge.discipline.title, onClose: onClose, detents: [.medium, .large]) {
            switch phase {
            case .loading:
                ProgressView()
                    .tint(.white)
                    .frame(maxWidth: .infinity, minHeight: 160)
                    .accessibilityLabel("Načítám žebříček")
            case .failed(let message):
                VStack(spacing: 12) {
                    SocialComposerEmptyHint(text: message)
                    Button("Zkusit znovu") { Task { await load() } }
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 20)
                        .frame(minHeight: 40)
                        .background(Theme.brand, in: Capsule())
                }
            case .loaded(let board):
                loaded(board)
            }
        }
        .task {
            if let preset { phase = preset } else { await load() }
        }
        .sensoryFeedback(.error, trigger: phase) { _, new in
            if case .failed = new { return true }
            return false
        }
    }

    @ViewBuilder
    private func loaded(_ board: SocialChallengeBoard) -> some View {
        let finished = challenge.phase() == .ended
        if board.entries.isEmpty {
            SocialComposerEmptyHint(text: "Zatím se nikdo nezapojil.")
        } else {
            VStack(spacing: 2) {
                ForEach(board.entries) { entry in
                    let medal = finished && entry.rank.map { $0 <= 3 } == true ? SocialChallengeCopy.medals[(entry.rank ?? 1) - 1] : nil
                    SocialChallengeRow(challenge: challenge, entry: entry, medal: medal, onProfile: onProfile)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                }
            }
            .background(SocialCardBackground())
            if challenge.joined {
                let mine = SocialChallengeCopy.mine(challenge.withStanding(board.me))
                Text(mine)
                    .font(.system(size: 14, weight: .bold).monospacedDigit())
                    .foregroundStyle(Theme.brand)
            }
        }
    }

    private func load() async {
        phase = .loading
        guard let api = SocialAPI() else {
            phase = .failed("Pro žebříček se musíš přihlásit.")
            return
        }
        do {
            phase = .loaded(try await api.challengeLeaderboard(postID))
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
}

extension SocialChallenge {
    /// Totéž s mým stavem z čerstvě načteného žebříčku (když ho server poslal).
    func withStanding(_ standing: Standing?) -> SocialChallenge {
        var copy = self
        if let standing { copy.me = standing }
        return copy
    }
}

#Preview("Žebříček") {
    let jana = SocialAuthor(publicId: "u2", username: "jana", first: "Jana", last: "Nováková", photo: nil)
    let petr = SocialAuthor(publicId: "u3", username: "petr", first: "Petr", last: "Svoboda", photo: nil)
    let challenge = SocialChallenge(
        discipline: .average, format: .leaderboard, goal: nil, description: nil,
        startsAt: SocialDate.iso(.now.addingTimeInterval(-86_400)), endsAt: SocialDate.iso(.now.addingTimeInterval(86_400)),
        ended: false, participants: 3, completed: 0, joined: true, me: .init(value: 66, rank: 2, completedAt: nil), top: []
    )
    let board = SocialChallengeBoard(entries: [
        .init(rank: 1, author: jana, value: 72.4, completedAt: nil),
        .init(rank: 2, author: petr, value: 66, completedAt: nil),
        .init(rank: nil, author: SocialAuthor(publicId: "u4", username: "eva", first: "Eva", last: "", photo: nil), value: nil, completedAt: nil)
    ], me: .init(value: 66, rank: 2, completedAt: nil))
    return VStack {
        Color.clear
    }
    .sheet(isPresented: .constant(true)) {
        SocialChallengeBoardSheet(postID: "c", challenge: challenge, onClose: {}, onProfile: { _ in }, preset: .loaded(board))
    }
    .preferredColorScheme(.dark)
}

#Preview("Žebříček: chyba") {
    SocialChallengeBoardSheet(postID: "c", challenge: SocialChallenge(
        discipline: .wins, format: .goal, goal: 5, description: nil, startsAt: SocialDate.iso(.now), endsAt: SocialDate.iso(.now),
        ended: true, participants: 0, completed: 0, joined: false, me: nil, top: []
    ), onClose: {}, onProfile: { _ in }, preset: .failed("Žebříček se nepodařilo načíst."))
    .preferredColorScheme(.dark)
}
