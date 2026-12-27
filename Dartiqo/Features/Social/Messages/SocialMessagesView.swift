import SwiftUI

/// Cíl navigace do chatu: hráč a případně existující konverzace.
struct SocialChatTarget: Hashable, Identifiable {
    var other: SocialAuthor
    var conversationId: String?
    /// Skupinová konverzace (jinak chat 1:1).
    var group: SocialGroupInfo? = nil
    var id: String { conversationId ?? other.publicId }
}

/// Záložka Zprávy: přepínač Konverzace / Žádosti, seznam, prázdný stav a nová zpráva.
struct SocialMessagesView: View {
    enum Box: Hashable { case inbox, requests }

    /// Kořen záložky na iPadu: seznam a chat vedle sebe, navigaci nese kontejner.
    var columns = false
    var model: SocialMessagesModel = .shared
    /// Jen pro náhledy: chová se jako přihlášený i bez účtu.
    var assumeSignedIn = false
    /// Jen pro náhledy: chat s ukázkovými zprávami bez sítě.
    var previewChat: ((SocialChatTarget) -> SocialChatModel)?
    @ObservedObject private var account = DartiqoAccount.shared
    @State private var box: Box = .inbox
    @State private var chat: SocialChatTarget?
    @State private var composing = false
    @State private var creatingGroup = false
    @State private var refreshingTitle = false
    @State private var opening = false
    /// Seznam je opravdu vidět (ne zakrytý chatem).
    @State private var onScreen = false
    @Environment(\.scenePhase) private var scenePhase
    @Namespace private var boxSlider

    /// Jak často se seznam na obrazovce obnovuje (jako feed).
    private static let liveInterval: Duration = .seconds(5)

    private var items: [SocialConversation] { box == .inbox ? model.inbox : model.requests }
    private var signedIn: Bool { assumeSignedIn || account.user != nil }

    var body: some View {
        ListDetail(item: $chat, columns: columns) {
            list
        } detail: { target in
            // Jiný cíl (push) = nový chat s vlastním modelem, ne přepsaný starý.
            if let previewChat {
                SocialChatView(model: previewChat(target))
            } else {
                SocialChatView(other: target.other, conversationId: target.conversationId, group: target.group)
            }
        } empty: {
            DetailPlaceholder(symbol: "bubble.left.and.bubble.right", title: signedIn ? "Vyber konverzaci ze seznamu" : "")
                .background { SocialProfileBackground().ignoresSafeArea() }
        }
        // Nová zpráva i skupina patří celé záložce, ne sloupci: otevřou se a drží nezávisle na něm.
        .sheet(isPresented: $composing) {
            SocialNewMessageView { author in
                composing = false
                let existing = (model.inbox + model.requests).first { !$0.isGroup && $0.other.publicId == author.publicId }
                chat = SocialChatTarget(other: author, conversationId: existing?.id)
            }
        }
        .sheet(isPresented: $creatingGroup) {
            SocialFriendPickerSheet(title: "Nová skupina", confirm: "Založit", askTitle: true, onDone: { _ in nil },
                                    onDoneWithTitle: { title, members in await createGroup(title, members) })
        }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                if !signedIn {
                    notice(icon: "person.crop.circle.badge.exclamationmark", title: "Přihlas se",
                           text: "Zprávy jsou svázané s účtem Dartiqo. Přihlásit se můžeš v profilu.")
                } else {
                    messagesHeader
                        .padding(.bottom, 6)
                    if !model.loaded {
                        ProgressView().tint(.white).padding(.top, 60)
                    } else if let error = model.error, items.isEmpty {
                        notice(icon: "wifi.exclamationmark", title: "Nepodařilo se načíst", text: error)
                    } else if items.isEmpty {
                        if box == .inbox { emptyInbox } else {
                            notice(icon: "tray", title: "Žádné žádosti",
                                   text: "Když ti napíše někdo, koho nesleduješ, jeho zpráva počká tady.")
                        }
                    } else {
                        ForEach(items) { conversation in
                            row(conversation)
                                .onAppear {
                                    if conversation.id == items.last?.id {
                                        Task { await model.loadMore(box: box == .inbox ? .inbox : .requests) }
                                    }
                                }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 40)
            // Polling jen přidává a posouvá řádky podle `id`, celý seznam se nepřekresluje.
            .animation(.snappy, value: items.map(\.id))
        }
        .scrollIndicators(.hidden)
        .scrollEdgeEffectHidden(true, for: .top)
        .islandRefresh(active: $refreshingTitle, fill: false) {
            await model.reload(replace: true)
        }
        .background(alignment: .top) { SocialBackground().ignoresSafeArea() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                // Logo Dartiqo jako na ostatních záložkách Social.
                Image("LogoD")
                    .resizable()
                    .scaledToFit()
                    .overlay {
                        Image("LogoDart")
                            .resizable()
                            .scaledToFit()
                            .blendMode(.destinationOut)
                    }
                    .compositingGroup()
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
                    .accessibilityHidden(true)
            }
            .sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .principal) {
                Text("Zprávy")
                    .font(.system(size: 18, weight: .bold).width(.expanded))
                    .foregroundStyle(.white)
                    .fixedSize()
                    .modifier(SocialRefreshFade(active: refreshingTitle))
                    .accessibilityAddTraits(.isHeader)
            }
            .sharedBackgroundVisibility(.hidden)
            if signedIn {
                ToolbarItem(placement: .topBarTrailing) {
                    // Plusko: klepnutím volba, jestli napsat jednomu hráči, nebo založit skupinu.
                    Menu {
                        Button { composing = true } label: {
                            Label {
                                Text("Nová zpráva")
                                Text("Napiš jednomu hráči")
                            } icon: {
                                Image(systemName: "bubble.left.and.text.bubble.right")
                            }
                        }
                        Button { creatingGroup = true } label: {
                            Label {
                                Text("Nová skupina")
                                Text("Chat s více přáteli")
                            } icon: {
                                Image(systemName: "person.3")
                            }
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .bold))
                    }
                    .tint(.white)
                    .accessibilityLabel("Nová konverzace")
                    .accessibilityHint("Vybereš novou zprávu, nebo novou skupinu.")
                }
            }
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
        // Živá obnova jen když je seznam vidět a aplikace v popředí (slučuje, neskáče).
        .task(id: scenePhase == .active && signedIn && onScreen) {
            guard scenePhase == .active, signedIn, onScreen else { return }
            await model.reload()
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.liveInterval)
                guard !Task.isCancelled else { break }
                await model.reload()
            }
        }
        .onChange(of: account.user?.publicId) { _, _ in
            // Model vynuluje SocialRootView, tady jen zavřít chat a načíst nový účet.
            chat = nil
            Task { await model.reload(replace: true) }
        }
        .onChange(of: model.openRequest) { _, _ in openFromPush() }
        .onAppear {
            onScreen = true
            openFromPush()
        }
        .onDisappear { onScreen = false }
    }

    // MARK: Přepínač

    /// Nadpis jako ve Feedu: velký název vybrané složky a vpravo kompaktní filtr.
    private var messagesHeader: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text(box == .inbox ? "Konverzace" : "Žádosti")
                    .font(.system(size: 34, weight: .black).width(.expanded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .contentTransition(.interpolate)
                Text(headerSubtitle)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .contentTransition(.interpolate)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            boxToggle
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
        .sensoryFeedback(.selection, trigger: box)
    }

    private var headerSubtitle: String {
        if box == .inbox {
            let unread = model.inbox.filter(\.unread).count
            return unread > 0 ? "Nepřečtené: \(unread)" : "Chaty a skupiny"
        }
        return model.requestCount > 0 ? "Čeká na tebe: \(model.requestCount)" : "Od hráčů, které nesleduješ"
    }

    /// Kompaktní filtr: dvě kolečka s ikonou, vybrané je žluté; žádosti s počtem.
    private var boxToggle: some View {
        HStack(spacing: 2) {
            boxButton("Konverzace", icon: "bubble.left.and.bubble.right.fill", .inbox, count: 0)
            boxButton("Žádosti", icon: "tray.fill", .requests, count: model.requestCount)
        }
        .padding(4)
        .glassEffect(.regular, in: .capsule)
        .overlay(Capsule().strokeBorder(.white.opacity(0.1)))
    }

    private func boxButton(_ title: String, icon: String, _ value: Box, count: Int) -> some View {
        let selected = box == value
        return Button {
            withAnimation(.snappy) { box = value }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(selected ? .black : .white.opacity(0.7))
                .symbolEffect(.bounce, value: selected)
                .frame(width: 42, height: 42)
                .background {
                    if selected {
                        Circle()
                            .fill(Theme.brand)
                            .shadow(color: Theme.brand.opacity(0.45), radius: 10, y: 2)
                            .matchedGeometryEffect(id: "box", in: boxSlider)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if count > 0 {
                        Text(count > 99 ? "99+" : "\(count)")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4)
                            .frame(minWidth: 17, minHeight: 17)
                            .background(Theme.negative, in: Capsule())
                            .offset(x: 3, y: -3)
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(count > 0 ? "\(title), \(count) čeká" : title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Řádek

    private func row(_ conversation: SocialConversation) -> some View {
        Button {
            chat = SocialChatTarget(other: conversation.other, conversationId: conversation.id, group: conversation.group)
        } label: {
            SocialConversationRow(conversation: conversation, selected: isOpen(conversation))
        }
        .buttonStyle(SocialTileStyle())
    }

    /// Chat otevřený z výběru hráče ještě nemusí znát id konverzace.
    private func isOpen(_ conversation: SocialConversation) -> Bool {
        guard let chat else { return false }
        if let id = chat.conversationId { return id == conversation.id }
        return !conversation.isGroup && conversation.other.publicId == chat.other.publicId
    }

    // MARK: Prázdné stavy

    private var emptyInbox: some View {
        VStack(spacing: 12) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .accessibilityHidden(true)
            Text("Zatím žádné zprávy")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
            Text("Domluv si zápas, pošli gratulaci po výhře nebo se zeptej na tip k tréninku.")
                .font(.subheadline.weight(.medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
            Button { composing = true } label: {
                Label("Nová zpráva", systemImage: "square.and.pencil")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 42)
                    .background {
                        Capsule()
                            .fill(LinearGradient(colors: [Theme.brand, Color(red: 1, green: 0.78, blue: 0)], startPoint: .top, endPoint: .bottom))
                            .shadow(color: Theme.brand.opacity(0.45), radius: 12, y: 4)
                    }
                    .contentShape(Capsule())
            }
            .buttonStyle(SocialTileStyle())
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .padding(.horizontal, 20)
        .background(SocialCardBackground())
        .padding(.top, 20)
    }

    private func notice(icon: String, title: String, text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .accessibilityHidden(true)
            Text(title)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
            Text(text)
                .font(.subheadline.weight(.medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .padding(.horizontal, 20)
        .background(SocialCardBackground())
        .padding(.top, 20)
    }

    // MARK: Push

    /// Převezme `openChat` z pushe (`conversationId`, případně `publicId` hráče) a otevře chat.
    /// Konverzace se hledá v načtených seznamech, jinak se dotáhne ze serveru.
    private func openFromPush() {
        guard let target = model.openChat, !opening else { return }
        model.openChat = nil
        opening = true
        Task {
            await resolve(target)
            opening = false
            // Mezitím mohl přijít další push.
            if model.openChat != nil { openFromPush() }
        }
    }

    private func resolve(_ target: String) async {
        if let found = find(target) { return show(found) }
        await model.reload()
        if let found = find(target) { return show(found) }
        // Mimo první stránku: hlavička konverzace přijde se zprávami.
        guard let api = SocialAPI(), let page = try? await api.messages(target) else { return }
        show(page.conversation)
    }

    private func find(_ target: String) -> SocialConversation? {
        (model.inbox + model.requests).first { $0.id == target || (!$0.isGroup && $0.other.publicId == target) }
    }

    private func show(_ conversation: SocialConversation) {
        box = conversation.box == .requests ? .requests : .inbox
        let next = SocialChatTarget(other: conversation.other, conversationId: conversation.id, group: conversation.group)
        guard chat?.id != next.id else { return }
        chat = next
    }

    /// Založí skupinu a otevře její chat. Vrací chybu pro výběr přátel.
    private func createGroup(_ title: String, _ members: [SocialAuthor]) async -> String? {
        guard let api = SocialAPI() else { return "Nejsi přihlášený." }
        do {
            let conversation = try await api.createGroup(title: title, members: members.map(\.publicId), clientKey: UUID().uuidString)
            box = .inbox
            await model.reload()
            Task {
                // Výběr se nejdřív zavře, pak se otevře chat.
                try? await Task.sleep(for: .milliseconds(450))
                show(conversation)
            }
            return nil
        } catch {
            return (error as? SocialHTTPError)?.message ?? error.localizedDescription
        }
    }
}

/// Řádek konverzace: fotka, jméno, náhled poslední zprávy, čas a tečka u nepřečtené.
struct SocialConversationRow: View {
    var conversation: SocialConversation
    /// Otevřená konverzace se označí, jen když chat stojí vedle seznamu.
    var selected = false
    @Environment(\.besideList) private var besideList

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Group {
                if conversation.isGroup {
                    SocialGroupAvatar(title: conversation.title, photo: conversation.group?.avatar, size: 52, badge: true)
                } else {
                    SocialAvatar(author: conversation.other, size: 52)
                }
            }
                .overlay(alignment: .bottomTrailing) {
                    if !conversation.isGroup, conversation.lastActiveAt != nil {
                        TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                            if SocialLastActive.isNow(conversation.lastActiveAt, activeNow: conversation.activeNow, now: context.date) {
                                Circle()
                                    .fill(Theme.positive)
                                    .frame(width: 14, height: 14)
                                    .overlay(Circle().strokeBorder(.black, lineWidth: 2.5))
                                    .offset(x: 1, y: 1)
                                    .accessibilityLabel("Aktivní teď")
                            }
                        }
                    }
                }
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(conversation.title)
                        .font(.body.weight(conversation.unread ? .heavy : .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if conversation.muted {
                        Image(systemName: "bell.slash.fill")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.4))
                            .accessibilityLabel("Ztlumeno")
                    }
                    Spacer(minLength: 4)
                    if let last = conversation.last {
                        TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                            Text(SocialDate.relative(SocialDate.parse(last.createdAt), now: context.date))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(conversation.unread ? Theme.brand : .white.opacity(0.4))
                                .lineLimit(1)
                        }
                        .fixedSize()
                    }
                }
                if conversation.outgoingRequest {
                    Text("Žádost odeslána")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.brand)
                }
                HStack(spacing: 8) {
                    preview
                        .font(.subheadline.weight(conversation.unread ? .bold : .medium))
                        .foregroundStyle(.white.opacity(conversation.unread ? 0.9 : 0.55))
                        .lineLimit(conversation.box == .requests ? 3 : 1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if conversation.unread {
                        Circle().fill(Theme.brand).frame(width: 9, height: 9)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(selected && besideList ? .white.opacity(0.16) : conversation.unread ? Theme.brand.opacity(0.08) : .white.opacity(0.04))
        }
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected && besideList ? .isSelected : [])
        .accessibilityValue(conversation.unread ? "Nepřečteno" : "")
    }

    @ViewBuilder
    private var preview: some View {
        if let last = conversation.last {
            if last.hiddenForMe {
                Text(SocialChatView.hiddenText).italic()
            } else if last.deleted {
                Text("Zpráva byla smazána").italic()
            } else if last.mine {
                Text("Ty: \(last.body ?? "")")
            } else if conversation.isGroup, let author = last.author {
                Text("\(author.first.isEmpty ? author.displayName : author.first): \(last.body ?? "")")
            } else {
                Text(last.body ?? "")
            }
        } else {
            Text(" ")
        }
    }
}

#if DEBUG
// MARK: - Náhledy

enum SocialMessagesPreviewData {
    static let anna = SocialAuthor(publicId: "p-anna", username: "anna180", first: "Anna", last: "Nováková", photo: nil)
    static let petr = SocialAuthor(publicId: "p-petr", username: "petr_d", first: "Petr", last: "Dvořák", photo: nil)
    static let jan = SocialAuthor(publicId: "p-jan", username: "jan", first: "", last: "", photo: nil)
    static let eva = SocialAuthor(publicId: "p-eva", username: "eva", first: "Eva", last: "Malá", photo: nil)

    static func ago(_ seconds: TimeInterval) -> String { SocialDate.iso(Date.now.addingTimeInterval(-seconds)) }

    static func message(_ id: Int, mine: Bool, _ body: String?, ago seconds: TimeInterval) -> SocialMessage {
        SocialMessage(id: "m\(id)", cursor: id, clientId: "c\(id)", mine: mine, body: body,
                      deleted: body == nil, createdAt: ago(seconds))
    }

    static func conversation(_ id: String, _ other: SocialAuthor, last: SocialMessage?, unread: Bool = false,
                             outgoing: Bool = false, box: SocialConversation.Box = .inbox, muted: Bool = false) -> SocialConversation {
        SocialConversation(id: id, other: other, state: outgoing || box == .requests ? .request : .active,
                           box: box, outgoingRequest: outgoing, last: last, unread: unread, muted: muted,
                           otherLastReadCursor: nil, updatedAt: last?.createdAt ?? ago(0))
    }

    @MainActor static func filledModel() -> SocialMessagesModel {
        let model = SocialMessagesModel()
        model.preview(
            inbox: [
                conversation("c1", anna, last: message(1, mine: false, "Dáme dnes večer 501? Mám volnou hodinu po osmé.", ago: 120), unread: true),
                conversation("c2", petr, last: message(2, mine: true, "Gratuluju k té 180!", ago: 3 * 3600)),
                conversation("c3", jan, last: message(3, mine: true, "Ahoj, nechceš si někdy zahrát?", ago: 26 * 3600), outgoing: true),
                conversation("c4", eva, last: message(4, mine: false, nil, ago: 4 * 86_400), muted: true)
            ],
            requests: [
                conversation("r1", SocialAuthor(publicId: "p-x", username: "xdarts", first: "Karel", last: "Svoboda", photo: nil),
                             last: message(5, mine: false, "Ahoj! Viděl jsem tvůj checkout 121, jak to trénuješ? Rád bych si někdy zahrál online.", ago: 600),
                             unread: true, box: .requests)
            ]
        )
        return model
    }

    @MainActor static func emptyModel() -> SocialMessagesModel {
        let model = SocialMessagesModel()
        model.preview(inbox: [])
        return model
    }
}

#Preview("Seznam") {
    NavigationStack { SocialMessagesView(model: SocialMessagesPreviewData.filledModel(), assumeSignedIn: true) }
        .environment(SocialSwitch())
        .preferredColorScheme(.dark)
}

#Preview("Prázdný stav") {
    NavigationStack { SocialMessagesView(model: SocialMessagesPreviewData.emptyModel(), assumeSignedIn: true) }
        .environment(SocialSwitch())
        .preferredColorScheme(.dark)
}
#endif
