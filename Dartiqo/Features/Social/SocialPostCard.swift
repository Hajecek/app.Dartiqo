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
    /// Hlas v anketě (id odpovědí, prázdné = stáhnout hlas). Skončí, až odpoví server.
    var onVote: ([Int]) async -> Void = { _ in }
    /// Zapojení do výzvy a odchod z ní. Skončí, až odpoví server.
    var onJoin: () async -> Bool = { true }
    var onLeave: () async -> Void = {}
    /// Klepnutí na hráče v žebříčku výzvy otevře jeho profil.
    var onProfile: (SocialAuthor) -> Void = { _ in }
    /// Hledám soupeře: nabídnout se, stáhnout se, uzavřít, přijmout zájemce, založit hru a připojit se. Vrací, jestli se povedlo.
    var onOffer: () async -> Bool = { true }
    var onWithdrawOffer: () async -> Bool = { true }
    var onCloseOffer: () async -> Bool = { true }
    var onAcceptApplicant: (SocialAuthor) async -> Bool = { _ in true }
    var onPlayOpponent: () async -> Bool = { true }
    var onJoinOpponentLobby: (String) async -> Bool = { _ in true }
    var onComments: () -> Void
    var onReactions: () -> Void
    var onDelete: () -> Void
    /// Skrýt cizí příspěvek jen pro mě (nil = menu skrytí nenabízí, např. v náhledu).
    var onHide: (() -> Void)? = nil
    /// Zablokovat autora (po potvrzení). nil = menu blokování nenabízí.
    var onBlock: (() -> Void)? = nil
    /// Změna publika a komentářů u vlastního příspěvku.
    var onPrivacy: (SocialAudience, SocialCommentPolicy) -> Void = { _, _ in }
    /// Úprava vlastního příspěvku (nil = karta úpravu nenabízí, např. v náhledu).
    var onEdit: (() -> Void)? = nil
    /// Klepnutí na fotku nebo jméno autora otevře jeho profil.
    var onAuthor: () -> Void = {}
    /// Klepnutí na kartu otevře detail příspěvku; nil = karta už je v detailu.
    var onOpen: (() -> Void)? = nil
    /// V detailu leží menu ⋯ v toolbaru navigace, ne v hlavičce karty.
    var menuInToolbar = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var confirmDelete = false
    /// Anketa: měním hlas / ukázat, kdo hlasoval (spouští se z menu ⋯).
    @State private var pollChanging = false
    @State private var pollVoters = false
    @State private var reporting = false
    @State private var confirmBlock: SocialAuthor?
    /// Výzva: celý žebříček a potvrzení odchodu (z menu ⋯).
    @State private var challengeBoard = false
    @State private var confirmLeave = false
    /// Hledám soupeře: seznam zájemců a potvrzení uzavření / stažení (z menu ⋯).
    @State private var opponentApplicants = false
    @State private var confirmCloseOffer = false
    @State private var confirmWithdrawOffer = false
    @State private var editingPrivacy = false
    @State private var camera = false
    @State private var likeBounce = 0
    /// Každý dvojklik spustí animaci srdce a pruhu kolem karty.
    @State private var burst = 0
    /// Kam uživatel poklepal (v prostoru `.socialPostCard`); bez něj srdce vyskočí uprostřed.
    @State private var burstPoint: CGPoint?
    /// Kde je tlačítko lajku (v prostoru `.socialPostCard`): sem srdce doletí.
    @State private var likeFrame: CGRect = .zero
    @State private var landing: Task<Void, Never>?
    @State private var landed = 0
    @State private var holding = false
    @State private var picking = false

    /// Anketa, kvíz, This or That a výzva mají vlastní tlačítka: dvojklepnutí na like je jen na hlavičce a textu,
    /// aby rychlé klepání na odpovědi omylem nelajkovalo.
    private var hasControls: Bool { post.kind == .poll || post.kind == .quiz || post.kind == .thisOrThat || post.kind == .challenge || post.kind == .findOpponent }

    /// „Upravit“ jen u vlastního příspěvku, u kterého server něco upravit dovolí.
    private var canEdit: Bool { post.mine && !(post.editable ?? []).isEmpty && onEdit != nil }

    private var safetyRef: SafetyContentRef { SafetyContentRef(.post, post.id) }

    /// Stav kontroly vlastního příspěvku (nil = schválený nebo cizí).
    private var moderation: SafetyModeration? {
        post.mine ? SafetyCenter.shared.moderation(for: safetyRef, fallback: post.moderation) : nil
    }

    /// Krátký text bez obrázku (text, anketa, příspěvek bez médií) je velkým písmem.
    private var bigText: Bool {
        let textOnly = post.kind == .text || post.kind == .poll || post.kind == .quiz || post.kind == .thisOrThat || (post.kind == .post && (post.media ?? []).isEmpty)
        return textOnly && post.body.count < 120
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Dvojklik a klepnutí jen nad obsahem: lišta s tlačítky (reakce, záložka…)
            // musí dostat klepnutí sama, jinak by je gesto karty spolklo.
            VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 14) {
                header
                if let moderation, moderation.state.isInReview {
                    // Posuzuje tým: živý pruh, výsledek se ukáže hned.
                    SafetyReviewLiveStrip(ref: safetyRef, moderation: moderation)
                } else if moderation != nil {
                    // Neschválený příspěvek vidí jen autor; štítek v hlavičce otevře vysvětlení.
                    Label(SafetyText.notPublic, systemImage: "eye.slash")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                if post.hidden, moderation == nil, !SafetyCenter.shared.approvedNow(safetyRef) {
                    Label("Skryto po nahlášeních. Vidíš ho jen ty.", systemImage: "eye.slash")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.orange)
                }
                if !post.body.isEmpty {
                    // @hráč a #tag jsou odkazy; kam vedou, řeší `.socialLinkRouting()` nad feedem.
                    Text(SocialComposeText.linked(post.body, mentions: post.mentions ?? []))
                        .font(.system(size: bigText ? 21 : 16, weight: bigText ? .semibold : .regular))
                        .lineSpacing(3)
                        .foregroundStyle(.white.opacity(0.94))
                        .tint(Theme.brand)
                        .fixedSize(horizontal: false, vertical: true)
                        // Bez výběru textu: dvojklik na text má dát lajk, ne označit slovo.
                        // Kopírování je v nabídce ⋯.
                }
                if let location = post.location {
                    Label(location.name, systemImage: "mappin")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                        .accessibilityLabel("Místo: \(location.name)")
                }
            }
            // U ankety jen hlavička a otázka: rychlá klepnutí na odpovědi nesmí dát lajk.
            .contentShape(Rectangle())
            .gesture(likeTap, isEnabled: hasControls)
            // Klepnutí na fotku nebo Moment patří kartě.
            content.gesture(cardTap, isEnabled: !hasControls)
            }
            // Dvojklik kamkoli na obsah dá klasický lajk.
            .contentShape(Rectangle())
            .gesture(likeTap, isEnabled: !hasControls)
            // Klepnutí otevře detail, u ankety kamkoli mimo odpovědi.
            .gesture(openTap, isEnabled: onOpen != nil)
            actions
        }
        // Menu ⋯ na místě vyhrazeném v hlavičce, ale mimo gesto karty.
        .overlayPreferenceValue(SocialMoreMenuAnchor.self) { anchor in
            GeometryReader { geo in
                if let anchor {
                    let rect = geo[anchor]
                    moreMenu.position(x: rect.midX, y: rect.midY)
                }
            }
        }
        .padding(16)
        .toolbar {
            if menuInToolbar {
                ToolbarItem(placement: .topBarTrailing) { moreMenu }
            }
        }
        .background(cardBackground)
        // Gesta v obsahu (fotky, Momenty) hlásí místo dvojkliku v tomto prostoru, srdce ho pak najde v overlayi.
        .coordinateSpace(.socialPostCard)
        .accessibilityAction(named: "Otevřít příspěvek") { open() }
        .overlay { likeFlight }
        // Karta se při poklepání lehce zhoupne.
        .keyframeAnimator(initialValue: CGFloat(1), trigger: burst) { view, scale in
            view.scaleEffect(reduceMotion ? 1 : scale)
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(0.975, duration: 0.08)
                SpringKeyframe(1, duration: 0.45, spring: .bouncy)
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: burst)
        // Druhé, lehčí ťuknutí, když srdce dopadne do tlačítka.
        .sensoryFeedback(.impact(weight: .light), trigger: landed)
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
        // Přezdívky zmínek pro lištu profilu otevřeného z odkazu.
        .onAppear { if let mentions = post.mentions { SocialLink.remember(mentions) } }
        .socialConfirm(
            isPresented: $confirmDelete,
            icon: "trash.fill",
            title: "Smazat příspěvek?",
            message: "Zmizí i lajky, selfie reakce a komentáře. Nejde to vrátit.",
            confirm: "Smazat příspěvek",
            onConfirm: onDelete
        )
        .socialConfirm(
            isPresented: $confirmLeave,
            icon: "rectangle.portrait.and.arrow.right",
            title: "Odejít z výzvy?",
            message: "Tvůj výsledek ve výzvě zmizí ze žebříčku. Zapojit se můžeš znovu, počítají se jen zápasy po novém zapojení.",
            confirm: SocialChallengeCopy.leave,
            onConfirm: { Task { await onLeave() } }
        )
        .socialConfirm(
            isPresented: $confirmCloseOffer,
            icon: "xmark.circle.fill",
            title: "Uzavřít nabídku?",
            message: "Zájemci se už nebudou moct nabízet. Domluvenou hru to nezruší.",
            confirm: SocialOpponentCopy.closeMenu,
            onConfirm: { Task { _ = await onCloseOffer() } }
        )
        .socialConfirm(
            isPresented: $confirmWithdrawOffer,
            icon: "arrow.uturn.backward.circle.fill",
            title: "Stáhnout se?",
            message: "Autor tě mezi zájemci neuvidí. Nabídnout se můžeš znovu, dokud je nabídka otevřená.",
            confirm: SocialOpponentCopy.withdrawMenu,
            onConfirm: { Task { _ = await onWithdrawOffer() } }
        )
        .steadySheet(isPresented: $opponentApplicants) {
            if let search = post.opponent {
                SocialOpponentApplicantsSheet(
                    applicants: search.applicants,
                    onClose: { opponentApplicants = false },
                    onProfile: { author in
                        opponentApplicants = false
                        onProfile(author)
                    },
                    onAccept: onAcceptApplicant
                )
            }
        }
        .steadySheet(isPresented: $challengeBoard) {
            if let challenge = post.challenge {
                SocialChallengeBoardSheet(
                    postID: post.id, challenge: challenge,
                    onClose: { challengeBoard = false },
                    onProfile: { author in
                        challengeBoard = false
                        onProfile(author)
                    }
                )
            }
        }
        .steadySheet(isPresented: $reporting) {
            SafetyReportSheet(target: .post(post.id))
        }
        .safetyBlockConfirm(author: $confirmBlock) { _ in onBlock?() }
        .steadySheet(isPresented: $editingPrivacy) {
            SocialAudienceSheet(audience: post.audience ?? .everyone, comments: post.commentPolicy ?? .everyone, title: "Soukromí příspěvku", confirm: "Uložit") { audience, comments, _ in
                onPrivacy(audience, comments)
            }
        }
        .steadyCover(isPresented: $camera) {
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
        case .text, .post, .unknown: .white
        case .photo: Theme.sky
        case .moment, .match, .poll, .achievement, .quiz, .thisOrThat, .challenge, .findOpponent, .duel, .tournament, .fantasy: Theme.brand
        }
    }

    // MARK: Hlavička

    private var header: some View {
        HStack(spacing: 11) {
            Button(action: onAuthor) {
                SocialAvatar(author: post.author, size: 44)
                    .overlay(Circle().strokeBorder(post.mine ? Theme.brand.opacity(0.7) : .clear, lineWidth: 2).padding(-3))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Profil \(post.author.displayName)")
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Button(action: onAuthor) {
                        Text(post.author.displayName)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .buttonStyle(.plain)
                    if let moderation {
                        SafetyStatusButton(ref: safetyRef, moderation: moderation)
                    }
                }
                // Čas běží sám: „teď“ se po minutě změní na „před 1 min“.
                HStack(spacing: 5) {
                    TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                        Text("@\(post.author.username) · \(SocialDate.relative(post.date, now: context.date))\(post.editedAt != nil ? " · upraveno" : "")")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.45))
                            .lineLimit(1)
                            .contentTransition(.numericText())
                    }
                    // Příspěvek jen pro kamarády nebo jen pro mě má u času ikonku.
                    if let audience = post.audience, audience != .everyone {
                        Image(systemName: audience.icon)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.5))
                            .contentTransition(.symbolEffect(.replace))
                            .accessibilityLabel(audience == .friends ? "Jen pro kamarády" : "Jen pro mě")
                    }
                }
            }
            Spacer(minLength: 8)
            // Místo pro menu ⋯: samotné menu leží v overlay karty mimo gesto klepnutí,
            // jinak by klepnutí na tři tečky otevřelo detail místo nabídky.
            if !menuInToolbar {
                Color.clear
                    .frame(width: 34, height: 34)
                    .anchorPreference(key: SocialMoreMenuAnchor.self, value: .bounds) { $0 }
            }
        }
    }

    /// Menu ⋯ s nastavením příspěvku. V toolbaru bez vlastního kroužku, ten dodá lišta.
    private var moreMenu: some View {
        Menu {
            moreMenuItems
        } label: {
            if menuInToolbar {
                Image(systemName: "ellipsis")
            } else {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 34, height: 34)
                    .background(.white.opacity(0.06), in: Circle())
            }
        }
        .accessibilityLabel("Možnosti příspěvku")
    }

    @ViewBuilder
    private var moreMenuItems: some View {
            if let poll = post.poll, post.kind == .poll {
                pollActions(poll)
            }
            if let poll = post.poll, post.kind == .quiz {
                quizActions(poll)
            }
            if let poll = post.poll, post.kind == .thisOrThat {
                thisOrThatActions(poll)
            }
            if let challenge = post.challenge, post.kind == .challenge, challenge.joined, challenge.phase() != .ended {
                Section(SocialChallengeCopy.title) {
                    Button(SocialChallengeCopy.leave, systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) { confirmLeave = true }
                }
            }
            if let search = post.opponent, post.kind == .findOpponent {
                if post.mine, search.status == .open {
                    Section(SocialOpponentCopy.title) {
                        Button(SocialOpponentCopy.closeMenu, systemImage: "xmark.circle", role: .destructive) { confirmCloseOffer = true }
                    }
                } else if !post.mine, search.status == .open, search.myStatus == "offered" {
                    Section(SocialOpponentCopy.title) {
                        Button(SocialOpponentCopy.withdrawMenu, systemImage: "arrow.uturn.backward", role: .destructive) { confirmWithdrawOffer = true }
                    }
                }
            }
            if !post.body.isEmpty {
                Button("Kopírovat text", systemImage: "doc.on.doc") { UIPasteboard.general.string = post.body }
            }
            if canEdit, let onEdit {
                Button("Upravit", systemImage: "pencil", action: onEdit)
            }
            if post.mine {
                Button("Kdo uvidí a komentuje", systemImage: "lock.shield") { editingPrivacy = true }
                Button("Smazat příspěvek", systemImage: "trash", role: .destructive) { confirmDelete = true }
            } else {
                if let onHide {
                    Button(SafetyText.hidePost, systemImage: "eye.slash", action: onHide)
                }
                Button(SafetyText.menuReport, systemImage: "flag") { reporting = true }
                if onBlock != nil {
                    Button(SafetyText.blockMenu(post.author.username), systemImage: "hand.raised", role: .destructive) { confirmBlock = post.author }
                }
            }
    }

    /// Akce ankety v menu ⋯: změnit nebo stáhnout hlas a kdo hlasoval.
    @ViewBuilder
    private func pollActions(_ poll: SocialPoll) -> some View {
        let over = poll.isOver()
        Section("Anketa") {
            if poll.voted && poll.changeable && !over {
                Button("Změnit hlas", systemImage: "arrow.triangle.2.circlepath") { pollChanging = true }
                Button("Stáhnout hlas", systemImage: "arrow.uturn.backward") { Task { await onVote([]) } }
            }
            if !poll.anonymous && poll.voters > 0 && (poll.voted || over) {
                Button("Kdo hlasoval", systemImage: "person.2") { pollVoters = true }
            }
        }
    }

    /// Kvíz v menu ⋯: hlas nejde změnit ani stáhnout, jen kdo hlasoval, a to až když
    /// to server dovolí (autor, po vyhodnocené odpovědi, po konci).
    @ViewBuilder
    private func quizActions(_ poll: SocialPoll) -> some View {
        if !poll.anonymous && poll.voters > 0 && (post.mine || (poll.voted && !poll.quizPending) || poll.isOver()) {
            Section("Kvíz") {
                Button("Kdo hlasoval", systemImage: "person.2") { pollVoters = true }
            }
        }
    }

    /// This or That v menu ⋯: hlas se mění klepnutím na druhou polovinu,
    /// tady jen stáhnout a kdo hlasoval.
    @ViewBuilder
    private func thisOrThatActions(_ poll: SocialPoll) -> some View {
        let over = poll.isOver()
        Section(SocialThisOrThatCopy.title) {
            if poll.voted && poll.changeable && !over {
                Button("Stáhnout hlas", systemImage: "arrow.uturn.backward") { Task { await onVote([]) } }
            }
            if !poll.anonymous && poll.voters > 0 && (post.mine || poll.voted || over) {
                Button("Kdo hlasoval", systemImage: "person.2") { pollVoters = true }
            }
        }
    }

    // MARK: Obsah

    /// Obsah podle druhu bere registr typů, ať ho feed, profil i náhled kreslí stejně.
    private var content: some View {
        SocialPostTypes.content(
            for: post,
            onDoubleTap: { doubleTapLike(at: $0) },
            onVote: onVote,
            pollChanging: $pollChanging,
            pollVoters: $pollVoters,
            onJoin: onJoin,
            onShowBoard: { challengeBoard = true },
            opponent: SocialOpponentHandlers(
                onOffer: onOffer, onWithdraw: onWithdrawOffer, onShowApplicants: { opponentApplicants = true },
                onPlay: onPlayOpponent, onJoinLobby: onJoinOpponentLobby, onProfile: onProfile
            )
        )
    }

    /// Lajk dvojklikem: srdce vyskočí, kam se poklepalo, kartou projde světlo a dva kroužky
    /// jako na terči. Pak srdce obloukem přiletí do tlačítka lajku (jako šipka do terče),
    /// tlačítko poskočí a kolem něj se rozběhne kroužek. S omezeným pohybem srdce
    /// jen krátce problikne uprostřed karty.
    private var likeFlight: some View {
        // Blok animace běží mimo hlavní vlákno, všechno si vezme předem.
        let brand = Theme.brand
        let still = reduceMotion
        let tap = burstPoint
        let target = likeFrame
        return Color.clear
            .keyframeAnimator(initialValue: LikeFlight(), trigger: burst) { _, value in
                Canvas { context, size in
                    let card = CGRect(origin: .zero, size: size)
                    let heart = context.resolve(Image(systemName: "heart.fill"))
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)

                    if still {
                        guard value.pop > 0.02, value.travel < 1 else { return }
                        var layer = context
                        layer.opacity = 1 - value.travel
                        layer.addFilter(.shadow(color: brand.opacity(0.6), radius: 18))
                        drawHeart(&layer, heart, at: center, side: 80, color: brand)
                        return
                    }

                    // Odkud srdce startuje a kam letí.
                    let start = CGPoint(
                        x: min(max(tap?.x ?? center.x, 48), size.width - 48),
                        y: min(max(tap?.y ?? center.y, 48), size.height - 48)
                    )
                    let end = target.isEmpty ? CGPoint(x: start.x, y: -40) : CGPoint(x: target.midX, y: target.midY)
                    // Oblouk: nahoru a dolů do tlačítka, ale ne nad horní okraj karty.
                    let arc = min(110, max(0, min(start.y, end.y) - 36))

                    // 1) Světlo z místa poklepání, jen uvnitř karty.
                    if value.fx > 0, value.fx < 1 {
                        let t = value.fx
                        let out = 1 - pow(1 - t, 3)
                        let r = 40 + max(size.width, size.height) * 0.9 * out
                        var glow = context
                        glow.clip(to: Path(roundedRect: card, cornerRadius: 28, style: .continuous))
                        glow.blendMode = .plusLighter
                        glow.fill(
                            Path(ellipseIn: CGRect(x: start.x - r, y: start.y - r, width: r * 2, height: r * 2)),
                            with: .radialGradient(
                                Gradient(stops: [
                                    .init(color: brand.opacity(0.0), location: 0),
                                    .init(color: brand.opacity(0.22 * (1 - t)), location: 0.75),
                                    .init(color: brand.opacity(0), location: 1)
                                ]),
                                center: start, startRadius: 0, endRadius: r
                            )
                        )
                        // 2) Dva kroužky jako na terči, druhý o kousek později.
                        for (delay, width) in [(0.0, 3.0), (0.18, 2.0)] {
                            let local = (t - delay) / (1 - delay)
                            guard local > 0, local < 1 else { continue }
                            let e = 1 - pow(1 - local, 3)
                            let ring = 20 + 130 * e
                            glow.stroke(
                                Path(ellipseIn: CGRect(x: start.x - ring, y: start.y - ring, width: ring * 2, height: ring * 2)),
                                with: .color(brand.opacity(0.85 * (1 - local))),
                                lineWidth: width * (1 - 0.6 * e)
                            )
                        }
                    }

                    // 3) Srdce: vyskočí a pak letí, za sebou nechá slábnoucí stopu.
                    if value.pop > 0.02, value.travel < 1 {
                        func place(_ travel: Double) -> (CGPoint, CGFloat) {
                            let t = min(max(travel, 0), 1)
                            // Rozjede se pomalu a do tlačítka dopadne ještě v pohybu.
                            let e = t * t * (2.2 - 1.2 * t)
                            let x = start.x + (end.x - start.x) * e
                            let y = start.y + (end.y - start.y) * e - arc * 4 * e * (1 - e)
                            let side = 92 * value.pop * (1 - 0.78 * e)
                            return (CGPoint(x: x, y: y), side)
                        }
                        let fade = 1 - max(0, (value.travel - 0.86) / 0.14)
                        if value.travel > 0 {
                            for (lag, alpha) in [(0.16, 0.18), (0.08, 0.35)] {
                                let (point, side) = place(value.travel - lag)
                                var echo = context
                                echo.opacity = alpha * fade
                                drawHeart(&echo, heart, at: point, side: side, color: brand, tilt: value.wobble)
                            }
                        }
                        let (point, side) = place(value.travel)
                        var main = context
                        main.opacity = fade
                        main.addFilter(.shadow(color: brand.opacity(0.7), radius: 22))
                        main.addFilter(.shadow(color: .black.opacity(0.35), radius: 8, y: 5))
                        drawHeart(&main, heart, at: point, side: side, color: brand, tilt: value.wobble)
                        // Lesk na srdci, dokud je velké.
                        var shine = context
                        shine.opacity = fade * 0.55 * Double(1 - min(value.travel * 2, 1))
                        shine.blendMode = .plusLighter
                        drawHeart(&shine, heart, at: CGPoint(x: point.x - side * 0.07, y: point.y - side * 0.09), side: side * 0.55, color: .white, tilt: value.wobble)
                    }

                    // 4) Dopad do tlačítka: kroužek kolem něj.
                    if value.land > 0, value.land < 1, !target.isEmpty {
                        let e = 1 - pow(1 - value.land, 3)
                        let r = 12 + 26 * e
                        context.stroke(
                            Path(ellipseIn: CGRect(x: end.x - r, y: end.y - r, width: r * 2, height: r * 2)),
                            with: .color(brand.opacity(0.9 * (1 - value.land))),
                            lineWidth: 2.5 * (1 - 0.5 * e)
                        )
                    }
                }
            } keyframes: { _ in
                KeyframeTrack(\.pop) {
                    LinearKeyframe(0.2, duration: 0.01)
                    SpringKeyframe(1.15, duration: 0.2, spring: .snappy(extraBounce: 0.2))
                    SpringKeyframe(1.0, duration: 0.16)
                }
                KeyframeTrack(\.wobble) {
                    LinearKeyframe(-14, duration: 0.01)
                    SpringKeyframe(8, duration: 0.18)
                    SpringKeyframe(0, duration: 0.3, spring: .bouncy)
                }
                KeyframeTrack(\.travel) {
                    LinearKeyframe(0, duration: still ? 0.45 : 0.46)
                    LinearKeyframe(1, duration: still ? 0.25 : 0.42)
                }
                KeyframeTrack(\.fx) {
                    LinearKeyframe(0, duration: 0.01)
                    LinearKeyframe(1, duration: 0.75)
                }
                KeyframeTrack(\.land) {
                    LinearKeyframe(0, duration: 0.88)
                    LinearKeyframe(1, duration: 0.4)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// Hlavička a text: dvojklik dá lajk, jedno klepnutí otevře detail. Schválně dvě samostatná gesta,
    /// složené `cardTap` by sebralo klepnutí tlačítkům pod sebou (autor, štítek kontroly).
    private var likeTap: some Gesture {
        SpatialTapGesture(count: 2, coordinateSpace: .socialPostCard).onEnded { doubleTapLike(at: $0.location) }
    }

    private var openTap: some Gesture {
        TapGesture().onEnded { open() }
    }

    /// Obsah: totéž jako jedno složené gesto, má přednost i před gesty a tlačítky uvnitř obsahu.
    private var cardTap: some Gesture {
        ExclusiveGesture(SpatialTapGesture(count: 2, coordinateSpace: .socialPostCard), TapGesture(count: 1)).onEnded { value in
            switch value {
            case .first(let tap): doubleTapLike(at: tap.location)
            case .second: open()
            }
        }
    }

    private func open() {
        guard let onOpen else { return }
        if picking {
            withAnimation(.snappy) { picking = false }
            return
        }
        onOpen()
    }

    private func doubleTapLike(at point: CGPoint? = nil) {
        picking = false
        burstPoint = point
        if !post.liked { onLike(nil) }
        burst += 1
        // Tlačítko poskočí, až do něj srdce doletí.
        landing?.cancel()
        landing = Task {
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 860))
            guard !Task.isCancelled else { return }
            likeBounce += 1
            landed += 1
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
            if post.mine || (post.canRepost == false && post.reposted != true) {
                // Vlastní příspěvek ani příspěvek pro kamarády sdílet nejde, ukáže se jen počet.
                iconLabel("arrow.2.squarepath", count: post.reposts ?? 0, active: false)
                    .opacity(post.mine ? 0.45 : 0.25)
                    .accessibilityLabel(post.mine ? "Sdílení, \(post.reposts ?? 0)" : "Sdílet nejde")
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
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .socialPostCard) } action: { likeFrame = $0 }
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

extension CoordinateSpaceProtocol where Self == NamedCoordinateSpace {
    /// Prostor karty příspěvku: v něm hlásí dvojklik místo, kam má vyskočit srdce.
    static var socialPostCard: NamedCoordinateSpace { .named("socialPostCard") }
}

/// Průběh lajku dvojklikem. V klidu (na začátku i na konci) se nekreslí nic.
struct LikeFlight {
    /// Vyskočení srdce (0 → 1 s přestřelem).
    var pop: Double = 0
    /// Let do tlačítka (0…1); na 1 srdce zmizí.
    var travel: Double = 0
    /// Světlo a kroužky z místa poklepání (0…1).
    var fx: Double = 0
    /// Kroužek kolem tlačítka po dopadu (0…1).
    var land: Double = 0
    var wobble: Double = 0
}

/// Srdíčko vykreslené do Canvasu na střed bodu, volitelně natočené.
private func drawHeart(_ context: inout GraphicsContext, _ heart: GraphicsContext.ResolvedImage, at point: CGPoint, side: CGFloat, color: Color, tilt: Double = 0) {
    guard side > 0.5 else { return }
    var image = heart
    image.shading = .color(color)
    var layer = context
    layer.translateBy(x: point.x, y: point.y)
    layer.rotate(by: .degrees(tilt))
    layer.draw(image, in: CGRect(x: -side / 2, y: -side / 2, width: side, height: side))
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
    /// Dvojklik předá kartě (lajk). Jedno klepnutí otevře fotku na celou obrazovku.
    var onDoubleTap: ((CGPoint) -> Void)? = nil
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
            .onTapGesture(count: 2, coordinateSpace: .socialPostCard) { onDoubleTap?($0) }
            .onTapGesture { if data != nil { zoomed = true } }
            .task(id: postID) {
                data = SocialMediaCache.shared.cachedImage(postID, "photo")
                if data == nil {
                    let loaded = await SocialMediaCache.shared.image(postID, "photo")
                    withAnimation(.easeOut(duration: 0.25)) { data = loaded }
                }
            }
            .steadyCover(isPresented: $zoomed) {
                SocialPhotoViewer(data: data)
            }
            .accessibilityLabel("Fotka")
    }
}

/// Fotka přes celý displej.
struct SocialPhotoViewer: View {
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
/// V karuselu standardního příspěvku (`compact`) jen náhled přes celou stránku,
/// soubory se berou z cest média (`thumbPath`, `videoPath`).
struct SocialMomentView: View {
    var postID: String
    var moment: SocialMoment
    /// Dvojklik předá kartě (lajk). Jedno klepnutí přehraje video.
    var onDoubleTap: ((CGPoint) -> Void)? = nil
    var compact = false
    var thumbPath: String? = nil
    var videoPath: String? = nil
    @State private var thumbnail: Data?
    @State private var playing = false

    private var canPlay: Bool { moment.hasVideo && (!compact || videoPath != nil) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Group {
                if compact {
                    preview
                } else {
                    preview.aspectRatio(16 / 10, contentMode: .fit)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(Rectangle())
            .onTapGesture(count: 2, coordinateSpace: .socialPostCard) { onDoubleTap?($0) }
            .onTapGesture { if canPlay { playing = true } }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("Přehrát Moment \(moment.kind.title)")
            .accessibilityAction { if canPlay { playing = true } }

            if !compact {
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
        }
        .task(id: thumbPath ?? postID) {
            if compact {
                guard let thumbPath else { return }
                thumbnail = SocialMediaCache.shared.cachedImage(path: thumbPath)
                if thumbnail == nil { thumbnail = await SocialMediaCache.shared.image(path: thumbPath) }
                return
            }
            guard moment.hasThumbnail else { return }
            thumbnail = SocialMediaCache.shared.cachedImage(postID, "thumbnail")
            if thumbnail == nil { thumbnail = await SocialMediaCache.shared.image(postID, "thumbnail") }
        }
        .steadyCover(isPresented: $playing) {
            SocialVideoPlayer(postID: postID, videoPath: compact ? videoPath : nil)
        }
    }

    private var preview: some View {
        Color.white.opacity(0.05)
            .overlay {
                if let thumbnail, let image = UIImage(data: thumbnail) {
                    Image(uiImage: image).resizable().scaledToFill()
                }
            }
            .overlay {
                LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
            }
            .overlay {
                if canPlay {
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
                Text(compact ? "\(moment.darts.joined(separator: " · "))  ·  \(moment.credited) bodů" : moment.darts.joined(separator: " · "))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(12)
            }
    }
}

/// Video Momentu přes celý displej, dokola.
private struct SocialVideoPlayer: View {
    var postID: String
    /// Moment z karuselu: video podle cesty média.
    var videoPath: String? = nil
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
                let url: URL
                if let videoPath {
                    url = try await SocialMediaCache.shared.video(path: videoPath)
                } else {
                    url = try await SocialMediaCache.shared.video(postID)
                }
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

/// Kde v hlavičce karty leží menu ⋯.
private struct SocialMoreMenuAnchor: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}
