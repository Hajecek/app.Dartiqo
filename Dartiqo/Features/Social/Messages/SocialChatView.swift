import PhotosUI
import SwiftUI
import UIKit

/// Chat s jedním hráčem: bubliny, oddělovače, pole pro text, menu ⋯ a lišta žádosti.
/// Cíl navigace i pro Task 8: `SocialChatView(other:conversationId:)`.
struct SocialChatView: View {
    @State private var model: SocialChatModel
    @State private var text = ""
    @FocusState private var focused: Bool
    @State private var position = ScrollPosition(edge: .bottom)
    @State private var reporting: ReportItem?
    @State private var confirmBlock: SocialAuthor?
    @State private var confirmDelete = false
    /// Profil chatu (hlavička, profilovka u zprávy).
    @State private var showInfo = false
    /// Conversation Hub / Head to Head.
    @State private var showHub = false
    /// Zpráva vybraná v hledání: po návratu z profilu chatu se na ni odscrolluje.
    @State private var pendingJump: SocialMessage?
    /// Zpráva, na kterou se právě skočilo, krátce svítí.
    @State private var flashId: String?
    @State private var sentPulse = 0
    @State private var confirmDecline = false
    @State private var confirmLeave = false
    /// Úprava skupiny z menu ⋯ (členové, název, fotka).
    @State private var groupEdit: SocialGroupEdit?
    /// Chat je opravdu vidět (ne zakrytý profilem nebo jinou záložkou).
    @State private var onScreen = false
    /// Uživatel je dole (u nejnovější zprávy): příchozí zprávy ho tam drží.
    @State private var atBottom = true
    /// Horní ukazatel načítání je vidět: chce se starší historie.
    @State private var olderVisible = false
    @State private var loadingOlder = false
    /// Starší stránka se nenačetla: místo ukazatele „Zkusit znovu“.
    @State private var olderFailed = false
    /// První posun dolů po načtení doběhl; dřív se starší zprávy nenačítají.
    @State private var initialScrolled = false
    /// Zpráva, u které se volí „Smazat jen pro mě“ / „Smazat pro všechny“.
    @State private var deleting: SocialChatModel.ChatItem?
    /// Tah bubliny doprava (odpověď): která bublina a o kolik.
    @State private var swipeId: String?
    @State private var swipeOffset: CGFloat = 0
    @State private var replyPulse = 0
    /// Úprava se právě ukládá (tlačítko nejde zmáčknout dvakrát).
    @State private var savingEdit = false
    /// Rozepsaný text před vstupem do úpravy; po zrušení nebo uložení úpravy se vrátí do pole.
    @State private var draftBeforeEdit: String?

    /// Poloha vůči konci a spodní odsazení (klávesnice, lišta) pro sledování „jsem dole“.
    private struct BottomState: Equatable {
        var atBottom: Bool
        var inset: CGFloat
        var container: CGFloat
    }
    /// „Dole“ podle poslední geometrie; do `atBottom` se převezme jen po scrollu prstem.
    @State private var geometryAtBottom = true
    /// Odložené srovnání dolů po změně rozložení (klávesnice, lišta, kontextové menu).
    @State private var pinTask: Task<Void, Never>?
    /// Příloha čekající nad polem na odeslání (text v poli je její popisek).
    @State private var draft: SocialOutgoingAttachment?
    @State private var picker: SocialChatPicker?
    @State private var pickingMedia = false
    @State private var pickedItem: PhotosPickerItem?
    /// Fotka nebo video z galerie se připravuje (zmenšení, převod).
    @State private var preparingMedia = false
    /// Připravuje se video (jiná karta a text než u fotky).
    @State private var preparingVideo = false
    @State private var prepareTask: Task<Void, Never>?
    /// Proč fotku nebo video nejde poslat (karta nad polem).
    @State private var mediaNotice: SocialChatMediaNotice?
    @State private var mediaTarget: SocialChatMediaTarget?
    /// Lobby online zápasu otevřené z pozvánky.
    @State private var onlineStart: OnlineStart?
    @Environment(\.besideList) private var besideList
    /// Rozehraný Daily Duel přes celou obrazovku.
    @State private var playingDuel: SocialChatDuelTarget?
    /// Efekty zpráv, které se už přehrály (každá zpráva jen jednou).
    @State private var effects = SocialChatEffectPlayer()
    /// Oznámení „… je v chatu“ po příchodu druhého hráče.
    @State private var arrived = false
    @State private var arrivedTask: Task<Void, Never>?
    /// Hlasová zpráva: nahrávání, posun prstu (doleva zrušit, nahoru zamknout) a zamčené nahrávání bez držení.
    @State private var recorder = SocialVoiceRecorder()
    @State private var voiceDrag: CGSize = .zero
    @State private var voiceLocked = false
    @State private var voicePressed = false
    @State private var voiceCancelPulse = 0
    @State private var voiceLockPulse = 0
    /// Krátké klepnutí na mikrofon: „Podrž a mluv“.
    @State private var voiceHint = false
    @State private var voiceHintTask: Task<Void, Never>?
    @Environment(\.scenePhase) private var scenePhase
    private var network = SocialNetwork.shared
    @Environment(\.dismiss) private var dismiss

    /// Zástupná bublina zprávy smazané jen pro mě (i náhled v seznamu).
    static let hiddenText = "Smazal jsi jen pro sebe"
    /// Nejdelší zpráva (stejně jako server).
    static let maxLength = 1000
    /// Jak daleko táhnout bublinu doprava, aby se odpovědělo.
    static let replySwipeThreshold: CGFloat = 56
    /// O kolik se moje zpráva posune doleva, než je bublinka stavu celá vidět.
    static let statusRevealWidth: CGFloat = 44
    /// Moje zpráva: tah doleva za bublinku stavu až sem = odpověď.
    static let mineReplyThreshold: CGFloat = 100
    /// Pauza, po které se mezi zprávy vloží časový oddělovač.
    static let pauseGap: TimeInterval = 3600

    init(other: SocialAuthor, conversationId: String?, group: SocialGroupInfo? = nil) {
        _model = State(initialValue: SocialChatModel(other: other, conversationId: conversationId, api: SocialAPI(), group: group))
    }

    /// Hotový model (náhledy).
    init(model: SocialChatModel) {
        _model = State(initialValue: model)
    }

    struct ReportItem: Identifiable {
        var target: SafetyReportTarget
        var id: SafetyReportTarget { target }
    }

    private var other: SocialAuthor { model.other }

    /// Rozepsaná zpráva patří hráči nebo skupině a účtu, který ji píše.
    private var unsentKey: String {
        "\(DartiqoAccount.shared.user?.id.description ?? "")/chat/\(model.isGroup ? model.conversationId ?? "" : other.publicId)"
    }

    /// Obrazovka se skládá po částech a každá se zabalí do `AnyView`. V jednom řetězu modifikátorů drží
    /// každý krok kopii celého předchozího view: `body` pak potřebovalo 690 KB zásobníku a na iPhonu
    /// (hlavní vlákno má 1 MB) aplikace při otevření chatu spadla na EXC_BAD_ACCESS.
    var body: some View {
        let list = messageList
        let framed = withChrome(list)
        let live = withLifecycle(framed)
        let reacting = withReactions(live)
        let presenting = withDestinations(reacting)
        return withConfirmations(presenting)
    }

    /// Seznam zpráv a jeho scrollování.
    private var messageList: AnyView {
        // Stav pod zprávami se spočítá jednou za překreslení.
        let lastMine = lastMineId
        let read = readItemId
        return AnyView(ScrollView {
            LazyVStack(spacing: 4) {
                if model.hasMore {
                    olderRow
                        .onAppear {
                            olderVisible = true
                            loadOlderIfNeeded()
                        }
                        .onDisappear { olderVisible = false }
                }
                if !model.loaded {
                    ProgressView().tint(.white).padding(.top, 80)
                } else if model.messages.isEmpty {
                    intro
                }
                ForEach(Array(model.messages.enumerated()), id: \.element.id) { index, item in
                    let previous = index > 0 ? model.messages[index - 1] : nil
                    let next = index + 1 < model.messages.count ? model.messages[index + 1] : nil
                    // Avatar u poslední zprávy série (další je moje, po pauze, nebo žádná a druhý zrovna nepíše).
                    let lastOfRun = next.map { !Self.sameSender($0.message, item.message) || Self.breaks($0.message, item.message) }
                        ?? !model.presence.typing
                    // Oddělovač i bublina jsou jeden cíl scrollu (`id` zprávy).
                    VStack(spacing: 4) {
                        if let separator = Self.separator(before: item.message, previous: previous?.message) {
                            Text(separator)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.45))
                                .padding(.top, 14)
                                .padding(.bottom, 6)
                                .frame(maxWidth: .infinity)
                                .accessibilityAddTraits(.isHeader)
                        }
                        if case .event(let event)? = item.message.attachment, !item.message.deleted {
                            // Událost skupiny stojí samostatně uprostřed, bez bubliny a gest.
                            SocialChatEventRow(event: event, date: SocialDate.parse(item.message.createdAt))
                        } else {
                            bubbleRow(item,
                                      status: delivery(item, lastMine: lastMine, read: read),
                                      groupedWithPrevious: Self.sameSender(item.message, previous?.message) && !Self.breaks(item.message, previous?.message),
                                      showsAvatar: lastOfRun)
                        }
                    }
                    .modifier(SocialChatArrival(active: model.arrivedIds.contains(item.id)) {
                        model.arrivalShown(item.id)
                    })
                }
                if model.presence.typing {
                    SocialChatTypingBubble(author: model.isGroup ? (model.group?.members.first { $0.player.first == model.presence.typingNames?.first }?.player ?? other) : other)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.3, anchor: .bottomLeading).combined(with: .opacity),
                            removal: .scale(scale: 0.6, anchor: .bottomLeading).combined(with: .opacity)))
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: model.presence.typing)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        // Seznam vznikne znovu, až jsou zprávy načtené: „začít dole“ pak platí pro ně, ne pro prázdné
        // kolečko (jinak se chat ukázal od nejstarších zpráv a postupně skákal dolů).
        .id(model.loaded)
        .scrollPosition($position)
        // Jen první zobrazení začíná dole; další posuny řídí `atBottom`, nová zpráva a načítání starších.
        // Bez `scrollTargetLayout` a bez kotvy `.sizeChanges`: sledování id cílů scrollu po změně obsahu
        // (smazaný řádek, klávesnice) posunulo seznam o spodní odsazení za konec a o 12 pt do strany.
        .defaultScrollAnchor(.bottom, for: .initialOffset)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .modifier(BottomTracking(view: self))
        .scrollDismissesKeyboard(.interactively)
        .scrollIndicators(.hidden))
    }

    /// Spodní lišta, pozadí a horní lišta.
    private func withChrome(_ content: AnyView) -> AnyView {
        AnyView(content
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
        .background { SocialProfileBackground().ignoresSafeArea() }
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnPhone()
        .keepsUnsent(unsentKey, text: $text, draft: model.editing == nil ? text : draftBeforeEdit ?? "")
        .toolbar {
            ToolbarItem(placement: .principal) { header }
            ToolbarItem(placement: .topBarTrailing) { hubButton }
            ToolbarItem(placement: .topBarTrailing) { menu }
        }
        .toolbarColorScheme(.dark, for: .navigationBar))
    }

    /// Načtení, polling a stav připojení.
    private func withLifecycle(_ content: AnyView) -> AnyView {
        AnyView(content
        .task {
            if !model.fetched { await model.load() }
            // I když se načetlo dřív (nebo se první běh přerušil), `initialScrolled` nesmí zůstat false,
            // jinak by se starší zprávy nikdy nenačetly.
            guard !initialScrolled else { return }
            position.scrollTo(edge: .bottom)
            atBottom = true
            // Líný seznam zná napoprvé jen odhadnuté výšky; když jsou dole velké karty (liga, checkout)
            // nižší, než odhad, první posun skončí za koncem a chat je prázdný. Po rozložení znovu dolů.
            await Task.yield()
            position.scrollTo(edge: .bottom)
            // Počkat na první rozložení dole, ať horní ukazatel nespustí načítání předčasně.
            try? await Task.sleep(for: .milliseconds(300))
            if atBottom { position.scrollTo(edge: .bottom) }
            initialScrolled = true
            // Krátká první stránka: horní ukazatel je pořád vidět, načíst další.
            loadOlderIfNeeded()
        }
        .onAppear {
            onScreen = true
            resume()
            if network.online { Task { await model.flushWaiting() } }
        }
        .onChange(of: network.online) { _, online in
            // Připojení je zpátky: čekající zprávy odejdou v pořadí, chat se hned obnoví.
            guard online else { return }
            Task {
                await model.flushWaiting()
                await model.poll()
            }
        }
        .animation(.snappy, value: network.online)
        .animation(.snappy, value: waitingCount)
        .onDisappear {
            onScreen = false
            pause()
            recorder.cancel()
            voiceLocked = false
            SocialVoicePlayer.shared.stop()
        }
        .onChange(of: scenePhase) { _, phase in
            // Zakrytý chat se po návratu do popředí neprobouzí (neoznačí přečtené, nepotlačí push).
            guard onScreen else { return }
            if phase == .active {
                resume()
                Task { await model.poll() }
            } else {
                pause()
            }
        }
        .onChange(of: model.conversationId) { _, _ in if onScreen { markVisible() } })
    }

    /// Efekty, oznámení a posun na nové zprávy.
    private func withReactions(_ content: AnyView) -> AnyView {
        AnyView(content
        .overlay { SocialChatEffectOverlay(player: effects) }
        .overlay(alignment: .top) {
            if arrived {
                SocialChatArrivalBanner(author: other)
                    .padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.85, anchor: .top)))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.75), value: arrived)
        // Druhý hráč přišel do chatu: krátké oznámení nahoře a jemné ťuknutí.
        .onChange(of: model.presence.inChat) { was, now in
            guard now, !was else {
                if !now { arrived = false }
                return
            }
            arrived = true
            arrivedTask?.cancel()
            arrivedTask = Task {
                try? await Task.sleep(for: .seconds(2.5))
                guard !Task.isCancelled else { return }
                arrived = false
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: model.presence.inChat) { _, now in now }
        // Druhý začal psát: když jsem dole, posunout, ať je bublina vidět.
        .sensoryFeedback(.impact(weight: .light), trigger: model.arrivals)
        .onChange(of: model.presence.typing) { _, typing in
            guard typing, atBottom else { return }
            withAnimation(.snappy) { position.scrollTo(edge: .bottom) }
        }
        // Nová zpráva dole: moje vždy posune dolů, cizí jen když jsem už dole (čtení historie neruší).
        .onChange(of: model.messages.last?.id) { _, _ in
            guard model.messages.last?.message.mine == true || atBottom else { return }
            withAnimation(.snappy) { position.scrollTo(edge: .bottom) }
            atBottom = true
        }
        // Úprava skončila (uložená, zrušená, zpráva smazaná): místo předvyplněného textu se vrátí rozepsaný.
        .onChange(of: model.editing?.id) { old, new in
            if old != nil, new == nil {
                text = draftBeforeEdit ?? ""
                draftBeforeEdit = nil
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: sentPulse)
        .sensoryFeedback(.selection, trigger: replyPulse))
    }

    /// Profil chatu, hub a výběry příloh.
    private func withDestinations(_ content: AnyView) -> AnyView {
        AnyView(content
        .navigationDestination(isPresented: $showInfo) {
            if model.isGroup {
                groupInfo
            } else {
            SocialChatInfoView(model: model, other: other, onJump: { message in
                pendingJump = message
                showInfo = false
            }, onChallenge: { challengeFromHub() })
            .equatable()
            }
        }
        .navigationDestination(isPresented: $showHub) {
            if !model.isGroup, let id = model.conversationId {
                SocialChatHubView(conversationId: id, other: other, onChallenge: { challengeFromHub() },
                                  onBattle: { battle, action in await model.battle(battle, action) },
                                  onDuel: { duel, action in
                                      // Duel se hraje z chatu: hub se zavře a akce proběhne tam.
                                      showHub = false
                                      Task {
                                          try? await Task.sleep(for: .milliseconds(500))
                                          cardAction(.duel(duel, action))
                                      }
                                  },
                                  onNewDuel: {
                                      showHub = false
                                      Task {
                                          try? await Task.sleep(for: .milliseconds(500))
                                          picker = .duel
                                      }
                                  })
            }
        }
        .onChange(of: showInfo) { _, open in
            guard !open, let message = pendingJump else { return }
            pendingJump = nil
            Task { await jump(to: message) }
        }
        .steadySheet(item: $reporting) { item in
            SafetyReportSheet(target: item.target)
        }
        .modifier(AttachmentModals(view: self)))
    }

    /// Potvrzovací okna a chyby.
    private func withConfirmations(_ content: AnyView) -> AnyView {
        AnyView(content
        .safetyBlockConfirm(author: $confirmBlock) { author in block(author) }
        .socialConfirm(
            isPresented: $confirmDelete,
            icon: "trash.fill",
            title: "Smazat konverzaci?",
            message: "Konverzace zmizí jen u tebe. Když ti hráč napíše znovu, objeví se, ale starší zprávy už neuvidíš.",
            confirm: "Smazat"
        ) {
            Task { if await model.hide() { dismiss() } }
        }
        .socialConfirm(
            isPresented: $confirmLeave,
            icon: "rectangle.portrait.and.arrow.right",
            title: "Opustit skupinu?",
            message: "Přestaneš dostávat zprávy skupiny a vypadneš z ligy, která ještě nezačala.",
            confirm: "Opustit"
        ) {
            Task { if await model.leaveGroup() { dismiss() } }
        }
        .socialGroupEditor(conversationId: model.conversationId, group: model.group, edit: $groupEdit) { conversation in
            model.applyGroup(conversation)
        }
        .socialConfirm(
            isPresented: $confirmDecline,
            icon: "trash.fill",
            title: "Smazat žádost?",
            message: "Žádost zmizí. \(other.displayName) se nedozví, že jsi ji smazal.",
            confirm: "Smazat"
        ) {
            Task { if await model.decline() { dismiss() } }
        }
        .alert("Zprávy", isPresented: Binding(get: { model.error != nil && model.loaded && !model.messages.isEmpty }, set: { if !$0 { model.error = nil } })) {
            Button("OK") { model.error = nil }
        } message: {
            Text(model.error ?? "")
        })
    }

    /// Výběry příloh, prohlížeč médií a online lobby (oddělené od `body` kvůli kontrole typů).
    private struct AttachmentModals: ViewModifier {
        let view: SocialChatView

        func body(content: Content) -> some View {
            content
                .photosPicker(isPresented: view.$pickingMedia, selection: view.$pickedItem, matching: .any(of: [.images, .videos]))
                .onChange(of: view.pickedItem) { _, item in
                    guard let item else { return }
                    view.pickedItem = nil
                    view.prepare(item)
                }
                .steadySheet(item: view.$picker) { picker in
                    switch picker {
                    case .invite:
                        SocialChatInviteSheet(other: view.other, onSend: { settings in
                            guard let id = await view.model.invite(settings) else {
                                let message = view.model.sendError ?? "Pozvánku se nepodařilo poslat."
                                view.model.sendError = nil
                                return message
                            }
                            view.sentPulse += 1
                            // Lobby se otevře, až se okno zavře (dvě prezentace naráz SwiftUI neumí).
                            Task {
                                try? await Task.sleep(for: .milliseconds(450))
                                view.onlineStart = .room(id)
                            }
                            return nil
                        }, onClose: { view.picker = nil })
                    case .achievement:
                        SocialChatAchievementSheet(onPick: { achievement in
                            view.draft = .achievement(achievement)
                            view.picker = nil
                        }, onClose: { view.picker = nil })
                    case .match:
                        SocialChatMatchSheet(onPick: { match in
                            view.draft = .match(match)
                            view.picker = nil
                        }, onClose: { view.picker = nil })
                    case .compose:
                        SocialChatComposeMenu(group: view.model.isGroup, onPick: { view.composePicked($0) }, onClose: { view.picker = nil })
                    case .watch:
                        SocialChatWatchSheet(onPick: { match in
                            view.draft = .watch(match)
                            view.picker = nil
                        }, onClose: { view.picker = nil })
                    case .battle:
                        SocialChatBattleSheet(other: view.other, onSend: { draft, message in
                            let failure = await view.model.sendBattle(draft, message: message)
                            if failure == nil { view.sentPulse += 1 }
                            return failure
                        }, onClose: { view.picker = nil })
                    case .checkout:
                        SocialChatCheckoutSheet(onSend: { score in
                            view.picker = nil
                            view.sentPulse += 1
                            Task { await view.model.send(.checkout(score)) }
                        }, onClose: { view.picker = nil })
                    case .statistics:
                        SocialChatStatsSheet(onSend: { period in
                            view.picker = nil
                            view.sentPulse += 1
                            Task { await view.model.send(.statistics(period)) }
                        }, onClose: { view.picker = nil })
                    case .duel:
                        SocialChatDuelSheet(other: view.other, onSend: { challenge, message in
                            let failure = await view.model.sendDuel(challenge: challenge, message: message)
                            if failure == nil { view.sentPulse += 1 }
                            return failure
                        }, onClose: { view.picker = nil })
                    }
                }
                .steadyCover(item: view.$playingDuel) { target in
                    if let api = view.model.duelAPI {
                        SocialDuelPlayView(duelId: target.id, api: api,
                                           onUpdate: { view.model.applyDuel($0) },
                                           onClose: { view.playingDuel = nil })
                    }
                }
                .steadyCover(item: view.$mediaTarget) { target in
                    SocialChatMediaViewer(target: target)
                }
                .modifier(SocialChatOnlineCover(start: view.$onlineStart))
        }
    }

    /// Fotka nebo video z galerie: připraví se mimo hlavní vlákno a čeká nad polem jako příloha.
    /// Během přípravy je nad polem karta se zrušením, při problému karta s vysvětlením.
    fileprivate func prepare(_ item: PhotosPickerItem) {
        prepareTask?.cancel()
        mediaNotice = nil
        model.sendError = nil
        let isVideo = item.supportedContentTypes.contains { $0.conforms(to: .movie) }
        preparingVideo = isVideo
        preparingMedia = true
        prepareTask = Task {
            let result = await SocialChatMediaLoader.load(item, isVideo: isVideo)
            guard !Task.isCancelled else {
                if case .success(let attachment) = result { SocialChatMediaLoader.discard(attachment) }
                return
            }
            preparingMedia = false
            prepareTask = nil
            switch result {
            case .success(let attachment): replaceDraft(attachment)
            case .failure(let notice): mediaNotice = notice
            }
        }
    }

    /// Zruší přípravu fotky nebo videa (výsledek se po dokončení zahodí).
    fileprivate func cancelPrepare() {
        prepareTask?.cancel()
        prepareTask = nil
        preparingMedia = false
    }

    /// Nová příloha nahradí rozepsanou; dočasný soubor starého videa se smaže.
    fileprivate func replaceDraft(_ attachment: SocialOutgoingAttachment?) {
        if case .video(let url, _, _)? = draft, draft != attachment {
            try? FileManager.default.removeItem(at: url)
        }
        draft = attachment
    }

    /// Sledování „jsem dole“ (oddělené od `body` kvůli kontrole typů).
    private struct BottomTracking: ViewModifier {
        let view: SocialChatView
        func body(content: Content) -> some View { view.tracked(content) }
    }

    fileprivate func tracked(_ content: some View) -> some View {
        content
            .onScrollGeometryChange(for: BottomState.self) { geo in
                BottomState(atBottom: geo.visibleRect.maxY >= geo.contentSize.height + geo.contentInsets.bottom - Self.bottomSlack,
                            inset: geo.contentInsets.bottom,
                            container: geo.containerSize.height)
            } action: { old, new in
                geometryAtBottom = new.atBottom
                // Klávesnice (i návrat po kontextovém menu), lišta odpovědi / úpravy: `atBottom` se podle
                // přechodné geometrie nemění; kdo byl dole, srovná se dolů, až se rozložení usadí.
                if (new.inset != old.inset || new.container != old.container), atBottom {
                    pinAfterLayout()
                }
            }
            // `atBottom` jen ze scrollu prstem: když tah nebo dojezd skončí, převezme se poloha z geometrie.
            .onScrollPhaseChange { old, new in
                if new == .idle, old == .interacting || old == .decelerating {
                    atBottom = geometryAtBottom
                }
                if new == .interacting { pinTask?.cancel() }
            }
    }

    /// Srovná seznam dolů po změně rozložení: hned v dalším kole a ještě jednou po 300 ms (po dojetí
    /// klávesnice), bez animace. Další změna rozložení odpočet spustí znovu.
    private func pinAfterLayout() {
        pinTask?.cancel()
        pinTask = Task { @MainActor in
            await Task.yield()
            guard !Task.isCancelled, atBottom else { return }
            position.scrollTo(edge: .bottom)
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled, atBottom else { return }
            position.scrollTo(edge: .bottom)
        }
    }

    // MARK: Hlavička a menu

    @ViewBuilder
    private var header: some View {
        if model.isGroup { groupHeader } else { pairHeader }
    }

    /// Hlavička skupiny: název, počet členů nebo kdo píše. Klepnutí otevře stránku skupiny.
    private var groupHeader: some View {
        Button { showInfo = true } label: {
            HStack(spacing: 6) {
                SocialGroupAvatar(title: model.group?.title ?? "", photo: model.group?.avatar, size: 30)
                VStack(alignment: .leading, spacing: 0) {
                    // Krátký název na jeden řádek, dlouhý se zalomí do dvou a lehce zmenší (celý, bez „…“).
                    ViewThatFits(in: .horizontal) {
                        Text(model.group?.title ?? "Skupina")
                            .font(.subheadline.weight(.bold))
                            .lineLimit(1)
                            .fixedSize()
                        Text(model.group?.title ?? "Skupina")
                            .font(.footnote.weight(.bold))
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(.white)
                    Group {
                        if let names = model.presence.typingNames, !names.isEmpty {
                            HStack(spacing: 4) {
                                Text(names.count == 1 ? "\(names[0]) píše" : "\(names.count) lidé píšou")
                                SocialChatTypingDots(color: Theme.positive, size: 3.5)
                            }
                            .foregroundStyle(Theme.positive)
                        } else {
                            Text(SocialGroupFormat.members(model.group?.memberCount ?? 0))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.group?.title ?? "Skupina")
        .accessibilityValue(SocialGroupFormat.members(model.group?.memberCount ?? 0))
        .accessibilityHint("Otevře členy a úpravy skupiny.")
    }

    /// Stránka skupiny: členové a úpravy.
    @ViewBuilder
    private var groupInfo: some View {
        SocialGroupInfoView(model: model,
                            onJump: { message in
                                pendingJump = message
                                showInfo = false
                            },
                            onLeft: {
                                Task {
                                    _ = await model.leaveGroup()
                                    dismiss()
                                }
                            })
            .equatable()
    }

    private var pairHeader: some View {
        Button { showInfo = true } label: {
            HStack(spacing: 6) {
                SocialChatPresenceAvatar(author: other, size: 30, inChat: model.presence.inChat)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 5) {
                        Text(other.displayName)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        if let streak = model.streak, streak.current > 0 {
                            SocialStreakBadge(streak: streak)
                        }
                    }
                    ZStack(alignment: .leading) {
                        if model.presence.typing {
                            HStack(spacing: 4) {
                                Text("píše")
                                SocialChatTypingDots(color: Theme.positive, size: 3.5)
                            }
                            .foregroundStyle(Theme.positive)
                            .transition(.push(from: .bottom))
                        } else if model.presence.inChat {
                            Text("V chatu")
                                .foregroundStyle(Theme.positive)
                                .transition(.push(from: .bottom))
                        } else {
                            TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                                let active = SocialLastActive.text(model.lastActiveAt, activeNow: model.activeNow, now: context.date)
                                Text(active ?? "@\(other.username)")
                                    .foregroundStyle(SocialLastActive.isNow(model.lastActiveAt, activeNow: model.activeNow, now: context.date) ? Theme.positive : .white.opacity(0.5))
                            }
                            .transition(.push(from: .bottom))
                        }
                    }
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .animation(.snappy, value: model.presence)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(other.displayName)
        .accessibilityValue(model.presence.typing ? "píše" : model.presence.inChat ? "V chatu" : (SocialLastActive.text(model.lastActiveAt, activeNow: model.activeNow, now: .now) ?? ""))
        .accessibilityHint("Otevře profil hráče.")
    }

    /// Head to Head v hlavičce (jen když konverzace existuje).
    @ViewBuilder
    private var hubButton: some View {
        if !model.isGroup, model.conversationId != nil {
            Button { showHub = true } label: {
                Label("Head to Head", systemImage: "person.2.fill")
            }
            .tint(.white)
        }
    }

    /// Výzva z Head to Head / profilu chatu: vrátit se do chatu a otevřít formulář výzvy.
    func challengeFromHub() {
        showHub = false
        showInfo = false
        Task {
            try? await Task.sleep(for: .milliseconds(500))
            picker = .battle
        }
    }

    /// Akce karty v bublině.
    private func cardAction(_ action: SocialChatCardAction) {
        switch action {
        case .openHub:
            showHub = true
        case .battle(let battle, let kind):
            Task {
                if let match = await model.battle(battle, kind) { onlineStart = .room(match) }
            }
        case .duel(let duel, let kind):
            if kind == .play || kind == .continue {
                playingDuel = SocialChatDuelTarget(id: duel.duelId)
            } else {
                Task { await model.duel(duel, kind) }
            }
        case .vote(let watch, let pick):
            Task { await model.vote(watch, pick: pick) }
        case .refreshWatch(let id):
            Task { await model.refreshWatch(id) }
        }
    }

    private var menu: some View {
        Menu {
            if model.isGroup {
                Section {
                    Button("Členové skupiny", systemImage: "person.3") { showInfo = true }
                    SocialGroupEditMenuItems(group: model.group, edit: $groupEdit)
                }
                Section {
                    Button(model.muted ? "Zrušit ztlumení" : "Ztlumit",
                           systemImage: model.muted ? "bell" : "bell.slash") {
                        Task { await model.setMuted(!model.muted) }
                    }
                }
                Button("Opustit skupinu", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                    confirmLeave = true
                }
            } else {
            if model.conversationId != nil {
                Button(model.muted ? "Zrušit ztlumení" : "Ztlumit",
                       systemImage: model.muted ? "bell" : "bell.slash") {
                    Task { await model.setMuted(!model.muted) }
                }
                Divider()
            }
            Button(SafetyText.menuReport, systemImage: "flag") {
                reporting = ReportItem(target: .profile(other.publicId))
            }
            Button(SafetyText.blockMenu(other.username), systemImage: "hand.raised", role: .destructive) {
                confirmBlock = other
            }
            if model.conversationId != nil {
                Button("Smazat konverzaci", systemImage: "trash", role: .destructive) { confirmDelete = true }
            }
            }
        } label: {
            Label("Další možnosti", systemImage: "ellipsis")
        }
        .tint(.white)
    }

    // MARK: Bubliny

    private func bubbleRow(_ item: SocialChatModel.ChatItem, status: SocialChatDeliveryStatus.State?, groupedWithPrevious: Bool, showsAvatar: Bool) -> some View {
        let mine = item.message.mine
        let canReply = Self.canReply(item)
        let offset = swipeId == item.id ? swipeOffset : 0
        return VStack(alignment: mine ? .trailing : .leading, spacing: 3) {
            // Skupina: jméno nad první zprávou série od jednoho člena.
            if model.isGroup, !mine, !groupedWithPrevious, let author = item.message.author {
                Text(author.first.isEmpty ? author.displayName : author.first)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.5))
                    .padding(.leading, SocialChatSenderAvatar.size + SocialChatSenderAvatar.gap + 8)
                    .padding(.top, 4)
                    .accessibilityHidden(true)
            }
            HStack(alignment: .bottom, spacing: SocialChatSenderAvatar.gap) {
                if !mine {
                    Button { showInfo = true } label: {
                        // Ve skupině nemá systémová zpráva (událost, liga) odesílatele, avatar se neukáže.
                        SocialChatSenderAvatar(author: item.message.author ?? other,
                                               visible: showsAvatar && !(model.isGroup && item.message.author == nil))
                    }
                    .buttonStyle(.plain)
                    .disabled(!showsAvatar)
                    // Při tažení na odpověď ustoupí šipce.
                    .opacity(1 - min(1, offset / Self.replySwipeThreshold))
                    .accessibilityHidden(true)
                }
                // Upravená zpráva: kolečko s tužkou vedle bubliny, na straně ke středu obrazovky.
                if mine, Self.showsEditedBadge(item) {
                    editedIcon(mine: true, offset: offset)
                }
            bubble(item)
                // Čeká na připojení: vybledlá, dokud se neodešle.
                .opacity(item.status == .waiting ? 0.55 : 1)
                .saturation(item.status == .waiting ? 0.4 : 1)
                .modifier(SocialChatEditingHighlight(active: model.editing?.id == item.message.id))
                .modifier(SocialChatFlash(active: flashId == item.message.id))
                .contextMenu { messageActions(item) }
                .accessibilityActions { messageActions(item) }
                .accessibilityValue(status.map(SocialChatDeliveryStatus.title) ?? "")
                .offset(x: offset)
                .background(alignment: .trailing) {
                    // Tah mé zprávy doleva: zprava vyjede bublinka stavu a postupně se vyplní.
                    if offset < 0, let status, status != .waiting {
                        SocialChatRevealBubble(state: status, progress: item.progress,
                                               reveal: min(1, -offset / Self.statusRevealWidth))
                            // Pozadí se s bublinou neposouvá: bublinka stojí uprostřed místa, které tah odkryje.
                            .offset(x: -(Self.statusRevealWidth - SocialChatRevealBubble.size) / 2)
                            .accessibilityHidden(true)
                    }
                }
                .background(alignment: .trailing) {
                    // Dál doleva za bublinkou stavu: šipka odpovědi v nově odkrytém místě.
                    if mine, canReply, -offset > Self.statusRevealWidth {
                        let toReply = (-offset - Self.statusRevealWidth) / (Self.mineReplyThreshold - Self.statusRevealWidth)
                        Image(systemName: "arrowshape.turn.up.left.fill")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(.white.opacity(min(1, toReply) * 0.8))
                            .scaleEffect(0.6 + 0.4 * min(1, toReply))
                            .offset(x: -(Self.statusRevealWidth + Self.mineReplyThreshold) / 2 + 4)
                            .accessibilityHidden(true)
                    }
                }
                .background(alignment: .leading) {
                    // Šipka odpovědi se objeví za taženou bublinou.
                    if !mine, offset > 0 {
                        Image(systemName: "arrowshape.turn.up.left.fill")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(.white.opacity(min(1, offset / Self.replySwipeThreshold) * 0.8))
                            .offset(x: -28)
                            .accessibilityHidden(true)
                    }
                }
                .gesture(replySwipe(item, canReply: canReply, reveal: status != nil && status != .waiting))
                if !mine, Self.showsEditedBadge(item) {
                    editedIcon(mine: false, offset: offset)
                }
            }
            .animation(.snappy, value: showsAvatar)
            if !item.message.reactions.isEmpty, !item.message.deleted, !item.message.hiddenForMe {
                SocialReactionChips(reactions: item.message.reactions, mine: mine) { key in
                    Task { await model.react(item, key) }
                }
                .padding(mine ? .trailing : .leading, mine ? 6 : SocialChatSenderAvatar.gap + 34)
                .offset(y: -6)
            }
            if status == .waiting {
                SocialChatDeliveryStatus(state: .waiting)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            if item.status == .failed {
                Button {
                    Task { await model.retry(item.id) }
                } label: {
                    Label("Nepodařilo se odeslat – zkusit znovu", systemImage: "exclamationmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.red)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 6)
            }
        }
        .frame(maxWidth: besideList ? WideLayout.bubble : .infinity, alignment: mine ? .trailing : .leading)
        .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
        .padding(mine ? .leading : .trailing, mine ? 56 : 40)
        .onAppear { effects.trigger(item.message) }
        .onChange(of: item.message.effect) { _, _ in effects.trigger(item.message) }
        .padding(.top, groupedWithPrevious ? 0 : 6)
        .animation(.snappy, value: item.status)
        .animation(.snappy, value: item.message.edited)
    }

    private func editedIcon(mine: Bool, offset: CGFloat) -> some View {
        SocialChatEditedIcon(mine: mine)
            .padding(.bottom, 6)
            .offset(x: offset)
            .transition(.scale(scale: 0.4).combined(with: .opacity))
    }

    @ViewBuilder
    private func bubble(_ item: SocialChatModel.ChatItem) -> some View {
        let mine = item.message.mine
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        if item.message.hiddenForMe {
            Text(Self.hiddenText)
                .italic()
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.45))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .overlay(shape.strokeBorder(.white.opacity(0.15)))
                .accessibilityLabel(Self.hiddenText)
        } else if item.message.deleted {
            Text("Zpráva byla smazána")
                .italic()
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.45))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .overlay(shape.strokeBorder(.white.opacity(0.15)))
        } else if item.message.attachment != nil || item.outgoing != nil {
            VStack(alignment: mine ? .trailing : .leading, spacing: 4) {
                if let reply = item.message.replyTo {
                    quote(reply, mine: false)
                        .frame(maxWidth: SocialChatMediaTile.maxWidth)
                }
                SocialChatAttachmentBubble(
                    item: item,
                    other: other,
                    onOpenMedia: { mediaTarget = $0 },
                    onAccept: {
                        Task {
                            if let id = await model.acceptInvite(item.message.id) { onlineStart = .room(id) }
                        }
                    },
                    onDecline: { Task { await model.declineInvite(item.message.id) } },
                    onOpenLobby: { onlineStart = .room($0) },
                    onCard: { cardAction($0) },
                    busy: Self.battleId(item.message).map { model.battleBusy.contains($0) } ?? false
                )
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(mine ? "Ty: \(SocialChatAttachmentBubble.accessibilityText(item.message))"
                                     : "\(senderName(item.message)): \(SocialChatAttachmentBubble.accessibilityText(item.message))")
        } else {
            VStack(alignment: .leading, spacing: 6) {
                if let reply = item.message.replyTo {
                    quote(reply, mine: mine)
                }
                Text(item.message.body ?? "")
                    .font(.body)
                    .foregroundStyle(mine ? .black : .white)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(mine ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(Color(white: 0.16)), in: shape)
            .opacity(item.status == .sent ? 1 : 0.6)
            .contentShape(.contextMenuPreview, shape)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(mine ? "Ty: \(item.message.body ?? "")" : "\(senderName(item.message)): \(item.message.body ?? "")")
            .accessibilityValue(accessibilityValue(item.message))
            .accessibilityActions {
                if let reply = item.message.replyTo {
                    Button("Přejít na citovanou zprávu") { scrollToOriginal(reply.id) }
                }
            }
        }
    }

    /// Citace v bublině; klepnutí odscrolluje k originálu, když je načtený.
    private func quote(_ reply: SocialReplyPreview, mine: Bool) -> some View {
        Button { scrollToOriginal(reply.id) } label: {
            HStack(spacing: 8) {
                Capsule()
                    .fill(mine ? Color.black.opacity(0.35) : Theme.brand)
                    .frame(width: 3)
                VStack(alignment: .leading, spacing: 1) {
                    Text(quoteName(reply))
                        .font(.caption.weight(.bold))
                    Text(reply.deleted ? "Zpráva byla smazána" : (reply.body ?? ""))
                        .font(.caption)
                        .italic(reply.deleted)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                .foregroundStyle(mine ? .black.opacity(0.7) : .white.opacity(0.7))
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background((mine ? Color.black : Color.white).opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// Kdo zprávu poslal (ve skupině autor, jinak druhý hráč).
    private func senderName(_ message: SocialMessage) -> String {
        (message.author ?? other).displayName
    }

    private func quoteName(_ reply: SocialReplyPreview) -> String {
        reply.mine ? "Ty" : (reply.authorName ?? other.displayName)
    }

    /// Pro VoiceOver: na co zpráva odpovídá a jestli je upravená.
    private func accessibilityValue(_ message: SocialMessage) -> String {
        var parts: [String] = []
        if let reply = message.replyTo {
            parts.append("Odpověď na \(quoteName(reply)): \(reply.deleted ? "Zpráva byla smazána" : (reply.body ?? ""))")
        }
        if message.edited { parts.append("upraveno") }
        return parts.joined(separator: ", ")
    }

    /// Akce zprávy: kontextové menu (podržení) i akce VoiceOveru.
    @ViewBuilder
    private func messageActions(_ item: SocialChatModel.ChatItem) -> some View {
        // Zástupná bublina „Smazal jsi jen pro sebe“ nemá žádné akce (ani kontextové menu).
        let sent = item.status == .sent && !item.message.hiddenForMe
        // Upravená zpráva: nahoře v nabídce kdy (jen informace, ne akce).
        if item.message.edited, !item.message.deleted, let edited = SocialChatEditedIcon.editedAt(item.message) {
            Section {
                Label("Upraveno \(Self.label(edited).lowercasedFirst)", systemImage: "pencil")
            }
        }
        if Self.canReact(item) {
            Menu {
                Section("Emoji") {
                    ForEach(SocialMessageReaction.emoji, id: \.self) { emoji in
                        Button(emoji) { Task { await model.react(item, emoji) } }
                    }
                }
                Section("Šipkařské") {
                    ForEach(SocialMessageReaction.dart, id: \.key) { reaction in
                        Button(reaction.title, systemImage: reaction.icon) { Task { await model.react(item, reaction.key) } }
                    }
                }
            } label: {
                Label("Reagovat", systemImage: "face.smiling")
            }
        }
        if Self.canReply(item) {
            Button("Odpovědět", systemImage: "arrowshape.turn.up.left") { startReply(item) }
        }
        if let body = item.message.displayText, !body.isEmpty, !item.message.deleted, !item.message.hiddenForMe {
            Button("Kopírovat", systemImage: "doc.on.doc") { UIPasteboard.general.string = body }
        }
        if SocialChatModel.canEdit(item) {
            Button("Upravit", systemImage: "pencil") { startEdit(item) }
        }
        if sent {
            Button("Smazat", systemImage: "trash", role: .destructive) { askDelete(item) }
        }
        if sent, !item.message.mine, !item.message.deleted {
            Button(SafetyText.menuReport, systemImage: "flag") {
                reporting = ReportItem(target: .message(item.message.id))
            }
        }
    }

    /// Odznak „upraveno“ jen u textové zprávy, která je vidět (ne smazaná, ne příloha).
    private static func showsEditedBadge(_ item: SocialChatModel.ChatItem) -> Bool {
        let message = item.message
        return message.edited && !message.deleted && !message.hiddenForMe && message.attachment == nil && item.outgoing == nil
    }

    /// Reagovat jde na odeslanou, nesmazanou zprávu v přijaté konverzaci.
    private static func canReact(_ item: SocialChatModel.ChatItem) -> Bool {
        item.status == .sent && !item.message.deleted && !item.message.hiddenForMe && !item.message.id.hasPrefix("local-")
    }

    private static func canReply(_ item: SocialChatModel.ChatItem) -> Bool {
        item.status == .sent && !item.message.deleted && !item.message.hiddenForMe && item.message.body != nil
    }

    /// Tah bubliny doprava = odpověď. Začne jen vodorovný tah, svislý scroll a návrat zpět od okraje běží dál.
    /// Cizí zpráva: tah doprava = odpověď. Moje zpráva: tah doleva odkryje bublinku stavu,
    /// tah ještě dál (za `mineReplyThreshold`) = odpověď.
    private func replySwipe(_ item: SocialChatModel.ChatItem, canReply: Bool, reveal: Bool) -> ReplySwipeGesture {
        let mine = item.message.mine
        return ReplySwipeGesture(enabled: !mine && canReply, leftward: mine && (reveal || canReply)) { dx in
            swipeId = item.id
            if mine {
                let pull = max(0, -dx)
                // Bez odpovědi se tah zastaví (tlumeně) u bublinky, s odpovědí až za prahem odpovědi.
                let limit = canReply ? Self.mineReplyThreshold : Self.statusRevealWidth
                let crossed = -swipeOffset >= Self.mineReplyThreshold
                swipeOffset = -(pull <= limit ? pull : limit + (pull - limit) * 0.2)
                if canReply, !crossed, -swipeOffset >= Self.mineReplyThreshold { replyPulse += 1 }
                return
            }
            guard dx >= 0 else { swipeOffset = 0; return }
            let crossed = swipeOffset >= Self.replySwipeThreshold
            // Za prahem se tah tlumí.
            let limited = max(0, dx)
            swipeOffset = limited <= Self.replySwipeThreshold ? limited : Self.replySwipeThreshold + (limited - Self.replySwipeThreshold) * 0.2
            if !crossed, swipeOffset >= Self.replySwipeThreshold { replyPulse += 1 }
        } onEnded: {
            guard swipeId == item.id else { return }
            if mine ? (canReply && -swipeOffset >= Self.mineReplyThreshold) : swipeOffset >= Self.replySwipeThreshold {
                startReply(item)
            }
            withAnimation(.snappy) { swipeOffset = 0 }
            swipeId = nil
        }
    }

    private func scrollToOriginal(_ messageId: String) {
        guard let target = model.messages.first(where: { $0.message.id == messageId }) else { return }
        withAnimation(.snappy) { position.scrollTo(id: target.id, anchor: .center) }
        // Programový posun mění polohu bez fáze „prstem“: stav „dole“ se převezme po dojetí.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            atBottom = geometryAtBottom
        }
    }

    /// Skok na zprávu z hledání: po návratu do chatu dotáhne starší stránky, odscrolluje a zprávu rozsvítí.
    private func jump(to message: SocialMessage) async {
        // Počkat, až dojede animace návratu.
        try? await Task.sleep(for: .milliseconds(450))
        guard await model.reveal(cursor: message.cursor) else { return }
        try? await Task.sleep(for: .milliseconds(80))
        scrollToOriginal(message.id)
        try? await Task.sleep(for: .milliseconds(350))
        withAnimation(.snappy) { flashId = message.id }
        try? await Task.sleep(for: .milliseconds(1300))
        withAnimation(.easeOut(duration: 0.5)) { if flashId == message.id { flashId = nil } }
    }

    /// Volba smazání až po zavření kontextového menu (jinak první klepnutí v nabídce může propadnout).
    private func askDelete(_ item: SocialChatModel.ChatItem) {
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            deleting = item
        }
    }

    private func startReply(_ item: SocialChatModel.ChatItem) {
        model.editing = nil
        model.replyingTo = item.message
        focused = true
    }

    private func startEdit(_ item: SocialChatModel.ChatItem) {
        model.replyingTo = nil
        model.sendError = nil
        // Rozepsaný text se schová jen při prvním vstupu do úpravy (ne při přepnutí na jinou zprávu).
        if model.editing == nil { draftBeforeEdit = text }
        model.editing = item.message
        text = item.message.body ?? ""
        focused = true
    }

    /// Stav pod mou zprávou: odesílá se → odesláno → přečteno; bez internetu „čeká na připojení“.
    /// „Přečteno“ jen pod poslední mou zprávou s `cursor <= otherLastReadCursor`; čekající ukazuje každá.
    private func delivery(_ item: SocialChatModel.ChatItem, lastMine: String?, read: String?) -> SocialChatDeliveryStatus.State? {
        guard item.message.mine else { return nil }
        switch item.status {
        case .waiting: return .waiting
        case .sending: return .sending
        case .failed: return nil
        case .sent:
            // Každá moje zpráva zná svůj stav (ukáže se tahem doleva), přečtené jsou všechny po kurzor.
            if let cursor = model.otherLastReadCursor, item.message.cursor <= cursor { return .read }
            return .sent
        }
    }

    private var waitingCount: Int { model.messages.count { $0.status == .waiting } }

    private var lastMineId: String? { model.messages.last { $0.message.mine }?.id }

    private var readItemId: String? {
        guard let read = model.otherLastReadCursor else { return nil }
        return model.messages.last { $0.message.mine && $0.status == .sent && $0.message.cursor <= read }?.id
    }

    /// Horní řádek starší historie: ukazatel, nebo po chybě „Zkusit znovu“.
    @ViewBuilder
    private var olderRow: some View {
        if olderFailed {
            Button {
                olderFailed = false
                loadOlderIfNeeded()
            } label: {
                Label("Starší zprávy se nenačetly. Zkusit znovu", systemImage: "arrow.clockwise")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)
        } else {
            ProgressView().tint(.white).padding(.vertical, 12)
                .frame(maxWidth: .infinity)
        }
    }

    /// Prázdný nový chat: kdo to je a co napsat.
    private var intro: some View {
        VStack(spacing: 10) {
            if model.isGroup {
                SocialGroupAvatar(title: model.group?.title ?? "", photo: model.group?.avatar, size: 72)
            } else {
                SocialAvatar(author: other, size: 72)
            }
            Text(model.group?.title ?? other.displayName)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text(model.isGroup ? SocialGroupFormat.members(model.group?.memberCount ?? 0) : "@\(other.username)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.5))
            if let error = model.error {
                Text(error)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
            } else if model.canMessage {
                Text(model.isGroup ? "Napiš skupině první zprávu." : "Napiš první zprávu. Třeba se domluvíte na zápas.")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
        .padding(.horizontal, 24)
    }

    // MARK: Spodní lišta

    private var bottomBar: some View {
        let content = AnyView(VStack(spacing: 8) {
            if model.incomingRequest {
                requestBar
            }
            if let closed = model.closedReason {
                barNotice(closed, icon: "bubble.left.and.exclamationmark.bubble.right")
            } else if !model.canMessage {
                barNotice(model.blockReason ?? "Tomuto hráči teď nelze psát.", icon: "lock.fill")
            } else if model.loaded {
                barNotices
                barAttachments
                composer
            }
        })
        return content
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .animation(.snappy, value: model.sendError)
        .animation(.snappy, value: model.notice)
        .animation(.snappy, value: model.incomingRequest)
        .animation(.snappy, value: draft)
        .animation(.snappy, value: mediaNotice)
        .animation(.snappy, value: preparingMedia)
        .animation(.snappy, value: model.editing?.id)
        .sensoryFeedback(.selection, trigger: model.editing?.id) { _, new in new != nil }
        .sensoryFeedback(trigger: mediaNotice) { _, new in new == nil ? nil : .error }
        // Volba smazání ukotvená dole u pole (na iPhonu jako spodní nabídka), ne u celé obrazovky nahoře.
        .confirmationDialog("Smazat zprávu?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible, presenting: deleting) { item in
            Button("Smazat jen pro mě", role: .destructive) {
                Task { await model.hideForMe(item.message.id) }
            }
            if item.message.mine, !item.message.deleted {
                Button("Smazat pro všechny", role: .destructive) {
                    Task { await model.delete(item.message.id) }
                }
            }
            Button("Zrušit", role: .cancel) {}
        } message: { item in
            Text(item.message.mine && !item.message.deleted
                 ? "Smazání jen pro tebe druhý nepozná. Po smazání pro všechny uvidíte oba „Zpráva byla smazána“."
                 : "Zpráva zmizí jen u tebe, \(other.displayName) ji uvidí dál.")
        }
    }

    /// Offline lišta, potvrzení a chyba odeslání. Zabalené zvlášť kvůli zásobníku (viz `body`).
    private var barNotices: AnyView {
        AnyView(Group {
            if !network.online || waitingCount > 0 {
                SocialChatOfflineBar(online: network.online, waiting: waitingCount)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if let notice = model.notice {
                Label(notice, systemImage: "checkmark.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.positive)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
                    .transition(.opacity)
                    .task(id: notice) {
                        try? await Task.sleep(for: .seconds(2.5))
                        model.notice = nil
                    }
            }
            if let sendError = model.sendError {
                Text(sendError)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
                    .transition(.opacity)
            }
        })
    }

    /// Odpověď nebo úprava, upozornění k médiím a rozepsaná příloha.
    private var barAttachments: AnyView {
        AnyView(Group {
            composerContext
            if let mediaNotice {
                SocialChatNoticeCard(notice: mediaNotice, onPickAnother: {
                    self.mediaNotice = nil
                    pickingMedia = true
                }, onClose: { self.mediaNotice = nil })
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            } else if preparingMedia {
                SocialChatPreparingCard(isVideo: preparingVideo, onCancel: cancelPrepare)
                    .transition(.opacity)
            }
            if let draft, model.editing == nil {
                SocialChatDraftAttachment(attachment: draft) { replaceDraft(nil) }
                    .transition(.opacity)
            }
        })
    }

    /// Lišta nad polem: citace, na kterou odpovídám, nebo „Úprava zprávy“; ✕ ji zruší.
    @ViewBuilder
    private var composerContext: some View {
        if let editing = model.editing {
            SocialChatEditBar(original: editing.body ?? "", createdAt: editing.createdAt) {
                model.editing = nil
                model.sendError = nil
            }
            .transition(.opacity.combined(with: .move(edge: .bottom)))
        } else if let reply = model.replyingTo {
            contextBar(icon: "arrowshape.turn.up.left.fill", title: reply.mine ? "Ty" : other.displayName,
                       detail: reply.body ?? "", cancelLabel: "Zrušit odpověď") {
                model.replyingTo = nil
            }
        }
    }

    private func contextBar(icon: String, title: String, detail: String, cancelLabel: String, cancel: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.brand)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Button(action: cancel) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(cancelLabel)
        }
        .padding(.leading, 14)
        .frame(minHeight: 44)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        // Bez animace výšky: spodní odsazení skočí jednou a seznam se srovná dolů jedním posunem.
        .transition(.opacity)
    }

    /// Prázdné pole bez přílohy a úpravy: místo odeslání je mikrofon.
    private var showsMic: Bool {
        recorder.recording || (model.editing == nil && draft == nil && !preparingMedia
            && text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    private var composer: some View {
        let editing = model.editing != nil
        let empty = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && (draft == nil || editing)
        return HStack(alignment: .bottom, spacing: 8) {
            if recorder.recording {
                SocialChatRecordingBar(recorder: recorder, dragX: voiceDrag.width, locked: voiceLocked, onCancel: cancelVoice)
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
            } else {
                textRow(editing: editing)
                    .transition(.opacity)
            }
            if showsMic {
                micButton
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            } else {
                sendButton(editing: editing, empty: empty)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.22), value: showsMic)
        .animation(.snappy(duration: 0.22), value: recorder.recording)
        .overlay(alignment: .bottomTrailing) {
            if voiceHint {
                Text("Podrž a mluv, puštěním odešleš")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .glassEffect(.regular, in: Capsule())
                    .offset(y: -54)
                    .transition(.opacity.combined(with: .scale(scale: 0.8, anchor: .bottomTrailing)))
                    .allowsHitTesting(false)
            }
        }
        .animation(.snappy, value: voiceHint)
        .sensoryFeedback(.impact(weight: .medium), trigger: recorder.recording) { _, new in new }
        .sensoryFeedback(.warning, trigger: voiceCancelPulse)
        .sensoryFeedback(.success, trigger: voiceLockPulse)
        .onChange(of: recorder.reachedLimit) { _, _ in finishVoice() }
    }

    private func textRow(editing: Bool) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            if !editing {
                attachMenu
                    .transition(.opacity.combined(with: .scale(scale: 0.6)))
            }
            TextField(draft == nil ? "Zpráva" : "Popisek", text: $text, axis: .vertical)
                .lineLimit(1...5)
                .font(.body)
                .foregroundStyle(.white)
                .tint(Theme.brand)
                .focused($focused)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: 44)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(Theme.brand.opacity(editing ? 0.7 : 0), lineWidth: 1.5)
                        .allowsHitTesting(false)
                }
                .onChange(of: text) { _, new in
                    if new.count > Self.maxLength { text = String(new.prefix(Self.maxLength)) }
                    // Úprava staré zprávy není psaní nové.
                    if model.editing == nil { model.typingChanged(new) }
                }
        }
    }

    private func sendButton(editing: Bool, empty: Bool) -> some View {
            Button(action: send) {
                HStack(spacing: 5) {
                    Image(systemName: editing ? "checkmark" : "arrow.up")
                        .font(.system(size: editing ? 15 : 17, weight: .bold))
                    if editing {
                        Text("Uložit")
                            .font(.subheadline.weight(.bold))
                            .transition(.opacity.combined(with: .scale(scale: 0.6, anchor: .leading)))
                    }
                }
                .foregroundStyle(empty ? .white.opacity(0.4) : .black)
                .padding(.horizontal, editing ? 14 : 0)
                .frame(minWidth: 44, minHeight: 44)
                .background(empty ? AnyShapeStyle(.white.opacity(0.1)) : AnyShapeStyle(Theme.brand), in: Capsule())
            }
            .buttonStyle(SocialTileStyle())
            .disabled(empty || savingEdit || preparingMedia)
            .accessibilityLabel(editing ? "Uložit úpravu" : "Odeslat")
            // Podržení: poslat text s efektem (180, Bullseye…).
            .contextMenu {
                if !editing, !empty, draft == nil {
                    Section("Poslat s efektem") {
                        ForEach(SocialMessageEffect.selectable, id: \.key) { item in
                            Button(item.title, systemImage: item.icon) { send(effect: item.key) }
                        }
                    }
                }
            }
    }

    /// Mikrofon: podržet = nahrávat, pustit = odeslat, doleva = zrušit, nahoru = zamknout.
    /// Po zamčení je z něj tlačítko odeslání.
    @ViewBuilder
    private var micButton: some View {
        if voiceLocked {
            Button(action: finishVoice) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 44, height: 44)
                    .background(Theme.brand, in: Circle())
            }
            .buttonStyle(SocialTileStyle())
            .accessibilityLabel("Odeslat hlasovou zprávu")
        } else {
            Image(systemName: "mic.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(recorder.recording ? .clear : .white)
                .frame(width: 44, height: 44)
                .glassEffect(.regular, in: .circle)
                .contentShape(Circle())
                .overlay {
                    if recorder.recording {
                        SocialChatRecordingMic(level: recorder.level, drag: voiceDrag, locked: voiceLocked)
                            .transition(.scale(scale: 0.4).combined(with: .opacity))
                    }
                }
                .gesture(micGesture)
                .accessibilityLabel("Nahrát hlasovou zprávu")
                .accessibilityHint("Podrž a mluv, puštěním odešleš")
                .accessibilityAction { voiceAccessibilityToggle() }
        }
    }

    private var micGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                // Jedno stisknutí = jeden pokus o nahrávání (i když po zamčení prst ještě jede).
                if !voicePressed {
                    voicePressed = true
                    if !recorder.recording { beginVoice() }
                }
                guard recorder.recording, !voiceLocked else { return }
                voiceDrag = CGSize(width: min(0, value.translation.width), height: min(0, value.translation.height))
                if value.translation.width < -110 {
                    // Prst pořád drží: nové nahrávání začne až dalším stisknutím.
                    cancelVoice(keepPress: true)
                } else if value.translation.height < -80 {
                    voiceLocked = true
                    voiceDrag = .zero
                    voiceLockPulse += 1
                }
            }
            .onEnded { _ in
                voicePressed = false
                guard !voiceLocked else { return }
                voiceDrag = .zero
                if recorder.recording { finishVoice() }
            }
    }

    /// Id výzvy v kartě zprávy (pro stav „probíhá akce“).
    static func battleId(_ message: SocialMessage) -> String? {
        switch message.attachment {
        case .battle(let b)?, .battleResult(let b)?: b.battleId
        case .duel(let d)?, .duelResult(let d)?: d.duelId
        case .watch(let w)?: w.watchId
        default: nil
        }
    }

    /// Volba z menu „+“: menu se zavře a další okno se otevře až potom (dvě prezentace naráz SwiftUI neumí).
    func composePicked(_ item: SocialChatComposeItem) {
        picker = nil
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            switch item {
            case .media:
                mediaNotice = nil
                pickingMedia = true
            case .invite: picker = .invite
            case .battle: picker = .battle
            case .duel: picker = .duel
            case .statistics: picker = .statistics
            case .match: picker = .match
            case .checkout: picker = .checkout
            case .achievement: picker = .achievement
            case .watch: picker = .watch
            }
        }
    }

    /// „+“ vedle pole: bottom sheet s klasickými zprávami a Dartiqo funkcemi.
    private var attachMenu: some View {
        Button {
            focused = false
            picker = .compose
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .opacity(preparingMedia ? 0.4 : 1)
                .frame(width: 44, height: 44)
            .glassEffect(.regular.interactive(), in: .circle)
        }
        .disabled(preparingMedia)
        .accessibilityLabel("Přidat přílohu")
    }

    private var requestBar: some View {
        VStack(spacing: 10) {
            Text("\(other.displayName) ti chce poslat zprávu. Dokud žádost nepřijmeš, neuvidí, že sis ji přečetl.")
                .font(.footnote.weight(.medium))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
            HStack(spacing: 8) {
                requestButton("Přijmout", prominent: true) { Task { await model.accept() } }
                requestButton("Smazat") { confirmDecline = true }
                requestButton("Zablokovat", destructive: true) { confirmBlock = other }
            }
        }
        .padding(12)
        .background(SocialCardBackground())
    }

    private func requestButton(_ title: String, prominent: Bool = false, destructive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(prominent ? .black : (destructive ? .red : .white))
                .frame(maxWidth: .infinity, minHeight: 40)
                .background {
                    if prominent {
                        Capsule().fill(Theme.brand)
                    } else {
                        Capsule().fill(.white.opacity(0.06)).glassEffect(.regular, in: .capsule)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(SocialTileStyle())
    }

    private func barNotice(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.white.opacity(0.6))
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 12)
            .glassEffect(.regular, in: .capsule)
    }

    // MARK: Akce

    private func beginVoice() {
        switch SocialVoiceRecorder.permission {
        case .undetermined:
            // Systémový dotaz přeruší držení; po povolení se drží znovu.
            Task {
                if await SocialVoiceRecorder.requestPermission() { showVoiceHint() }
            }
        case .denied:
            model.sendError = "Hlasovou zprávu nahraješ, až povolíš mikrofon v Nastavení → Dartiqo."
        case .granted:
            SocialVoicePlayer.shared.stop()
            focused = false
            voiceHint = false
            model.sendError = nil
            guard !recorder.start() else { return }
            // Zvuk po přehrávání nebo předchozí nahrávce ještě dobíhá: za chvilku znovu, pokud prst pořád drží.
            Task {
                try? await Task.sleep(for: .milliseconds(200))
                guard voicePressed, !recorder.recording else { return }
                if !recorder.start() {
                    model.sendError = "Mikrofon se nepodařilo spustit. Zkus to znovu."
                }
            }
        }
    }

    /// Pošle nahrávku; příliš krátká (krátké klepnutí) se zahodí a ukáže se nápověda.
    private func finishVoice() {
        let wasLocked = voiceLocked
        voiceLocked = false
        voicePressed = false
        voiceDrag = .zero
        guard let result = recorder.finish() else {
            if !wasLocked { showVoiceHint() }
            return
        }
        sentPulse += 1
        Task { await model.send(.voice(result.url, durationMs: result.durationMs, waveform: result.waveform)) }
    }

    private func cancelVoice() {
        cancelVoice(keepPress: false)
    }

    private func cancelVoice(keepPress: Bool) {
        guard recorder.recording else { return }
        recorder.cancel()
        voiceLocked = false
        if !keepPress { voicePressed = false }
        voiceDrag = .zero
        voiceCancelPulse += 1
    }

    /// VoiceOver: první dvojí klepnutí začne zamčené nahrávání, druhé odešle.
    private func voiceAccessibilityToggle() {
        if recorder.recording {
            finishVoice()
        } else {
            beginVoice()
            if recorder.recording { voiceLocked = true }
        }
    }

    private func showVoiceHint() {
        voiceHint = true
        voiceHintTask?.cancel()
        voiceHintTask = Task {
            try? await Task.sleep(for: .seconds(2.2))
            guard !Task.isCancelled else { return }
            voiceHint = false
        }
    }

    private func send(effect: SocialMessageEffect.Key) {
        let body = text
        guard !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, model.editing == nil, draft == nil else { return }
        model.typingChanged("")
        text = ""
        sentPulse += 1
        Task { await model.send(body, effect: effect) }
    }

    private func send() {
        let body = text
        mediaNotice = nil
        if model.editing == nil { model.typingChanged("") }
        if let attachment = draft, model.editing == nil {
            draft = nil
            text = ""
            sentPulse += 1
            Task { await model.send(attachment, caption: body) }
            return
        }
        guard !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        if model.editing != nil {
            // Úprava: text zůstane v poli, dokud ji server nepřijme (při chybě se dá opravit).
            guard !savingEdit else { return }
            savingEdit = true
            Task {
                _ = await model.saveEdit(body)
                savingEdit = false
            }
            return
        }
        text = ""
        sentPulse += 1
        Task { await model.send(body) }
    }

    /// Po zablokování konverzace zmizí ze seznamu a chat se zavře.
    private func block(_ author: SocialAuthor) {
        Task {
            // Příchozí žádost se smaže ještě před blokací (po ní by server konverzaci nenašel),
            // aby se po odblokování znovu neobjevila.
            if model.incomingRequest { _ = await model.decline() }
            guard await SafetyCenter.shared.setBlocked(author, true) else { return }
            model.stop()
            if let id = model.conversationId { SocialMessagesModel.shared.remove(id) }
            dismiss()
        }
    }

    /// Chat je vidět a aplikace v popředí: polling a označení „otevřený“.
    private func resume() {
        guard scenePhase == .active else { return }
        markVisible()
        model.start()
    }

    private func pause() {
        model.stop()
        model.leave()
        clearVisible()
    }

    /// Starší zprávy, když je horní ukazatel vidět. Po načtení zůstane nahoře stejná zpráva
    /// a když stránka obrazovku nevyplní (ukazatel je pořád vidět), načte se hned další.
    private func loadOlderIfNeeded() {
        guard initialScrolled, model.hasMore, olderVisible, !loadingOlder, !olderFailed,
              let anchor = model.messages.first?.id else { return }
        loadingOlder = true
        Task {
            await model.loadOlder()
            if model.messages.first?.id != anchor {
                position.scrollTo(id: anchor, anchor: .top)
            }
            // Rozložení a onDisappear ukazatele doběhnou, pak se rozhodne o další stránce.
            try? await Task.sleep(for: .milliseconds(100))
            let progressed = model.messages.first?.id != anchor
            loadingOlder = false
            if progressed {
                loadOlderIfNeeded()
            } else if model.hasMore {
                // Síť selhala: nečekat se zaseknutým ukazatelem, nabídnout opakování.
                olderFailed = true
            }
        }
    }

    private func markVisible() {
        SocialChatModel.visibleConversationId = model.conversationId
        SocialChatModel.visibleOtherPublicId = other.publicId
    }

    private func clearVisible() {
        guard SocialChatModel.visibleOtherPublicId == other.publicId else { return }
        SocialChatModel.visibleConversationId = nil
        SocialChatModel.visibleOtherPublicId = nil
    }

    // MARK: Oddělovače

    /// Zlom mezi zprávami: jiný den nebo pauza delší než 1 h.
    /// Zprávy od stejného odesílatele (ve skupině podle autora).
    static func sameSender(_ message: SocialMessage, _ previous: SocialMessage?) -> Bool {
        guard let previous, message.mine == previous.mine else { return false }
        return message.mine || message.author?.publicId == previous.author?.publicId
    }

    static func breaks(_ message: SocialMessage, _ previous: SocialMessage?) -> Bool {
        guard let previous else { return true }
        let date = SocialDate.parse(message.createdAt)
        let before = SocialDate.parse(previous.createdAt)
        return !Calendar.current.isDate(date, inSameDayAs: before) || date.timeIntervalSince(before) > pauseGap
    }

    /// Text oddělovače před zprávou, nebo `nil`, když na sebe navazují.
    static func separator(before message: SocialMessage, previous: SocialMessage?) -> String? {
        guard breaks(message, previous) else { return nil }
        return label(SocialDate.parse(message.createdAt))
    }

    /// „Dnes 14:05“, „Včera 9:30“, „pondělí 18:00“, jinak datum.
    static func label(_ date: Date, now: Date = .now) -> String {
        let calendar = Calendar.current
        let time = date.formatted(Date.FormatStyle(locale: czech).hour().minute())
        if calendar.isDateInToday(date) { return "Dnes \(time)" }
        if calendar.isDateInYesterday(date) { return "Včera \(time)" }
        if now.timeIntervalSince(date) < 6 * 86_400 {
            return "\(date.formatted(Date.FormatStyle(locale: czech).weekday(.wide))) \(time)"
        }
        let sameYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
        return date.formatted(Date.FormatStyle(locale: czech).day().month(.wide).year(sameYear ? .omitted : .defaultDigits).hour().minute())
    }

    /// Oddělovače jsou česky bez ohledu na jazyk systému (celá aplikace je česká).
    private static let czech = Locale(identifier: "cs_CZ")
    /// Jak blízko konce se ještě počítá „jsem dole“.
    private static let bottomSlack: CGFloat = 80
}

/// Vodorovný tah doprava na bublině (odpověď). UIKit pan začne jen při převážně vodorovném pohybu doprava.
/// Soužití s ostatními gesty:
/// - svislý scroll: pan chatu čeká jen na rozhodnutí tohoto gesta (to při svislém pohybu hned selže)
///   a tah se zruší, jakmile po prvních ~10 pt převládne svislý pohyb;
/// - „zpět“ od levého okraje: systémové gesto vyhrává (u okraje tah nezačne a čeká se na jeho selhání);
/// - podržení (kontextové menu) a klepnutí na citaci: bez pohybu tah vůbec nezačne.
struct ReplySwipeGesture: UIGestureRecognizerRepresentable {
    var enabled: Bool
    /// Tah doleva (odkrytí stavu mé zprávy).
    var leftward = false
    var onChanged: (CGFloat) -> Void
    var onEnded: () -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        pan.maximumNumberOfTouches = 1
        context.coordinator.enabled = enabled
        context.coordinator.leftward = leftward
        return pan
    }

    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) {
        context.coordinator.enabled = enabled
        context.coordinator.leftward = leftward
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        switch recognizer.state {
        case .began, .changed:
            let t = recognizer.translation(in: recognizer.view)
            if Coordinator.verticalTakesOver(t) {
                // Zrušení: stav přejde na .cancelled a akce se zavolá znovu (onEnded).
                recognizer.isEnabled = false
                recognizer.isEnabled = true
                return
            }
            onChanged(t.x)
        case .ended, .cancelled, .failed: onEnded()
        default: break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var enabled = true
        var leftward = false
        /// Šířka pásu u levého okraje, kde začíná systémové „zpět“.
        static let edge: CGFloat = 28
        /// Po kolika bodech pohybu se rozhoduje, jestli převládl svislý směr.
        static let decideAfter: CGFloat = 10

        /// Svislý pohyb převládl (po prvních ~10 pt): tah na odpověď se ruší.
        static func verticalTakesOver(_ t: CGPoint) -> Bool {
            hypot(t.x, t.y) >= decideAfter && abs(t.y) > abs(t.x)
        }

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard enabled || leftward, let pan = recognizer as? UIPanGestureRecognizer else { return false }
            if let window = pan.view?.window, pan.location(in: window).x < Self.edge { return false }
            let v = pan.velocity(in: pan.view)
            guard abs(v.x) > abs(v.y) * 2 else { return false }
            return v.x > 0 ? enabled : leftward
        }

        /// Nikdy současně s jiným gestem (scroll, zpět, kontextové menu).
        func gestureRecognizer(_ recognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            false
        }

        /// „Zpět“ od okraje má přednost: tah začne, až systémové gesto selže.
        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRequireFailureOf other: UIGestureRecognizer) -> Bool {
            // Gesto „zpět“ celým obsahem naopak čeká na nás (níž), tady by vznikl cyklus.
            other is UIScreenEdgePanGestureRecognizer && !Self.isContentPop(other, from: recognizer)
        }

        /// Pan scrollu počká na rozhodnutí tahu (při svislém pohybu selže hned v `shouldBegin`),
        /// jinak by svislý scroll view sebral i vodorovný tah.
        /// - Pan scrollu počká na rozhodnutí tahu (při svislém pohybu selže hned v `shouldBegin`),
        ///   jinak by svislý scroll view sebral i vodorovný tah.
        /// - „Zpět“ tahem kdekoli po obsahu (iOS 26, `interactiveContentPopGestureRecognizer`) počká,
        ///   až tah na bublině selže: tah doprava po bublině odpovídá, po prázdném místě dál vrací zpět.
        ///   Okrajové „zpět“ (`interactivePopGestureRecognizer`, levých 28 pt) zůstává, tam tah nezačne.
        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            if Self.isContentPop(other, from: recognizer) { return true }
            return other is UIPanGestureRecognizer && other.view is UIScrollView && !(other is UIScreenEdgePanGestureRecognizer)
        }

        /// Je `other` gesto „zpět“ celým obsahem navigace, ve které bublina leží?
        static func isContentPop(_ other: UIGestureRecognizer, from recognizer: UIGestureRecognizer) -> Bool {
            guard let nav = navigationController(of: recognizer.view) else { return false }
            return other === nav.interactiveContentPopGestureRecognizer
        }

        /// Navigace nad view (řetězec responderů hosting view → view controller → navigation controller).
        private static func navigationController(of view: UIView?) -> UINavigationController? {
            var responder: UIResponder? = view
            while let current = responder {
                if let controller = current as? UIViewController {
                    return controller as? UINavigationController ?? controller.navigationController
                }
                responder = current.next
            }
            return nil
        }
    }
}

#if DEBUG
// MARK: - Náhledy

enum SocialChatPreviewData {
    typealias Item = SocialChatModel.ChatItem

    static func item(_ id: Int, mine: Bool, _ body: String?, ago seconds: TimeInterval, status: Item.Status = .sent,
                     edited: Bool = false, replyTo: SocialReplyPreview? = nil) -> Item {
        var message = SocialMessagesPreviewData.message(id, mine: mine, body, ago: seconds)
        message.edited = edited
        message.replyTo = replyTo
        return Item(message: message, status: status)
    }

    @MainActor static func chat(with other: SocialAuthor = SocialMessagesPreviewData.anna, id: String? = "c1") -> SocialChatModel {
        let model = SocialChatModel(other: other, conversationId: id, api: nil)
        model.preview([
            item(1, mine: false, "Ahoj! Viděla jsem tvůj zápas, ta 180 na konci byla parádní.", ago: 30 * 3600),
            item(2, mine: true, "Díky! Konečně to sedlo 🎯", ago: 30 * 3600 - 60),
            item(3, mine: false, nil, ago: 30 * 3600 - 120),
            item(4, mine: false, "Dáme dnes večer 501?", ago: 2 * 3600),
            item(5, mine: true, "Jasně, v osm?", ago: 2 * 3600 - 30, edited: true,
                 replyTo: SocialReplyPreview(id: "m4", mine: false, authorName: nil, body: "Dáme dnes večer 501?", deleted: false)),
            item(6, mine: true, "Pošlu pozvánku do online hry.", ago: 2 * 3600 - 20),
            item(7, mine: false, "Platí 👍", ago: 600),
            item(8, mine: true, "Super, těším se.", ago: 120),
            item(9, mine: true, "A vezmi si své šipky 😄", ago: 60, status: .failed)
        ], otherLastReadCursor: 8, sendError: "Zpráva obsahuje nepovolený výraz.")
        return model
    }

    @MainActor static func request() -> SocialChatModel {
        let other = SocialAuthor(publicId: "p-x", username: "xdarts", first: "Karel", last: "Svoboda", photo: nil)
        let model = SocialChatModel(other: other, conversationId: "r1", api: nil)
        model.preview([
            item(1, mine: false, "Ahoj! Viděl jsem tvůj checkout 121, jak to trénuješ? Rád bych si někdy zahrál online.", ago: 600)
        ], incomingRequest: true)
        return model
    }
}

#Preview("Chat") {
    NavigationStack { SocialChatView(model: SocialChatPreviewData.chat()) }
        .environment(SocialSwitch())
        .preferredColorScheme(.dark)
}

#Preview("Žádost") {
    NavigationStack { SocialChatView(model: SocialChatPreviewData.request()) }
        .environment(SocialSwitch())
        .preferredColorScheme(.dark)
}
#endif
