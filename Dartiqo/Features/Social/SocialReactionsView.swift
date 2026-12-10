import SwiftUI

/// Reakce na příspěvek přes celou obrazovku. Začíná nejnovější reakcí,
/// doleva a doprava se listuje na další. Selfie je velká fotka, klasický lajk velký avatar.
struct SocialReactionsView: View {
    var post: SocialPost
    @Environment(\.dismiss) private var dismiss
    @State private var entries: [SocialReactionEntry] = []
    @State private var loading = true
    @State private var failure: String?
    @State private var page: String?

    private var index: Int {
        entries.firstIndex { $0.id == page } ?? 0
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if loading && entries.isEmpty {
                ProgressView().tint(.white)
            } else if entries.isEmpty {
                ContentUnavailableView("Zatím bez reakcí", systemImage: "heart", description: Text(failure ?? "Podrž srdíčko a reaguj selfie."))
            } else {
                pager
            }
        }
        .safeAreaInset(edge: .top) { topBar }
        .safeAreaInset(edge: .bottom) { dots }
        .preferredColorScheme(.dark)
        .task { await load() }
        .sensoryFeedback(.selection, trigger: page)
    }

    private var topBar: some View {
        HStack {
            Button("Zavřít", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .glassEffect(.regular.interactive(), in: .circle)
            Spacer()
            VStack(spacing: 1) {
                Text("Reakce")
                    .font(.system(size: 16, weight: .bold))
                if !entries.isEmpty {
                    Text("\(index + 1) z \(entries.count)")
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.5))
                        .contentTransition(.numericText())
                }
            }
            .foregroundStyle(.white)
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .animation(.snappy, value: index)
    }

    private var pager: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(entries) { entry in
                    page(entry)
                        .containerRelativeFrame(.horizontal)
                        .id(entry.id)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
    }

    private func page(_ entry: SocialReactionEntry) -> some View {
        VStack(spacing: 20) {
            Spacer(minLength: 0)
            Group {
                if entry.hasPhoto {
                    SocialReactionPhoto(postID: post.id, reaction: SocialReaction(author: entry.author, photoKey: entry.photoKey ?? entry.at))
                } else {
                    // Klasický lajk: velký avatar na tmavém poli.
                    ZStack {
                        LinearGradient(colors: [Color(white: 0.14), Color(white: 0.07)], startPoint: .top, endPoint: .bottom)
                        Circle()
                            .fill(Theme.brand.opacity(0.18))
                            .frame(width: 220, height: 220)
                            .blur(radius: 60)
                        SocialAvatar(author: entry.author, size: 150)
                    }
                    .overlay(alignment: .topLeading) {
                        Text(entry.emoji ?? "❤️")
                            .font(.system(size: 64))
                            .rotationEffect(.degrees(-12))
                            .padding(22)
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .strokeBorder(Theme.brand.opacity(entry.mine ? 1 : 0.3), lineWidth: entry.mine ? 3 : 1)
            }
            .overlay(alignment: .bottomTrailing) {
                // U selfie je vybrané emoji v rohu; u lajku bez fotky je velké nahoře.
                if entry.hasPhoto {
                Text(entry.emoji ?? "❤️")
                    .font(.system(size: 26))
                    .frame(width: 54, height: 54)
                    .background(Color(white: 0.12), in: Circle())
                    .overlay(Circle().strokeBorder(Theme.brand, lineWidth: 2))
                    .padding(14)
                }
            }
            .padding(.horizontal, 20)

            HStack(spacing: 12) {
                SocialAvatar(author: entry.author, size: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.mine ? "Ty" : entry.author.displayName)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                        Text("\(entry.hasPhoto ? "Selfie reakce" : "Reagoval \(entry.emoji ?? "❤️")") · \(SocialDate.relative(SocialDate.parse(entry.at), now: context.date))")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5))
                            .lineLimit(1)
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 24)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var dots: some View {
        if entries.count > 1 {
            HStack(spacing: 6) {
                ForEach(entries.prefix(12)) { entry in
                    Capsule()
                        .fill(entry.id == (page ?? entries.first?.id) ? Theme.brand : .white.opacity(0.25))
                        .frame(width: entry.id == (page ?? entries.first?.id) ? 18 : 6, height: 6)
                }
            }
            .animation(.snappy, value: page)
            .padding(.bottom, 10)
        }
    }

    private func load() async {
        guard let api = SocialAPI() else { loading = false; return }
        do {
            // Nejnovější první, ať se ukáže hned po otevření.
            entries = try await api.reactions(post.id).sorted { SocialDate.parse($0.at) > SocialDate.parse($1.at) }
            page = entries.first?.id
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
