import SwiftUI
import Observation

/// Dartiqo Safety Shield v appce: sleduje vlastní obsah, který čeká na kontrolu (ptá se serveru),
/// ukazuje výsledek a jednotně zpracuje chyby publikování (omezení, moc rychle, neschváleno).
///
/// Obsah posuzuje jen server. Appka zná stav, důvod a co smí autor udělat; skóre ani prahy ne.
@MainActor
@Observable
final class SafetyCenter {
    static let shared = SafetyCenter()

    /// Obsah, jehož kontrola ještě běží (proužek „Probíhá bezpečnostní kontrola“).
    struct Check: Identifiable, Equatable {
        let ref: SafetyContentRef
        /// Kontrola trvá déle než `timeout`: appka se přestala ptát a ukazuje „Kontrola ještě běží“.
        var stillChecking = false
        var id: SafetyContentRef { ref }
    }

    /// Krátké potvrzení dole (zveřejněno, zablokováno, skryto) s volitelnou akcí „Vrátit“.
    struct Toast: Identifiable, Equatable {
        let id = UUID()
        var text: String
        var icon: String
        var actionTitle: String?
    }

    /// Tým rozhodl o obsahu, který posuzoval: schváleno, nebo neschváleno.
    struct ReviewOutcome: Identifiable, Equatable {
        let id = UUID()
        var ref: SafetyContentRef
        var approved: Bool
        /// Konečný stav, když neprošlo (důvod, možnost úpravy).
        var moderation: SafetyModeration?
    }

    /// Zákaz zveřejňování: druh a konec (nil = do rozhodnutí týmu).
    struct PublishBlock: Equatable {
        var kind: SafetyRestrictionKind
        var endsAt: Date?
        /// Začátek zákazu (pro průběh odpočtu); nil, když ho server neposlal.
        var startsAt: Date? = nil

        func isActive(at now: Date = .now) -> Bool { (endsAt ?? .distantFuture) > now }
    }

    /// Co ukázat v listu.
    enum Sheet: Identifiable, Equatable {
        /// Výsledek kontroly. `ref` nil = obsah server odmítl hned při odeslání (422) a nevznikl.
        case decision(ref: SafetyContentRef?, moderation: SafetyModeration)
        /// Omezení účtu nebo příliš rychlé publikování.
        case failure(SafetyFailure)

        var id: String {
            switch self {
            case .decision(let ref, let moderation): "decision-\(ref?.type.rawValue ?? "new")-\(ref?.id ?? "")-\(moderation.jobId ?? "")"
            case .failure(let failure): "failure-\(failure.message)"
            }
        }
    }

    /// Poslední známý stav sledovaného obsahu. Má přednost před stavem z feedu
    /// (feed se obnovuje později); schválený obsah tu zůstane jako `APPROVED`, ať štítek zmizí hned.
    private(set) var states: [SafetyContentRef: SafetyModeration] = [:]
    private(set) var checks: [Check] = []
    var sheet: Sheet?
    private(set) var toast: Toast?
    private(set) var guidelines: SafetyGuidelines?
    /// Zablokovaní hráči (`publicId`). Načte se při prvním otevření profilu nebo nastavení.
    private(set) var blocked: Set<String> = []
    private(set) var blocksLoaded = false
    /// Platný zákaz zveřejňování (z `GET /safety/me` nebo z 403 `restricted`). Editory podle něj
    /// místo pole ukážou kartu s koncem zákazu a nenechají hráče psát naprázdno.
    private(set) var publishBlock: PublishBlock?
    /// Poslední načtený stav účtu (prohřešky a omezení) pro kartu na profilu a Nastavení.
    private(set) var standing: SafetyStanding?
    /// Místa, která umí ukázat list a proužek. Ukazuje jen poslední (nejvýš položené).
    private(set) var hosts: [UUID] = []
    /// Právě rozhodnutý přezkum: hostitel ho ukáže přes celou obrazovku.
    var reviewOutcome: ReviewOutcome?

    @ObservationIgnored private var polls: [SafetyContentRef: Task<Void, Never>] = [:]
    @ObservationIgnored private var resolvers: [SafetyContentRef: (SafetyModeration?) -> Void] = [:]
    @ObservationIgnored private var editors: [SafetyContentType: (UUID, (SafetyContentRef) -> Void)] = [:]
    @ObservationIgnored private var toastAction: (() -> Void)?
    @ObservationIgnored private var toastTask: Task<Void, Never>?
    @ObservationIgnored private var stillTasks: [SafetyContentRef: Task<Void, Never>] = [:]
    @ObservationIgnored private var reviewWatches: [SafetyContentRef: Task<Void, Never>] = [:]
    /// Odkud se bere stav; testy dosadí vlastní.
    @ObservationIgnored var fetchStatus: (SafetyContentRef) async throws -> SafetyModeration? = { ref in
        guard let api = SocialAPI() else { throw APIError.unauthorized(SafetyText.signIn) }
        return try await api.safetyStatus(ref)
    }

    /// Pauzy mezi dotazy: od 1,5 s, každá o 40 % delší, nejvýš 3 s.
    static func pollDelay(after attempt: Int) -> Double {
        min(3, 1.5 * pow(1.4, Double(attempt)))
    }

    /// Po této době se appka přestane ptát a ukáže „Kontrola ještě běží“.
    static let timeout: TimeInterval = 60

    // MARK: Stav obsahu

    /// Moderace k zobrazení: stav ze sledování má přednost před `fallback` z odpovědi serveru.
    /// nil = schválené (bez štítku).
    func moderation(for ref: SafetyContentRef, fallback: SafetyModeration?) -> SafetyModeration? {
        let current = states[ref] ?? fallback
        return current?.state == .approved ? nil : current
    }

    /// Zapamatuje si stav obsahu bez listu a proužku (výsledek už ukázal editor sám).
    func remember(_ ref: SafetyContentRef, _ moderation: SafetyModeration?) {
        states[ref] = moderation ?? SafetyModeration(state: .approved)
    }

    /// Začne sledovat vlastní obsah po odeslání. `PENDING` se ptá serveru, hotový výsledek ukáže hned.
    /// `onResolved` dostane konečný stav (nil = schváleno).
    func track(_ ref: SafetyContentRef, _ moderation: SafetyModeration?, onResolved: ((SafetyModeration?) -> Void)? = nil) {
        guard let moderation, moderation.state != .approved else {
            if states[ref] != nil { states[ref] = SafetyModeration(state: .approved) }
            onResolved?(nil)
            return
        }
        states[ref] = moderation
        if let onResolved { resolvers[ref] = onResolved }
        if moderation.state == .pending {
            if !checks.contains(where: { $0.ref == ref }) {
                withAnimation(.snappy) { checks.append(Check(ref: ref)) }
                AccessibilityNotification.Announcement(SafetyText.checkTitle).post()
            }
            startPolling(ref)
        } else {
            finish(ref, moderation)
        }
    }

    private func startPolling(_ ref: SafetyContentRef) {
        polls[ref]?.cancel()
        stillTasks[ref]?.cancel()
        let fetch = fetchStatus
        polls[ref] = Task { [weak self] in
            let started = Date()
            var attempt = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Self.pollDelay(after: attempt)))
                guard !Task.isCancelled else { return }
                attempt += 1
                do {
                    let fresh = try await fetch(ref)
                    guard let self, !Task.isCancelled else { return }
                    if fresh?.state != .pending {
                        self.finish(ref, fresh)
                        return
                    }
                    if let fresh { self.states[ref] = fresh }
                } catch APIError.unauthorized {
                    self?.stopTracking(ref)
                    return
                } catch {
                    // Výpadek sítě: zkusí se znovu při dalším kroku.
                }
                if Date().timeIntervalSince(started) >= Self.timeout {
                    self?.showStillChecking(ref)
                    return
                }
            }
        }
    }

    /// Kontrola trvá dlouho: proužek chvíli ukáže „Kontrola ještě běží“ a zmizí. Štítek u obsahu zůstane.
    private func showStillChecking(_ ref: SafetyContentRef) {
        polls[ref] = nil
        guard let index = checks.firstIndex(where: { $0.ref == ref }) else { return }
        withAnimation(.snappy) { checks[index].stillChecking = true }
        stillTasks[ref] = Task { [weak self] in
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled else { return }
            self?.dismissCheck(ref)
        }
    }

    /// Skryje proužek (štítek u obsahu zůstane).
    func dismissCheck(_ ref: SafetyContentRef) {
        stillTasks[ref]?.cancel()
        stillTasks[ref] = nil
        withAnimation(.snappy) { checks.removeAll { $0.ref == ref } }
    }

    private func stopTracking(_ ref: SafetyContentRef) {
        polls[ref]?.cancel()
        polls[ref] = nil
        resolvers[ref] = nil
        dismissCheck(ref)
    }

    /// Konečný stav: schváleno = krátké „Zveřejněno“, jinak list s vysvětlením.
    private func finish(_ ref: SafetyContentRef, _ moderation: SafetyModeration?) {
        polls[ref]?.cancel()
        polls[ref] = nil
        let wasChecking = checks.contains { $0.ref == ref }
        dismissCheck(ref)
        let resolved = moderation?.state == .approved ? nil : moderation
        states[ref] = resolved ?? SafetyModeration(state: .approved)
        if let resolved {
            sheet = .decision(ref: ref, moderation: resolved)
        } else if wasChecking {
            show(Toast(text: SafetyText.published, icon: "checkmark.shield.fill"))
        }
        resolvers.removeValue(forKey: ref)?(resolved)
    }

    /// Klepnutí na štítek u vlastního obsahu: vysvětlení stavu.
    func explain(_ ref: SafetyContentRef, _ moderation: SafetyModeration) {
        sheet = .decision(ref: ref, moderation: moderation)
    }

    // MARK: Chyby publikování

    /// Ukáže list u chyby Safety Shield (403 omezení, 429 moc rychle, 422 neschváleno).
    /// Vrátí `true`, když chybu zpracoval; jinak ji má ukázat volající.
    @discardableResult
    func handle(_ error: Error, ref: SafetyContentRef? = nil) -> Bool {
        if let error = error as? SocialHTTPError, let safety = error.safety {
            switch safety {
            case .moderation(let moderation):
                let shown = moderation ?? SafetyModeration(state: .rejected, reason: .communityGuidelines)
                if let ref { states[ref] = shown }
                sheet = .decision(ref: ref, moderation: shown)
            case .restricted, .rateLimited:
                sheet = .failure(safety)
            }
            return true
        }
        if let rejection = error as? SafetyProfileRejection {
            if let name = rejection.moderation.name {
                states[.profileName] = name
                sheet = .decision(ref: .profileName, moderation: name)
            } else if let photo = rejection.moderation.photo {
                states[.avatar] = photo
                sheet = .decision(ref: .avatar, moderation: photo)
            }
            return true
        }
        return false
    }

    // MARK: Zákaz zveřejňování

    /// Druhy omezení, které brání zveřejňování (stejné jako na serveru).
    static let blockingTypes: Set<String> = ["publish_ban", "account_review", "suspension", "permanent_ban"]

    /// Platný zákaz, nebo nil (i když už vypršel).
    var activePublishBlock: PublishBlock? {
        guard let publishBlock, publishBlock.isActive() else { return nil }
        return publishBlock
    }

    /// Zjistí ze serveru, jestli hráč smí zveřejňovat. Chyba sítě nic nemění.
    func refreshPublishBlock() async {
        await refreshStanding()
    }

    /// Načte stav účtu: prohřešky, omezení a z nich platný zákaz zveřejňování.
    func refreshStanding() async {
        guard let api = SocialAPI(), let standing = try? await api.safetyStanding() else { return }
        self.standing = standing
        let blocking = standing.activeRestrictions().filter { Self.blockingTypes.contains($0.type.lowercased()) }
        // Nejdelší zákaz (bez konce má přednost).
        let longest = blocking.max { ($0.ends ?? .distantFuture) < ($1.ends ?? .distantFuture) }
        publishBlock = longest.map { PublishBlock(kind: $0.kind, endsAt: $0.ends, startsAt: SafetyDate.parse($0.startsAt)) }
    }

    /// Chyba z odeslání: je to zákaz zveřejňování? Pak si ho zapamatuje a vrátí `true`.
    @discardableResult
    func noteBlock(from error: Error) -> Bool {
        guard let error = error as? SocialHTTPError, case .restricted(let kind, let endsAt)? = error.safety else { return false }
        publishBlock = PublishBlock(kind: kind, endsAt: endsAt)
        return true
    }

    // MARK: Přezkum

    /// Odešle žádost o přezkum rozhodnutí. Stav obsahu se přepne na „čeká na přezkum“.
    func appeal(_ moderation: SafetyModeration, ref: SafetyContentRef?, statement: String) async throws -> SafetyModeration {
        guard let api = SocialAPI() else { throw APIError.unauthorized(SafetyText.signIn) }
        guard let jobId = moderation.jobId else { throw APIError.server(SafetyText.loadFailed) }
        let status = try await api.appeal(jobId: jobId, statement: statement.trimmingCharacters(in: .whitespacesAndNewlines))
        var updated = moderation
        updated.appeal = status
        updated.canAppeal = false
        if status == .pending { updated.state = .appealed }
        if let ref {
            states[ref] = updated
            watchReview(ref, updated)
        }
        if case .decision(let shownRef, let shown) = sheet, shownRef == ref, shown.jobId == moderation.jobId {
            sheet = .decision(ref: ref, moderation: updated)
        }
        return updated
    }

    /// Pauza mezi dotazy na výsledek přezkumu.
    static let reviewPollInterval: Duration = .seconds(5)
    /// Jak dlouho se na výsledek ptát, než to appka vzdá (výsledek pak ukáže feed při dalším načtení).
    static let reviewWatchLimit: TimeInterval = 2 * 3600

    /// Hlídá obsah, který posuzuje tým: každých pár sekund se zeptá na stav a jakmile tým rozhodne,
    /// stav u obsahu se hned přepne a hostitel ukáže výsledek. Volá se po odeslání žádosti
    /// a při zobrazení obsahu, který se posuzuje (i po novém spuštění appky).
    func watchReview(_ ref: SafetyContentRef, _ moderation: SafetyModeration) {
        guard moderation.state.isInReview, reviewWatches[ref] == nil else { return }
        let fetch = fetchStatus
        reviewWatches[ref] = Task { [weak self] in
            let started = Date()
            while !Task.isCancelled, Date().timeIntervalSince(started) < Self.reviewWatchLimit {
                try? await Task.sleep(for: Self.reviewPollInterval)
                guard !Task.isCancelled else { return }
                let fresh: SafetyModeration?
                do {
                    fresh = try await fetch(ref)
                } catch APIError.unauthorized {
                    break
                } catch {
                    continue
                }
                guard let self, !Task.isCancelled else { return }
                if let fresh, fresh.state.isInReview {
                    self.states[ref] = fresh
                    continue
                }
                self.resolveReview(ref, fresh)
                return
            }
            self?.reviewWatches[ref] = nil
        }
    }

    /// Tým obsah v téhle relaci schválil (po přezkumu): už není skrytý, i když to feed ještě neví.
    func approvedNow(_ ref: SafetyContentRef) -> Bool { states[ref]?.state == .approved }

    /// Je obsah právě hlídaný (pro „živý“ ukazatel u obsahu).
    func isWatching(_ ref: SafetyContentRef) -> Bool { reviewWatches[ref] != nil }

    private func resolveReview(_ ref: SafetyContentRef, _ fresh: SafetyModeration?) {
        reviewWatches[ref] = nil
        let approved = (fresh?.state ?? .approved) == .approved
        withAnimation(.snappy) {
            states[ref] = fresh ?? SafetyModeration(state: .approved)
        }
        if case .decision(let shownRef, _) = sheet, shownRef == ref { sheet = nil }
        reviewOutcome = ReviewOutcome(ref: ref, approved: approved, moderation: approved ? nil : fresh)
        UINotificationFeedbackGenerator().notificationOccurred(approved ? .success : .warning)
        AccessibilityNotification.Announcement(approved ? SafetyText.reviewApprovedTitle : SafetyText.reviewUpheldTitle).post()
        NotificationCenter.default.post(name: .safetyReviewResolved, object: ref)
    }

    /// Délka vysvětlení v žádosti o přezkum.
    static let appealLength = 5...1000

    // MARK: Úprava obsahu

    /// Kdo umí otevřít editor daného druhu (feed pro příspěvky, profil pro bio). Platí poslední, kdo se ukázal.
    func registerEditor(_ type: SafetyContentType, owner: UUID, _ open: @escaping (SafetyContentRef) -> Void) {
        editors[type] = (owner, open)
    }

    func unregisterEditor(_ type: SafetyContentType, owner: UUID) {
        if editors[type]?.0 == owner { editors[type] = nil }
    }

    func canEdit(_ ref: SafetyContentRef?) -> Bool {
        guard let ref else { return true }
        return editors[ref.type] != nil
    }

    /// Otevře existující editor s obsahem (úprava obsah nevytváří znovu).
    func edit(_ ref: SafetyContentRef?) {
        sheet = nil
        guard let ref, let open = editors[ref.type]?.1 else { return }
        // Až list odjede, jinak by se editor nemusel ukázat.
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            open(ref)
        }
    }

    // MARK: Zásady komunity

    func loadGuidelines() async {
        guard guidelines == nil, let api = SocialAPI() else { return }
        guidelines = try? await api.safetyGuidelines()
    }

    // MARK: Blokování a skrytí

    func loadBlocks(force: Bool = false) async -> [SocialAuthor]? {
        guard force || !blocksLoaded, let api = SocialAPI() else { return nil }
        guard let users = try? await api.blockedUsers() else { return nil }
        blocked = Set(users.map(\.publicId))
        blocksLoaded = true
        return users
    }

    func isBlocked(_ publicId: String) -> Bool { blocked.contains(publicId) }

    /// Zablokuje nebo odblokuje hráče. Vrátí, jestli se to povedlo.
    @discardableResult
    func setBlocked(_ author: SocialAuthor, _ on: Bool) async -> Bool {
        guard let api = SocialAPI() else { return false }
        do {
            try await api.setBlocked(author.publicId, on)
            if on { blocked.insert(author.publicId) } else { blocked.remove(author.publicId) }
            show(Toast(text: on ? SafetyText.blockedDone(author.username) : SafetyText.unblockedDone(author.username), icon: on ? "hand.raised.fill" : "hand.raised.slash.fill"))
            return true
        } catch {
            show(Toast(text: error.localizedDescription, icon: "exclamationmark.triangle.fill"))
            return false
        }
    }

    /// Skryje příspěvek nebo Story jen pro mě; `onUndo` vrátí obsah na místo, když hráč klepne na „Vrátit“.
    @discardableResult
    func hide(type: String, id: String, onUndo: @escaping () -> Void) async -> Bool {
        guard let api = SocialAPI() else { return false }
        do {
            try await api.setHidden(type: type, id: id, true)
            show(Toast(text: type == "story" ? SafetyText.hiddenStory : SafetyText.hiddenPost, icon: "eye.slash.fill", actionTitle: SafetyText.undo)) {
                Task {
                    guard (try? await api.setHidden(type: type, id: id, false)) != nil else { return }
                    onUndo()
                }
            }
            return true
        } catch {
            show(Toast(text: error.localizedDescription, icon: "exclamationmark.triangle.fill"))
            return false
        }
    }

    // MARK: Potvrzení dole

    func show(_ toast: Toast, action: (() -> Void)? = nil) {
        toastTask?.cancel()
        toastAction = action
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { self.toast = toast }
        let id = toast.id
        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(action == nil ? 2.2 : 4.5))
            guard !Task.isCancelled, self?.toast?.id == id else { return }
            self?.hideToast()
        }
    }

    func runToastAction() {
        let action = toastAction
        hideToast()
        action?()
    }

    func hideToast() {
        toastAction = nil
        withAnimation(.easeOut(duration: 0.2)) { toast = nil }
    }

    // MARK: Hostitelé

    func addHost(_ id: UUID) {
        hosts.removeAll { $0 == id }
        hosts.append(id)
    }

    func removeHost(_ id: UUID) {
        hosts.removeAll { $0 == id }
    }

    /// Po odhlášení nic z předchozího účtu nezůstane.
    func reset() {
        polls.values.forEach { $0.cancel() }
        stillTasks.values.forEach { $0.cancel() }
        reviewWatches.values.forEach { $0.cancel() }
        reviewWatches = [:]
        reviewOutcome = nil
        polls = [:]
        stillTasks = [:]
        resolvers = [:]
        states = [:]
        checks = []
        sheet = nil
        blocked = []
        blocksLoaded = false
        hideToast()
    }
}

// MARK: - Modifikátory

extension View {
    /// Místo, kde Safety Shield ukazuje proužek kontroly, potvrzení a list s výsledkem.
    /// Dej na kořen appky a do každého listu nebo celoobrazovkového okna, odkud se publikuje.
    func safetyHost() -> some View { modifier(SafetyHostModifier()) }

    /// Tenhle pohled umí otevřít editor obsahu daného druhu („Upravit obsah“ v listu zamítnutí).
    func safetyEditor(_ type: SafetyContentType, _ open: @escaping (SafetyContentRef) -> Void) -> some View {
        modifier(SafetyEditorModifier(type: type, open: open))
    }
}

private struct SafetyHostModifier: ViewModifier {
    @State private var token = UUID()

    func body(content: Content) -> some View {
        let center = SafetyCenter.shared
        let top = center.hosts.last == token
        content
            .overlay(alignment: .top) {
                if top, let check = center.checks.last {
                    SafetyCheckBanner(check: check, count: center.checks.count)
                        .padding(.horizontal, 16)
                        .padding(.top, 6)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .overlay(alignment: .bottom) {
                if top, let toast = center.toast {
                    SafetyToastView(toast: toast)
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .overlay {
                if top, let outcome = center.reviewOutcome {
                    SafetyReviewOutcomeView(outcome: outcome) { center.reviewOutcome = nil }
                        .transition(.opacity)
                }
            }
            .animation(.snappy, value: center.reviewOutcome)
            .sheet(item: Binding(
                get: { top ? center.sheet : nil },
                set: { if top { center.sheet = $0 } }
            )) { sheet in
                SafetySheetView(sheet: sheet)
            }
            .onAppear { center.addHost(token) }
            .onDisappear { center.removeHost(token) }
    }
}

private struct SafetyEditorModifier: ViewModifier {
    var type: SafetyContentType
    var open: (SafetyContentRef) -> Void
    @State private var owner = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear { SafetyCenter.shared.registerEditor(type, owner: owner, open) }
            .onDisappear { SafetyCenter.shared.unregisterEditor(type, owner: owner) }
    }
}

extension Notification.Name {
    /// Tým rozhodl o přezkumu obsahu (`object` je `SafetyContentRef`). Feed si může obsah znovu načíst.
    static let safetyReviewResolved = Notification.Name("safetyReviewResolved")
}
