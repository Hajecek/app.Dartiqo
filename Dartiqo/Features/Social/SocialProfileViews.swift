import SwiftUI
import Observation

// MARK: Model

/// Hlavička profilu (počty, sledování, bio) a záložka Odpovědi jednoho hráče.
@MainActor
@Observable
final class SocialProfileModel {
    let publicId: String
    private(set) var profile: SocialProfile?
    private(set) var error: String?
    private(set) var followBusy = false

    private(set) var replies: [SocialReply] = []
    private(set) var repliesLoaded = false
    private(set) var repliesLoadingMore = false
    private var repliesCursor: Int?

    init(publicId: String) {
        self.publicId = publicId
    }

    var canLoadMoreReplies: Bool { repliesCursor != nil && !repliesLoadingMore }

    func load() async {
        guard let api = SocialAPI() else { return }
        do {
            let fresh = try await api.profile(of: publicId)
            // Rozdělané sledování má přednost před starší odpovědí.
            guard !followBusy else { return }
            if fresh != profile { profile = fresh }
            error = nil
        } catch {
            if profile == nil { self.error = error.localizedDescription }
        }
    }

    func toggleFollow() async {
        guard let api = SocialAPI(), var current = profile, !current.mine, !followBusy else { return }
        let on = !current.isFollowing
        let before = current
        current.isFollowing = on
        current.followers = max(0, current.followers + (on ? 1 : -1))
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { profile = current }
        followBusy = true
        defer { followBusy = false }
        do {
            let result = try await api.setFollow(publicId, on: on)
            current.isFollowing = result.isFollowing
            current.followers = result.followers
            profile = current
        } catch {
            withAnimation(.snappy) { profile = before }
        }
    }

    /// Uloží bio. Nové bio čeká na bezpečnostní kontrolu; ostatní ho uvidí až po schválení.
    /// Chybu Safety Shield (omezení, moc rychle, zamítnuto) vysvětlí list `SafetyCenter`,
    /// editor zůstane otevřený s textem.
    func saveBio(_ bio: String) async -> Bool {
        guard let api = SocialAPI() else { return false }
        do {
            let saved = try await api.saveBio(bio)
            profile?.bio = saved.bio
            SafetyCenter.shared.track(.bio, saved.moderation)
            return true
        } catch {
            SafetyCenter.shared.handle(error, ref: .bio)
            return false
        }
    }

    func reloadReplies() async {
        guard let api = SocialAPI() else { return }
        do {
            let page = try await api.replies(of: publicId, before: nil)
            replies = page.replies
            repliesCursor = page.nextCursor
        } catch {
            self.error = error.localizedDescription
        }
        repliesLoaded = true
    }

    func loadMoreReplies() async {
        guard let api = SocialAPI(), let cursor = repliesCursor, !repliesLoadingMore else { return }
        repliesLoadingMore = true
        defer { repliesLoadingMore = false }
        guard let page = try? await api.replies(of: publicId, before: cursor) else { return }
        let known = Set(replies.map(\.id))
        replies += page.replies.filter { !known.contains($0.id) }
        repliesCursor = page.nextCursor
    }

    /// Upravený příspěvek i u odpovědí, které ho ukazují.
    func replace(_ post: SocialPost) {
        for index in replies.indices where replies[index].post.id == post.id {
            replies[index].post = post
        }
    }

    /// Po návratu z vlákna: počet komentářů u příspěvku v odpovědích.
    func setCommentCount(_ postID: String, _ count: Int) {
        for index in replies.indices where replies[index].post.id == postID {
            replies[index].post.comments = count
        }
    }
}

/// Záložky profilu. Uložené vidí jen majitel.
enum SocialProfileSection: String, CaseIterable, Identifiable {
    case posts, reposts, replies, saved

    var id: Self { self }

    var title: String {
        switch self {
        case .posts: "Příspěvky"
        case .reposts: "Reposty"
        case .replies: "Odpovědi"
        case .saved: "Uložené"
        }
    }

    /// Ikona v liště záložek profilu.
    var tabIcon: String {
        switch self {
        case .posts: "square.grid.3x3"
        case .reposts: "arrow.2.squarepath"
        case .replies: "bubble.left.and.bubble.right"
        case .saved: "bookmark"
        }
    }

    var icon: String {
        switch self {
        case .posts: "square.grid.2x2.fill"
        case .reposts: "arrow.2.squarepath"
        case .replies: "bubble.left.fill"
        case .saved: "bookmark.fill"
        }
    }
}

// MARK: Pozadí

/// Vlastní pozadí profilu: tmavé, bez žlutého přechodu Social. Jen slabá žlutá záře za fotkou.
struct SocialProfileBackground: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(red: 0.055, green: 0.06, blue: 0.07)
            Circle()
                .fill(Theme.brand.opacity(0.09))
                .frame(width: 320, height: 320)
                .blur(radius: 90)
                .offset(x: -110, y: -60)
            LinearGradient(colors: [.white.opacity(0.03), .clear], startPoint: .top, endPoint: .center)
        }
        .accessibilityHidden(true)
    }
}

// MARK: Hlavička

/// Hlavička profilu: fotka vlevo, jméno a počty vpravo, pod tím bio a tlačítka.
struct SocialProfileHeader: View {
    var model: SocialProfileModel
    /// Záloha, než se načte profil ze serveru (jméno a fotka z feedu nebo z účtu).
    var fallback: SocialAuthor?
    var onEditBio: () -> Void
    var onCompose: () -> Void


    private var profile: SocialProfile? { model.profile }
    private var author: SocialAuthor? { profile?.author ?? fallback }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 18) {
                avatar
                VStack(alignment: .leading, spacing: 10) {
                    Text(author?.displayName ?? " ")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    if let profile {
                        stats(profile)
                        if !profile.mine {
                            HStack(spacing: 8) {
                                SocialFollowPill(model: model)
                                SocialMessagePill(profile: profile)
                            }
                        }
                    } else {
                        ProgressView().tint(.white)
                    }
                }
                Spacer(minLength: 0)
            }
            if let profile {
                details(profile)
            } else if let error = model.error {
                Text(error)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var avatar: some View {
        ZStack {
            ZStack {
                Circle()
                    .strokeBorder(
                        AngularGradient(colors: [Theme.brand, Color(red: 1, green: 0.6, blue: 0), Theme.brand], center: .center),
                        lineWidth: 2.5
                    )
                    .frame(width: 92, height: 92)
                if let author {
                    SocialAvatar(author: author, size: 82)
                } else {
                    Circle().fill(.white.opacity(0.08)).frame(width: 82, height: 82)
                }
            }
        }
        // Kamarád: malý žlutý odznak nahoře vpravo na fotce.
        .overlay(alignment: .topTrailing) {
            if profile?.friend == true, profile?.mine == false {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(.black)
                    .frame(width: 28, height: 28)
                    .background(Theme.brand, in: Circle())
                    .overlay(Circle().strokeBorder(Color(red: 0.055, green: 0.06, blue: 0.07), lineWidth: 3))
                    .offset(x: 2, y: -2)
                    .accessibilityLabel("Kamarád")
                    .transition(.scale.combined(with: .opacity))
            }
        }
        // Lajky jako žlutá kapsle přes spodní okraj fotky.
        .overlay(alignment: .bottom) {
            if let profile {
                HStack(spacing: 4) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 11, weight: .black))
                    Text(Self.count(profile.likes))
                        .font(.system(size: 13, weight: .heavy).monospacedDigit())
                        .contentTransition(.numericText(value: Double(profile.likes)))
                }
                .foregroundStyle(.black)
                .padding(.horizontal, 10)
                .frame(height: 24)
                .background(Theme.brand, in: Capsule())
                .overlay(Capsule().strokeBorder(Color(red: 0.055, green: 0.06, blue: 0.07), lineWidth: 3))
                .offset(y: 10)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(profile.likes) \(Self.plural(profile.likes, "lajk", "lajky", "lajků")) za příspěvky")
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.bottom, 12)
    }

    /// Příspěvky, sledující a sledovaní: jen čísla a popisky vedle sebe.
    /// Sledující a sledovaní otevřou seznam.
    private func stats(_ profile: SocialProfile) -> some View {
        HStack(spacing: 18) {
            stat(profile.posts, Self.plural(profile.posts, "příspěvek", "příspěvky", "příspěvků"))
            followLink(profile, followers: true) { stat(profile.followers, "sledující") }
            followLink(profile, followers: false) { stat(profile.following, "sledovaní") }
        }
    }

    @ViewBuilder
    private func followLink(_ profile: SocialProfile, followers: Bool, @ViewBuilder label: () -> some View) -> some View {
        if profile.private {
            label()
        } else {
            NavigationLink {
                SocialFollowListView(publicId: model.publicId, name: profile.author.username, mine: profile.mine, followers: followers)
            } label: {
                label()
            }
            .buttonStyle(.plain)
        }
    }

    private func stat(_ value: Int, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(Self.count(value))
                .font(.system(size: 18, weight: .bold).monospacedDigit())
                .foregroundStyle(.white)
                .contentTransition(.numericText(value: Double(value)))
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.55))
                .lineLimit(1)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    /// Bio, štítky a lajky.
    @ViewBuilder
    private func details(_ profile: SocialProfile) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if !profile.bio.isEmpty {
                Text(profile.bio)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // Nové bio čeká na kontrolu nebo neprošlo: vidí to jen autor.
            if profile.mine, let moderation = SafetyCenter.shared.moderation(for: .bio, fallback: nil) {
                SafetyStatusButton(ref: .bio, moderation: moderation)
            }
            if profile.bio.isEmpty && profile.mine {
                Button(action: onEditBio) {
                    Label("Přidat bio", systemImage: "plus")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .overlay(Capsule().strokeBorder(.white.opacity(0.25)))
                }
                .buttonStyle(.plain)
            }
        }
    }

    static func plural(_ value: Int, _ one: String, _ few: String, _ many: String) -> String {
        value == 1 ? one : (2...4).contains(value) ? few : many
    }

    /// 1 234 → „1 234“, 12 300 → „12,3 tis.“
    static func count(_ value: Int) -> String {
        guard value >= 10_000 else { return value.formatted(.number.locale(Locale(identifier: "cs_CZ"))) }
        let thousands = Double(value) / 1000
        return thousands.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "cs_CZ"))) + " tis."
    }
}

/// Ikona štítku v barvě, text vedle bez mezery navíc.
struct SocialTightLabelStyle: LabelStyle {
    var tint: Color

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.foregroundStyle(tint)
            configuration.title
        }
    }
}

/// Tlačítko profilu: skleněná kapsle (nebo kolečko), Sledovat je žluté.
struct SocialProfileButtonStyle: ButtonStyle {
    var filled: Bool
    var square = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(filled ? .black : .white)
            .frame(maxWidth: square ? nil : .infinity)
            .frame(width: square ? 44 : nil, height: 44)
            .background {
                if filled {
                    Capsule().fill(Theme.brand)
                        .shadow(color: Theme.brand.opacity(0.35), radius: 12, y: 3)
                } else {
                    Capsule().fill(.white.opacity(0.06))
                        .glassEffect(.regular, in: .capsule)
                        .overlay(Capsule().strokeBorder(.white.opacity(0.12)))
                }
            }
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: filled)
    }
}

// MARK: Záložky

/// Záložky profilu: vybraná je žlutá kapsle s názvem, ostatní jen kolečka s ikonou.
/// Při přepnutí se kapsle přelije na novou záložku a ta se roztáhne.
struct SocialProfileTabBar: View {
    var sections: [SocialProfileSection]
    @Binding var selection: SocialProfileSection
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 8) {
            ForEach(sections) { section in
                let selected = section == selection
                Button {
                    guard !selected else { return }
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) { selection = section }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: selected ? section.icon : section.tabIcon)
                            .font(.system(size: 15, weight: .bold))
                            .contentTransition(.symbolEffect(.replace))
                        if selected {
                            Text(section.title)
                                .font(.system(size: 15, weight: .bold))
                                .lineLimit(1)
                                .fixedSize()
                                .transition(.asymmetric(
                                    insertion: .opacity.combined(with: .scale(scale: 0.6, anchor: .leading)).animation(.spring(response: 0.4, dampingFraction: 0.75).delay(0.05)),
                                    removal: .opacity.animation(.easeOut(duration: 0.1))
                                ))
                        }
                    }
                    .foregroundStyle(selected ? .black : .white.opacity(0.7))
                    .padding(.horizontal, selected ? 18 : 0)
                    .frame(minWidth: 46, maxWidth: selected ? .infinity : 46)
                    .frame(height: 46)
                    .background {
                        if selected {
                            Capsule()
                                .fill(Theme.brand)
                                .shadow(color: Theme.brand.opacity(0.4), radius: 12, y: 3)
                                .matchedGeometryEffect(id: "pill", in: pill)
                        } else {
                            Circle()
                                .fill(.white.opacity(0.07))
                                .overlay(Circle().strokeBorder(.white.opacity(0.1)))
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(section.title)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(.horizontal, 16)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

// MARK: Mřížka

/// Dlaždice příspěvku v mřížce profilu (na výšku 3:4). Nahoře štítek typu,
/// uprostřed obsah podle typu, dole lajky a komentáře.
struct SocialPostTile: View {
    var post: SocialPost
    /// U repostů a uložených je vidět, čí příspěvek to je.
    var showsAuthor = false
    @State private var image: UIImage?

    private static let radius: CGFloat = 16

    var body: some View {
        Color.clear
            .aspectRatio(3 / 4, contentMode: .fit)
            .overlay { content }
            .overlay(alignment: .bottom) { footer }
            .overlay(alignment: .topLeading) { chip }
            .overlay(alignment: .topTrailing) {
                // Vlastní neschválený příspěvek: štítek stavu (vidí jen autor).
                if let kind = moderation?.chip {
                    SafetyStatusChip(kind: kind, compact: true)
                        .background(.black.opacity(0.4), in: Capsule())
                        .padding(7)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Self.radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.16), .white.opacity(0.03)], startPoint: .top, endPoint: .bottom))
            }
            .contentShape(RoundedRectangle(cornerRadius: Self.radius, style: .continuous))
            .task(id: post.id) { await loadImage() }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibility)
    }

    // MARK: Obsah podle typu

    @ViewBuilder
    private var content: some View {
        if let image {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else if let match = post.match, post.kind == .match {
            matchTile(match)
        } else if let poll = post.poll, post.kind == .poll {
            pollTile(poll)
        } else if post.kind == .quiz {
            quizTile
        } else if let poll = post.poll, post.kind == .thisOrThat {
            SocialThisOrThatTile(poll: poll)
        } else if let challenge = post.challenge, post.kind == .challenge {
            challengeTile(challenge)
        } else if let search = post.opponent, post.kind == .findOpponent {
            opponentTile(search)
        } else if let achievement = post.achievement, post.kind == .achievement {
            SocialAchievementTile(achievement: achievement)
        } else if let duel = post.duel, post.kind == .duel {
            duelTile(duel)
        } else if let moment = post.moment {
            momentTile(moment)
        } else {
            textTile
        }
    }

    /// Daily Duel: výzva a výsledky obou hráčů.
    private func duelTile(_ duel: SocialDuelPost) -> some View {
        VStack(spacing: 6) {
            Image(systemName: SocialDuelChallenge.icon(duel.challenge.key))
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.brand)
            Text(duel.challenge.title)
                .font(.caption.weight(.heavy))
                .foregroundStyle(.white)
                .lineLimit(1)
            Text("\(duel.author.display ?? "–") · \(duel.opponent.display ?? "–")")
                .font(.caption2.weight(.bold).monospacedDigit())
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [Color(white: 0.2), Color(white: 0.08)], startPoint: .top, endPoint: .bottom))
    }

    /// Zápas: terčové kroužky, trofej vítěze, skóre, kdo proti komu a průměr vítěze.
    /// Vzhled ladí s kartou zápasu ve feedu (`SocialMatchCardView`).
    private func matchTile(_ match: SocialMatchCard) -> some View {
        let players = match.players.sorted { $0.winner && !$1.winner }
        let winner = match.players.first(where: \.winner)
        let caption = match.title.uppercased().contains("VS") ? (match.detail ?? match.mode) : match.title
        return ZStack {
            Theme.cardInk
            LinearGradient(colors: [Theme.brand.opacity(0.18), Theme.cardInk], startPoint: .top, endPoint: .bottom)
            // Terč v pozadí.
            ZStack {
                ForEach(0..<4) { ring in
                    Circle()
                        .strokeBorder(Theme.brand.opacity(0.10 - Double(ring) * 0.02), lineWidth: 1.5)
                        .frame(width: 40 + CGFloat(ring) * 34, height: 40 + CGFloat(ring) * 34)
                }
                Circle().fill(Theme.brand.opacity(0.18)).frame(width: 14, height: 14)
            }
            .offset(x: 34, y: -6)
            VStack(spacing: 4) {
                if winner != nil {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(LinearGradient(colors: [Theme.brand, Theme.gold], startPoint: .top, endPoint: .bottom))
                        .shadow(color: Theme.brand.opacity(0.5), radius: 6)
                }
                HStack(spacing: 5) {
                    ForEach(Array(players.prefix(2).enumerated()), id: \.offset) { index, player in
                        if index > 0 {
                            Text(":").foregroundStyle(.white.opacity(0.35))
                        }
                        Text("\(player.score)")
                            .foregroundStyle(player.winner ? Theme.brand : .white)
                    }
                }
                .font(.system(size: 34, weight: .black).width(.expanded).monospacedDigit())
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .shadow(color: Theme.brand.opacity(0.3), radius: 10)
                Text(players.prefix(2).map { Self.firstName($0.name) }.joined(separator: " vs "))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if let average = winner?.average {
                    Text("Ø " + SocialMatchCardView.decimal(average))
                        .font(.system(size: 10, weight: .bold).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.55))
                }
                Text(caption)
                    .font(.system(size: 10, weight: .heavy))
                    .kerning(0.6)
                    .foregroundStyle(Theme.brand.opacity(0.85))
                    .lineLimit(1)
            }
            .padding(.horizontal, 8)
        }
    }

    /// Anketa: otázka a dvě nejsilnější možnosti jako sloupečky.
    private func pollTile(_ poll: SocialPoll) -> some View {
        let total = max(poll.options.map(\.votes).reduce(0, +), 1)
        let top = poll.options.sorted { $0.votes > $1.votes }.prefix(2)
        return ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color(red: 0.13, green: 0.13, blue: 0.09), Color(red: 0.07, green: 0.07, blue: 0.08)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 8) {
                Text(post.body.isEmpty ? "Anketa" : post.body)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                ForEach(Array(top), id: \.id) { option in
                    let share = Double(option.votes) / Double(total)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(option.label)
                                .lineLimit(1)
                            Spacer(minLength: 2)
                            Text("\(Int((share * 100).rounded())) %")
                                .monospacedDigit()
                        }
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.75))
                        GeometryReader { geo in
                            Capsule().fill(.white.opacity(0.1))
                                .overlay(alignment: .leading) {
                                    Capsule().fill(Theme.brand)
                                        .frame(width: max(4, geo.size.width * share))
                                }
                        }
                        .frame(height: 4)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 34)
            .padding(.bottom, 32)
        }
    }

    /// Kvíz: otázka a velký otazník. Odpovědi ani výsledky dlaždice neukazuje.
    private var quizTile: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Theme.quiz.opacity(0.28), Theme.cardInk], startPoint: .top, endPoint: .bottom)
            Image(systemName: SocialQuizCopy.icon)
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(Theme.quiz.opacity(0.22))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.trailing, 8)
                .padding(.bottom, 30)
            Text(post.body.isEmpty ? SocialQuizCopy.title : post.body)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(4)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 10)
                .padding(.top, 34)
        }
    }

    /// Výzva: disciplína, název a velký praporek. Výsledky dlaždice neukazuje.
    private func challengeTile(_ challenge: SocialChallenge) -> some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Theme.challenge.opacity(0.3), Theme.cardInk], startPoint: .top, endPoint: .bottom)
            Image(systemName: challenge.discipline.symbol)
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(Theme.challenge.opacity(0.22))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.trailing, 8)
                .padding(.bottom, 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(challenge.discipline.title)
                    .font(.system(size: 10, weight: .heavy))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.challenge)
                    .lineLimit(1)
                Text(post.body.isEmpty ? SocialChallengeCopy.title : post.body)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 10)
            .padding(.top, 34)
        }
    }

    /// Hledám soupeře: režim, termín a odznak Online/Offline. Zájemce dlaždice neukazuje.
    private func opponentTile(_ search: SocialOpponentSearch) -> some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Theme.opponent.opacity(0.3), Theme.cardInk], startPoint: .top, endPoint: .bottom)
            Image(systemName: SocialOpponentCopy.icon)
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(Theme.opponent.opacity(0.22))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.trailing, 8)
                .padding(.bottom, 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(search.online ? SocialOpponentCopy.online : SocialOpponentCopy.offline)
                    .font(.system(size: 10, weight: .heavy))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.opponent)
                    .lineLimit(1)
                Text(post.body.isEmpty ? SocialOpponentCopy.title : post.body)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                Text(search.date.formatted(.dateTime.day().month().hour().minute().locale(Locale(identifier: "cs_CZ"))))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.top, 34)
        }
    }

    /// Moment bez náhledu: skóre náhozu velkým písmem.
    private func momentTile(_ moment: SocialMoment) -> some View {
        ZStack {
            RadialGradient(colors: [Theme.brand.opacity(0.35), Color(red: 0.07, green: 0.06, blue: 0.04)], center: .center, startRadius: 4, endRadius: 120)
            VStack(spacing: 2) {
                Text(moment.score)
                    .font(.system(size: 30, weight: .black).width(.expanded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text(moment.playerName)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
            }
            .padding(.horizontal, 8)
        }
    }

    /// Text: velké uvozovky a každý příspěvek jiný tón.
    private var textTile: some View {
        let tint = Self.tints[Int(post.id.unicodeScalars.reduce(UInt32(5381)) { ($0 &* 33) &+ $1.value } % UInt32(Self.tints.count))]
        let short = post.body.count < 24
        return ZStack(alignment: .topLeading) {
            LinearGradient(colors: [tint.opacity(0.32), Color(red: 0.07, green: 0.07, blue: 0.08)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Text("“")
                .font(.system(size: 90, weight: .black, design: .serif))
                .foregroundStyle(tint.opacity(0.35))
                .offset(x: 54, y: -6)
                .frame(maxWidth: .infinity, alignment: .trailing)
            Text(post.body)
                .font(.system(size: short ? 18 : 13, weight: short ? .heavy : .semibold))
                .foregroundStyle(.white)
                .lineLimit(short ? 3 : 6)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 10)
                .padding(.top, 36)
        }
    }

    private static let tints: [Color] = [
        Theme.brand,
        Color(red: 0.3, green: 0.75, blue: 1),
        Color(red: 1, green: 0.45, blue: 0.4),
        Color(red: 0.6, green: 0.5, blue: 1),
        Color(red: 0.35, green: 0.9, blue: 0.6)
    ]

    // MARK: Štítek a patička

    private var kind: (title: String, icon: String) {
        switch post.kind {
        case .match: ("Zápas", "target")
        case .poll: ("Anketa", "chart.bar.fill")
        case .quiz: ("Kvíz", "questionmark.circle.fill")
        case .thisOrThat: ("This or That", "rectangle.split.2x1.fill")
        case .achievement: ("Úspěch", "trophy.fill")
        case .challenge: ("Výzva", "flag.checkered")
        case .findOpponent: ("Hledám soupeře", "person.2.fill")
        case .duel: ("Daily Duel", "target")
        case .tournament: ("Turnaj", "flag.2.crossed.fill")
        case .fantasy: ("Fantasy", "shield.lefthalf.filled")
        case .moment: post.moment?.hasVideo == true ? ("Video", "play.fill") : ("Moment", "sparkles")
        case .photo: ("Fotka", "photo.fill")
        case .post:
            switch firstMedia?.type {
            case .photo: ("Fotka", "photo.fill")
            case .video: ("Video", "play.fill")
            case .moment: ("Moment", "sparkles")
            case .unknown: ("Příspěvek", "square.stack")
            case nil: ("Text", "text.quote")
            }
        case .text, .unknown: ("Text", "text.quote")
        }
    }

    /// Typ příspěvku vlevo nahoře; u cizího příspěvku fotka autora.
    private var chip: some View {
        HStack(spacing: 4) {
            if showsAuthor {
                SocialAvatar(author: post.author, size: 16)
            } else {
                Image(systemName: kind.icon)
                    .font(.system(size: 9, weight: .black))
                    .foregroundStyle(Theme.brand)
            }
            Text(showsAuthor ? post.author.username : kind.title)
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .padding(.leading, showsAuthor ? 3 : 7)
        .padding(.trailing, 8)
        .frame(height: 22)
        .background(.black.opacity(0.45), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.1)))
        .padding(7)
    }

    /// Lajky a komentáře na tmavém přechodu.
    private var footer: some View {
        HStack(spacing: 10) {
            stat("heart.fill", post.likes)
            stat("bubble.left.fill", post.comments)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .padding(.bottom, 7)
        .padding(.top, 20)
        .background {
            LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
        }
    }

    private func stat(_ icon: String, _ value: Int) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
            Text("\(value)")
                .font(.system(size: 11, weight: .bold).monospacedDigit())
        }
        .foregroundStyle(.white.opacity(value > 0 ? 0.95 : 0.45))
    }

    private static func firstName(_ name: String) -> String {
        String(name.split(separator: " ").first ?? Substring(name))
    }

    private var moderation: SafetyModeration? {
        post.mine ? SafetyCenter.shared.moderation(for: SafetyContentRef(.post, post.id), fallback: post.moderation) : nil
    }

    private var accessibility: String {
        var parts = [kind.title]
        if let kind = moderation?.chip { parts.append(SafetyText.chip(kind)) }
        if let achievement = post.achievement, post.kind == .achievement { parts.append(achievement.title) }
        if !post.body.isEmpty { parts.append(post.body) }
        if showsAuthor { parts.append(post.author.displayName) }
        parts.append("\(post.likes) lajků, \(post.comments) komentářů")
        return parts.joined(separator: ", ")
    }

    /// První médium příspěvku `post`.
    private var firstMedia: SocialMedia? {
        guard post.kind == .post else { return nil }
        return post.media?.min { $0.position < $1.position }
    }

    private func loadImage() async {
        // Příspěvek `post`: první fotka, u videa a Momentu jejich náhled. Bez obrázku textová dlaždice.
        if let first = firstMedia {
            guard let path = first.type == .photo ? first.url : first.thumbUrl else { return }
            let cache = SocialMediaCache.shared
            var data = cache.cachedImage(path: path)
            if data == nil { data = await cache.image(path: path) }
            if let data, let loaded = UIImage(data: data) { image = loaded }
            return
        }
        let file: String? = switch post.kind {
        case .photo: "photo"
        case .moment: post.moment?.hasThumbnail == true ? "thumbnail" : nil
        default: nil
        }
        guard let file else { return }
        let cache = SocialMediaCache.shared
        var data = cache.cachedImage(post.id, file)
        if data == nil { data = await cache.image(post.id, file) }
        if let data, let loaded = UIImage(data: data) { image = loaded }
    }
}

// MARK: Odpovědi

/// Komentář hráče: nahoře příspěvek, na který odpovídal, pod ním jeho odpověď.
struct SocialReplyCard: View {
    var reply: SocialReply
    var onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 0) {
                quote
                HStack(alignment: .top, spacing: 10) {
                    // Spojnice od citace k odpovědi.
                    VStack(spacing: 0) {
                        Rectangle()
                            .fill(.white.opacity(0.12))
                            .frame(width: 2, height: 14)
                        SocialAvatar(author: reply.comment.author, size: 34)
                    }
                    .frame(width: 34)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(reply.comment.author.displayName)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                                Text(SocialDate.relative(reply.comment.date, now: context.date))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.4))
                            }
                            if reply.comment.hidden {
                                Image(systemName: "eye.slash.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.4))
                                    .accessibilityLabel("Skrytý")
                            }
                        }
                        Text(reply.comment.body)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white.opacity(0.9))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 14)
                    Spacer(minLength: 0)
                }
                .padding(.leading, 14)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SocialCardBackground())
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityHint("Otevře komentáře")
    }

    /// Zmenšený příspěvek, na který hráč odpověděl.
    private var quote: some View {
        HStack(alignment: .top, spacing: 10) {
            SocialAvatar(author: reply.post.author, size: 26)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(reply.post.author.displayName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(1)
                    Text("@\(reply.post.author.username)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.4))
                        .lineLimit(1)
                }
                Text(snippet)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
            Image(systemName: kindIcon)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.brand)
        }
        .padding(10)
        .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.06)))
    }

    private var snippet: String {
        let body = reply.post.body.trimmingCharacters(in: .whitespacesAndNewlines)
        if !body.isEmpty { return body }
        switch reply.post.kind {
        case .match: return "Výsledek zápasu"
        case .photo: return "Fotka"
        case .moment: return "Moment"
        case .poll: return "Anketa"
        case .quiz: return "Kvíz"
        case .thisOrThat: return "This or That"
        case .achievement: return reply.post.achievement?.title ?? "Úspěch"
        case .challenge: return "Výzva"
        case .findOpponent: return "Hledám soupeře"
        case .duel: return reply.post.duel.map { "Daily Duel · \($0.challenge.title)" } ?? "Daily Duel"
        case .tournament: return reply.post.tournament.map { "Turnaj · \($0.title)" } ?? "Turnaj"
        case .fantasy: return reply.post.fantasy.map { "Fantasy · \($0.headline)" } ?? "Fantasy"
        case .text, .post, .unknown: return "Příspěvek"
        }
    }

    private var kindIcon: String {
        switch reply.post.kind {
        case .match: "target"
        case .photo: "photo.fill"
        case .moment: "sparkles"
        case .poll: "chart.bar.fill"
        case .quiz: "questionmark.circle.fill"
        case .thisOrThat: "rectangle.split.2x1.fill"
        case .achievement: "trophy.fill"
        case .challenge: "flag.checkered"
        case .findOpponent: "person.2.fill"
        case .duel: "target"
        case .tournament: "flag.2.crossed.fill"
        case .fantasy: "shield.lefthalf.filled"
        case .text, .post, .unknown: "text.bubble.fill"
        }
    }
}

// MARK: Sledující

/// Kdo hráče sleduje a koho sleduje on. Řádek otevře profil, tlačítko sleduje.
struct SocialFollowListView: View {
    let publicId: String
    let name: String
    var mine = false
    @State var followers: Bool
    @State private var users: [SocialFollowUser] = []
    @State private var loaded = false
    @State private var isPrivate = false
    @State private var busy: Set<String> = []
    /// Táhne se nebo obnovuje: nadpis se mezitím schová.
    @State private var refreshing = false
    @Namespace private var slider

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                picker
                if isPrivate {
                    empty(icon: "lock.fill", title: "Soukromý profil", text: "Seznam uvidíš, až budete kamarádi.")
                } else if !loaded {
                    ProgressView().tint(.white).padding(.top, 40)
                } else if users.isEmpty {
                    empty(icon: followers ? "person.2" : "person.badge.plus",
                          title: followers ? "Zatím nikdo" : (mine ? "Nikoho nesleduješ" : "Nikoho nesleduje"),
                          text: followers ? (mine ? "Až tě někdo začne sledovat, uvidíš ho tady." : "Hráče zatím nikdo nesleduje.")
                               : (mine ? "Klepni na hráče ve feedu a dej Sledovat." : "Až začne někoho sledovat, objeví se tady."))
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(users) { user in row(user) }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 40)
            .animation(.snappy, value: users.map(\.id))
        }
        .scrollIndicators(.hidden)
        .scrollEdgeEffectHidden(true, for: .top)
        // Obnova s kapkou z ostrůvku jako na feedu; nadpis mezitím zmizí a vrátí se.
        .islandRefresh(active: $refreshing, fill: false) { await load() }
        .background { SocialProfileBackground().ignoresSafeArea() }
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(name)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .fixedSize()
                    .modifier(SocialRefreshFade(active: refreshing))
            }
            .sharedBackgroundVisibility(.hidden)
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task(id: followers) { await load() }
    }

    private var picker: some View {
        HStack(spacing: 0) {
            ForEach([true, false], id: \.self) { side in
                let selected = side == followers
                Button {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) { followers = side }
                } label: {
                    Text(side ? "Sledující" : (mine ? "Sleduji" : "Sleduje"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(selected ? .black : .white.opacity(0.65))
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background {
                            if selected {
                                Capsule().fill(Theme.brand)
                                    .matchedGeometryEffect(id: "side", in: slider)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .glassEffect(.regular, in: .capsule)
        .sensoryFeedback(.selection, trigger: followers)
    }

    private func row(_ user: SocialFollowUser) -> some View {
        HStack(spacing: 12) {
            NavigationLink {
                SocialHomeView(tab: .profile, profileID: user.author.publicId, profileAuthor: user.author)
            } label: {
                HStack(spacing: 12) {
                    SocialAvatar(author: user.author, size: 46)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(user.author.displayName)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("@\(user.author.username)")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.45))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if user.mine {
                Text("Ty")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white.opacity(0.45))
            } else {
                Button {
                    Task { await toggle(user) }
                } label: {
                    Text(user.following ? "Sleduješ" : "Sledovat")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(user.following ? .white : .black)
                        .padding(.horizontal, 14)
                        .frame(height: 32)
                        .background(user.following ? AnyShapeStyle(.white.opacity(0.1)) : AnyShapeStyle(Theme.brand), in: Capsule())
                }
                .buttonStyle(SocialTileStyle())
                .disabled(busy.contains(user.id))
            }
        }
        .padding(12)
        .background(SocialCardBackground())
    }

    private func empty(icon: String, title: String, text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.brand)
            Text(title)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .padding(.horizontal, 20)
        .background(SocialCardBackground())
    }

    private func load() async {
        guard let api = SocialAPI(), let page = try? await api.followList(of: publicId, followers: followers) else {
            loaded = true
            return
        }
        users = page.users
        isPrivate = page.private
        loaded = true
    }

    private func toggle(_ user: SocialFollowUser) async {
        guard let api = SocialAPI(), let index = users.firstIndex(where: { $0.id == user.id }) else { return }
        let on = !user.following
        busy.insert(user.id)
        defer { busy.remove(user.id) }
        withAnimation(.snappy) { users[index].following = on }
        if (try? await api.setFollow(user.id, on: on)) == nil, let again = users.firstIndex(where: { $0.id == user.id }) {
            withAnimation(.snappy) { users[again].following = !on }
        }
    }
}

// MARK: Bio

/// Úprava krátkého popisu na profilu.
struct SocialBioEditor: View {
    var initial: String
    var onSave: (String) async -> Bool
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var saving = false
    @State private var failed = false
    @FocusState private var focused: Bool

    private static let limit = 160

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Pár slov o sobě: oblíbená hra, klub, nejlepší checkout…")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                TextField("Bio", text: $text, axis: .vertical)
                    .lineLimit(3...6)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white)
                    .focused($focused)
                    .padding(14)
                    .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .onChange(of: text) { _, value in
                        if value.count > Self.limit { text = String(value.prefix(Self.limit)) }
                    }
                HStack {
                    if failed {
                        Text("Nepodařilo se uložit.")
                            .foregroundStyle(.red.opacity(0.8))
                    }
                    Spacer()
                    Text("\(text.count)/\(Self.limit)")
                        .monospacedDigit()
                        .foregroundStyle(text.count >= Self.limit ? Theme.brand : .white.opacity(0.4))
                }
                .font(.system(size: 12, weight: .semibold))
                Spacer()
            }
            .padding(20)
            .background(Color.black.opacity(0.2))
            .navigationTitle("Bio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Uložit") {
                        saving = true
                        Task {
                            let ok = await onSave(text)
                            saving = false
                            if ok { dismiss() } else { failed = true }
                        }
                    }
                    .disabled(saving)
                    .tint(Theme.brand)
                }
            }
        }
        .onAppear {
            text = initial
            focused = true
        }
        // Zamítnuté bio vysvětlí list přímo nad editorem, text zůstane k úpravě.
        .safetyHost()
        .presentationDetents([.medium])
        .presentationBackground(.ultraThinMaterial)
        .preferredColorScheme(.dark)
    }
}

/// Sledování cizího hráče: tlačítko přes šířku počtů. Nesledovaný je žlutý
/// s přechodem a září, sledovaný skleněný s fajfkou. Když tě hráč sleduje, nabízí „Sledovat zpět“.
struct SocialFollowPill: View {
    var model: SocialProfileModel
    @State private var pulse = 0

    var body: some View {
        if let profile = model.profile, !profile.mine {
            let on = profile.isFollowing
            Button {
                pulse += 1
                Task { await model.toggleFollow() }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: on ? "checkmark" : "person.fill.badge.plus")
                        .font(.system(size: 14, weight: .bold))
                        .contentTransition(.symbolEffect(.replace))
                    Text(on ? "Sleduješ" : (profile.followsMe ? "Sledovat zpět" : "Sledovat"))
                        .font(.system(size: 15, weight: .bold))
                        .contentTransition(.interpolate)
                }
                .foregroundStyle(on ? .white : .black)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background {
                    if on {
                        Capsule()
                            .fill(.white.opacity(0.06))
                            .glassEffect(.regular, in: .capsule)
                            .overlay(Capsule().strokeBorder(.white.opacity(0.14)))
                    } else {
                        Capsule()
                            .fill(LinearGradient(colors: [Theme.brand, Color(red: 1, green: 0.78, blue: 0)], startPoint: .top, endPoint: .bottom))
                            .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 1).blendMode(.overlay))
                            .shadow(color: Theme.brand.opacity(0.45), radius: 12, y: 4)
                    }
                }
                .contentShape(Capsule())
            }
            .buttonStyle(SocialPressStyle())
            .disabled(model.followBusy)
            .sensoryFeedback(.impact(weight: .medium), trigger: pulse)
            .animation(.spring(response: 0.4, dampingFraction: 0.75), value: on)
            .padding(.top, 2)
        }
    }
}

/// Tlačítko „Zpráva“ na cizím profilu: otevře chat s hráčem (existující nebo nový).
/// Jen u profilu, který divák smí vidět. Soukromý profil kamaráda vidět smí, takže tlačítko má.
/// Když hráči psát nejde (`canMessage == false`), chat sám ukáže důvod místo pole.
struct SocialMessagePill: View {
    var profile: SocialProfile

    var body: some View {
        if !profile.mine, !profile.private {
            NavigationLink {
                SocialChatView(other: profile.author, conversationId: nil)
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "bubble.left.and.text.bubble.right.fill")
                        .font(.system(size: 14, weight: .bold))
                    Text("Zpráva")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background {
                    Capsule()
                        .fill(.white.opacity(0.06))
                        .glassEffect(.regular, in: .capsule)
                        .overlay(Capsule().strokeBorder(.white.opacity(0.14)))
                }
                .contentShape(Capsule())
            }
            .buttonStyle(SocialPressStyle())
            .accessibilityHint("Otevře konverzaci s hráčem")
            .padding(.top, 2)
        }
    }
}

/// Tlačítko se při stisku lehce zmáčkne.
private struct SocialPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
