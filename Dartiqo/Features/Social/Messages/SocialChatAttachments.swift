import AVKit
import PhotosUI
import SwiftUI

// MARK: - Bublina s přílohou

/// Obsah bubliny zprávy s přílohou: fotka, video, pozvánka do online zápasu, úspěch nebo zápas.
/// Popisek (caption) se ukáže pod přílohou v běžné barevné bublině.
struct SocialChatAttachmentBubble: View {
    let item: SocialChatModel.ChatItem
    let other: SocialAuthor
    var onOpenMedia: (SocialChatMediaTarget) -> Void
    var onAccept: () -> Void
    var onDecline: () -> Void
    var onOpenLobby: (String) -> Void
    /// Akce Smart Message Cards (Dart Battle, Head to Head).
    var onCard: (SocialChatCardAction) -> Void = { _ in }
    /// Na výzvě v kartě běží akce.
    var busy = false

    private var mine: Bool { item.message.mine }

    var body: some View {
        VStack(alignment: mine ? .trailing : .leading, spacing: 4) {
            attachment
            if let caption = item.message.caption, !caption.isEmpty {
                Text(caption)
                    .font(.body)
                    .foregroundStyle(mine ? .black : .white)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(mine ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(Color(white: 0.16)),
                                in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
        .opacity(item.status == .sent ? 1 : 0.75)
    }

    @ViewBuilder
    private var attachment: some View {
        switch item.outgoing {
        case .photo(let data)?:
            SocialChatMediaTile(local: data, media: nil, isVideo: false, progress: item.progress)
                .onTapGesture { onOpenMedia(.localPhoto(data)) }
        case .video(let url, let durationMs, let poster)?:
            SocialChatMediaTile(local: poster, media: SocialMessageMedia(durationMs: durationMs, url: ""), isVideo: true, progress: item.progress)
                .onTapGesture { onOpenMedia(.localVideo(url)) }
        case .battle(let draft)? where item.message.attachment == nil:
            SocialChatBattleDraftCard(draft: draft, me: nil, other: other)
        case .checkout(let score)? where item.message.attachment == nil:
            SocialChatPendingCard(icon: "scope", text: "Počítám checkout \(score)…")
        case .statistics(let period)? where item.message.attachment == nil:
            SocialChatPendingCard(icon: "chart.bar.xaxis", text: "Počítám statistiky · \(period.title)…")
        case .duel? where item.message.attachment == nil:
            SocialChatPendingCard(icon: "target", text: "Posílám Daily Duel…")
        case .watch(let match)? where item.message.attachment == nil:
            SocialChatPendingCard(icon: "tv.fill", text: "Sdílím \(match.home.name) vs \(match.away.name)…")
        default:
            switch item.message.attachment {
            case .photo(let media)?:
                SocialChatMediaTile(local: nil, media: media, isVideo: false, progress: nil)
                    .onTapGesture { onOpenMedia(.photo(media)) }
            case .video(let media)?:
                SocialChatMediaTile(local: nil, media: media, isVideo: true, progress: nil)
                    .onTapGesture { onOpenMedia(.video(media)) }
            case .voice(let voice)?:
                SocialChatVoiceBubble(id: item.message.id, voice: voice, mine: mine,
                                      uploading: item.status == .sending ? (item.progress ?? 0) : nil)
            case .invite(let invite)?:
                SocialChatInviteCard(invite: invite, mine: mine, other: other, sent: item.status == .sent,
                                     onAccept: onAccept, onDecline: onDecline, onOpenLobby: { onOpenLobby(invite.matchId) })
            case .achievement(let achievement)?:
                SocialAchievementCard(achievement: achievement)
                    .frame(width: SocialChatMediaTile.maxWidth + 20)
            case .match(let match)?:
                SocialChatMatchCard(match: match)
            case .battle(let battle)?:
                SocialChatBattleCard(battle: battle, sent: item.status == .sent, busy: busy, onAction: onCard)
            case .battleResult(let battle)?:
                SocialChatBattleResultCard(battle: battle, busy: busy, onAction: onCard)
            case .checkout(let checkout)?:
                SocialChatCheckoutCard(checkout: checkout)
            case .statistics(let share)?:
                SocialChatStatsCard(share: share)
            case .event(let event)?:
                SocialChatEventRow(event: event)
            case .duel(let duel)?:
                SocialChatDuelCard(duel: duel, busy: busy, onAction: onCard)
            case .duelResult(let duel)?:
                SocialChatDuelCard(duel: duel, result: true, busy: busy, onAction: onCard)
            case .watch(let watch)?:
                SocialChatWatchCard(watch: watch, busy: busy, onAction: onCard)
            case .tournament(let share)?:
                SocialChatTournamentCard(share: share)
            case nil:
                Text(item.message.body ?? "")
                    .font(.body)
                    .foregroundStyle(.white)
            }
        }
    }

    /// Popis pro VoiceOver.
    static func accessibilityText(_ message: SocialMessage) -> String {
        let caption = message.caption.map { ", \($0)" } ?? ""
        switch message.attachment {
        case .photo?: return "Fotka" + caption
        case .video?: return "Video" + caption
        case .voice(let voice)?: return "Hlasová zpráva, \(SocialChatVoiceBubble.spoken(voice.durationMs))" + caption
        case .invite(let invite)?: return "Pozvánka do online zápasu, \(invite.summary), \(SocialChatInviteCard.statusText(invite.status))" + caption
        case .achievement(let achievement)?: return "Úspěch \(achievement.title)" + caption
        case .match(let match)?: return "Zápas \(match.title)" + caption
        case .battle(let battle)?: return "Dart Battle, \(battle.rules.summary), \(SocialBattleFormat.statusText(battle.status))" + caption
        case .battleResult?: return message.body ?? "Výsledek Dart Battle"
        case .checkout(let checkout)?: return "Checkout \(checkout.score)"
        case .statistics(let share)?: return "Statistiky \(share.player.displayName), \(share.period.title)"
        case .event(let event)?: return event.text
        case .duel(let duel)?: return "Daily Duel \(duel.challenge.title), \(SocialDuelStatusPill.text(duel))" + caption
        case .duelResult?: return message.body ?? "Výsledek Daily Duelu"
        case .watch(let watch)?: return "Sledujeme spolu: \(watch.homeName) proti \(watch.awayName)"
        case .tournament(let share)?: return "Turnaj \(share.title), \(share.whenText), \(share.placeText)" + caption
        case nil: return message.body ?? ""
        }
    }
}

/// Co otevřít přes celou obrazovku.
enum SocialChatMediaTarget: Identifiable {
    case photo(SocialMessageMedia)
    case video(SocialMessageMedia)
    case localPhoto(Data)
    case localVideo(URL)

    var id: String {
        switch self {
        case .photo(let media), .video(let media): media.url
        case .localPhoto(let data): "local-photo-\(data.hashValue)"
        case .localVideo(let url): url.absoluteString
        }
    }
}

/// Náhled fotky nebo videa v bublině: zachová poměr stran, video má ikonu přehrání a délku.
/// Obrázek se dekóduje jednou a rovnou na velikost bubliny; když se stáhnout nepovede,
/// ukáže se chyba s opakováním místo nekonečného kolečka.
struct SocialChatMediaTile: View {
    var local: Data?
    var media: SocialMessageMedia?
    var isVideo: Bool
    /// Průběh nahrávání (jen u odesílané zprávy).
    var progress: Double?

    static let maxWidth: CGFloat = 240
    @State private var image: UIImage?
    @State private var failed = false
    @State private var attempt = 0
    @Environment(\.displayScale) private var displayScale

    private var path: String? {
        guard let media, !media.url.isEmpty else { return nil }
        return isVideo ? media.thumbUrl : media.url
    }

    private var aspect: CGFloat {
        if let image, image.size.height > 0 { return image.size.width / image.size.height }
        return media?.aspect ?? 4.0 / 3.0
    }

    /// Klíč úlohy načítání: jiná adresa, jiná lokální data nebo nový pokus.
    private var loadKey: String {
        "\(path ?? "local-\(local?.count ?? 0)")#\(attempt)"
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        // Hodně vysoké fotky se ořežou na 3:4, ať bublina nezabere celou obrazovku.
        let ratio = max(aspect, 0.75)
        Color(white: 0.14)
            .frame(width: Self.maxWidth, height: Self.maxWidth / ratio)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else if failed {
                    Button {
                        attempt += 1
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 20, weight: .bold))
                            Text(isVideo ? "Náhled videa se nenačetl" : "Fotka se nenačetla")
                                .font(.caption.weight(.semibold))
                            Text("Klepni pro nové načtení")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                } else {
                    ProgressView().tint(.white)
                }
            }
            .overlay {
                if isVideo, image != nil || local != nil {
                    Image(systemName: "play.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(.black.opacity(0.45), in: Circle())
                        .allowsHitTesting(false)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if isVideo, let ms = media?.durationMs {
                    Text(Self.duration(ms))
                        .font(.caption2.weight(.bold).monospacedDigit())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(.black.opacity(0.55), in: Capsule())
                        .padding(8)
                }
            }
            .overlay(alignment: .bottom) {
                if let progress {
                    ProgressView(value: min(max(progress, 0), 1))
                        .tint(Theme.brand)
                        .padding(10)
                }
            }
            .clipShape(shape)
            .contentShape(.contextMenuPreview, shape)
            .contentShape(shape)
            .task(id: loadKey) { await load() }
            .accessibilityElement()
            .accessibilityLabel(failed ? (isVideo ? "Video, náhled se nenačetl" : "Fotku se nepodařilo načíst") : (isVideo ? "Video" : "Fotka"))
            .accessibilityAddTraits(.isButton)
    }

    private func load() async {
        failed = false
        let data: Data?
        if let local {
            data = local
        } else if let path {
            data = await SocialMediaCache.shared.messageImage(path: path)
        } else {
            return
        }
        guard !Task.isCancelled else { return }
        guard let data else {
            if image == nil { failed = true }
            return
        }
        let side = Self.maxWidth * displayScale * 1.5
        let decoded = await Task.detached(priority: .userInitiated) {
            guard let full = UIImage(data: data) else { return nil as UIImage? }
            return full.preparingThumbnail(of: Self.fit(full.size, side: side)) ?? full
        }.value
        guard !Task.isCancelled else { return }
        if let decoded { image = decoded } else if image == nil { failed = true }
    }

    /// Velikost náhledu: delší strana nejvýš `side` (menší obrázky se nezvětšují).
    nonisolated static func fit(_ size: CGSize?, side: CGFloat) -> CGSize {
        guard let size, size.width > 0, size.height > 0 else { return CGSize(width: side, height: side) }
        let scale = min(1, side / max(size.width, size.height))
        return CGSize(width: size.width * scale, height: size.height * scale)
    }

    static func duration(_ ms: Int) -> String {
        let seconds = max(0, ms / 1000)
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

// MARK: - Pozvánka

/// Karta pozvánky do online zápasu: pravidla a podle stavu Přijmout / Odmítnout, nebo vstup do lobby.
struct SocialChatInviteCard: View {
    let invite: SocialMessageInvite
    let mine: Bool
    let other: SocialAuthor
    /// Odesílaná pozvánka ještě nemá stav ze serveru.
    let sent: Bool
    var onAccept: () -> Void
    var onDecline: () -> Void
    var onOpenLobby: () -> Void

    @State private var busy = false

    static func statusText(_ status: SocialMessageInvite.Status) -> String {
        switch status {
        case .pending: "čeká na odpověď"
        case .accepted: "přijato"
        case .declined: "odmítnuto"
        case .expired: "lobby už neexistuje"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "target")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 40, height: 40)
                    .background(Theme.brand, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pozvánka do zápasu")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(mine ? "Online · zveš \(other.first.isEmpty ? other.displayName : other.first)" : "Online · od \(other.displayName)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            HStack(spacing: 6) {
                chip("\(invite.startingScore)", icon: "flag.fill")
                chip((OutRule(rawValue: invite.outRule) ?? .double).shortTitle, icon: "checkmark.seal.fill")
            }
            Text(invite.length)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.8))
            actions
        }
        .padding(14)
        .frame(width: SocialChatMediaTile.maxWidth + 20, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.2), Color(white: 0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.brand.opacity(0.35)))
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var actions: some View {
        if !sent {
            Label("Odesílám…", systemImage: "paperplane")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white.opacity(0.6))
        } else {
            switch invite.status {
            case .pending where !mine:
                HStack(spacing: 8) {
                    button("Přijmout", prominent: true) { run(onAccept) }
                    button("Odmítnout") { run(onDecline) }
                }
            case .pending:
                VStack(alignment: .leading, spacing: 8) {
                    status("Čeká na odpověď", icon: "hourglass")
                    button("Otevřít lobby", prominent: true, action: onOpenLobby)
                }
            case .accepted:
                VStack(alignment: .leading, spacing: 8) {
                    status("Přijato", icon: "checkmark.circle.fill", tint: Theme.brand)
                    button("Do lobby", prominent: true, action: onOpenLobby)
                }
            case .declined:
                status("Odmítnuto", icon: "xmark.circle.fill", tint: .red)
            case .expired:
                status("Lobby už neexistuje", icon: "clock.badge.xmark")
            }
        }
    }

    private func run(_ action: @escaping () -> Void) {
        guard !busy else { return }
        busy = true
        action()
        // Stav vrátí model; tlačítka jen krátce zablokujeme proti dvojitému klepnutí.
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            busy = false
        }
    }

    private func chip(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.white.opacity(0.08), in: Capsule())
    }

    private func status(_ text: String, icon: String, tint: Color = .white.opacity(0.6)) -> some View {
        Label(text, systemImage: icon)
            .font(.footnote.weight(.bold))
            .foregroundStyle(tint)
    }

    private func button(_ title: String, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(prominent ? .black : .white)
                .frame(maxWidth: .infinity, minHeight: 38)
                .background(prominent ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.1)), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(SocialTileStyle())
        .disabled(busy)
    }
}

// MARK: - Prohlížeč

/// Fotka nebo video zprávy přes celou obrazovku.
struct SocialChatMediaViewer: View {
    let target: SocialChatMediaTarget
    @State private var photo: Data?
    @State private var player: AVPlayer?
    @State private var failed = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            switch target {
            case .photo, .localPhoto:
                SocialPhotoViewer(data: photo)
                    .overlay {
                        if photo == nil {
                            if failed {
                                Text("Fotku se nepodařilo načíst.")
                                    .foregroundStyle(.white.opacity(0.7))
                            } else {
                                ProgressView().tint(.white)
                            }
                        }
                    }
            case .video, .localVideo:
                ZStack(alignment: .topTrailing) {
                    Color.black.ignoresSafeArea()
                    if let player {
                        VideoPlayer(player: player)
                            .ignoresSafeArea()
                            .onAppear { player.play() }
                    } else if failed {
                        Text("Video se nepodařilo načíst.")
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ProgressView().tint(.white)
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
        .task { await load() }
        .onDisappear { player?.pause() }
    }

    private func load() async {
        switch target {
        case .localPhoto(let data):
            photo = data
        case .photo(let media):
            photo = await SocialMediaCache.shared.messageImage(path: media.url)
            if photo == nil { failed = true }
        case .localVideo(let url):
            player = AVPlayer(url: url)
        case .video(let media):
            // Odeslané video je na disku; jinak se přehrává rovnou ze serveru po částech
            // (nečeká se na stažení celého souboru).
            if let file = SocialMediaCache.shared.cachedMessageVideo(path: media.url) {
                player = AVPlayer(url: file)
            } else if let api = SocialAPI(), let url = api.mediaURL(media.url) {
                let asset = AVURLAsset(url: url, options: ["AVURLAssetHTTPHeaderFieldsKey": api.mediaHeaders])
                player = AVPlayer(playerItem: AVPlayerItem(asset: asset))
            } else {
                failed = true
            }
        }
    }
}

// MARK: - Výběr přílohy

/// Rozepsaná příloha nad polem zprávy (před odesláním); pod ní se dá napsat popisek.
struct SocialChatDraftAttachment: View {
    let attachment: SocialOutgoingAttachment
    var onRemove: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            preview
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("Můžeš přidat popisek")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer(minLength: 0)
            Button("Odebrat přílohu", systemImage: "xmark.circle.fill", action: onRemove)
                .labelStyle(.iconOnly)
                .font(.title3)
                .foregroundStyle(.white.opacity(0.6))
                .frame(width: 44, height: 44)
        }
        .padding(.leading, 8)
        .frame(minHeight: 56)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var title: String {
        switch attachment {
        case .photo: "Fotka"
        case .video(_, let ms, _): "Video · \(SocialChatMediaTile.duration(ms))"
        case .voice(_, let ms, _): "Hlasová zpráva · \(SocialChatMediaTile.duration(ms))"
        case .invite: "Pozvánka do zápasu"
        case .achievement(let achievement): achievement.title
        case .match(let match): match.title
        case .battle(let draft): "Dart Battle · \(draft.rules.summary)"
        case .checkout(let score): "Checkout \(score)"
        case .statistics(let period): "Statistiky · \(period.title)"
        case .duel: "Daily Duel"
        case .watch(let match): "Sledujeme spolu · \(match.home.name) vs \(match.away.name)"
        case .tournament(let share): "Turnaj · \(share.title)"
        }
    }

    @ViewBuilder
    private var preview: some View {
        switch attachment {
        case .photo(let data), .video(_, _, let data):
            if let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Color(white: 0.2)
            }
        case .voice:
            icon("mic.fill")
        case .invite:
            icon("target")
        case .achievement:
            icon("trophy.fill")
        case .match:
            icon("chart.bar.fill")
        case .battle:
            icon("bolt.fill")
        case .checkout:
            icon("scope")
        case .statistics:
            icon("chart.bar.xaxis")
        case .duel:
            icon("target")
        case .watch:
            icon("tv.fill")
        case .tournament:
            icon("flag.2.crossed.fill")
        }
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 18, weight: .bold))
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.brand)
    }
}

/// Karta, kterou počítá server, než přijde odpověď.
struct SocialChatPendingCard: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 10) {
            ProgressView().tint(.white)
            Label(text, systemImage: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(14)
        .frame(width: SocialChatMediaTile.maxWidth + 20, alignment: .leading)
        .background(Color(white: 0.14), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// Které výběrové okno je otevřené.
enum SocialChatPicker: String, Identifiable {
    case invite, achievement, match
    /// Menu „+“ a Dartiqo karty.
    case compose, battle, checkout, statistics, duel
    /// Watch Together: výběr zápasu ke sdílení.
    case watch
    var id: String { rawValue }
}

/// Výběr úspěchu do zprávy.
struct SocialChatAchievementSheet: View {
    var onPick: (SocialAchievement) -> Void
    var onClose: () -> Void

    var body: some View {
        SocialComposerPickerSheet(title: "Sdílet úspěch", onClose: onClose, detents: [.large]) {
            SocialAchievementPicker(selected: nil, onPick: onPick)
        }
    }
}

/// Výběr dohraného zápasu do zprávy.
struct SocialChatMatchSheet: View {
    var onPick: (SocialMatchCard) -> Void
    var onClose: () -> Void
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let matches = SocialMatchForm.finishedMatches(store.matches)
        SocialComposerPickerSheet(title: "Sdílet zápas", onClose: onClose, detents: [.large]) {
            if matches.isEmpty {
                SocialComposerEmptyHint(text: "Zatím nemáš dohraný zápas. Po zápase ho tu najdeš.")
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(matches) { match in
                        Button {
                            onPick(SocialMatchCard(match: match))
                        } label: {
                            SocialMatchForm.matchRow(match, selected: false)
                        }
                        .buttonStyle(SocialTileStyle())
                    }
                }
            }
        }
    }
}

/// Pravidla pozvánky do online zápasu (X01). Po odeslání se odesílatel přesune do lobby.
struct SocialChatInviteSheet: View {
    let other: SocialAuthor
    /// Odešle pozvánku; vrátí chybu, nebo `nil` po úspěchu.
    var onSend: (OnlineLobbySettings) async -> String?
    var onClose: () -> Void

    @State private var startingScore = 501
    @State private var outRule = OutRule.double
    @State private var format = MatchFormat.firstTo
    @State private var legsToWin = 2
    @State private var setsToWin = 1
    @State private var sending = false
    @State private var error: String?

    private static let scores = [301, 501, 701]

    private var settings: OnlineLobbySettings {
        var s = OnlineLobbySettings()
        s.isPublic = false
        s.mode = .x01
        s.startingScore = startingScore
        s.outRule = outRule
        s.format = format
        s.legsToWin = legsToWin
        s.setsToWin = setsToWin
        return s
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Start", selection: $startingScore) {
                        ForEach(Self.scores, id: \.self) { Text("\($0)").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Zavření", selection: $outRule) {
                        ForEach(OutRule.allCases) { Text($0.title).tag($0) }
                    }
                } header: {
                    Text("Hra")
                } footer: {
                    Text(outRule.detail)
                }
                Section("Délka") {
                    Picker("Formát", selection: $format) {
                        ForEach(MatchFormat.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Stepper("Legy k výhře: \(legsToWin)", value: $legsToWin, in: 1...11)
                    Stepper(setsToWin > 1 ? "Sety k výhře: \(setsToWin)" : "Bez setů", value: $setsToWin, in: 1...7)
                }
                Section {
                    Button {
                        guard !sending else { return }
                        sending = true
                        error = nil
                        Task {
                            let failure = await onSend(settings)
                            sending = false
                            if let failure { error = failure } else { onClose() }
                        }
                    } label: {
                        HStack {
                            Spacer()
                            if sending {
                                ProgressView().tint(.black)
                            } else {
                                Label("Poslat pozvánku", systemImage: "paperplane.fill")
                                    .font(.headline)
                            }
                            Spacer()
                        }
                        .foregroundStyle(.black)
                        .frame(minHeight: 44)
                    }
                    .listRowBackground(Theme.brand)
                    .disabled(sending)
                } header: {
                    if let error {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.red)
                            .textCase(nil)
                    }
                } footer: {
                    Text("Založí se soukromé online lobby a \(other.displayName) dostane pozvánku do zprávy. Pozvat jde jen přátele. Když už máš otevřené lobby, pozvánka půjde do něj.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(white: 0.06))
            .navigationTitle("Pozvat na zápas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark", action: onClose)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(white: 0.06))
    }
}

/// Online obrazovka (lobby) otevřená z chatu přes celou obrazovku.
struct SocialChatOnlineCover: ViewModifier {
    @Binding var start: OnlineStart?
    @EnvironmentObject private var store: AppStore

    func body(content: Content) -> some View {
        content.steadyCover(item: $start) { start in
            OnlineHomeView(start: start)
                .environmentObject(store)
        }
    }
}

// MARK: - Problém s fotkou nebo videem

/// Proč fotku nebo video nejde poslat: co se stalo, proč a co s tím. Ukáže se jako karta nad polem.
struct SocialChatMediaNotice: Error, Equatable {
    var icon: String
    var title: String
    var detail: String

    /// Nejdelší video jako text („1:00“).
    static var maxLength: String {
        SocialChatMediaTile.duration(Int(SocialMediaPrep.maxVideoSeconds * 1000))
    }

    /// Největší video v MB.
    static var maxMegabytes: Int { SocialMediaPrep.maxVideoBytes / (1024 * 1024) }

    static func tooLong(seconds: Double) -> Self {
        let length = seconds.isFinite && seconds > 0 ? SocialChatMediaTile.duration(Int(seconds * 1000)) : nil
        return Self(icon: "timer",
                    title: "Video je moc dlouhé",
                    detail: (length.map { "Má \($0), poslat jde nejvýš \(maxLength). " } ?? "Poslat jde video dlouhé nejvýš \(maxLength). ")
                        + "Zkrať ho ve Fotkách (Upravit) a vyber znovu.")
    }

    static var tooBig: Self {
        Self(icon: "externaldrive.badge.exclamationmark",
             title: "Video je moc velké",
             detail: "Ani po zmenšení se nevešlo do \(maxMegabytes) MB. Zkus kratší video, nebo ho ve Fotkách zkrať.")
    }

    static func unreadable(video: Bool) -> Self {
        Self(icon: "exclamationmark.triangle",
             title: video ? "Video se nepodařilo načíst" : "Fotku se nepodařilo načíst",
             detail: video
                ? "Je možná jen v iCloudu a nestáhlo se, nebo má nepodporovaný formát. Zkus jiné video."
                : "Je možná jen v iCloudu a nestáhla se, nebo má nepodporovaný formát. Zkus jinou fotku.")
    }

    static var conversionFailed: Self {
        Self(icon: "exclamationmark.triangle",
             title: "Video se nepodařilo připravit",
             detail: "Převod pro odeslání se nepovedl. Zkus to znovu, nebo vyber jiné video.")
    }
}

/// Karta nad polem: ikona, nadpis, vysvětlení, „Vybrat jiné“ a zavření.
struct SocialChatNoticeCard: View {
    let notice: SocialChatMediaNotice
    var onPickAnother: () -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: notice.icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.red)
                    .frame(width: 34, height: 34)
                    .background(.red.opacity(0.16), in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(notice.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                    Text(notice.detail)
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.7))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Button("Zavřít", systemImage: "xmark", action: onClose)
                    .labelStyle(.iconOnly)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
                    .padding(.top, -8)
                    .padding(.trailing, -8)
            }
            Button(action: onPickAnother) {
                Label("Vybrat jiné", systemImage: "photo.on.rectangle")
                    .font(.footnote.weight(.bold))
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.glass)
        }
        .padding(12)
        .glassEffect(.regular.tint(.red.opacity(0.12)), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

/// Karta nad polem, dokud se fotka nebo video připravuje k odeslání; jde zrušit.
/// U videa po chvíli dovysvětlí, že převod delšího videa trvá.
struct SocialChatPreparingCard: View {
    let isVideo: Bool
    var onCancel: () -> Void
    @State private var started = Date.now

    var body: some View {
        HStack(spacing: 12) {
            ProgressView()
                .tint(.white)
                .frame(width: 44, height: 44)
                .background(Color(white: 0.2), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(isVideo ? "Připravuji video" : "Připravuji fotku")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                TimelineView(.periodic(from: started, by: 1)) { context in
                    let elapsed = Int(context.date.timeIntervalSince(started))
                    Text(Self.hint(isVideo: isVideo, elapsed: elapsed))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
            }
            Spacer(minLength: 0)
            Button("Zrušit", action: onCancel)
                .font(.footnote.weight(.bold))
                .foregroundStyle(.white.opacity(0.75))
                .frame(minWidth: 44, minHeight: 44)
                .padding(.trailing, 6)
        }
        .padding(.leading, 6)
        .frame(minHeight: 56)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    static func hint(isVideo: Bool, elapsed: Int) -> String {
        guard isVideo else { return "Zmenšuji pro odeslání…" }
        if elapsed < 4 { return "Upravuji pro odeslání…" }
        return "Delší video se převádí i minutu · \(elapsed) s"
    }
}

/// Načte fotku nebo video z galerie a připraví je k odeslání. Délku videa ověří hned,
/// takže moc dlouhé video se odmítne bez čekání na převod.
enum SocialChatMediaLoader {
    static func load(_ item: PhotosPickerItem, isVideo: Bool) async -> Result<SocialOutgoingAttachment, SocialChatMediaNotice> {
        if isVideo {
            guard let movie = try? await item.loadTransferable(type: SocialPickedMovie.self) else {
                return .failure(.unreadable(video: true))
            }
            let seconds = (try? await AVURLAsset(url: movie.url).load(.duration).seconds) ?? 0
            if seconds.isFinite, seconds > SocialMediaPrep.maxVideoSeconds + 0.5 {
                try? FileManager.default.removeItem(at: movie.url)
                return .failure(.tooLong(seconds: seconds))
            }
            do {
                if case let .video(url, durationMs, poster) = try await SocialMediaPrep.video(movie.url) {
                    return .success(.video(url, durationMs: durationMs, poster: poster))
                }
                return .failure(.conversionFailed)
            } catch {
                switch error as SocialMediaPrep.Failure? {
                case .tooLong?: return .failure(.tooLong(seconds: seconds))
                case .tooBig?: return .failure(.tooBig)
                default: return .failure(.conversionFailed)
                }
            }
        }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let jpeg = await SocialMediaPrep.photo(data) else {
            return .failure(.unreadable(video: false))
        }
        return .success(.photo(jpeg))
    }

    /// Výsledek, který už nikdo nechce (zrušeno): dočasný soubor videa se smaže.
    static func discard(_ attachment: SocialOutgoingAttachment) {
        if case .video(let url, _, _) = attachment { try? FileManager.default.removeItem(at: url) }
        if case .voice(let url, _, _) = attachment { try? FileManager.default.removeItem(at: url) }
    }
}


/// Tournament Message Card ve zprávě; klepnutí otevře detail turnaje.
struct SocialChatTournamentCard: View {
    let share: SocialTournamentShare
    /// Ve feedu přes celou šířku, ve zprávě jako bublina.
    var fullWidth = false
    @State private var open = false

    var body: some View {
        Button { open = true } label: {
            TournamentShareCard(share: share, compact: !fullWidth)
                .frame(width: fullWidth ? nil : SocialChatMediaTile.maxWidth + 20)
        }
        .buttonStyle(.plain)
        .disabled(share.isUnavailable)
        .steadySheet(isPresented: $open) {
            NavigationStack {
                TournamentLinkView(id: share.id)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { open = false } } }
            }
        }
    }
}
