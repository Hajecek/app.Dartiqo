import SwiftUI
import UIKit
import Combine

struct OnlineRoomView: View {
    @ObservedObject var session: OnlineSession
    @EnvironmentObject private var store: AppStore
    var matchID: String
    var onLeave: () -> Void
    /// Zrušení lobby nebo zápasu zavře online a vrátí na Domů.
    var onCancel: () -> Void
    var onEdit: () -> Void
    @State private var copied = false
    @State private var confirmLeave = false
    /// Jakmile zápas jednou běžel, opuštění ukáže vzdání, ne zrušené lobby.
    @State private var sawLive = false

    private var match: OnlineMatch? { session.match?.id == matchID ? session.match : nil }

    var body: some View {
        Group {
            if let match {
                switch match.status {
                case "live", "finished":
                    OnlineLiveMatch(session: session, match: match, onLeave: onLeave, onCancel: onCancel)
                case "abandoned":
                    closed(match, forfeited: sawLive)
                        .task {
                            if sawLive {
                                await DartiqoAccount.shared.refreshMatchCompletion(into: store)
                            }
                        }
                default:
                    lobby(match)
                }
            } else {
                ProgressView("Načítám lobby…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            if lobbyChrome {
                Color.black.ignoresSafeArea()
            }
        }
        .preferredColorScheme(.dark)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(lobbyChrome ? .hidden : .automatic, for: .navigationBar)
        .navigationTitle(lobbyChrome ? "" : title)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: match?.status) { _, status in
            if status == "live" || status == "finished" { sawLive = true }
        }
        .onAppear {
            if match?.isLive == true || match?.status == "finished" { sawLive = true }
        }
        .toolbar {
            if let match, match.status == "lobby" {
                ToolbarItemGroup(placement: .primaryAction) {
                    Menu {
                        if match.isHost {
                            Button("Upravit lobby", systemImage: "slider.horizontal.3") { onEdit() }
                            Button("Smazat lobby", systemImage: "trash", role: .destructive) { confirmLeave = true }
                        } else {
                            Button("Odejít z lobby", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) { confirmLeave = true }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel("Možnosti lobby")
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let match, match.status == "lobby" {
                lobbyBar(match)
            }
        }
        .task(id: matchID) {
            await session.open(matchID)
            while !Task.isCancelled {
                let status = session.match?.status
                if status == "finished" || status == "abandoned" { return }
                try? await Task.sleep(for: .milliseconds(status == "live" ? 1200 : 2000))
                if Task.isCancelled { return }
                await session.pull(matchID)
            }
        }
        .overlay(alignment: .top) {
            if let toast = session.toast, lobbyChrome {
                OnlineToastView(toast: toast)
                    .padding(.top, 8)
                    .padding(.horizontal, 20)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .id(toast.serial)
                    .task {
                        UIAccessibility.post(notification: .announcement, argument: toast.text)
                        try? await Task.sleep(for: .seconds(2))
                        withAnimation(.smooth) { session.clearToast(toast) }
                    }
            }
        }
        .animation(.smooth(duration: 0.3), value: session.toast)
        .sensoryFeedback(.success, trigger: session.toast?.serial) { _, now in now != nil }
        .confirmationDialog(leaveTitle, isPresented: $confirmLeave, titleVisibility: .visible) {
            Button(leaveAction, role: .destructive) {
                Task {
                    if await session.abandon() { onCancel() }
                }
            }
            Button("Zůstat", role: .cancel) {}
        }
    }

    /// Lobby, načítání a zrušená místnost sedí na černém plátně s nadpisem v obsahu. Rozehraný zápas má vlastní tabuli.
    private var lobbyChrome: Bool {
        guard let match else { return true }
        switch match.status {
        case "live", "finished": return false
        default: return true
        }
    }

    private var title: String {
        guard let match else { return "Lobby" }
        if match.isLive { return "Zápas" }
        return match.isHost ? "Tvoje lobby" : "Lobby"
    }

    private var leaveTitle: String {
        guard let match else { return "Opustit?" }
        if match.isLive { return "Opustit zápas?" }
        return match.isHost ? "Smazat lobby?" : "Odejít z lobby?"
    }

    private var leaveAction: String {
        guard let match else { return "Opustit" }
        if match.isLive { return "Opustit zápas" }
        return match.isHost ? "Smazat lobby" : "Opustit lobby"
    }

    // MARK: Lobby

    private func lobby(_ match: OnlineMatch) -> some View {
        let waiting = match.players.count < 2
        return ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 18) {
                    OnlineHeader(
                        eyebrow: match.isPublic ? "Veřejné lobby" : "Uzavřené lobby",
                        title: match.isHost ? "Tvoje lobby" : "Lobby",
                        subtitle: match.playRules.gameMode.shortTitle
                    )
                    rulesStrip(match.playRules)
                }
                VStack(alignment: .leading, spacing: 12) {
                    OnlineSectionHeader(title: "Hráči", value: "\(match.players.count)/2")
                    overview(match)
                }
                if let notice = session.notice, !notice.isEmpty {
                    OnlineNotice(text: notice)
                }
                // Pozvání má smysl jen s volným místem. Plné lobby ukáže jen hráče a start.
                if waiting {
                    if let code = match.code {
                        VStack(alignment: .leading, spacing: 12) {
                            OnlineSectionHeader(title: "Kód lobby", value: copied ? "Zkopírováno" : nil)
                            codeCard(match, code: code)
                        }
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        OnlineSectionHeader(title: "Pozvat kamaráda")
                        invites(match)
                    }
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 20)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
            .animation(.smooth(duration: 0.3), value: waiting)
        }
        .scrollIndicators(.hidden)
    }

    /// Pravidla v jednom pruhu hodnot, jako souhrn průměru a výher na Domů.
    private func rulesStrip(_ rules: OnlineRules) -> some View {
        let chips = rules.overviewChips
        return HStack(spacing: 0) {
            ForEach(Array(chips.enumerated()), id: \.element.id) { index, chip in
                if index > 0 {
                    Rectangle()
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 1, height: 36)
                }
                // Dlouhá hodnota (sety · legy) jde po částech pod sebe, ať se nic neusekne.
                let parts = chip.value.components(separatedBy: " · ")
                VStack(spacing: 4) {
                    if parts.count > 1 {
                        VStack(spacing: 1) {
                            ForEach(parts, id: \.self) { part in
                                Text(part)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                        }
                    } else {
                        Text(chip.value)
                            .font(.system(size: 19, weight: .heavy).width(.expanded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                    }
                    Text(chip.title.uppercased())
                        .font(.system(size: 11, weight: .semibold))
                        .kerning(1)
                        .foregroundStyle(.white.opacity(0.42))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 6)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(chip.title): \(chip.value)")
            }
        }
        .padding(.vertical, 16)
        .modifier(LobbyPanel())
    }

    /// Kdo proti komu hraje, kdo je připravený a co se čeká. Stav je přímo pod hráči.
    private func overview(_ match: OnlineMatch) -> some View {
        let colors = match.playRules.gameMode.tileColors
        let status = lobbyState(match)
        return VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                seat(match, slot: 0)
                Text("VS")
                    .font(.system(size: 18, weight: .black).width(.expanded))
                    .foregroundStyle(Theme.brand)
                    .frame(width: 44)
                    .padding(.top, 34)
                    .accessibilityHidden(true)
                seat(match, slot: 1)
            }
            .padding(.horizontal, 12)
            .padding(.top, 22)
            .padding(.bottom, 18)

            OnlineRowDivider()
            HStack(spacing: 10) {
                Image(systemName: status.symbol)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(status.color)
                    .frame(width: 22)
                    .contentTransition(.symbolEffect(.replace))
                Text(status.text)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(status.color.opacity(0.08))
            .accessibilityElement(children: .combine)
            .animation(.smooth(duration: 0.3), value: status.text)
        }
        .frame(maxWidth: .infinity)
        .background {
            ZStack(alignment: .topTrailing) {
                Color(white: 0.085)
                RadialGradient(colors: [(colors.first ?? Theme.brand).opacity(0.18), .clear], center: .topLeading, startRadius: 0, endRadius: 260)
                Image(systemName: match.playRules.gameMode.symbol)
                    .font(.system(size: 120, weight: .bold))
                    .foregroundStyle((colors.first ?? .white).opacity(0.06))
                    .offset(x: 30, y: -24)
                    .accessibilityHidden(true)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Color.white.opacity(0.06), lineWidth: 1))
    }

    private func codeCard(_ match: OnlineMatch, code: String) -> some View {
        VStack(spacing: 14) {
            Button(action: copy(code)) {
                HStack(spacing: 6) {
                    ForEach(Array(code.enumerated()), id: \.offset) { index, character in
                        if index == 3 {
                            Capsule()
                                .fill(Color.white.opacity(0.2))
                                .frame(width: 8, height: 3)
                        }
                        Text(String(character))
                            .font(.system(size: 28, weight: .black).width(.expanded))
                            .foregroundStyle(Theme.brand)
                            .frame(maxWidth: .infinity, minHeight: 60)
                            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(copied ? Theme.brand.opacity(0.7) : Color.white.opacity(0.06), lineWidth: 1)
                            )
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(OnlinePressScale())
            .accessibilityLabel("Kód lobby \(code.map(String.init).joined(separator: " "))")
            .accessibilityHint("Zkopíruje kód")

            HStack(spacing: 10) {
                Button(action: copy(code)) {
                    Label(copied ? "Zkopírováno" : "Kopírovat", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(copied ? Theme.positive : .white)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(Color.white.opacity(0.08), in: Capsule())
                }
                .buttonStyle(OnlinePressScale())

                ShareLink(item: shareText(match, code: code)) {
                    Label("Sdílet", systemImage: "square.and.arrow.up")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(Theme.brand, in: Capsule())
                }
                .buttonStyle(OnlinePressScale())
            }
        }
        .padding(16)
        .modifier(LobbyPanel(highlight: copied))
        .sensoryFeedback(.success, trigger: copied) { _, now in now }
        .task(id: copied) {
            guard copied else { return }
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.smooth) { copied = false }
        }
    }

    private func copy(_ code: String) -> () -> Void {
        {
            UIPasteboard.general.string = code
            withAnimation(.smooth) { copied = true }
        }
    }

    private func shareText(_ match: OnlineMatch, code: String) -> String {
        "Zahraj si se mnou šipky v Dartiqo. \(match.playRules.summary). Kód lobby: \(code)"
    }

    @ViewBuilder
    private func seat(_ match: OnlineMatch, slot: Int) -> some View {
        if let player = match.players.first(where: { $0.slot == slot }) {
            VStack(spacing: 6) {
                Avatar(name: player.name, size: 76, photo: photo(of: player))
                    .padding(4)
                    .overlay(
                        Circle().strokeBorder(player.ready ? Theme.positive : Color.white.opacity(0.16), lineWidth: 3)
                    )
                    .overlay(alignment: .bottomTrailing) {
                        if player.ready {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title2)
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.black, Theme.positive)
                                .background(Circle().fill(Color(white: 0.085)).padding(-2))
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .animation(.smooth(duration: 0.3), value: player.ready)
                    .padding(.bottom, 6)
                Text(player.you ? "Ty" : player.name)
                    .font(.system(size: 17, weight: .heavy).width(.expanded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text((player.slot == 0 ? "Hostitel" : "Soupeř").uppercased())
                    .font(.system(size: 10, weight: .heavy))
                    .kerning(0.8)
                    .foregroundStyle(.white.opacity(0.42))
                completionBadge(player)
                    .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
            .accessibilityValue(player.ready ? "Připraven" : "Nepřipraven")
        } else {
            VStack(spacing: 6) {
                Image(systemName: "person.badge.plus")
                    .font(.title)
                    .foregroundStyle(Theme.brand)
                    .frame(width: 76, height: 76)
                    .padding(4)
                    .background(Theme.brand.opacity(0.08), in: Circle())
                    .overlay(
                        Circle().strokeBorder(Theme.brand.opacity(0.7), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                    )
                    .padding(.bottom, 6)
                Text("Volné místo")
                    .font(.system(size: 17, weight: .heavy).width(.expanded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("Pozvi soupeře níž")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
        }
    }

    /// Procento dokončených online zápasů velkým číslem pod hráčem. Bez rozhodnuté hry zůstane pomlčka.
    private func completionBadge(_ player: OnlinePlayer) -> some View {
        // Server posílá bilanci jen z online zápasů. Lokální bilance by sem míchala i hry doma.
        let percent = player.matchCompletion?.percent
        return VStack(spacing: 0) {
            Text(percent.map { "\(Int($0.rounded())) %" } ?? "—")
                .font(.system(size: 22, weight: .black).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(OnlineCompletion.color(percent))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("DOKONČENO")
                .font(.system(size: 10, weight: .heavy))
                .kerning(0.8)
                .foregroundStyle(.white.opacity(0.42))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(percent.map { "Dokončeno \(Int($0.rounded())) procent online zápasů" } ?? "Dokončené zápasy zatím nejsou")
    }

    private func photo(of player: OnlinePlayer) -> Data? {
        if player.you, let mine = store.profile?.photoJPEG { return mine }
        return session.photo(player.photo)
    }

    /// Připravenost a spuštění drží spodní lišta, stejně jako „Další“ v průvodci zápasem.
    private func lobbyBar(_ match: OnlineMatch) -> some View {
        let ready = match.you?.ready == true
        let canStart = match.players.count == 2 && match.players.allSatisfy(\.ready)
        return VStack(spacing: 8) {
            GlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    if match.isHost {
                        Button {
                            Task { await session.setReady(!ready) }
                        } label: {
                            Image(systemName: ready ? "checkmark" : "hand.raised.fill")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(ready ? Theme.positive : .primary)
                                .contentTransition(.symbolEffect(.replace))
                                .frame(width: 56, height: 56)
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .glassEffect(ready ? .regular.tint(Theme.positive.opacity(0.25)).interactive() : .regular.interactive(), in: Circle())
                        .disabled(session.busy)
                        .accessibilityLabel("Připravenost")
                        .accessibilityValue(ready ? "Připraven" : "Nepřipraven")
                        .accessibilityHint(ready ? "Zruší připravenost" : "Dá soupeři vědět, že můžeš hrát")

                        Button {
                            Task { await session.start() }
                        } label: {
                            HStack(spacing: 8) {
                                Text("Spustit zápas").font(.headline)
                                Image(systemName: "play.fill").font(.subheadline.weight(.bold))
                            }
                            .foregroundStyle(canStart ? Color.black : Color.secondary)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .glassEffect(canStart ? .regular.tint(Theme.brand).interactive() : .regular, in: Capsule())
                        .disabled(session.busy || !canStart)
                    } else {
                        Button {
                            confirmLeave = true
                        } label: {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.red)
                                .frame(width: 56, height: 56)
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: Circle())
                        .disabled(session.busy)
                        .accessibilityLabel("Opustit lobby")

                        Button {
                            Task { await session.setReady(!ready) }
                        } label: {
                            HStack(spacing: 8) {
                                Text(ready ? "Připraven" : "Jsem připraven")
                                    .font(.headline)
                                    .contentTransition(.opacity)
                                Image(systemName: ready ? "checkmark" : "hand.raised.fill")
                                    .font(.subheadline.weight(.bold))
                                    .contentTransition(.symbolEffect(.replace))
                            }
                            .foregroundStyle(ready ? Theme.positive : Color.black)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .glassEffect(ready ? .regular.tint(Theme.positive.opacity(0.25)).interactive() : .regular.tint(Theme.brand).interactive(), in: Capsule())
                        .disabled(session.busy)
                        .accessibilityValue(ready ? "Připraven" : "Nepřipraven")
                        .accessibilityHint(ready ? "Zruší připravenost" : "Dá hostiteli vědět, že můžeš hrát")
                    }
                }
            }
            .animation(.smooth(duration: 0.3), value: ready)
            .animation(.smooth(duration: 0.3), value: canStart)
            .sensoryFeedback(.success, trigger: ready) { _, now in now }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private func invites(_ match: OnlineMatch) -> some View {
        let people = invitees(in: match)
        return VStack(alignment: .leading, spacing: 0) {
            if session.friends.isEmpty {
                inviteEmpty(title: "Zatím nemáš kamarády", text: "Přidáš je v profilu a pak je sem pozveš.")
            } else if people.isEmpty {
                inviteEmpty(title: "Všichni už tu jsou", text: "Kamarádi, které můžeš pozvat, už v lobby sedí.")
            } else {
                ForEach(Array(people.enumerated()), id: \.element.id) { index, friend in
                    if index > 0 { OnlineRowDivider(leading: 70) }
                    friendInviteRow(friend, full: false)
                }
            }
        }
        .modifier(LobbyPanel())
    }

    private func inviteEmpty(title: String, text: String) -> some View {
        HStack(spacing: 14) {
            OnlineTileIcon(symbol: "person.2", filled: false, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Text(text)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
    }

    private func friendInviteRow(_ friend: FriendLink, full: Bool) -> some View {
        let invited = friend.user.publicId.map(pending) ?? false
        return HStack(spacing: 12) {
            Avatar(name: friendName(friend.user), size: 44, photo: session.photo(friend.user.photo))
            VStack(alignment: .leading, spacing: 2) {
                Text(friendName(friend.user))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("@\(friend.user.username)")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if invited {
                Label("Pozváno", systemImage: "checkmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.positive)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Theme.positive.opacity(0.14), in: Capsule())
                    .labelStyle(.titleAndIcon)
            } else {
                OnlineCapsuleButton(title: "Pozvat") {
                    Task { await session.invite(friend.user.id) }
                }
                .disabled(session.busy || full)
                .opacity(session.busy || full ? 0.4 : 1)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func invitees(in match: OnlineMatch) -> [FriendLink] {
        let seated = Set(match.players.map(\.id))
        return session.friends.filter { friend in
            guard let publicId = friend.user.publicId else { return true }
            return !seated.contains(publicId)
        }
    }

    private func pending(_ publicId: String) -> Bool {
        session.lobbyInvites.contains { $0.publicId == publicId && $0.status == "pending" }
    }

    private struct LobbyState {
        var text: String
        var symbol: String
        var color: Color
    }

    /// Jedna věta o tom, na co se čeká a kdo je na tahu.
    private func lobbyState(_ match: OnlineMatch) -> LobbyState {
        if match.players.count < 2 {
            return LobbyState(text: "Čeká se na soupeře. Pošli mu kód, nebo pozvi kamaráda.", symbol: "hourglass", color: .white.opacity(0.6))
        }
        let mine = match.you?.ready == true
        let theirs = match.players.first(where: { !$0.you })?.ready == true
        switch (mine, theirs) {
        case (true, true):
            return LobbyState(
                text: match.isHost ? "Oba jste připravení. Spusť zápas." : "Oba jste připravení. Hostitel spustí zápas.",
                symbol: "checkmark.circle.fill", color: Theme.positive
            )
        case (true, false):
            return LobbyState(text: "Jsi připravený. Čeká se na soupeře.", symbol: "hourglass", color: .white.opacity(0.6))
        case (false, true):
            return LobbyState(text: "Soupeř je připravený. Teď ty.", symbol: "hand.raised.fill", color: Theme.brand)
        case (false, false):
            return LobbyState(text: "Až budete oba připravení, hostitel zápas spustí.", symbol: "hand.raised.fill", color: Theme.brand)
        }
    }

    private func closed(_ match: OnlineMatch, forfeited: Bool) -> some View {
        let opponent = match.players.first(where: { !$0.you })
        let name = opponent?.name ?? "Soupeř"
        return ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                OnlineHeader(
                    eyebrow: forfeited ? "Vzdání" : "Lobby",
                    title: forfeited ? "Soupeř vzdal" : "Lobby už není",
                    subtitle: forfeited
                        ? "\(name) odešel z online zápasu. Zápas skončil vzdáním."
                        : "Hostitel lobby zrušil, nebo už vypršelo."
                )
                HStack(spacing: 14) {
                    OnlineTileIcon(symbol: forfeited ? "flag.fill" : "person.2.slash", filled: forfeited)
                    Text(forfeited ? "Vrať se do lobby a zahraj si další zápas." : "Najdi jiné lobby, nebo založ vlastní zápas.")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.7))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(16)
                .modifier(LobbyPanel())
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 20)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            GlassEffectContainer {
                Button { onLeave() } label: {
                    HStack(spacing: 8) {
                        Text("Zpět do lobby").font(.headline)
                        Image(systemName: "arrow.right").font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(Color.black)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.tint(Theme.brand).interactive(), in: Capsule())
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 6)
        }
    }

    private func friendName(_ user: DirectoryPerson) -> String {
        let name = user.fullName
        return name.isEmpty ? user.username : name
    }
}

/// Online zápas na stejné tabuli jako lokální hra.
private struct OnlineLiveMatch: View {
    @ObservedObject var session: OnlineSession
    @EnvironmentObject private var store: AppStore
    var match: OnlineMatch
    var onLeave: () -> Void
    var onCancel: () -> Void
    @State private var link: OnlineMatchLink?

    var body: some View {
        Group {
            if let link, link.game != nil {
                MatchView(online: link, onOnlineExit: onLeave, onOnlineCancel: onCancel)
            } else if link != nil {
                ContentUnavailableView(
                    "Zápas nejde zobrazit",
                    systemImage: "exclamationmark.triangle",
                    description: Text("Stav ze serveru se nepodařilo přehrát. Zkus se vrátit do lobby a otevřít ho znovu.")
                )
            } else {
                ProgressView("Načítám zápas…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            guard link == nil else { return }
            link = OnlineMatchLink(session: session, match: match, profileID: store.profile?.id)
        }
    }
}

