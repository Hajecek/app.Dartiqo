import SwiftUI

/// Nový příspěvek. Kostra společná všem druhům: nahoře lišta se Zavřít, ikonou druhu
/// a Přidat, pod ní tvůj avatar, publikum a text jako ve vlákně, pod textem formulář
/// druhu (Příspěvek, Anketa, Kvíz, This or That, Zápas, Úspěch). Dole nad klávesnicí plovoucí dok s počtem znaků.
struct SocialComposerView: View {
    /// Po zveřejnění nový příspěvek, při úpravě příspěvek tak, jak ho vrátil server.
    var onPosted: (SocialPost) -> Void

    /// Úprava vlastního příspěvku (nil = nový). Média a formulář druhu jsou jen pro čtení,
    /// pole mimo `editable` zamčená.
    private let editingPost: SocialPost?
    /// Co server dovolí změnit (u nového příspěvku všechno).
    private var editable: Set<SocialPostEdit.Field> {
        editingPost.map(SocialPostEdit.editable) ?? Set(SocialPostEdit.Field.allCases)
    }

    /// Uložený koncept, ve kterém se pokračuje (otevřený přes Koncepty): jeho id se použije
    /// při novém uložení a po zveřejnění se koncept smaže.
    @State private var saved: SocialSavedDraft?
    /// Při zavření rozepsaného příspěvku nabídnout „Uložit koncept“. Úprava koncepty nenabízí.
    private var offersDrafts: Bool { editingPost == nil }

    /// Druh, jehož formulář composer ukazuje (.post, .poll, .quiz, .thisOrThat, .challenge, .findOpponent, .match nebo .achievement).
    /// Drží ho `draft.kind`, u nového příspěvku ho mění pruh druhů dole.
    private var kind: SocialPostKind { draft.kind }
    /// Pruh druhů nad dokem: jen u nového příspěvku. Úprava, koncept a sdílený zápas mají druh pevný.
    @State private var typeSelectable: Bool
    @ObservedObject private var drafts = SocialDraftStore.shared
    @State private var showingDrafts = false
    /// Koncept vybraný v seznamu; načte se po zavření seznamu (případně po potvrzení zahození).
    @State private var pickedDraft: SocialSavedDraft?
    @State private var confirmReplace = false
    /// Klepnutí na druh v pruhu (haptika jen od hráče, ne při načtení konceptu).
    @State private var typeTaps = 0
    /// Kolikrát se do composeru načetl koncept: formulář pak vznikne znovu (i při stejném druhu),
    /// ať v něm nezůstanou náhledy fotek a jiný stav ze starého obsahu.
    @State private var loads = 0
    /// Koncepty jen u opravdu nového příspěvku (ne u úpravy a sdíleného zápasu).
    private var showsDrafts: Bool {
        offersDrafts && (typeSelectable || saved != nil) && !drafts.drafts.isEmpty
    }
    /// Co otevřít hned po příchodu (výběr fotky, Momentu, zápasu, úspěchu nebo panel ankety).
    private let startAction: SocialComposerAction?

    @ObservedObject private var account = DartiqoAccount.shared
    @ObservedObject private var moments = MomentStore.shared
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var draft: SocialDraft
    /// Text v editoru se zvýrazněnými zmínkami a tagy; `draft.body` je jeho čistá podoba.
    @State private var text = AttributedString()
    @State private var selection = AttributedTextSelection()
    /// Akce z doku pro formulář druhu.
    @State private var action: SocialComposerAction?
    @State private var sending = false
    /// Rámeček tlačítka „Přidat“ v okně: odtud se po odeslání rozevře vlna.
    @State private var sendFrame = CGRect.zero
    /// Průběh nahrávání médií (0…1), nil = nic se nenahrává.
    @State private var uploadProgress: Double?
    @State private var failure: String?
    /// Stav účtu z karty se zákazem zveřejňování.
    @State private var showingStanding = false
    /// Příspěvek neprošel kontrolou: editor zůstane otevřený s vysvětlením. `rejectedID` je
    /// zamítnutý příspěvek na serveru (vidí ho jen autor); další odeslání ho nahradí novým.
    @State private var verdict: SafetyModeration?
    @State private var rejectedID: String?
    /// Kontrola ještě běží (tlačítko „Přidat“ čeká na výsledek).
    @State private var checking = false
    /// Vysvětlení a žádost o schválení z karty zamítnutí.
    @State private var verdictSheet: SafetyCenter.Sheet?
    /// Odeslání selhalo: u chyby je „Zkusit znovu“ (se stejným `postID`).
    @State private var sendFailed = false
    @State private var pickingLocation = false
    @State private var previewing = false
    @State private var posted = 0
    @State private var confirmDiscard = false
    /// Zavření rozepsaného příspěvku: Uložit koncept, Zahodit, Pokračovat.
    @State private var confirmClose = false
    /// Stejné id i při opakovaném pokusu, server pak příspěvek nezdvojí.
    @State private var postID = UUID()
    @FocusState private var editing: Bool
    @State private var started = false
    @State private var headerShown = false
    /// Publikum a komentáře jsou v `draft`. Výchozí hodnoty přijdou z nastavení soukromí.
    /// Okraj vedle čitelného sloupce na iPadu, na iPhonu nula. Místo `readableWidth` jde do odsazení, které tu
    /// už jsou: řada druhů se musí posouvat přes celé okno a skladba obrazovky se na iPhonu nemění.
    @State private var side: CGFloat = 0
    @State private var choosingAudience = false
    /// Hráč publikum změnil ručně, načtené výchozí ho už nepřepíše.
    @State private var audienceTouched = false
    /// Výchozí publikum se načte jen jednou za composer (`.task` se může spustit znovu).
    @State private var audienceLoaded = false

    private static let limit = 2000

    /// `match`: sdílení dohraného zápasu (konec zápasu). Composer začne jako Zápas s vybranou
    /// kartou a výběr neotevírá; publikum a komentáře přijdou z výchozích jako u nového příspěvku.
    init(kind: SocialPostKind, editing: SocialPost? = nil, match: SocialMatchCard? = nil, onPosted: @escaping (SocialPost) -> Void) {
        // Starší druhy fotka a Moment jsou teď Příspěvek s médiem; neznámý druh je Příspěvek.
        let formKind: SocialPostKind
        let start: SocialComposerAction?
        switch kind {
        case .poll:
            formKind = .poll
            start = .poll
        case .match:
            formKind = .match
            start = .match
        case .achievement:
            formKind = .achievement
            start = .achievement
        case .photo:
            formKind = .post
            start = .photo
        case .moment:
            formKind = .post
            start = .moment
        case .quiz, .thisOrThat, .challenge, .findOpponent:
            // Formulář kvízu, This or That, výzvy i hledání soupeře je přímo pod textem, začíná se psaním (otázky, názvu).
            formKind = kind
            start = nil
        case .post, .text, .unknown, .duel, .tournament, .fantasy:
            // Daily Duel se sdílí ze zpráv, turnaj z Tournament Hubu; upravit jde jen text jako u příspěvku.
            formKind = .post
            start = nil
        }
        self.onPosted = onPosted
        self.editingPost = editing
        _typeSelectable = State(initialValue: editing == nil && match == nil)
        if let editing {
            // Úprava: předvyplní text, místo, publikum a komentáře. Druh se nemění, nic se samo neotvírá.
            var draft = SocialDraft(kind: formKind, body: editing.body)
            draft.audience = editing.audience ?? .everyone
            draft.comments = editing.commentPolicy ?? .everyone
            draft.location = editing.location
            var text = AttributedString(editing.body)
            SocialComposeText.highlight(&text)
            startAction = nil
            _draft = State(initialValue: draft)
            _text = State(initialValue: text)
            _selection = State(initialValue: AttributedTextSelection(insertionPoint: text.endIndex))
            _audienceTouched = State(initialValue: true)
            return
        }
        var draft = SocialDraft(kind: formKind, body: "")
        if formKind == .match, let match {
            draft.match = match
            startAction = nil
        } else {
            startAction = start
        }
        _draft = State(initialValue: draft)
    }

    /// Druh formuláře pro uložený nebo upravovaný druh: fotka a Moment jsou Příspěvek s médiem, neznámý je Příspěvek.
    private static func formKind(_ kind: SocialPostKind) -> SocialPostKind {
        switch kind {
        case .poll, .quiz, .thisOrThat, .challenge, .findOpponent, .match, .achievement: kind
        case .post, .text, .photo, .moment, .unknown, .duel, .tournament, .fantasy: .post
        }
    }

    /// Pokračování v konceptu: nahradí obsah composeru. Nic se samo neotvírá, publikum z konceptu
    /// nepřepíše výchozí a druh je dál pevný. Média se načtou jako dočasné kopie.
    private func load(_ record: SocialSavedDraft) {
        SocialMediaPrep.deleteFiles(draft.media)
        var new = SocialDraft(kind: Self.formKind(record.kind), body: record.body)
        new.audience = record.audience
        new.comments = record.comments
        new.location = record.location
        // Neznámý nebo poškozený formulář: otevře se prázdný.
        new.restoreForm(record.formData)
        if new.thisOrThat != nil { new.thisOrThat?.photos = SocialDraftStore.shared.optionPhotos(for: record) }
        new.media = SocialDraftStore.shared.composerItems(for: record)
        var attributed = AttributedString(record.body)
        SocialComposeText.highlight(&attributed)
        withAnimation(spring) {
            draft = new
            text = attributed
            selection = AttributedTextSelection(insertionPoint: attributed.endIndex)
            saved = record
            typeSelectable = false
            loads += 1
        }
        audienceTouched = true
        action = nil
        failure = nil
        sendFailed = false
        postID = UUID()
    }

    /// Klepnutí na druh v pruhu: text zůstane, formuláře ostatních druhů v draftu taky (odešle se jen aktivní).
    private func select(_ new: SocialPostKind) {
        guard typeSelectable, new != kind else { return }
        action = nil
        typeTaps += 1
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.38, dampingFraction: 0.86)) {
            draft.kind = new
        }
        // Zápas a Úspěch bez výběru nemají co ukázat: výběr se otevře hned.
        if new == .match, draft.match == nil { action = .match }
        if new == .achievement, draft.achievement == nil { action = .achievement }
    }

    /// Koncept z Konceptů: rozepsaný obsah se nejdřív potvrdí k zahození.
    private func draftPicked() {
        guard pickedDraft != nil else { return }
        guard currentPicked != nil else {
            pickedDraft = nil
            return
        }
        if dirty {
            confirmReplace = true
        } else {
            loadPicked()
        }
    }

    private func loadPicked() {
        let record = currentPicked
        pickedDraft = nil
        if let record { load(record) }
    }

    /// Vybraný koncept tak, jak je teď v úložišti (smazaný koncept se nenačte).
    private var currentPicked: SocialSavedDraft? {
        guard let id = pickedDraft?.id else { return nil }
        return drafts.drafts.first { $0.id == id }
    }

    private var info: SocialPostTypeInfo? { SocialPostTypes.info(kind) }

    private var trimmed: String { draft.trimmedBody }

    private var hasContent: Bool {
        if let editingPost { return editingPost.kind == .poll || SocialPostEdit.allowsEmptyBody(editingPost) }
        return switch kind {
        case .poll: SocialPollForm.hasContent(draft)
        case .quiz: SocialQuizForm.hasContent(draft)
        case .thisOrThat: SocialThisOrThatForm.hasContent(draft)
        case .challenge: SocialChallengeForm.hasContent(draft)
        case .findOpponent: SocialOpponentForm.hasContent(draft)
        case .match: SocialMatchForm.hasContent(draft)
        case .achievement: SocialAchievementForm.hasContent(draft)
        default: SocialPostForm.hasContent(draft)
        }
    }

    /// Změny proti upravovanému příspěvku (jen povolená pole), nil u nového.
    private var changes: SocialPostEdit? {
        editingPost.map {
            SocialPostEdit.changes(from: $0, body: draft.body, location: draft.location, audience: draft.audience, comments: draft.comments)
        }
    }

    /// Je co uložit do konceptu: text, místo nebo obsah aktivního druhu (`hasContent` čte jen ten).
    private var activeDirty: Bool {
        !trimmed.isEmpty || hasContent || draft.location != nil
    }

    /// Zavření se ptá i kvůli formuláři jiného druhu (po přepnutí), ať se nic neztratí potichu.
    private var dirty: Bool {
        if let changes { return !changes.isEmpty }
        return activeDirty || draft.hasOtherKindData
    }

    private var formIsValid: Bool {
        if let editingPost { return !trimmed.isEmpty || SocialPostEdit.allowsEmptyBody(editingPost) }
        return switch kind {
        case .poll: SocialPollForm.isValid(draft)
        case .quiz: SocialQuizForm.isValid(draft)
        case .thisOrThat: SocialThisOrThatForm.isValid(draft)
        case .challenge: SocialChallengeForm.isValid(draft)
        case .findOpponent: SocialOpponentForm.isValid(draft)
        case .match: SocialMatchForm.isValid(draft)
        case .achievement: SocialAchievementForm.isValid(draft)
        default: SocialPostForm.isValid(draft)
        }
    }

    /// Limit textu: otázka kvízu a This or That je kratší než text příspěvku.
    private var limit: Int {
        switch kind {
        case .quiz: SocialQuizForm.questionLimit
        case .thisOrThat: SocialThisOrThatForm.questionLimit
        case .challenge: SocialChallengeForm.titleLimit
        case .findOpponent: SocialOpponentForm.bodyLimit
        default: Self.limit
        }
    }

    /// Platný zákaz zveřejňování: místo chyby karta s koncem zákazu, „Přidat“ nejde.
    private var publishBlock: SafetyCenter.PublishBlock? { SafetyCenter.shared.activePublishBlock }

    private var canSend: Bool {
        publishBlock == nil && !sending && trimmed.unicodeScalars.count <= limit && formIsValid && !(changes?.isEmpty ?? false)
    }

    private func locked(_ field: SocialPostEdit.Field) -> Bool { !editable.contains(field) }

    /// Společná tlačítka doku, která při úpravě nejdou použít.
    private var lockedActions: Set<SocialComposerAction> {
        var actions: Set<SocialComposerAction> = []
        if locked(.body) { actions.formUnion([.mention, .hashtag]) }
        if locked(.location) { actions.insert(.location) }
        if locked(.comments) { actions.insert(.comments) }
        return actions
    }

    private var placeholder: String {
        switch kind {
        case .poll: SocialPollForm.placeholder(draft)
        case .quiz: SocialQuizForm.placeholder(draft)
        case .thisOrThat: SocialThisOrThatForm.placeholder(draft)
        case .challenge: SocialChallengeForm.placeholder(draft)
        case .findOpponent: SocialOpponentForm.placeholder(draft)
        case .match: SocialMatchForm.placeholder(draft)
        case .achievement: SocialAchievementForm.placeholder(draft)
        default: SocialPostForm.placeholder(draft)
        }
    }

    private var dockItems: [SocialComposerDockItem] {
        // Při úpravě se média ani formulář druhu nemění.
        if editingPost != nil { return [] }
        return switch kind {
        case .poll: SocialPollForm.dockItems
        case .quiz: SocialQuizForm.dockItems
        case .thisOrThat: SocialThisOrThatForm.dockItems
        case .challenge: SocialChallengeForm.dockItems
        case .findOpponent: SocialOpponentForm.dockItems
        case .match: SocialMatchForm.dockItems
        case .achievement: SocialAchievementForm.dockItems
        default: SocialPostForm.dockItems
        }
    }

    /// Které tlačítko formuláře svítí: při změně cvakne haptika.
    private var activeItem: SocialComposerAction? {
        dockItems.first { $0.isActive(draft) }?.action
    }

    /// Rozepsaná zmínka u kurzoru (`@abc` → „abc“).
    private var mentionQuery: String? {
        guard editing else { return nil }
        return SocialComposeText.mentionToken(in: text, selection: selection)?.query
    }

    /// Kolik souborů jde na server (fotky a videa, u This or That fotky možností; Moment server už má).
    private var fileCount: Int {
        let draft = draft.activeOnly
        if kind == .thisOrThat { return draft.thisOrThat?.photos.compactMap { $0 }.count ?? 0 }
        return draft.media.filter { if case .moment = $0 { false } else { true } }.count
    }

    private var title: String {
        if editingPost != nil { return "Upravit příspěvek" }
        return switch kind {
        case .poll: "Nová anketa"
        case .quiz: SocialQuizFormCopy.composerTitle
        case .thisOrThat: SocialThisOrThatFormCopy.composerTitle
        case .challenge: SocialChallengeFormCopy.composerTitle
        case .findOpponent: SocialOpponentFormCopy.composerTitle
        case .match: "Sdílet zápas"
        case .achievement: "Sdílet úspěch"
        default: "Nový příspěvek"
        }
    }

    private var spring: Animation? {
        reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86)
    }

    var body: some View {
        Group {
            // Zákaz zveřejňování: místo editoru celá stránka s omezením.
            if let publishBlock {
                SafetyPublishBlockedScreen(block: publishBlock, subject: "příspěvek", newSubject: "nový příspěvek") { dismiss() }
                    .toolbar(.hidden, for: .navigationBar)
                    .toolbar(.hidden, for: .tabBar)
                    .transition(.opacity)
            } else {
                composerPage
            }
        }
        .animation(.snappy, value: publishBlock)
        .task { await SafetyCenter.shared.refreshPublishBlock() }
    }

    private var composerPage: some View {
        ScrollView {
            // Neprošlo kontrolou: karta nahoře přes celou šířku, ať ji nepřekryje klávesnice ani dok.
            if let verdict {
                SafetyComposerVerdictCard(
                    moderation: verdict,
                    kind: editingPost == nil ? "Příspěvek" : "Úprava",
                    onDetails: { verdictSheet = .decision(ref: nil, moderation: verdict) }
                )
                .padding(.horizontal, 16 + side)
                .padding(.top, 8)
                .padding(.bottom, 6)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
            HStack(alignment: .top, spacing: 12) {
                avatarColumn
                VStack(alignment: .leading, spacing: 14) {
                    nameRow
                    if audienceLocked { lockedCaption }
                    // Volné místo mezi jménem a textem, ať pole nelepí na hlavičku.
                    VStack(alignment: .leading, spacing: 6) {
                        editor
                        if locked(.body) { lockedCaption }
                    }
                    .padding(.top, 18)
                    form
                    if let location = draft.location {
                        locationChip(location)
                            .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .leading)))
                    }
                    if editingPost != nil, locked(.location), draft.location != nil {
                        lockedCaption
                    }
                    if publishBlock == nil, let failure {
                        failureRow(failure)
                            .transition(.opacity)
                    }
                }
            }
            .padding(.horizontal, 16 + side)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.immediately)
        // Zaostřený editor drží posun u kurzoru: bez softwarové klávesnice (fyzická klávesnice, simulátor)
        // ho scrollDismissesKeyboard nepustí a spodek formuláře se nedá odkrýt. Posunutí rukou ho pustí vždy.
        .onScrollPhaseChange { _, phase in if phase == .interacting { editing = false } }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                if sending, let uploadProgress {
                    uploadBar(uploadProgress)
                        .transition(.opacity)
                }
                SocialMentionSuggestions(query: mentionQuery, side: side, onPick: insertMention)
                if typeSelectable {
                    SocialComposerTypeBar(selected: kind, side: side, onSelect: select)
                        .transition(.opacity)
                }
                SocialComposerDock(items: dockItems, draft: draft.activeOnly, count: trimmed.unicodeScalars.count, limit: limit, locked: lockedActions, side: side, onAction: perform)
            }
        }
        .background {
            backdrop.onGeometryChange(for: CGFloat.self) { [wide = WideLayout.usesColumns] geometry in
                wide ? max(0, (geometry.size.width - WideLayout.readable) / 2) : 0
            } action: { side = $0 }
        }
        .sheet(isPresented: $choosingAudience) {
            SocialAudienceSheet(audience: draft.audience, comments: draft.comments, offersDefault: editingPost == nil) { newAudience, newComments, remember in
                audienceTouched = true
                // Při úpravě se změní jen to, co server dovolí.
                if !locked(.audience) { draft.audience = newAudience }
                if !locked(.comments) { draft.comments = newComments }
                if remember { Task { await rememberAudience() } }
            }
        }
        .sheet(isPresented: $pickingLocation) {
            SocialLocationPicker { location in
                draft.location = location
                pickingLocation = false
            } onClose: {
                pickingLocation = false
            }
        }
        .sheet(isPresented: $previewing) { previewSheet }
        .sheet(isPresented: $showingDrafts, onDismiss: draftPicked) {
            SocialDraftsSheet { record in
                pickedDraft = record
                showingDrafts = false
            }
        }
        .task { await loadDefaultAudience() }
        .sheet(item: $verdictSheet) { sheet in
            SafetySheetView(sheet: sheet)
        }
        .animation(.snappy, value: verdict)
        .sheet(isPresented: $showingStanding) {
            NavigationStack { SafetyStandingView() }
                .presentationDragIndicator(.visible)
        }
        .animation(.snappy, value: publishBlock)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Zavřít", systemImage: "xmark") {
                    if !dirty {
                        dismiss()
                    } else if offersDrafts && activeDirty {
                        editing = false
                        confirmClose = true
                    } else {
                        confirmDiscard = true
                    }
                }
            }
            ToolbarItem(placement: .principal) { header }
            if showsDrafts {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        editing = false
                        // Dřívější výběr (zrušený dotaz) se nesmí načíst po pouhém zavření seznamu.
                        pickedDraft = nil
                        showingDrafts = true
                    } label: {
                        // Ikona s počtem: lišta nabízí položkám neomezenou šířku, takže celý nápis
                        // „Koncepty (N)“ by vždy zkrátil titulek. Celý název nese accessibilityLabel.
                        HStack(spacing: 4) {
                            Image(systemName: "doc.text")
                            Text("\(drafts.drafts.count)")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .monospacedDigit()
                    }
                    .tint(.white)
                    .accessibilityLabel("Koncepty (\(drafts.drafts.count))")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await send() }
                } label: {
                    if checking {
                        HStack(spacing: 6) {
                            ProgressView().tint(.black).controlSize(.small)
                            Text("Kontrola").fontWeight(.bold)
                        }
                    } else if sending {
                        ProgressView().tint(.black)
                    } else {
                        Text(editingPost == nil ? (verdict == nil ? "Přidat" : "Zkusit znovu") : "Uložit").fontWeight(.bold)
                    }
                }
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { sendFrame = $0 }
                .buttonStyle(.glassProminent)
                .tint(Theme.brand)
                .foregroundStyle(.black)
                .disabled(!canSend)
            }
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
        .preferredColorScheme(.dark)
        .animation(spring, value: draft.media.count)
        .animation(spring, value: draft.location)
        .animation(.easeOut(duration: 0.2), value: uploadProgress == nil)
        .animation(spring, value: draft.poll)
        .animation(spring, value: draft.quiz)
        .animation(spring, value: draft.thisOrThat)
        .animation(spring, value: draft.match)
        .animation(spring, value: draft.achievement)
        .animation(spring, value: typeSelectable)
        .animation(.easeOut(duration: 0.2), value: failure)
        .onAppear(perform: start)
        // Dočasná videa po zavření composeru (odeslaná i zahozená) nejsou potřeba.
        .onDisappear { SocialMediaPrep.deleteFiles(draft.media) }
        .socialConfirm(
            isPresented: $confirmDiscard,
            icon: "trash.fill",
            title: "Zahodit příspěvek?",
            message: "Rozepsaný text i vybraná příloha se ztratí.",
            confirm: "Zahodit",
            cancel: "Psát dál"
        ) { dismiss() }
        .socialConfirm(
            isPresented: $confirmReplace,
            icon: "doc.text.fill",
            title: "Otevřít koncept?",
            message: "Rozepsaný příspěvek se zahodí a nahradí ho koncept.",
            confirm: "Otevřít",
            cancel: "Psát dál"
        ) { loadPicked() }
        .onChange(of: confirmReplace) { _, open in
            // Psát dál: vybraný koncept se zahodí (po Otevřít už ho `loadPicked` vynulovalo).
            if !open { pickedDraft = nil }
        }
        // Zahodit u konceptu zahodí jen změny, uložený koncept zůstane.
        .confirmationDialog("Uložit rozepsaný příspěvek?", isPresented: $confirmClose, titleVisibility: .visible) {
            Button("Uložit koncept") { saveDraft() }
            Button("Zahodit", role: .destructive) { dismiss() }
            Button("Pokračovat", role: .cancel) {}
        } message: {
            if draft.hasOtherKindData, let info {
                Text("Do konceptu se uloží jen \(info.title). Ostatní rozepsané druhy se zahodí.")
            }
        }
        .sensoryFeedback(.selection, trigger: typeTaps)
        .sensoryFeedback(.selection, trigger: activeItem)
        .sensoryFeedback(.success, trigger: posted)
    }

    // MARK: Hlavička

    /// Ikona druhu v barevném kruhu a název. Po příchodu naskočí (při Omezit pohyb jen prolne).
    private var header: some View {
        HStack(spacing: 8) {
            if let info {
                Image(systemName: info.icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(info.tint)
                    .frame(width: 28, height: 28)
                    .background(info.tint.opacity(0.16), in: Circle())
                    .scaleEffect(headerShown || reduceMotion ? 1 : 0.4)
            }
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
        }
        .opacity(headerShown ? 1 : 0)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func start() {
        guard !started else { return }
        started = true
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.45, dampingFraction: 0.7)) {
            headerShown = true
        }
        guard let startAction else {
            if !locked(.body) { editing = true }
            return
        }
        // Až dojede přechod na stránku, otevře se rovnou to, s čím composer začíná.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            action = startAction
        }
    }

    // MARK: Autor a text

    /// Avatar a pod ním svislá linka vlákna až k příloze.
    private var avatarColumn: some View {
        VStack(spacing: 8) {
            if let user = account.user {
                SocialAvatar(author: SocialAuthor(publicId: user.publicId ?? "", username: user.username, first: user.first, last: user.last, photo: user.photo), size: 42)
            }
            Capsule()
                .fill(LinearGradient(colors: [.white.opacity(0.18), .white.opacity(0)], startPoint: .top, endPoint: .bottom))
                .frame(width: 2)
                .frame(minHeight: 40)
        }
        .frame(width: 42)
    }

    private var nameRow: some View {
        HStack(spacing: 8) {
            if let user = account.user {
                Text(user.fullName.isEmpty ? user.username : user.fullName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            SocialAudiencePill(audience: draft.audience, comments: draft.comments) {
                editing = false
                choosingAudience = true
            }
            .disabled(audienceLocked)
            .opacity(audienceLocked ? 0.5 : 1)
            Spacer(minLength: 0)
        }
        .frame(minHeight: 22)
    }

    /// Publikum i komentáře jsou při úpravě zamčené.
    private var audienceLocked: Bool { locked(.audience) && locked(.comments) }

    /// Popisek u pole, které po zveřejnění nejde změnit.
    private var lockedCaption: some View {
        Label("Po zveřejnění už nejde změnit", systemImage: "lock.fill")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.white.opacity(0.45))
    }

    private var editorLabel: String {
        switch kind {
        case .poll: "Otázka ankety"
        case .quiz: SocialQuizFormCopy.questionLabel
        case .thisOrThat: SocialThisOrThatFormCopy.questionLabel
        case .challenge: SocialChallengeFormCopy.titleLabel
        default: "Text příspěvku"
        }
    }

    private var editor: some View {
        let question = (kind == .poll && draft.poll != nil) || kind == .quiz || kind == .thisOrThat || kind == .challenge
        return SocialComposeEditor(
            text: $text,
            selection: $selection,
            plainText: $draft.body,
            placeholder: placeholder,
            font: .system(size: 20, weight: question ? .semibold : .regular),
            minHeight: hasContent || kind != .post ? 34 : 130,
            focus: $editing
        )
        .disabled(locked(.body))
        .opacity(locked(.body) ? 0.6 : 1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityLabel(editorLabel)
    }

    // MARK: Dok

    /// Společné akce vyřídí kostra, ostatní pošle formuláři.
    private func perform(_ new: SocialComposerAction) {
        guard !lockedActions.contains(new) else { return }
        switch new {
        case .mention: insertTrigger("@")
        case .hashtag: insertTrigger("#")
        case .location:
            editing = false
            pickingLocation = true
        case .comments:
            audienceTouched = true
            draft.comments = draft.comments == .off ? .everyone : .off
        case .preview:
            editing = false
            previewing = true
        case .photo, .moment, .match, .poll, .achievement, .quiz, .thisOrThat, .challenge, .opponent:
            editing = false
            action = new
        }
    }

    /// Vloží @ nebo # na kurzor (s mezerou, když by se slepilo se slovem) a otevře klávesnici.
    private func insertTrigger(_ character: Character) {
        var range = editing ? selection : AttributedTextSelection(insertionPoint: text.endIndex)
        let start: AttributedString.Index
        switch range.indices(in: text) {
        case .insertionPoint(let index): start = index
        case .ranges(let ranges): start = ranges.ranges.first?.lowerBound ?? text.endIndex
        }
        let glued = start > text.startIndex && !text.characters[text.characters.index(before: start)].isWhitespace
        text.replaceSelection(&range, withCharacters: (glued ? " " : "") + String(character))
        selection = Self.caretAfter(range, in: text)
        editing = true
    }

    /// Kurzor za vloženým textem (`replaceSelection` nechá vložený text označený).
    private static func caretAfter(_ selection: AttributedTextSelection, in text: AttributedString) -> AttributedTextSelection {
        switch selection.indices(in: text) {
        case .insertionPoint: selection
        case .ranges(let ranges): AttributedTextSelection(insertionPoint: ranges.ranges.last?.upperBound ?? text.endIndex)
        }
    }

    /// Nahradí rozepsané `@abc` u kurzoru za `@handle `.
    private func insertMention(_ user: SocialAuthor) {
        guard let token = SocialComposeText.mentionToken(in: text, selection: selection) else { return }
        var range = AttributedTextSelection(range: token.range)
        text.replaceSelection(&range, withCharacters: "@\(user.username) ")
        selection = Self.caretAfter(range, in: text)
    }

    // MARK: Místo, chyba, průběh

    private func locationChip(_ location: SocialLocation) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "mappin.circle.fill")
                .foregroundStyle(Theme.brand)
            Text(location.name)
                .lineLimit(1)
                .foregroundStyle(.white)
            if !locked(.location) {
                Button {
                    draft.location = nil
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 22, height: 22)
                        .background(.white.opacity(0.12), in: Circle())
                }
                .accessibilityLabel("Odebrat místo")
            }
        }
        .font(.system(size: 14, weight: .semibold))
        .padding(.leading, 10)
        .padding(.trailing, locked(.location) ? 10 : 5)
        .frame(minHeight: 32)
        .padding(.vertical, 5)
        .background(.white.opacity(0.08), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.1)))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Místo \(location.name)")
    }

    private func failureRow(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.orange)
            if sendFailed {
                Button {
                    Task { await send() }
                } label: {
                    Label("Zkusit znovu", systemImage: "arrow.clockwise")
                        .font(.system(size: 14, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(.white.opacity(0.1), in: Capsule())
                        .foregroundStyle(.white)
                }
                .buttonStyle(SocialTileStyle())
                .disabled(!canSend)
            }
        }
    }

    /// Nahrávání médií: skutečný průběh odeslaných bajtů jednoho požadavku.
    private func uploadBar(_ progress: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(fileCount == 1 ? "Nahrávám…" : "Nahrávám \(fileCount) \(fileCount < 5 ? "média" : "médií")…")
                Spacer()
                Text(progress, format: .percent.precision(.fractionLength(0)))
                    .monospacedDigit()
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            ProgressView(value: progress)
                .tint(Theme.brand)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .rect(cornerRadius: 18))
        .padding(.horizontal, 16 + side)
        .accessibilityElement(children: .combine)
    }

    // MARK: Náhled

    /// Karta přesně jako ve feedu nad lokálním příspěvkem z draftu.
    private var previewSheet: some View {
        NavigationStack {
            ScrollView {
                SocialPostCard(
                    post: previewPost,
                    onLike: { _ in }, onUnlike: {}, onReact: { _ in }, onRepost: {}, onBookmark: {},
                    onComments: {}, onReactions: {}, onDelete: {}
                )
                .allowsHitTesting(false)
                // Média ještě nejsou na serveru: karusel kreslí fotky a plakáty videí z draftu.
                .environment(\.socialLocalMedia, previewMedia)
                // Fotky možností This or That taky ještě nejsou na serveru.
                .environment(\.socialLocalOptionPhotos, kind == .thisOrThat ? draft.activeOnly.thisOrThat?.photos : nil)
                .padding(16)
            }
            .navigationTitle("Náhled")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark") { previewing = false }
                }
            }
            .background { backdrop }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    /// Lokální obrázky médií pro náhled podle pozice (fotka, nebo plakát videa).
    private var previewMedia: [Int: Data] {
        var images: [Int: Data] = [:]
        for (index, item) in draft.activeOnly.media.enumerated() {
            switch item {
            case .photo(let data): images[index] = data
            case .video(_, _, let poster): images[index] = poster
            case .moment: break
            }
        }
        return images
    }

    private var previewPost: SocialPost {
        // Úprava: původní příspěvek se změnami, média se načtou ze serveru.
        if var post = editingPost {
            post.body = trimmed
            post.location = draft.location
            post.audience = draft.audience
            post.commentPolicy = draft.comments
            return post
        }
        let author: SocialAuthor = account.user.map {
            SocialAuthor(publicId: $0.publicId ?? "", username: $0.username, first: $0.first, last: $0.last, photo: $0.photo)
        } ?? SocialAuthor(publicId: "", username: "", first: "", last: "", photo: nil)
        // Náhled ukáže jen to, co se odešle (aktivní druh).
        let draft = draft.activeOnly
        let media: [SocialMedia] = draft.media.enumerated().map { index, item in
            switch item {
            case .photo(let data):
                let size = SocialAPI.imageSize(data)
                return SocialMedia(position: index, type: .photo, width: size?.width, height: size?.height)
            case .video(_, let durationMs, let poster):
                let size = SocialAPI.imageSize(poster)
                return SocialMedia(position: index, type: .video, width: size?.width, height: size?.height, durationMs: durationMs)
            case .moment:
                return SocialMedia(position: index, type: .moment)
            }
        }
        var post = SocialPost(
            id: postID.uuidString.lowercased(), cursor: 0, kind: kind, body: trimmed,
            createdAt: ISO8601DateFormatter().string(from: .now), author: author,
            mine: true, hidden: false, likes: 0, comments: 0, liked: false
        )
        post.audience = draft.audience
        post.commentPolicy = draft.comments
        post.media = media
        post.location = draft.location
        post.match = draft.match
        post.achievement = draft.achievement
        // Kvíz v náhledu jako u autora: správná odpověď a vysvětlení jsou vidět.
        if kind == .quiz { post.poll = draft.quiz?.previewPoll }
        if kind == .thisOrThat { post.poll = draft.thisOrThat?.previewPoll }
        if kind == .challenge { post.challenge = (draft.challenge ?? SocialChallengeDraft()).previewChallenge() }
        if kind == .findOpponent {
            post.opponent = (draft.opponent ?? SocialOpponentDraft()).previewSearch()
            // Náhled ukáže nabídku očima cizího hráče (s tlačítkem Beru).
            post.mine = false
        }
        return post
    }

    // MARK: Formulář druhu

    @ViewBuilder
    private var form: some View {
        if let editingPost {
            readOnlyContent(editingPost)
        } else {
            typeForm
        }
    }

    /// Při úpravě obsah příspěvku tak, jak je na serveru (média z URL), jen pro čtení.
    /// Karusel jde listovat, anketu, zápas ani úspěch klepnutím nezměníš.
    private func readOnlyContent(_ post: SocialPost) -> some View {
        SocialPostTypes.content(for: post)
            .allowsHitTesting(post.kind == .post)
            .accessibilityHint("Po zveřejnění už nejde změnit")
    }

    /// Formulář aktivního druhu; při přepnutí v pruhu se prolne.
    private var typeForm: some View {
        kindForm
            .id(SocialComposerFormID(kind: kind, load: loads))
            .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 8)))
    }

    @ViewBuilder
    private var kindForm: some View {
        switch kind {
        case .poll:
            SocialPollForm(draft: $draft, action: $action)
        case .quiz:
            SocialQuizForm(draft: $draft, action: $action)
        case .thisOrThat:
            SocialThisOrThatForm(draft: $draft, action: $action)
        case .challenge:
            SocialChallengeForm(draft: $draft, action: $action)
        case .findOpponent:
            SocialOpponentForm(draft: $draft, action: $action)
        case .match:
            SocialMatchForm(draft: $draft, action: $action)
        case .achievement:
            SocialAchievementForm(draft: $draft, action: $action)
        default:
            SocialPostForm(draft: $draft, action: $action, failure: $failure)
        }
    }

    // MARK: Odeslání

    private var backdrop: some View {
        ZStack(alignment: .top) {
            Color.black
            // Teplá záře shora, ať stránka navazuje na feed.
            LinearGradient(colors: [Theme.brand.opacity(0.22), Theme.brand.opacity(0.06), .clear], startPoint: .top, endPoint: .center)
                .frame(height: 360)
            Circle()
                .fill(Color(red: 1, green: 0.62, blue: 0).opacity(0.16))
                .frame(width: 320, height: 240)
                .blur(radius: 90)
                .offset(x: -120, y: -60)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func send() async {
        guard canSend, let api = SocialAPI() else {
            failure = "Přihlas se k účtu Dartiqo."
            return
        }
        if let editingPost, let changes {
            await save(editingPost, changes, api: api)
            return
        }
        editing = false
        sending = true
        failure = nil
        sendFailed = false
        uploadProgress = fileCount > 0 ? 0 : nil
        defer {
            sending = false
            uploadProgress = nil
        }
        // Odejde jen aktivní druh: formuláře a média jiných druhů zůstanou v composeru.
        var out = draft.activeOnly
        out.body = trimmed
        do {
            // Server sdílí jen Moment, který má u sebe.
            for case .moment(let id) in out.media {
                guard let moment = moments.moments.first(where: { $0.id == id }) else {
                    failure = "Moment už v telefonu není."
                    return
                }
                try await uploadMoment(moment)
            }
            // Minulý pokus neprošel kontrolou: zamítnutý příspěvek (vidí ho jen autor) nahradí nový.
            if let rejectedID {
                try? await api.delete(rejectedID)
                SafetyCenter.shared.remember(SafetyContentRef(.post, rejectedID), nil)
                self.rejectedID = nil
                postID = UUID()
            }
            let post = try await api.create(id: postID, draft: out) { value in
                Task { @MainActor in
                    if uploadProgress != nil { uploadProgress = value }
                }
            }
            uploadProgress = nil
            let ref = SafetyContentRef(.post, post.id)
            let result = await settle(post.moderation, ref: ref, api: api)
            if let result, result.state.isRejected {
                // Neprošlo: editor zůstane otevřený s textem a vysvětlením, nic se nezveřejnilo.
                rejectedID = post.id
                SafetyCenter.shared.remember(ref, result)
                withAnimation(.snappy) { verdict = result }
                UINotificationFeedbackGenerator().notificationOccurred(.error)
                return
            }
            verdict = nil
            if let saved { SocialDraftStore.shared.delete(saved.id) }
            // Vlna přikryje okno ještě se composerem; ten pod ní hned zmizí. Haptiku pak dá vlna sama.
            if sendFrame != .zero { SocialSentWave.play(from: sendFrame) } else { posted += 1 }
            // Kontrola ještě běží (déle než pár sekund): proužek ve feedu ukáže výsledek.
            SafetyCenter.shared.track(ref, result)
            onPosted(post)
            dismiss()
        } catch {
            // Omezení účtu, moc rychle nebo neschváleno: list s vysvětlením, text zůstane v composeru.
            if let http = error as? SocialHTTPError, case .moderation(let moderation)? = http.safety {
                // Server obsah odmítl hned (nevznikl): stejná karta v editoru.
                withAnimation(.snappy) { verdict = moderation ?? SafetyModeration(state: .rejected, reason: .communityGuidelines) }
                failure = nil
                sendFailed = false
            } else if SafetyCenter.shared.noteBlock(from: error) {
                // Zákaz zveřejňování ukáže karta; „Zkusit znovu“ by nepomohlo.
                failure = nil
                sendFailed = false
            } else {
                SafetyCenter.shared.handle(error)
                failure = error.localizedDescription
                sendFailed = true
            }
        }
    }

    /// Počká na výsledek kontroly, nejvýš pár sekund (text se kontroluje hned, obrázky chvíli).
    /// Vrátí konečný stav, nebo `PENDING`, když kontrola trvá déle. nil = schváleno.
    private func settle(_ moderation: SafetyModeration?, ref: SafetyContentRef, api: SocialAPI) async -> SafetyModeration? {
        guard var current = moderation, current.state == .pending else { return moderation }
        checking = true
        defer { checking = false }
        let started = Date()
        var attempt = 0
        while current.state == .pending, Date().timeIntervalSince(started) < 8 {
            try? await Task.sleep(for: .seconds(SafetyCenter.pollDelay(after: attempt)))
            attempt += 1
            guard let fresh = try? await api.safetyStatus(ref) else {
                if Task.isCancelled { break } else { continue }
            }
            current = fresh
        }
        return current
    }

    /// Uloží úpravu (jen změněná povolená pole). Upravený příspěvek nahradí feed, profil i tagy.
    private func save(_ post: SocialPost, _ changes: SocialPostEdit, api: SocialAPI) async {
        editing = false
        sending = true
        failure = nil
        sendFailed = false
        defer { sending = false }
        do {
            let saved = try await api.edit(id: post.id, body: changes.body, location: changes.location, audience: changes.audience, comments: changes.comments)
            let ref = SafetyContentRef(.post, saved.id)
            let result = await settle(saved.moderation, ref: ref, api: api)
            NotificationCenter.default.post(name: .socialPostEdited, object: saved)
            if let result, result.state.isRejected {
                SafetyCenter.shared.remember(ref, result)
                withAnimation(.snappy) { verdict = result }
                UINotificationFeedbackGenerator().notificationOccurred(.error)
                return
            }
            verdict = nil
            posted += 1
            // Kontrola ještě běží: proužek ve feedu ukáže výsledek.
            SafetyCenter.shared.track(ref, result)
            onPosted(saved)
            dismiss()
        } catch {
            if SafetyCenter.shared.noteBlock(from: error) {
                failure = nil
                sendFailed = false
            } else {
                SafetyCenter.shared.handle(error, ref: SafetyContentRef(.post, post.id))
                failure = error.localizedDescription
                sendFailed = true
            }
        }
    }

    /// Uloží rozepsaný příspěvek jako koncept (koncept, ze kterého composer vznikl, přepíše) a zavře.
    /// Uloží se jen aktivní druh (jako při odeslání).
    private func saveDraft() {
        let active = draft.activeOnly
        let record = SocialSavedDraft(
            id: saved?.id ?? UUID(), kind: kind, body: active.body, location: active.location,
            audience: active.audience, comments: active.comments, media: [], formData: active.formData, updatedAt: .now
        )
        do {
            try SocialDraftStore.shared.save(record, items: active.media, optionPhotos: active.thisOrThat?.photos ?? [])
            dismiss()
        } catch {
            failure = "Koncept se nepodařilo uložit."
        }
    }

    /// Výchozí publikum a komentáře z nastavení soukromí.
    private func loadDefaultAudience() async {
        guard !audienceLoaded, !audienceTouched else { return }
        audienceLoaded = true
        guard let api = SocialAPI(), let settings = try? await api.privacySettings(), !audienceTouched else { return }
        draft.audience = settings.audience
        draft.comments = settings.audience == .me ? .off : settings.comments
    }

    /// „Použít i pro další příspěvky“: uloží výběr jako výchozí.
    private func rememberAudience() async {
        guard let api = SocialAPI() else { return }
        var settings = (try? await api.privacySettings()) ?? .standard
        settings.audience = draft.audience
        settings.comments = draft.comments
        _ = try? await api.savePrivacySettings(settings)
    }

    /// Když Moment na serveru ještě není, pošle se teď (záznam i video).
    private func uploadMoment(_ moment: Moment) async throws {
        guard let api = account.api else { throw APIError.unauthorized("Přihlas se k účtu Dartiqo.") }
        if let accountID = account.user?.id, let owner = store.profile?.accountID, owner != accountID {
            throw APIError.server("Moment patří jinému účtu, než ke kterému jsi přihlášený.")
        }
        let remote = try await api.moments().first { $0.uuid == moment.id }
        if remote == nil {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            try await api.saveMoment(id: moment.id, body: try encoder.encode(moment))
        }
        if remote?.hasVideo != true {
            try await api.uploadMomentMedia(id: moment.id, video: moments.videoURL(moment), thumbnail: moments.thumbnailURL(moment))
        }
    }
}

/// Identita formuláře druhu v composeru: změní se při přepnutí druhu i při načtení konceptu.
struct SocialComposerFormID: Hashable {
    var kind: SocialPostKind
    var load: Int
}
