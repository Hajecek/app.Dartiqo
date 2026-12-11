import SwiftUI

/// Nový příspěvek. Kostra společná všem druhům: nahoře lišta se Zavřít, ikonou druhu
/// a Přidat, pod ní tvůj avatar, publikum a text jako ve vlákně, pod textem formulář
/// druhu (Příspěvek, Anketa, Zápas). Dole nad klávesnicí plovoucí dok s počtem znaků.
struct SocialComposerView: View {
    // Task 11: `draft: SocialSavedDraft? = nil` (pokračování v uloženém konceptu).
    // Task 13: `editing: SocialPost? = nil` (úprava vlastního příspěvku).
    var onPosted: (SocialPost) -> Void

    /// Druh, jehož formulář composer ukazuje (.post, .poll nebo .match).
    private let kind: SocialPostKind
    /// Co otevřít hned po příchodu (výběr fotky, Momentu, zápasu nebo panel ankety).
    private let startAction: SocialComposerAction?

    @ObservedObject private var account = DartiqoAccount.shared
    @ObservedObject private var moments = MomentStore.shared
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Field: Hashable {
        case text
    }

    @State private var draft: SocialDraft
    /// Akce z doku pro formulář druhu.
    @State private var action: SocialComposerAction?
    @State private var sending = false
    @State private var failure: String?
    @State private var posted = 0
    @State private var confirmDiscard = false
    /// Stejné id i při opakovaném pokusu, server pak příspěvek nezdvojí.
    @State private var postID = UUID()
    @FocusState private var focus: Field?
    @State private var started = false
    @State private var headerShown = false
    /// Pro koho příspěvek je a kdo smí komentovat. Výchozí hodnoty přijdou z nastavení soukromí.
    @State private var audience: SocialAudience = .everyone
    @State private var comments: SocialCommentPolicy = .everyone
    @State private var choosingAudience = false
    /// Hráč publikum změnil ručně, načtené výchozí ho už nepřepíše.
    @State private var audienceTouched = false

    private static let limit = 2000

    init(kind: SocialPostKind, onPosted: @escaping (SocialPost) -> Void) {
        // Starší druhy fotka a Moment jsou teď Příspěvek s médiem; neznámý druh je Příspěvek.
        let formKind: SocialPostKind
        switch kind {
        case .poll:
            formKind = .poll
            startAction = .poll
        case .match:
            formKind = .match
            startAction = .match
        case .photo:
            formKind = .post
            startAction = .photo
        case .moment:
            formKind = .post
            startAction = .moment
        case .post, .text, .unknown:
            formKind = .post
            startAction = nil
        }
        self.kind = formKind
        self.onPosted = onPosted
        _draft = State(initialValue: SocialDraft(kind: formKind, body: ""))
    }

    private var info: SocialPostTypeInfo? { SocialPostTypes.info(kind) }

    private var trimmed: String { draft.trimmedBody }

    private var hasContent: Bool {
        switch kind {
        case .poll: SocialPollForm.hasContent(draft)
        case .match: SocialMatchForm.hasContent(draft)
        default: SocialPostForm.hasContent(draft)
        }
    }

    private var dirty: Bool { !trimmed.isEmpty || hasContent }

    private var formIsValid: Bool {
        switch kind {
        case .poll: SocialPollForm.isValid(draft)
        case .match: SocialMatchForm.isValid(draft)
        default: SocialPostForm.isValid(draft)
        }
    }

    private var canSend: Bool {
        !sending && trimmed.count <= Self.limit && formIsValid
    }

    private var placeholder: String {
        switch kind {
        case .poll: SocialPollForm.placeholder(draft)
        case .match: SocialMatchForm.placeholder(draft)
        default: SocialPostForm.placeholder(draft)
        }
    }

    private var dockItems: [SocialComposerDockItem] {
        switch kind {
        case .poll: SocialPollForm.dockItems
        case .match: SocialMatchForm.dockItems
        default: SocialPostForm.dockItems
        }
    }

    /// Které tlačítko doku svítí: při změně cvakne haptika.
    private var activeItem: SocialComposerAction? {
        dockItems.first { $0.isActive(draft) }?.action
    }

    private var title: String {
        switch kind {
        case .poll: "Nová anketa"
        case .match: "Sdílet zápas"
        default: "Nový příspěvek"
        }
    }

    private var spring: Animation? {
        reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86)
    }

    var body: some View {
        ScrollView {
            HStack(alignment: .top, spacing: 12) {
                avatarColumn
                VStack(alignment: .leading, spacing: 14) {
                    nameRow
                    // Volné místo mezi jménem a textem, ať pole nelepí na hlavičku.
                    editor
                        .padding(.top, 18)
                    form
                    if let failure {
                        Label(failure, systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.orange)
                            .transition(.opacity)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            SocialComposerDock(items: dockItems, draft: draft, count: trimmed.count, limit: Self.limit) { new in
                focus = nil
                action = new
            }
        }
        .background { backdrop }
        .sheet(isPresented: $choosingAudience) {
            SocialAudienceSheet(audience: audience, comments: comments, offersDefault: true) { newAudience, newComments, remember in
                audienceTouched = true
                audience = newAudience
                comments = newComments
                if remember { Task { await rememberAudience() } }
            }
        }
        .task { await loadDefaultAudience() }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Zavřít", systemImage: "xmark") {
                    if dirty { confirmDiscard = true } else { dismiss() }
                }
            }
            ToolbarItem(placement: .principal) { header }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await send() }
                } label: {
                    if sending {
                        ProgressView().tint(.black)
                    } else {
                        Text("Přidat").fontWeight(.bold)
                    }
                }
                .buttonStyle(.glassProminent)
                .tint(Theme.brand)
                .foregroundStyle(.black)
                .disabled(!canSend)
            }
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
        .preferredColorScheme(.dark)
        .animation(spring, value: draft.media)
        .animation(spring, value: draft.poll)
        .animation(spring, value: draft.match)
        .animation(.easeOut(duration: 0.2), value: failure)
        .onAppear(perform: start)
        .socialConfirm(
            isPresented: $confirmDiscard,
            icon: "trash.fill",
            title: "Zahodit příspěvek?",
            message: "Rozepsaný text i vybraná příloha se ztratí.",
            confirm: "Zahodit",
            cancel: "Psát dál"
        ) { dismiss() }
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
        guard let startAction else { focus = .text; return }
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
            SocialAudiencePill(audience: audience, comments: comments) {
                focus = nil
                choosingAudience = true
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: 22)
    }

    private var editor: some View {
        let question = kind == .poll && draft.poll != nil
        return TextField(placeholder, text: $draft.body, axis: .vertical)
            .font(.system(size: 20, weight: question ? .semibold : .regular))
            .lineLimit(hasContent ? 1... : 5...)
            .focused($focus, equals: .text)
            .tint(Theme.brand)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel(kind == .poll ? "Otázka ankety" : "Text příspěvku")
    }

    // MARK: Formulář druhu

    @ViewBuilder
    private var form: some View {
        switch kind {
        case .poll:
            SocialPollForm(draft: $draft, action: $action)
        case .match:
            SocialMatchForm(draft: $draft, action: $action)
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
        focus = nil
        sending = true
        failure = nil
        defer { sending = false }
        var out = draft
        out.kind = kind
        out.body = trimmed
        out.audience = audience
        out.comments = comments
        do {
            // Server sdílí jen Moment, který má u sebe.
            for case .moment(let id) in out.media {
                guard let moment = moments.moments.first(where: { $0.id == id }) else {
                    failure = "Moment už v telefonu není."
                    return
                }
                try await uploadMoment(moment)
            }
            let post = try await api.create(id: postID, draft: out)
            posted += 1
            onPosted(post)
            dismiss()
        } catch {
            failure = error.localizedDescription
        }
    }

    /// Výchozí publikum a komentáře z nastavení soukromí.
    private func loadDefaultAudience() async {
        guard let api = SocialAPI(), let settings = try? await api.privacySettings(), !audienceTouched else { return }
        audience = settings.audience
        comments = settings.audience == .me ? .off : settings.comments
    }

    /// „Použít i pro další příspěvky“: uloží výběr jako výchozí.
    private func rememberAudience() async {
        guard let api = SocialAPI() else { return }
        var settings = (try? await api.privacySettings()) ?? .standard
        settings.audience = audience
        settings.comments = comments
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
