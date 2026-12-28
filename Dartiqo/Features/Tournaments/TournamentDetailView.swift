import SwiftUI
import EventKit
import EventKitUI

/// Detail turnaje: tmavá hlavička s datem a místem, kulaté akce (Navigovat, Kalendář, Registrace, Pozvat, Web),
/// kamarádi, údaje, popis, novinky, komunita a správa. Dole stále viditelné „Jdu“ a „Mám zájem“.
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
    @State private var showPoster = false
    @State private var sheet: Sheet?
    @State private var calendarDraft: EventBox?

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
            ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) }
            if let t = shown {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button(t.saved == true ? "Odebrat z uložených" : "Uložit", systemImage: t.saved == true ? "bookmark.fill" : "bookmark") {
                        Task { await toggleSave(t) }
                    }
                    shareMenu(t)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let t = shown, !t.isCancelled { attendBar(t) }
        }
        .refreshable { await load() }
        .task { await load() }
        .steadySheet(item: $sheet) { item in
            if let t = shown {
                sheetView(item, t)
            }
        }
        .steadySheet(item: $calendarDraft) { box in
            TournamentEventEditor(store: box.store, event: box.event) { calendarDraft = nil }
                .ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $showPoster) {
            if let poster { TournamentPosterViewer(image: poster) }
        }
        .alert("Tournament Hub", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("OK") { notice = nil }
        } message: { Text(notice ?? "") }
    }

    // MARK: Obsah

    @ViewBuilder private func content(_ t: Tournament) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            hero(t)
            statusBanner(t)
            actions(t)
            if let friends = t.friends, !friends.isEmpty { friendsBlock(friends) }
            info(t)
            textBlocks(t)
            if let updates = t.updates, !updates.isEmpty { updatesBlock(updates) }
            links(t)
            footer
        }
        .readableWidth()
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private func hero(_ t: Tournament) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Circle().fill(t.dartType.color).frame(width: 8, height: 8)
                        Text([t.dartType == .unknown ? "Typ šipek neuveden" : t.dartType.title, t.categoryLabel]
                            .compactMap { $0 }.joined(separator: " · ").uppercased())
                            .font(.system(size: 12, weight: .semibold))
                            .kerning(1.1)
                            .foregroundStyle(.white.opacity(0.65))
                            .lineLimit(1)
                    }
                    Text(t.title)
                        .font(.system(size: 24, weight: .heavy).width(.expanded))
                        .kerning(-0.6)
                        .foregroundStyle(.white)
                        .strikethrough(t.isCancelled)
                        .lineLimit(5)
                        .minimumScaleFactor(0.8)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let poster {
                    Button { showPoster = true } label: {
                        Image(uiImage: poster)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 64, height: 88)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.white.opacity(0.15)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Plakát turnaje")
                }
            }
            Rectangle().fill(.white.opacity(0.1)).frame(height: 0.5)
            VStack(alignment: .leading, spacing: 4) {
                Text(dayTitle(t))
                    .font(.system(size: 19, weight: .black).width(.expanded))
                    .kerning(-0.4)
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                Text(t.startTime.map { "Začátek \($0)" } ?? "Čas bude upřesněn")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(t.startTime == nil ? .white.opacity(0.6) : Theme.brand)
            }
            .accessibilityElement(children: .combine)
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "mappin.and.ellipse").foregroundStyle(.white.opacity(0.6))
                Text([t.address ?? t.placeText, t.distanceKm.map { "\(HubFormat.distance($0)) od tebe" }].compactMap { $0 }.joined(separator: " · "))
                    .foregroundStyle(.white.opacity(0.8))
            }
            .font(.subheadline)
            .accessibilityElement(children: .combine)
            if t.organizer != nil || verificationText(t.verification) != nil {
                HStack(spacing: 10) {
                    if let org = t.organizer {
                        Label {
                            Text("Pořádá \(org.name)").lineLimit(1)
                        } icon: {
                            Image(systemName: org.verified == true ? "checkmark.seal.fill" : "person.crop.circle")
                                .foregroundStyle(org.verified == true ? Theme.brand : .white.opacity(0.6))
                        }
                    }
                    if let v = verificationText(t.verification) {
                        Label(v, systemImage: "checkmark.shield.fill").foregroundStyle(Theme.positive)
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(20)
        .background(HeroCardBackground(cornerRadius: 28, glow: t.dartType == .unknown ? Theme.brand : t.dartType.color))
    }

    @ViewBuilder private func statusBanner(_ t: Tournament) -> some View {
        if t.isCancelled || t.isPostponed || t.isUpdated {
            let color = t.isCancelled ? Theme.negative : Theme.warning
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: t.isCancelled ? "xmark.octagon.fill" : "exclamationmark.triangle.fill")
                    .font(.title3)
                VStack(alignment: .leading, spacing: 3) {
                    Text(t.isCancelled ? "Turnaj je zrušený" : t.isPostponed ? "Turnaj je odložený" : "Turnaj se změnil")
                        .font(.headline)
                    if let reason = t.statusReason { Text(reason).font(.subheadline) }
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(color)
            .padding(16)
            .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: TournamentStyle.radius, style: .continuous))
            .accessibilityElement(children: .combine)
        }
    }

    private struct Action: Identifiable {
        var title: String
        var icon: String
        var run: () -> Void
        var id: String { title }
    }

    private func availableActions(_ t: Tournament) -> [Action] {
        var list: [Action] = []
        if let s = t.directionsUrl, let url = URL(string: s) {
            list.append(Action(title: "Navigovat", icon: "arrow.triangle.turn.up.right.diamond.fill") { openURL(url) })
        }
        if t.start != nil {
            list.append(Action(title: "Kalendář", icon: "calendar.badge.plus") { addToCalendar(t) })
        }
        if let s = t.registrationUrl, let url = URL(string: s) {
            list.append(Action(title: "Registrace", icon: "person.crop.circle.badge.plus") { openURL(url) })
        }
        if !t.isCancelled {
            list.append(Action(title: "Pozvat", icon: "paperplane.fill") { sheet = .send })
        }
        if let s = t.websiteUrl ?? t.source?.url, let url = URL(string: s) {
            list.append(Action(title: "Web", icon: "safari.fill") { openURL(url) })
        }
        return list
    }

    @ViewBuilder private func actions(_ t: Tournament) -> some View {
        let list = availableActions(t)
        if !list.isEmpty {
            HStack(alignment: .top, spacing: 0) {
                ForEach(list) { a in
                    Button(action: a.run) {
                        VStack(spacing: 7) {
                            Image(systemName: a.icon)
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(Theme.accent)
                                .frame(width: 56, height: 56)
                                .background(TournamentStyle.cell, in: Circle())
                            Text(a.title)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TournamentCirclePressStyle())
                }
            }
        }
    }

    private func friendsBlock(_ friends: [Tournament.Friend]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TournamentSectionHeader(title: "Kamarádi")
            HStack(spacing: 12) {
                HStack(spacing: -10) {
                    ForEach(friends.prefix(4), id: \.user.publicId) { f in
                        SocialAvatar(author: f.user, size: 34)
                            .overlay(Circle().strokeBorder(TournamentStyle.cell, lineWidth: 2))
                    }
                }
                Text(friendsSummary(friends))
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
            .background(TournamentStyle.cell, in: RoundedRectangle(cornerRadius: TournamentStyle.radius, style: .continuous))
            .accessibilityElement(children: .combine)
        }
    }

    private func friendsSummary(_ friends: [Tournament.Friend]) -> String {
        let going = friends.filter { $0.status == .going }
        let interested = friends.count - going.count
        var parts: [String] = []
        if let first = going.first {
            parts.append(going.count == 1 ? "\(first.user.displayName) jde" : "\(first.user.displayName) a \(going.count - 1) \(going.count == 2 ? "další jdou" : "dalších jde")")
        }
        if interested > 0 {
            parts.append(interested == 1 ? "1 má zájem" : "\(interested) mají zájem")
        }
        return parts.joined(separator: " · ")
    }

    private func info(_ t: Tournament) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TournamentSectionHeader(title: "Informace")
            TournamentGroupCard {
                infoRow("calendar", "Kdy", t.whenText)
                if t.registrationTime != nil || t.registrationDeadline != nil {
                    infoRow("person.badge.clock", "Prezence", [
                        t.registrationTime.map { "od \($0)" },
                        t.registrationDeadline.flatMap { ISO8601DateFormatter().date(from: $0) }.map {
                            "přihlášky do " + $0.formatted(.dateTime.day().month().hour().minute().locale(Locale(identifier: "cs_CZ")))
                        },
                    ].compactMap { $0 }.joined(separator: " · "))
                }
                if let s = t.directionsUrl, let url = URL(string: s) {
                    Button { openURL(url) } label: { infoRow("mappin.and.ellipse", "Kde", t.address ?? t.placeText, link: true) }
                        .buttonStyle(TournamentRowPressStyle())
                } else {
                    infoRow("mappin.and.ellipse", "Kde", t.address ?? t.placeText)
                }
                if let fee = t.feeText { infoRow("banknote", "Startovné", fee) }
                if let f = t.gameFormat { infoRow("target", "Formát", f) }
                if let m = t.maxPlayers { infoRow("person.3", "Kapacita", "\(m) hráčů") }
                if let p = t.prizeMoney { infoRow("trophy", "Ceny", p) }
                if let c = t.contact { infoRow("phone", "Kontakt", c) }
            }
        }
    }

    private func infoRow(_ icon: String, _ title: String, _ value: String, link: Bool = false) -> some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Text(value)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if link {
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func textBlocks(_ t: Tournament) -> some View {
        let description = t.description?.nilIfEmpty
        let rules = t.rules?.nilIfEmpty
        if description != nil || rules != nil {
            VStack(alignment: .leading, spacing: 8) {
                TournamentSectionHeader(title: "O turnaji")
                VStack(alignment: .leading, spacing: 14) {
                    if let description {
                        Text(description).textSelection(.enabled)
                    }
                    if let rules {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Pravidla").font(.subheadline.weight(.semibold))
                            Text(rules).font(.subheadline).foregroundStyle(.secondary).textSelection(.enabled)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(TournamentStyle.cell, in: RoundedRectangle(cornerRadius: TournamentStyle.radius, style: .continuous))
            }
        }
    }

    private func updatesBlock(_ updates: [Tournament.Update]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TournamentSectionHeader(title: "Od pořadatele")
            TournamentGroupCard {
                ForEach(updates, id: \.self) { u in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(u.body)
                        Text(HubFormat.relative(u.at)).font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                }
            }
        }
    }

    private func links(_ t: Tournament) -> some View {
        TournamentGroupCard {
            Button { sheet = .comments } label: {
                linkRow("bubble.left.and.bubble.right.fill", "Komentáře", value: t.commentCount.flatMap { $0 > 0 ? "\($0)" : nil })
            }
            .buttonStyle(TournamentRowPressStyle())
            Button { sheet = .chat } label: { linkRow("message.fill", "Chat hráčů, kteří jdou") }
                .buttonStyle(TournamentRowPressStyle())
            NavigationLink { TournamentSourcesView(tournament: t) } label: {
                linkRow("doc.text.magnifyingglass", "Zdroje a změny", value: t.lastVerifiedAt.map { HubFormat.relative($0) })
            }
            .buttonStyle(TournamentRowPressStyle())
            if t.canEdit == true {
                Button { sheet = .edit } label: { linkRow("square.and.pencil", "Upravit údaje") }
                    .buttonStyle(TournamentRowPressStyle())
                Button { sheet = .status } label: { linkRow("calendar.badge.exclamationmark", "Zrušit nebo odložit") }
                    .buttonStyle(TournamentRowPressStyle())
                Button { sheet = .update } label: { linkRow("megaphone.fill", "Napsat novinku hráčům") }
                    .buttonStyle(TournamentRowPressStyle())
            } else if t.claim == "pending" {
                linkRow("hourglass", "Žádost o správu čeká na schválení", chevron: false)
                    .foregroundStyle(.secondary)
            } else {
                Button { sheet = .claim } label: { linkRow("person.badge.shield.checkmark.fill", "Jsem pořadatel tohoto turnaje") }
                    .buttonStyle(TournamentRowPressStyle())
            }
        }
    }

    private func linkRow(_ icon: String, _ title: String, value: String? = nil, chevron: Bool = true) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 24)
            Text(title)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let value {
                Text(value).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }
            if chevron { TournamentDisclosure() }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 52)
        .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { sheet = .report } label: {
                Label("Nahlásit chybu v údajích", systemImage: "exclamationmark.bubble")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            .buttonStyle(.plain)
            Text("Dartiqo turnaje nepořádá. Údaje pocházejí z veřejných zdrojů a mohou se změnit — ověř si je u pořadatele. „Jdu“ není registrace.")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 4)
    }

    // MARK: Spodní lišta

    private func attendBar(_ t: Tournament) -> some View {
        let going = t.myStatus == .going
        let interested = t.myStatus == .interested
        return HStack(spacing: 10) {
            Button { Task { await attend(t, going ? nil : .going) } } label: {
                VStack(spacing: 1) {
                    Label(going ? "Jdeš" : "Jdu", systemImage: going ? "checkmark.circle.fill" : "figure.walk")
                        .font(.headline)
                    Text(countText(t.goingCount ?? 0, going: true))
                        .font(.caption2.weight(.medium))
                        .opacity(0.7)
                }
                .foregroundStyle(Theme.onAccent)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    if going {
                        RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.black.opacity(0.25), lineWidth: 2)
                    }
                }
            }
            .buttonStyle(TournamentCirclePressStyle())
            .accessibilityAddTraits(going ? .isSelected : [])
            Button { Task { await attend(t, interested ? nil : .interested) } } label: {
                VStack(spacing: 1) {
                    Label("Mám zájem", systemImage: interested ? "star.fill" : "star")
                        .font(.headline)
                    Text(countText(t.interestedCount ?? 0, going: false))
                        .font(.caption2.weight(.medium))
                        .opacity(0.7)
                }
                .foregroundStyle(interested ? Theme.accent : .primary)
                .frame(maxWidth: .infinity, minHeight: 54)
                .glassEffect(interested ? .regular.tint(Theme.brand.opacity(0.25)).interactive() : .regular.interactive(),
                             in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(interested ? .isSelected : [])
        }
        .disabled(busy)
        .readableWidth()
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 4)
        .background {
            LinearGradient(colors: [Theme.background.opacity(0), Theme.background.opacity(0.92), Theme.background],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea(edges: .bottom)
                .allowsHitTesting(false)
        }
    }

    private func countText(_ n: Int, going: Bool) -> String {
        if n == 0 { return going ? "Buď první z Dartiqo" : "Zatím nikdo" }
        return going ? (n == 1 ? "1 hráč jde" : n < 5 ? "\(n) hráči jdou" : "\(n) hráčů jde") : "\(n) z Dartiqo"
    }

    private func dayTitle(_ t: Tournament) -> String {
        guard let start = t.start else { return "TERMÍN BUDE UPŘESNĚN" }
        let cs = Locale(identifier: "cs_CZ")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague") ?? .current
        var style = Date.FormatStyle(date: .omitted, time: .omitted, locale: cs, calendar: calendar, timeZone: calendar.timeZone)
            .weekday(.wide).day().month(.wide)
        if calendar.component(.year, from: start) != calendar.component(.year, from: .now) { style = style.year() }
        var text = start.formatted(style)
        if let end = t.endDate.flatMap(HubFormat.day), end != start {
            text += " – " + end.formatted(Date.FormatStyle(date: .omitted, time: .omitted, locale: cs, calendar: calendar, timeZone: calendar.timeZone).day().month(.wide))
        }
        return text.uppercased(with: cs)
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

    static func fieldName(_ field: String) -> String {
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

/// Kulatá akce a hlavní tlačítko: při stisku se lehce zmenší.
struct TournamentCirclePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Zdroje turnaje, poslední ověření a historie změn.
struct TournamentSourcesView: View {
    var tournament: Tournament

    var body: some View {
        let t = tournament
        List {
            Section {
                ForEach(t.sources ?? (t.source.map { [$0] } ?? []), id: \.url) { s in
                    if let url = URL(string: s.url) {
                        Link(destination: url) {
                            HStack(spacing: 12) {
                                Image(systemName: s.type == "facebook" ? "person.2.circle" : "globe")
                                    .foregroundStyle(Theme.accent)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.host).foregroundStyle(.primary).lineLimit(1)
                                    if let seen = s.lastSeenAt {
                                        Text("Viděno \(HubFormat.relative(seen))").font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
            } header: {
                Text("Zdroje")
            } footer: {
                if let at = t.lastVerifiedAt { Text("Naposledy ověřeno \(HubFormat.relative(at)).") }
            }
            Section("Historie změn") {
                if let changes = t.changes, !changes.isEmpty {
                    ForEach(changes, id: \.self) { c in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(TournamentDetailView.fieldName(c.field)).font(.subheadline.weight(.semibold))
                            Text("\(c.old ?? "—") → \(c.new ?? "—")").font(.subheadline).foregroundStyle(.secondary)
                            if let at = c.at { Text(HubFormat.relative(at)).font(.caption).foregroundStyle(.tertiary) }
                        }
                        .accessibilityElement(children: .combine)
                    }
                } else {
                    Text("Od zveřejnění se nic nezměnilo.").foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Zdroje a změny")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }
}

/// Plakát přes celou obrazovku s přiblížením.
struct TournamentPosterViewer: View {
    var image: UIImage
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .scaleEffect(scale)
                .gesture(MagnifyGesture().onChanged { scale = max(1, min(4, $0.magnification)) }.onEnded { _ in
                    withAnimation(.snappy) { scale = 1 }
                })
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityLabel("Plakát turnaje")
            Button("Zavřít", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .glassEffect(.regular.interactive(), in: Circle())
                .padding(16)
        }
    }
}
