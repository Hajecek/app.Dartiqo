import SwiftUI

/// Našeptávač zmínek nad dokem: hráči podle rozepsaného `@abc` (`/users/search`).
/// Hledá se 250 ms po posledním znaku; nový dotaz předchozí zruší.
struct SocialMentionSuggestions: View {
    /// Dotaz bez `@`, nil = nic se nepíše.
    let query: String?
    /// Okraj vedle sloupce s textem (iPad).
    var side: CGFloat = 0
    let onPick: (SocialAuthor) -> Void

    @State private var users: [SocialAuthor] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let maxRows = 6

    var body: some View {
        VStack(spacing: 0) {
            if query != nil, !users.isEmpty {
                VStack(spacing: 0) {
                    ForEach(users, id: \.publicId) { user in
                        Button { onPick(user) } label: { row(user) }
                            .buttonStyle(SocialTileStyle())
                        if user.publicId != users.last?.publicId {
                            Divider().overlay(.white.opacity(0.08)).padding(.leading, 58)
                        }
                    }
                }
                .padding(.vertical, 4)
                .glassEffect(.regular, in: .rect(cornerRadius: 22))
                .padding(.horizontal, 16 + side)
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.15) : .snappy, value: query == nil || users.isEmpty)
        .task(id: query) { await search() }
    }

    private func row(_ user: SocialAuthor) -> some View {
        HStack(spacing: 10) {
            SocialAvatar(author: user, size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text(user.displayName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("@\(user.username)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Doplní zmínku do textu")
    }

    /// Při každé změně dotazu se staré řádky schovají, ať nejde vložit hráč k jinému dotazu.
    private func search() async {
        users = []
        guard let query else { return }
        do {
            try await Task.sleep(for: .milliseconds(250))
        } catch {
            return
        }
        guard let api = SocialAPI() else { return }
        do {
            let found = try await api.searchUsers(query)
            guard !Task.isCancelled else { return }
            users = Array(found.prefix(Self.maxRows))
        } catch {
            if !Task.isCancelled { users = [] }
        }
    }
}
