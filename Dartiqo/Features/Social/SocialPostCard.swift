import SwiftUI
import AVKit

/// Jeden příspěvek ve feedu. Hlavička s autorem a druhem příspěvku, text, obsah,
/// řada selfie reakcí a lišta: klepnutí na srdíčko = lajk, podržení = selfie reakce.
/// Dvojité klepnutí na obsah dá lajk s velkým srdcem.
struct SocialPostCard: View {
    var post: SocialPost
    var onLike: () -> Void
    var onReact: (Data) -> Void
    var onComments: () -> Void
    var onReactions: () -> Void
    var onDelete: () -> Void
    var onReport: (SocialReportReason) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var confirmDelete = false
    @State private var reporting = false
    @State private var camera = false
    @State private var likeBounce = 0
    @State private var burst = 0
    @State private var showBurst = false
    @State private var holding = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            if post.hidden {
                Label("Skryto po nahlášeních. Vidíš ho jen ty.", systemImage: "eye.slash")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.orange)
            }
            if !post.body.isEmpty {
                Text(post.body)
                    .font(.system(size: post.kind == .text && post.body.count < 120 ? 21 : 16, weight: post.kind == .text && post.body.count < 120 ? .semibold : .regular))
                    .lineSpacing(3)
                    .foregroundStyle(.white.opacity(0.94))
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            content
                .overlay { heartBurst }
                .onTapGesture(count: 2) { doubleTapLike() }
            if let reactions = post.reactions, !reactions.isEmpty {
                reactionStrip(reactions)
            }
            actions
        }
        .padding(16)
        .background(cardBackground)
        .socialConfirm(
            isPresented: $confirmDelete,
            icon: "trash.fill",
            title: "Smazat příspěvek?",
            message: "Zmizí i lajky, selfie reakce a komentáře. Nejde to vrátit.",
            confirm: "Smazat příspěvek",
            onConfirm: onDelete
        )
        .confirmationDialog("Proč příspěvek nahlašuješ?", isPresented: $reporting, titleVisibility: .visible) {
            ForEach(SocialReportReason.allCases) { reason in
                Button(reason.title) { onReport(reason) }
            }
        }
        .fullScreenCover(isPresented: $camera) {
            SocialReactionCamera { data in onReact(data) }
                .presentationBackground(.clear)
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(LinearGradient(colors: [Color(white: 0.11), Color(white: 0.06)], startPoint: .top, endPoint: .bottom))
            .overlay(alignment: .topLeading) {
                // Jemný nádech barvy podle druhu příspěvku.
                Circle()
                    .fill(accent.opacity(0.10))
                    .frame(width: 180, height: 180)
                    .blur(radius: 60)
                    .offset(x: -50, y: -70)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.14), .white.opacity(0.03)], startPoint: .top, endPoint: .bottom))
            }
    }

    private var accent: Color {
        switch post.kind {
        case .text: .white
        case .photo: Color(red: 0.35, green: 0.78, blue: 1)
        case .moment, .match: Theme.brand
        }
    }

    // MARK: Hlavička

    private var header: some View {
        HStack(spacing: 11) {
            SocialAvatar(author: post.author, size: 44)
                .overlay(Circle().strokeBorder(post.mine ? Theme.brand.opacity(0.7) : .clear, lineWidth: 2).padding(-3))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(post.author.displayName)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Text("@\(post.author.username) · \(SocialDate.relative(post.date))")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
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
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 34, height: 34)
                    .background(.white.opacity(0.06), in: Circle())
            }
            .accessibilityLabel("Možnosti příspěvku")
        }
    }

    // MARK: Obsah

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

    private var heartBurst: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: 96, weight: .bold))
            .foregroundStyle(Theme.brand)
            .shadow(color: .black.opacity(0.4), radius: 16)
            .scaleEffect(showBurst ? 1 : 0.3)
            .opacity(showBurst ? 1 : 0)
            .allowsHitTesting(false)
    }

    private func doubleTapLike() {
        guard post.kind != .text else { return }
        if !post.liked { onLike() }
        likeBounce += 1
        guard !reduceMotion else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { showBurst = true }
        Task {
            try? await Task.sleep(for: .milliseconds(650))
            withAnimation(.easeIn(duration: 0.2)) { showBurst = false }
        }
    }

    // MARK: Reakce

    /// Moje selfie u příspěvku, pokud jsem reagoval.
    private var myReaction: SocialReaction? {
        guard post.myReaction == true, let user = DartiqoAccount.shared.user else { return nil }
        return post.reactions?.first { reaction in
            if let id = user.publicId, !id.isEmpty, reaction.author.publicId == id { return true }
            return reaction.author.username == user.username
        }
    }

    /// Řada selfie reakcí; moje je první. Klepnutí otevře reakce ve velkém.
    private func reactionStrip(_ reactions: [SocialReaction]) -> some View {
        let mine = myReaction
        let ordered = (mine.map { [$0] } ?? []) + reactions.filter { $0 != mine }
        return Button(action: onReactions) {
            HStack(spacing: 12) {
                HStack(spacing: -14) {
                    ForEach(Array(ordered.prefix(5).enumerated()), id: \.element) { index, reaction in
                        SocialReactionBubble(postID: post.id, reaction: reaction, size: 46, highlighted: reaction == mine)
                            .zIndex(Double(10 - index))
                    }
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(reactionText(ordered, mine: mine != nil))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text("Zobrazit selfie reakce")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.brand)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white.opacity(0.35))
            }
            .padding(10)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityLabel("Selfie reakce: \(reactionText(ordered, mine: mine != nil))")
    }

    private func reactionText(_ reactions: [SocialReaction], mine: Bool) -> String {
        let others = max(post.likes, reactions.count) - 1
        if mine { return others > 0 ? "Ty a \(others) \(others == 1 ? "další" : "dalších")" : "Reagoval jsi selfie" }
        let first = reactions[0].author.first.isEmpty ? reactions[0].author.username : reactions[0].author.first
        return others > 0 ? "\(first) a \(others) \(others == 1 ? "další" : "dalších")" : "\(first) reaguje selfie"
    }

    // MARK: Lišta

    private var actions: some View {
        HStack(spacing: 10) {
            likeButton
            Button(action: onComments) {
                HStack(spacing: 7) {
                    Image(systemName: "bubble.right.fill")
                    Text(post.comments > 0 ? "\(post.comments)" : "Komentovat")
                        .lineLimit(1)
                        .fixedSize()
                        .contentTransition(.numericText())
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.horizontal, 14)
                .frame(height: 40)
                .background(.white.opacity(0.07), in: Capsule())
            }
            .buttonStyle(SocialTileStyle())
            .accessibilityLabel("Komentáře")
            .accessibilityValue("\(post.comments)")
            Spacer()
            if post.likes > 0 {
                Button(action: onReactions) {
                    Text("\(post.likes) \(post.likes == 1 ? "lajk" : (2...4).contains(post.likes) ? "lajky" : "lajků")")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))
                        .lineLimit(1)
                        .fixedSize()
                        .contentTransition(.numericText())
                }
                .buttonStyle(.plain)
            }
        }
        .animation(.snappy, value: post.likes)
    }

    /// Klepnutí = lajk, podržení = selfie reakce. Malý foťák v rohu napovídá, že jde podržet.
    /// Když jsem reagoval, je tlačítko žluté a místo srdíčka ukazuje moje selfie.
    private var likeButton: some View {
        HStack(spacing: 8) {
            if let mine = myReaction {
                SocialReactionBubble(postID: post.id, reaction: mine, size: 28, highlighted: false)
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 8, weight: .black))
                            .foregroundStyle(Theme.brand)
                            .padding(3)
                            .background(.black, in: Circle())
                            .offset(x: 4, y: 3)
                    }
                    .symbolEffect(.bounce, value: likeBounce)
            } else {
                Image(systemName: post.liked ? "heart.fill" : "heart")
                    .foregroundStyle(post.liked ? .black : .white.opacity(0.85))
                    .symbolEffect(.bounce, value: likeBounce)
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 7, weight: .black))
                            .foregroundStyle(post.liked ? Theme.brand : .black)
                            .padding(2.5)
                            .background(post.liked ? .black : Theme.brand, in: Circle())
                            .offset(x: 6, y: 5)
                    }
            }
            Text(post.liked ? (myReaction != nil ? "Tvoje selfie" : "Líbí se ti") : "Líbí se mi")
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.leading, myReaction != nil ? -8 : 0)
        .font(.system(size: 14, weight: .bold))
        .foregroundStyle(post.liked ? .black : .white.opacity(0.85))
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background(post.liked ? Theme.brand : .white.opacity(0.07), in: Capsule())
        .shadow(color: Theme.brand.opacity(post.liked ? 0.45 : 0), radius: 12)
        .scaleEffect(holding ? 1.12 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: holding)
        .animation(.snappy, value: post.liked)
        .contentShape(Capsule())
        .onTapGesture {
            likeBounce += 1
            onLike()
        }
        .onLongPressGesture(minimumDuration: 0.35) {
            holding = false
            camera = true
        } onPressingChanged: { pressing in
            holding = pressing
        }
        .sensoryFeedback(.impact(weight: .light), trigger: likeBounce)
        .sensoryFeedback(.impact(weight: .heavy), trigger: camera) { _, open in open }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(post.liked ? "Zrušit lajk" : "Dát lajk")
        .accessibilityValue("\(post.likes) lajků")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onLike() }
        .accessibilityAction(named: "Reagovat selfie") { camera = true }
    }
}

/// Kulatá selfie reakce se žlutým okrajem.
struct SocialReactionBubble: View {
    var postID: String
    var reaction: SocialReaction
    var size: CGFloat = 40
    /// Moje reakce má silnější žlutý okraj.
    var highlighted = false
    @State private var data: Data?

    var body: some View {
        ZStack {
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                SocialAvatar(author: reaction.author, size: size)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Color(white: 0.08), lineWidth: 2.5))
        .overlay(Circle().strokeBorder(Theme.brand, lineWidth: highlighted ? 3 : 1.5).padding(2))
        .task(id: reaction.photoKey) {
            data = SocialMediaCache.shared.cachedReaction(postID, reaction)
            if data == nil { data = await SocialMediaCache.shared.reaction(postID, reaction) }
        }
        .accessibilityHidden(true)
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
    /// Moje reakce má silnější žlutý okraj.
    var highlighted = false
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
