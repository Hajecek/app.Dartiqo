import SwiftUI
import EventKit
import EventKitUI

/// Detail turnaje: termín, místo, registrace, zdroje a akce (Jdu, Mám zájem, Uložit, Sdílet,
/// Do kalendáře, Navigovat, Registrace, Nahlásit chybu), kamarádi, komentáře a správa pořadatelem.
struct TournamentDetailView: View {
    var id: String
    var preview: Tournament? = nil

    private let model = TournamentHubModel.shared
    @Environment(\.openURL) private var openURL
    @State private var tournament: Tournament?
    @State private var error: String?
    @State private var busy = false
    @State private var notice: String?
    @State private var poster: UIImage?
    @State private var sheet: Sheet?
    @State private var calendarDraft: EventBox?
    @State private var showChanges = false

    enum Sheet: String, Identifiable {
        case report, claim, send, feed, comments, chat, edit, status, update
        var id: String { rawValue }
    }

    private var shown: Tournament? { tournament ?? preview.map { model.current($0) } }

    var body: some View {
        ScrollView {
            if let t = shown {
                content(t)
            } else if let error {
                TournamentErrorCard(message: error) { Task { await load() } }
                    .padding(16)
            } else {
                ProgressView().frame(maxWidth: .infinity).padding(.top, 60)
            }
        }
        .screen()
        .navigationTitle(shown?.title ?? "Turnaj")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if let t = shown {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button(t.saved == true ? "Odebrat z uložených" : "Uložit", systemImage: t.saved == true ? "bookmark.fill" : "bookmark") {
                        Task { await toggleSave(t) }
                    }
                    shareMenu(t)
                }
            }
        }
        .refreshable { await load() }
        .task { await load() }
        .sheet(item: $sheet) { item in
            if let t = shown {
                sheetView(item, t)
            }
        }
        .sheet(item: $calendarDraft) { box in
            TournamentEventEditor(store: box.store, event: box.event) { calendarDraft = nil }
                .ignoresSafeArea()
        }
        .alert("Tournament Hub", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("OK") { notice = nil }
        } message: { Text(notice ?? "") }
    }

    // MARK: Obsah

    @ViewBuilder private func content(_ t: Tournament) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            header(t)
            attendBar(t)
            actions(t)
            info(t)
            if let friends = t.friends, !friends.isEmpty { friendsBlock(friends) }
            if let updates = t.updates, !updates.isEmpty { updatesBlock(updates) }
            if let poster { posterBlock(poster) }
            textBlocks(t)
            community(t)
            sourcesBlock(t)
            organizerBlock(t)
            Text("Dartiqo turnaje nepořádá. Údaje pocházejí z veřejných zdrojů a mohou se změnit — ověř si je u pořadatele. „Jdu“ není registrace.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
    }

    private func header(_ t: Tournament) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                TournamentTypeBadge(type: t.dartType)
                if let label = t.categoryLabel {
                    Text(label).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                }
                Spacer()
                if let v = verificationText(t.verification) {
                    Label(v, systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.positive)
                }
            }
            Text(t.title)
                .font(.title2.weight(.bold))
                .strikethrough(t.isCancelled)
            if let org = t.organizer {
                HStack(spacing: 4) {
                    Text("Pořádá \(org.name)")
                    if org.verified == true {
                        Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.accent).accessibilityLabel("ověřený pořadatel")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            if t.isCancelled || t.isPostponed || t.isUpdated {
                let color = t.isCancelled ? Theme.negative : Theme.warning
                VStack(alignment: .leading, spacing: 4) {
                    Text(t.isCancelled ? "Turnaj je zrušený" : t.isPostponed ? "Turnaj je odložený" : "Turnaj se změnil")
                        .font(.headline)
                    if let reason = t.statusReason { Text(reason).font(.subheadline) }
                }
                .foregroundStyle(color)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private func attendBar(_ t: Tournament) -> some View {
        HStack(spacing: 10) {
            attendButton(t, .going, title: "Jdu", icon: "checkmark.circle", count: t.goingCount ?? 0)
            attendButton(t, .interested, title: "Mám zájem", icon: "star", count: t.interestedCount ?? 0)
        }
        .disabled(busy || t.isCancelled)
    }

    private func attendButton(_ t: Tournament, _ status: TournamentAttendance, title: String, icon: String, count: Int) -> some View {
        let on = t.myStatus == status
        return Button {
            Task { await attend(t, on ? nil : status) }
        } label: {
            VStack(spacing: 2) {
                Label(title, systemImage: on ? icon + ".fill" : icon).font(.headline)
                Text(count == 0 ? "zatím nikdo" : "\(count) z Dartiqo").font(.caption)
                    .opacity(0.75)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .foregroundStyle(on ? Theme.onAccent : .primary)
            .background(on ? AnyShapeStyle(Theme.accentFill) : AnyShapeStyle(Theme.card), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func actions(_ t: Tournament) -> some View {
        let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
        return LazyVGrid(columns: columns, spacing: 10) {
            actionTile("Do kalendáře", "calendar.badge.plus", enabled: t.start != nil) { addToCalendar(t) }
            actionTile("Navigovat", "arrow.triangle.turn.up.right.diamond.fill", enabled: t.directionsUrl != nil) {
                if let s = t.directionsUrl, let url = URL(string: s) { openURL(url) }
            }
            actionTile("Registrace", "person.crop.circle.badge.plus", enabled: t.registrationUrl != nil) {
                if let s = t.registrationUrl, let url = URL(string: s) { openURL(url) }
            }
            actionTile("Pozvat", "paperplane.fill", enabled: !t.isCancelled) { sheet = .send }
            actionTile("Web akce", "safari", enabled: (t.websiteUrl ?? t.source?.url) != nil) {
                if let s = t.websiteUrl ?? t.source?.url, let url = URL(string: s) { openURL(url) }
            }
            actionTile("Nahlásit chybu", "exclamationmark.bubble", enabled: true) { sheet = .report }
        }
    }

    private func actionTile(_ title: String, _ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.title3).foregroundStyle(enabled ? Theme.accent : .secondary)
                Text(title).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
    }

    private func info(_ t: Tournament) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            infoRow("calendar", "Kdy", t.whenText)
            if t.registrationTime != nil || t.registrationDeadline != nil {
                infoRow("person.badge.clock", "Prezence", [
                    t.registrationTime.map { "od \($0)" },
                    t.registrationDeadline.flatMap { ISO8601DateFormatter().date(from: $0) }.map {
                        "přihlášky do " + $0.formatted(.dateTime.day().month().hour().minute().locale(Locale(identifier: "cs_CZ")))
                    },
                ].compactMap { $0 }.joined(separator: " · "))
            }
            infoRow("mappin.and.ellipse", "Kde", [t.address ?? t.placeText, t.distanceKm.map { "\(HubFormat.distance($0)) od tebe" }].compactMap { $0 }.joined(separator: "\n"))
            if let fee = t.feeText { infoRow("banknote", "Startovné", fee) }
            if let f = t.gameFormat { infoRow("target", "Formát", f) }
            if let m = t.maxPlayers { infoRow("person.3", "Kapacita", "\(m) hráčů") }
            if let p = t.prizeMoney { infoRow("trophy", "Ceny", p) }
            if let c = t.contact { infoRow("phone", "Kontakt", c) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surface()
    }

    private func infoRow(_ icon: String, _ title: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).frame(width: 22).foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Text(value).font(.body).textSelection(.enabled)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func friendsBlock(_ friends: [Tournament.Friend]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Kamarádi", systemImage: "person.2.fill").labelStyle(BlockLabelStyle()).font(.headline)
            ForEach(friends, id: \.user.publicId) { f in
                HStack(spacing: 10) {
                    Avatar(name: f.user.displayName, size: 32)
                    Text(f.user.displayName)
                    Spacer()
                    Text(f.status == .going ? "Jde" : "Má zájem")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(f.status == .going ? Theme.positive : .secondary)
                }
            }
        }
        .surface()
    }

    private func updatesBlock(_ updates: [Tournament.Update]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Od pořadatele", systemImage: "megaphone.fill").labelStyle(BlockLabelStyle()).font(.headline)
            ForEach(updates, id: \.self) { u in
                VStack(alignment: .leading, spacing: 2) {
                    Text(u.body)
                    Text(HubFormat.relative(u.at)).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surface()
    }

    private func posterBlock(_ image: UIImage) -> some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityLabel("Plakát turnaje")
    }

    @ViewBuilder private func textBlocks(_ t: Tournament) -> some View {
        if let d = t.description, !d.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("O turnaji").font(.headline)
                Text(d).textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .surface()
        }
        if let r = t.rules, !r.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("Pravidla").font(.headline)
                Text(r).textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .surface()
        }
    }

    private func community(_ t: Tournament) -> some View {
        VStack(spacing: 0) {
            Button { sheet = .comments } label: {
                HStack {
                    Label("Komentáře", systemImage: "bubble.left.and.bubble.right")
                    Spacer()
                    if let c = t.commentCount, c > 0 { Text("\(c)").foregroundStyle(.secondary) }
                    Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                }
                .padding(.vertical, 12)
            }
            Divider()
            Button { sheet = .chat } label: {
                HStack {
                    Label("Chat hráčů, kteří jdou", systemImage: "message")
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                }
                .padding(.vertical, 12)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func sourcesBlock(_ t: Tournament) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Zdroje").font(.headline)
            ForEach(t.sources ?? (t.source.map { [$0] } ?? []), id: \.url) { s in
                if let url = URL(string: s.url) {
                    Link(destination: url) {
                        HStack {
                            Image(systemName: s.type == "facebook" ? "person.2.circle" : "globe")
                            Text(s.host).lineLimit(1)
                            Spacer()
                            Image(systemName: "arrow.up.right.square").foregroundStyle(.secondary)
                        }
                    }
                }
            }
            if let at = t.lastVerifiedAt {
                Text("Naposledy ověřeno \(HubFormat.relative(at))").font(.caption).foregroundStyle(.secondary)
            }
            if let changes = t.changes, !changes.isEmpty {
                DisclosureGroup("Historie změn (\(changes.count))", isExpanded: $showChanges) {
                    ForEach(changes, id: \.self) { c in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(fieldName(c.field)).font(.caption.weight(.semibold))
                            Text("\(c.old ?? "—") → \(c.new ?? "—")").font(.caption)
                            if let at = c.at { Text(HubFormat.relative(at)).font(.caption2).foregroundStyle(.secondary) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 6)
                    }
                }
                .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surface()
    }

    @ViewBuilder private func organizerBlock(_ t: Tournament) -> some View {
        if t.canEdit == true {
            VStack(alignment: .leading, spacing: 10) {
                Label("Správa turnaje", systemImage: "wrench.and.screwdriver").labelStyle(BlockLabelStyle()).font(.headline)
                Button("Upravit údaje", systemImage: "square.and.pencil") { sheet = .edit }
                Button("Zrušit nebo odložit", systemImage: "calendar.badge.exclamationmark") { sheet = .status }
                Button("Napsat novinku hráčům", systemImage: "megaphone") { sheet = .update }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .surface()
        } else if t.claim == "pending" {
            Label("Žádost o správu turnaje čeká na schválení.", systemImage: "hourglass")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        } else {
            Button { sheet = .claim } label: {
                Label("Jsem pořadatel tohoto turnaje", systemImage: "person.badge.shield.checkmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }

    // MARK: Sdílení

    private func shareMenu(_ t: Tournament) -> some View {
        Menu("Sdílet", systemImage: "square.and.arrow.up") {
            Button("Poslat kamarádům a do skupin", systemImage: "paperplane") { sheet = .send }
            Button("Sdílet do feedu", systemImage: "rectangle.stack.badge.plus") { sheet = .feed }
            if let url = shareURL(t) {
                ShareLink(item: url, subject: Text(t.title), message: Text("🎯 \(t.title) · \(t.whenText) · \(t.placeText)")) {
                    Label("Další aplikace", systemImage: "square.and.arrow.up")
                }
            }
        }
    }

    private func shareURL(_ t: Tournament) -> URL? {
        guard let path = t.shareUrl, let base = model.api?.baseURL else { return nil }
        return base.appending(path: String(path.drop { $0 == "/" }))
    }

    @ViewBuilder private func sheetView(_ item: Sheet, _ t: Tournament) -> some View {
        switch item {
        case .report: TournamentReportSheet(tournament: t)
        case .claim: TournamentClaimSheet(tournament: t) { Task { await load() } }
        case .send: TournamentSendSheet(tournament: t)
        case .feed: TournamentFeedShareSheet(tournament: t)
        case .comments: TournamentCommentsView(tournament: t, channel: .comment)
        case .chat: TournamentCommentsView(tournament: t, channel: .chat)
        case .edit: TournamentEditSheet(tournament: t) { Task { await load() } }
        case .status: TournamentStatusSheet(tournament: t) { Task { await load() } }
        case .update: TournamentUpdateSheet(tournament: t) { Task { await load() } }
        }
    }

    // MARK: Akce

    private func load() async {
        guard let api = model.api else { error = "Přihlas se k Dartiqo účtu."; return }
        do {
            let t = try await api.detail(id, near: model.location.coordinate)
            tournament = t
            model.apply(t)
            error = nil
            if t.posterUrl != nil, poster == nil, let data = try? await api.posterData(t.id) {
                poster = UIImage(data: data)
            }
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func toggleSave(_ t: Tournament) async {
        do {
            try await model.toggleSaved(t)
            tournament = model.current(t)
        } catch {
            notice = error.localizedDescription
        }
    }

    private func attend(_ t: Tournament, _ status: TournamentAttendance?) async {
        guard let api = model.api else { return }
        busy = true
        defer { busy = false }
        do {
            let r = try await api.attend(t.id, status: status)
            var copy = t
            copy.myStatus = r.myStatus
            copy.goingCount = r.goingCount
            copy.interestedCount = r.interestedCount
            tournament = copy
            model.apply(copy)
            if status == .going, copy.registrationUrl != nil || r.notice != nil {
                notice = r.notice
            }
        } catch {
            notice = error.localizedDescription
        }
    }

    private func addToCalendar(_ t: Tournament) {
        guard let start = t.start else { return }
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        event.title = (t.isCancelled ? "ZRUŠENO: " : "") + t.title
        event.location = t.address ?? t.placeText
        var notes = "Ověř si informace u pořadatele."
        if t.startTime == nil { notes = "Čas bude upřesněn. " + notes }
        if let src = t.source?.url { notes += "\n" + src }
        event.notes = notes
        event.url = shareURL(t)
        let tz = TimeZone(identifier: t.timezone ?? "Europe/Prague") ?? .current
        event.timeZone = tz
        if let time = t.startTime, let day = t.startDate {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = tz
            f.dateFormat = "yyyy-MM-dd HH:mm"
            let begin = f.date(from: "\(day) \(time)") ?? start
            event.startDate = begin
            event.endDate = begin.addingTimeInterval(6 * 3600)
        } else {
            event.isAllDay = true
            event.startDate = start
            event.endDate = t.endDate.flatMap(HubFormat.day) ?? start
        }
        calendarDraft = EventBox(store: store, event: event)
    }

    private func verificationText(_ v: String?) -> String? {
        switch v {
        case "organizer_verified": "Ověřeno pořadatelem"
        case "admin_verified": "Ověřeno"
        case "auto_verified": "Ověřeno ze zdroje"
        default: nil
        }
    }

    private func fieldName(_ field: String) -> String {
        switch field {
        case "start_date": "Datum"
        case "start_time": "Začátek"
        case "venue_name": "Místo"
        case "street": "Ulice"
        case "city": "Město"
        case "status": "Stav"
        case "entry_fee": "Startovné"
        case "title": "Název"
        default: field.replacingOccurrences(of: "_", with: " ")
        }
    }
}

private struct EventBox: Identifiable {
    let store: EKEventStore
    let event: EKEvent
    var id: ObjectIdentifier { ObjectIdentifier(event) }
}

/// Systémový editor události. Od iOS 17 běží mimo aplikaci a nepotřebuje přístup ke kalendáři.
struct TournamentEventEditor: UIViewControllerRepresentable {
    var store: EKEventStore
    var event: EKEvent
    var onDone: () -> Void

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let vc = EKEventEditViewController()
        vc.eventStore = store
        vc.event = event
        vc.editViewDelegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ vc: EKEventEditViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onDone: onDone) }

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let onDone: () -> Void
        init(onDone: @escaping () -> Void) { self.onDone = onDone }
        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            onDone()
        }
    }
}
