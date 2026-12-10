import SwiftUI

/// Kdo na příspěvek reagoval: nahoře velké selfie reakce, pod nimi klasické lajky.
struct SocialReactionsView: View {
    var post: SocialPost
    @Environment(\.dismiss) private var dismiss
    @State private var entries: [SocialReactionEntry] = []
    @State private var loading = true
    @State private var failure: String?

    private var selfies: [SocialReactionEntry] { entries.filter(\.hasPhoto) }
    private var plain: [SocialReactionEntry] { entries.filter { !$0.hasPhoto } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if loading && entries.isEmpty {
                        ProgressView().tint(.white).frame(maxWidth: .infinity).padding(.top, 40)
                    } else if entries.isEmpty {
                        ContentUnavailableView("Zatím bez reakcí", systemImage: "heart", description: Text(failure ?? "Podrž srdíčko a reaguj selfie."))
                            .padding(.top, 20)
                    }
                    if !selfies.isEmpty {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 16)], spacing: 18) {
                            ForEach(selfies) { entry in
                                VStack(spacing: 8) {
                                    SocialReactionBubble(postID: post.id, reaction: SocialReaction(author: entry.author, photoKey: entry.photoKey ?? entry.at), size: 92)
                                    Text(entry.mine ? "Ty" : entry.author.displayName)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                    if !plain.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Líbí se")
                                .font(.system(size: 13, weight: .bold))
                                .kerning(0.8)
                                .textCase(.uppercase)
                                .foregroundStyle(.white.opacity(0.5))
                            ForEach(plain) { entry in
                                HStack(spacing: 12) {
                                    SocialAvatar(author: entry.author, size: 40)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(entry.mine ? "Ty" : entry.author.displayName)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(.white)
                                        Text("@\(entry.author.username)")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(.white.opacity(0.45))
                                    }
                                    Spacer()
                                    Image(systemName: "heart.fill").foregroundStyle(Theme.brand)
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Reakce")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                }
            }
            .task { await load() }
        }
        .preferredColorScheme(.dark)
    }

    private func load() async {
        guard let api = SocialAPI() else { loading = false; return }
        do {
            entries = try await api.reactions(post.id)
        } catch {
            failure = error.localizedDescription
        }
        loading = false
    }
}
