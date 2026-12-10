import SwiftUI

/// Kdo na příspěvek reagoval: nahoře velké selfie reakce na listování, pod nimi klasické lajky.
struct SocialReactionsView: View {
    var post: SocialPost
    @Environment(\.dismiss) private var dismiss
    @State private var page: String?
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
                        selfiePager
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
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 1) {
                        Text("Reakce").font(.system(size: 16, weight: .bold))
                        Text("\(entries.count) \(entries.count == 1 ? "lajk" : (2...4).contains(entries.count) ? "lajky" : "lajků")")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                }
            }
            .task { await load() }
        }
        .preferredColorScheme(.dark)
    }

    /// Selfie ve velkém, listuje se do stran. Moje je první.
    private var selfiePager: some View {
        let ordered = selfies.filter(\.mine) + selfies.filter { !$0.mine }
        return VStack(spacing: 12) {
            if ordered.count == 1, let only = ordered.first {
                selfieCard(only)
                    .padding(.horizontal, 10)
            } else {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 14) {
                    ForEach(ordered) { entry in
                        selfieCard(entry)
                            .containerRelativeFrame(.horizontal) { width, _ in width - 70 }
                            .id(entry.id)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $page)
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, 30, for: .scrollContent)
            .padding(.horizontal, -20)
            }
            if ordered.count > 1 {
                HStack(spacing: 6) {
                    ForEach(ordered) { entry in
                        Capsule()
                            .fill((page ?? ordered.first?.id) == entry.id ? Theme.brand : .white.opacity(0.25))
                            .frame(width: (page ?? ordered.first?.id) == entry.id ? 18 : 6, height: 6)
                    }
                }
                .animation(.snappy, value: page)
            }
        }
    }

    private func selfieCard(_ entry: SocialReactionEntry) -> some View {
        let reaction = SocialReaction(author: entry.author, photoKey: entry.photoKey ?? entry.at)
        return VStack(alignment: .leading, spacing: 12) {
            SocialReactionPhoto(postID: post.id, reaction: reaction)
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(Theme.brand.opacity(entry.mine ? 1 : 0.35), lineWidth: entry.mine ? 3 : 1)
                }
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(.black)
                        .frame(width: 38, height: 38)
                        .background(Theme.brand, in: Circle())
                        .padding(12)
                }
            HStack(spacing: 10) {
                SocialAvatar(author: entry.author, size: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.mine ? "Tvoje selfie" : entry.author.displayName)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(SocialDate.relative(SocialDate.parse(entry.at)))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.45))
                }
            }
        }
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

/// Selfie reakce přes celou plochu karty.
struct SocialReactionPhoto: View {
    var postID: String
    var reaction: SocialReaction
    @State private var data: Data?

    var body: some View {
        Color.white.opacity(0.06)
            .overlay {
                if let data, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    ProgressView().tint(.white)
                }
            }
            .task(id: reaction.photoKey) {
                data = SocialMediaCache.shared.cachedReaction(postID, reaction)
                if data == nil { data = await SocialMediaCache.shared.reaction(postID, reaction) }
            }
    }
}
