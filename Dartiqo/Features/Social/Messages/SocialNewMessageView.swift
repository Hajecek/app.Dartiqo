import SwiftUI

/// Nová zpráva: vyhledávání hráčů, nahoře hráči, které sleduješ. Výběr předá `onPick`.
struct SocialNewMessageView: View {
    var onPick: (SocialAuthor) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var following: [SocialAuthor] = []
    @State private var followingLoaded = false
    @State private var followingFailed = false
    @State private var results: [SocialAuthor] = []
    @State private var searching = false
    @State private var searchError: String?

    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            List {
                if trimmed.isEmpty {
                    Section {
                        if !followingLoaded {
                            ProgressView().tint(.white).frame(maxWidth: .infinity)
                                .listRowBackground(Color.clear)
                        } else if followingFailed {
                            hint("Nepodařilo se načíst.")
                        } else if following.isEmpty {
                            hint("Zatím nikoho nesleduješ. Hráče najdeš hledáním podle jména.")
                        } else {
                            ForEach(following, id: \.publicId) { userRow($0) }
                        }
                    } header: {
                        Text("Sleduješ")
                    }
                } else {
                    Section {
                        if searching && results.isEmpty {
                            ProgressView().tint(.white).frame(maxWidth: .infinity)
                                .listRowBackground(Color.clear)
                        } else if let searchError, results.isEmpty {
                            hint(searchError)
                        } else if results.isEmpty {
                            hint("Nikoho takového jsme nenašli.")
                        } else {
                            ForEach(results, id: \.publicId) { userRow($0) }
                        }
                    } header: {
                        Text("Hráči")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color(white: 0.07).ignoresSafeArea())
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hledat hráče")
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .navigationTitle("Nová zpráva")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                        .accessibilityLabel("Zavřít")
                }
            }
            .task { await loadFollowing() }
            // Hledání se spustí až po krátké pauze v psaní.
            .task(id: trimmed) { await search(trimmed) }
        }
        .preferredColorScheme(.dark)
        .presentationDragIndicator(.visible)
    }

    private func userRow(_ author: SocialAuthor) -> some View {
        Button { onPick(author) } label: {
            HStack(spacing: 12) {
                SocialAvatar(author: author, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(author.displayName)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text("@\(author.username)")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white.opacity(0.3))
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.white.opacity(0.05))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Otevře chat.")
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.white.opacity(0.55))
            .listRowBackground(Color.clear)
    }

    /// Zablokovaní hráči a já se nenabízí (napsat jim nejde).
    private func allowed(_ author: SocialAuthor) -> Bool {
        !SafetyCenter.shared.isBlocked(author.publicId) && author.publicId != DartiqoAccount.shared.user?.publicId
    }

    private func loadFollowing() async {
        defer { followingLoaded = true }
        guard !followingLoaded, let api = SocialAPI() else { return }
        let me = SocialHomeView.myProfileID(DartiqoAccount.shared.user?.publicId)
        guard let page = try? await api.followList(of: me, followers: false) else {
            followingFailed = true
            return
        }
        following = page.users.filter { !$0.mine }.map(\.author).filter(allowed)
    }

    private func search(_ q: String) async {
        guard !q.isEmpty else {
            results = []
            searchError = nil
            return
        }
        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled, let api = SocialAPI() else { return }
        searching = true
        defer { searching = false }
        do {
            let found = try await api.searchUsers(q)
            guard !Task.isCancelled else { return }
            results = found.filter(allowed)
            searchError = nil
        } catch {
            guard !Task.isCancelled else { return }
            results = []
            searchError = error.localizedDescription
        }
    }
}
