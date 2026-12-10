import SwiftUI
import AVKit

/// Jeden příspěvek ve feedu: autor, text, obsah a nenápadná řada ikon.
/// Klepnutí na srdíčko nabídne emoji, podržení otevře fotoaparát pro selfie reakci,
/// dvojklik na obsah dá klasický lajk s animací srdce.
struct SocialPostCard: View {
    var post: SocialPost
    /// Lajk s emoji z nabídky; nil = klasický lajk (dvojklik).
    var onLike: (String?) -> Void
    var onUnlike: () -> Void
    var onReact: (Data) -> Void
    var onRepost: () -> Void
    var onBookmark: () -> Void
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
    @State private var picking = false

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
            actions
        }
        .padding(16)
        .background(cardBackground)
        .overlay(alignment: .bottomLeading) {
            if picking {
                ZStack(alignment: .bottomLeading) {
                    // Klepnutí jinam v kartě nabídku zavře.
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { withAnimation(.snappy) { picking = false } }
                    emojiPicker
                        .padding(.leading, 8)
                        .padding(.bottom, 58)
                }
            }
        }
        .zIndex(picking ? 1 : 0)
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
        picking = false
        if !post.liked { onLike(nil) }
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

    // MARK: Lišta

    /// Kompaktní řada ikon: lajk, komentáře, repost; vpravo emoji s počtem a záložka.
    private var actions: some View {
        HStack(spacing: 4) {
            likeButton
            iconButton("bubble.right", count: post.comments, active: false, label: "Komentáře", action: onComments)
            if post.mine {
                // Vlastní příspěvek sdílet nejde, ukáže se jen počet.
                iconLabel("arrow.2.squarepath", count: post.reposts ?? 0, active: false)
                    .opacity(0.45)
                    .accessibilityLabel("Sdílení, \(post.reposts ?? 0)")
            } else {
                iconButton("arrow.2.squarepath", count: post.reposts ?? 0, active: post.reposted == true, label: post.reposted == true ? "Zrušit sdílení" : "Sdílet", action: onRepost)
            }
            Spacer(minLength: 0)
            if post.likes > 0 {
                reactionSummary
            }
            iconButton(post.bookmarked == true ? "bookmark.fill" : "bookmark", count: 0, active: post.bookmarked == true, label: post.bookmarked == true ? "Odebrat ze záložek" : "Uložit do záložek", action: onBookmark)
        }
        .padding(.horizontal, -6)
        .animation(.snappy, value: post.likes)
        .animation(.snappy, value: post.reposted)
        .animation(.snappy, value: post.bookmarked)
    }

    private func iconLabel(_ icon: String, count: Int, active: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 19, weight: .semibold))
                .symbolEffect(.bounce, value: active)
            if count > 0 {
                Text("\(count)")
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .contentTransition(.numericText())
            }
        }
        .foregroundStyle(active ? Theme.brand : .white.opacity(0.8))
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, 8)
        .frame(height: 40)
        .contentShape(Rectangle())
    }

    private func iconButton(_ icon: String, count: Int, active: Bool, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { iconLabel(icon, count: count, active: active) }
            .buttonStyle(SocialTileStyle())
            .accessibilityLabel(label)
            .accessibilityValue(count > 0 ? "\(count)" : "")
    }

    /// Nejčastější emoji a počet lajků. Klepnutí otevře reakce na celou obrazovku.
    private var reactionSummary: some View {
        Button(action: onReactions) {
            HStack(spacing: 4) {
                HStack(spacing: -5) {
                    ForEach(Array((post.emojis?.isEmpty == false ? post.emojis! : ["❤️"]).prefix(3).enumerated()), id: \.offset) { index, emoji in
                        Text(emoji)
                            .font(.system(size: 13))
                            .frame(width: 22, height: 22)
                            .background(Color(white: 0.16), in: Circle())
                            .overlay(Circle().strokeBorder(Color(white: 0.08), lineWidth: 1.5))
                            .zIndex(Double(3 - index))
                    }
                }
                Text("\(post.likes)")
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.8))
                    .contentTransition(.numericText())
            }
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 6)
            .frame(height: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityLabel("Reakce, \(post.likes)")
        .accessibilityHint("Otevře reakce na celou obrazovku")
    }

    /// Klepnutí otevře nabídku emoji, podržení fotoaparát pro selfie reakci.
    /// Po lajku je místo srdíčka vybrané emoji, případně moje selfie.
    private var likeButton: some View {
        ZStack {
            if let mine = myReaction {
                SocialReactionBubble(postID: post.id, reaction: mine, size: 28, highlighted: true)
            } else if post.liked, let emoji = post.myEmoji, emoji != "❤️" {
                Text(emoji)
                    .font(.system(size: 22))
                    .transition(.scale.combined(with: .opacity))
            } else {
                Image(systemName: post.liked ? "heart.fill" : "heart")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(post.liked ? Theme.brand : .white.opacity(0.8))
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .id(post.myEmoji ?? "none")
        .symbolEffect(.bounce, value: likeBounce)
        .scaleEffect(holding ? 1.25 : 1)
        .frame(width: 44, height: 40)
        .contentShape(Rectangle())
        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: holding)
        .animation(.spring(response: 0.35, dampingFraction: 0.6), value: post.myEmoji)
        .onTapGesture {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) { picking.toggle() }
        }
        .onLongPressGesture(minimumDuration: 0.35) {
            holding = false
            picking = false
            camera = true
        } onPressingChanged: { pressing in
            holding = pressing
        }
        .sensoryFeedback(.selection, trigger: picking) { _, open in open }
        .sensoryFeedback(.impact(weight: .heavy), trigger: camera) { _, open in open }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(post.liked ? "Tvoje reakce \(post.myEmoji ?? "")" : "Reagovat")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { picking = true }
        .accessibilityAction(named: "Reagovat selfie") { camera = true }
    }

    /// Nabídka emoji nad srdíčkem. Výběr rovnou potvrdí reakci.
    private var emojiPicker: some View {
        HStack(spacing: 2) {
            ForEach(Array(SocialAPI.emojis.enumerated()), id: \.element) { index, emoji in
                let current = post.liked && post.myEmoji == emoji
                Button {
                    choose(emoji)
                } label: {
                    Text(emoji)
                        .font(.system(size: 26))
                        .frame(width: 44, height: 44)
                        .background(current ? Theme.brand.opacity(0.25) : .clear, in: Circle())
                        .overlay(Circle().strokeBorder(Theme.brand.opacity(current ? 0.9 : 0), lineWidth: 1.5))
                }
                .buttonStyle(SocialEmojiStyle())
                .transition(.scale(scale: 0.3).combined(with: .opacity).animation(.spring(response: 0.3, dampingFraction: 0.6).delay(Double(index) * 0.03)))
                .accessibilityLabel(emoji)
                .accessibilityAddTraits(current ? .isSelected : [])
            }
            if post.liked {
                Rectangle().fill(.white.opacity(0.15)).frame(width: 1, height: 26).padding(.horizontal, 3)
                Button {
                    withAnimation(.snappy) { picking = false }
                    onUnlike()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 36, height: 44)
                }
                .buttonStyle(SocialEmojiStyle())
                .accessibilityLabel("Zrušit reakci")
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background {
            Capsule()
                .fill(Color(white: 0.13))
                .overlay(Capsule().strokeBorder(.white.opacity(0.12)))
                .shadow(color: .black.opacity(0.55), radius: 18, y: 8)
        }
        .transition(.scale(scale: 0.6, anchor: .bottomLeading).combined(with: .opacity))
    }

    private func choose(_ emoji: String) {
        withAnimation(.snappy) { picking = false }
        likeBounce += 1
        guard !(post.liked && post.myEmoji == emoji) else { return }
        onLike(emoji)
    }
}

/// Emoji v nabídce se při stisku zvětší.
struct SocialEmojiStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 1.35 : 1, anchor: .bottom)
            .animation(.spring(response: 0.22, dampingFraction: 0.6), value: configuration.isPressed)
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
