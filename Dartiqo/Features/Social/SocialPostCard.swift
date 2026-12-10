import SwiftUI
import AVKit

/// Jeden příspěvek ve feedu: autor, text, obsah podle druhu a lišta s lajky a komentáři.
struct SocialPostCard: View {
    var post: SocialPost
    var onLike: () -> Void
    var onComments: () -> Void
    var onDelete: () -> Void
    var onReport: (SocialReportReason) -> Void

    @State private var confirmDelete = false
    @State private var reporting = false
    @State private var likeBounce = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if post.hidden {
                Label("Skryto po nahlášeních. Vidíš ho jen ty.", systemImage: "eye.slash")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.orange)
            }
            if !post.body.isEmpty {
                Text(post.body)
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            content
            actions
        }
        .padding(16)
        .background(SocialCardBackground())
        .confirmationDialog("Smazat příspěvek?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Smazat", role: .destructive, action: onDelete)
        } message: {
            Text("Zmizí i lajky a komentáře. Nejde to vrátit.")
        }
        .confirmationDialog("Proč příspěvek nahlašuješ?", isPresented: $reporting, titleVisibility: .visible) {
            ForEach(SocialReportReason.allCases) { reason in
                Button(reason.title) { onReport(reason) }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            SocialAvatar(author: post.author, size: 40)
            VStack(alignment: .leading, spacing: 1) {
                Text(post.author.displayName)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text("@\(post.author.username)")
                    Text("·")
                    Text(SocialDate.relative(post.date))
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
            }
            Spacer(minLength: 8)
            Menu {
                if post.mine {
                    Button("Smazat příspěvek", systemImage: "trash", role: .destructive) { confirmDelete = true }
                } else {
                    Button("Nahlásit", systemImage: "flag") { reporting = true }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Možnosti příspěvku")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch post.kind {
        case .text:
            EmptyView()
        case .photo:
            SocialPhotoView(postID: post.id, size: post.photo)
        case .moment:
            if let moment = post.moment {
                SocialMomentView(postID: post.id, moment: moment)
            }
        case .match:
            if let match = post.match {
                SocialMatchCardView(match: match)
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 22) {
            Button {
                likeBounce += 1
                onLike()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: post.liked ? "heart.fill" : "heart")
                        .foregroundStyle(post.liked ? Theme.brand : .white.opacity(0.75))
                        .symbolEffect(.bounce, value: likeBounce)
                    Text(post.likes > 0 ? "\(post.likes)" : "To se mi líbí")
                        .contentTransition(.numericText())
                }
            }
            .accessibilityLabel(post.liked ? "Zrušit lajk" : "Dát lajk")
            .accessibilityValue("\(post.likes) lajků")
            .sensoryFeedback(.impact(weight: .light), trigger: likeBounce)

            Button(action: onComments) {
                HStack(spacing: 6) {
                    Image(systemName: "bubble.right")
                    Text(post.comments > 0 ? "\(post.comments)" : "Komentovat")
                }
                .foregroundStyle(.white.opacity(0.75))
            }
            .accessibilityLabel("Komentáře")
            .accessibilityValue("\(post.comments)")
            Spacer()
        }
        .font(.system(size: 14, weight: .semibold))
        .foregroundStyle(.white.opacity(0.75))
        .buttonStyle(.plain)
        .animation(.snappy, value: post.likes)
    }
}

/// Tmavá karta s jemným okrajem, stejná pro příspěvky a vlákno komentářů.
struct SocialCardBackground: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(Color(white: 0.085))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(.white.opacity(0.08))
            }
    }
}

/// Profilová fotka autora. Bez fotky iniciály na žluté.
struct SocialAvatar: View {
    var author: SocialAuthor
    var size: CGFloat = 40
    @State private var data: Data?

    var body: some View {
        ZStack {
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Circle().fill(Theme.brand.opacity(0.18))
                Text(initials)
                    .font(.system(size: size * 0.36, weight: .bold))
                    .foregroundStyle(Theme.brand)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(.white.opacity(0.1)))
        .task(id: author.photo) {
            guard let photo = author.photo else { data = nil; return }
            data = RankedPhotoCache.shared.cached(photo)
            if data == nil { data = await RankedPhotoCache.shared.load(photo) }
        }
        .accessibilityHidden(true)
    }

    private var initials: String {
        let letters = [author.first, author.last].compactMap(\.first).map(String.init).joined()
        return (letters.isEmpty ? String(author.username.prefix(1)) : letters).uppercased()
    }
}

/// Fotka příspěvku v poměru stran originálu.
struct SocialPhotoView: View {
    var postID: String
    var size: SocialPhotoSize?
    @State private var data: Data?
    @State private var zoomed = false

    var body: some View {
        let aspect = min(max(size?.aspect ?? 1, 0.6), 2)
        Color.white.opacity(0.05)
            .aspectRatio(aspect, contentMode: .fit)
            .overlay {
                if let data, let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                } else {
                    ProgressView().tint(.white.opacity(0.6))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(Rectangle())
            .onTapGesture { if data != nil { zoomed = true } }
            .task(id: postID) {
                data = SocialMediaCache.shared.cachedImage(postID, "photo")
                if data == nil {
                    let loaded = await SocialMediaCache.shared.image(postID, "photo")
                    withAnimation(.easeOut(duration: 0.25)) { data = loaded }
                }
            }
            .fullScreenCover(isPresented: $zoomed) {
                SocialPhotoViewer(data: data)
            }
            .accessibilityLabel("Fotka")
    }
}

/// Fotka přes celý displej.
private struct SocialPhotoViewer: View {
    var data: Data?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Button("Zavřít", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .font(.system(size: 17, weight: .bold))
                .frame(width: 44, height: 44)
                .glassEffect(.regular.interactive(), in: .circle)
                .padding()
        }
    }
}

/// Sdílený Moment: náhled se štítkem, po klepnutí se stáhne a přehraje video.
struct SocialMomentView: View {
    var postID: String
    var moment: SocialMoment
    @State private var thumbnail: Data?
    @State private var playing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                if moment.hasVideo { playing = true }
            } label: {
                Color.white.opacity(0.05)
                    .aspectRatio(16 / 10, contentMode: .fit)
                    .overlay {
                        if let thumbnail, let image = UIImage(data: thumbnail) {
                            Image(uiImage: image).resizable().scaledToFill()
                        }
                    }
                    .overlay {
                        LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
                    }
                    .overlay {
                        if moment.hasVideo {
                            Image(systemName: "play.fill")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(.black)
                                .frame(width: 56, height: 56)
                                .background(Theme.brand, in: Circle())
                                .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
                        } else {
                            Label("Video už není k dispozici", systemImage: "video.slash")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                    .overlay(alignment: .topLeading) {
                        MomentBadge(kind: moment.kind).padding(10)
                    }
                    .overlay(alignment: .bottomLeading) {
                        Text(moment.darts.joined(separator: " · "))
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(12)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Přehrát Moment \(moment.kind.title)")

            HStack(spacing: 8) {
                SocialStatPill(value: "\(moment.credited)", label: "bodů")
                SocialStatPill(value: moment.score, label: nil)
                Spacer(minLength: 0)
            }
            Text("\(moment.matchTitle) · Leg \(moment.leg) · \(moment.visitInLeg). kolo")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
        }
        .task(id: postID) {
            guard moment.hasThumbnail else { return }
            thumbnail = SocialMediaCache.shared.cachedImage(postID, "thumbnail")
            if thumbnail == nil { thumbnail = await SocialMediaCache.shared.image(postID, "thumbnail") }
        }
        .fullScreenCover(isPresented: $playing) {
            SocialVideoPlayer(postID: postID)
        }
    }
}

/// Video Momentu přes celý displej, dokola.
private struct SocialVideoPlayer: View {
    var postID: String
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    @State private var failure: String?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            if let player {
                VideoPlayer(player: player).ignoresSafeArea()
            } else if let failure {
                Text(failure)
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(32)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ProgressView("Stahuji video…")
                    .tint(.white)
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Button("Zavřít", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .font(.system(size: 17, weight: .bold))
                .frame(width: 44, height: 44)
                .glassEffect(.regular.interactive(), in: .circle)
                .padding()
        }
        .task {
            do {
                let url = try await SocialMediaCache.shared.video(postID)
                let queue = AVQueuePlayer()
                looper = AVPlayerLooper(player: queue, templateItem: AVPlayerItem(url: url))
                player = queue
                queue.play()
            } catch {
                failure = error.localizedDescription
            }
        }
        .onDisappear { player?.pause() }
    }
}

/// Karta dohraného zápasu: hráči se skóre a průměrem, vítěz žlutě.
struct SocialMatchCardView: View {
    var match: SocialMatchCard

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(match.mode, systemImage: "target")
                    .font(.system(size: 12, weight: .heavy))
                    .kerning(0.6)
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.brand)
                Spacer()
                Text(match.scoreLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            VStack(spacing: 8) {
                ForEach(Array(match.players.enumerated()), id: \.offset) { _, player in
                    HStack(spacing: 10) {
                        Image(systemName: player.winner ? "trophy.fill" : "circle.fill")
                            .font(.system(size: player.winner ? 13 : 6))
                            .foregroundStyle(player.winner ? Theme.brand : .white.opacity(0.25))
                            .frame(width: 18)
                        Text(player.name)
                            .font(.system(size: 16, weight: player.winner ? .bold : .medium))
                            .foregroundStyle(.white.opacity(player.winner ? 1 : 0.75))
                            .lineLimit(1)
                        Spacer()
                        if let average = player.average {
                            Text(average, format: .number.precision(.fractionLength(1)))
                                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Text("\(player.score)")
                            .font(.system(size: 22, weight: .black).monospacedDigit())
                            .foregroundStyle(player.winner ? Theme.brand : .white)
                            .frame(minWidth: 28, alignment: .trailing)
                    }
                }
            }
            if match.highestCheckout != nil || match.oneEighties > 0 {
                HStack(spacing: 8) {
                    if match.oneEighties > 0 { SocialStatPill(value: "\(match.oneEighties)×", label: "180") }
                    if let checkout = match.highestCheckout { SocialStatPill(value: "\(checkout)", label: "nejvyšší zavření") }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.14), Color(white: 0.06)], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.08)))
        .accessibilityElement(children: .combine)
    }
}

struct SocialStatPill: View {
    var value: String
    var label: String?

    var body: some View {
        HStack(spacing: 4) {
            Text(value).font(.system(size: 12, weight: .heavy))
            if let label { Text(label).font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.6)) }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.white.opacity(0.08), in: Capsule())
    }
}
