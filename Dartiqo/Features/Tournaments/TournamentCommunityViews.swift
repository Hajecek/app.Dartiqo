import SwiftUI

extension Tournament {
    /// Podoba pro Tournament Message Card (lokální náhled; server ji při odeslání sestaví sám).
    var share: SocialTournamentShare {
        SocialTournamentShare(id: id, title: title, dartType: dartType, startDate: startDate, endDate: endDate, startTime: startTime,
                              city: city, venueName: venueName, countryCode: countryCode, status: status)
    }
}

// MARK: - Poslat kamarádům a do skupin

/// Pošle Tournament Message Card do vybraných konverzací (i skupin) a kamarádům, se kterými ještě nepíšu.
struct TournamentSendSheet: View {
    var tournament: Tournament
    @Environment(\.dismiss) private var dismiss
    private let model = TournamentHubModel.shared
    @State private var conversations: [SocialConversation] = []
    @State private var friends: [DirectoryPerson] = []
    @State private var picked: Set<String> = []
    @State private var loading = true
    @State private var sending = false
    @State private var error: String?
    @State private var sent: Int?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TournamentShareCard(share: tournament.share)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
                if loading {
                    ProgressView().frame(maxWidth: .infinity)
                }
                if !conversations.isEmpty {
                    Section("Konverzace a skupiny") {
                        ForEach(conversations) { c in
                            row(key: "c:" + c.id, title: c.title, subtitle: c.isGroup ? "Skupina" : "@" + c.other.username, group: c.isGroup)
                        }
                    }
                }
                if !friends.isEmpty {
                    Section("Kamarádi") {
                        ForEach(friends, id: \.id) { f in
                            row(key: "f:" + (f.publicId ?? ""), title: f.fullName.isEmpty ? f.username : f.fullName, subtitle: "@" + f.username, group: false)
                        }
                    }
                }
                if !loading && conversations.isEmpty && friends.isEmpty {
                    Text("Zatím nemáš komu poslat. Přidej si kamarády v profilu.").foregroundStyle(.secondary)
                }
                if let error {
                    Text(error).foregroundStyle(Theme.negative)
                }
            }
            .navigationTitle(sent == nil ? "Pozvat na turnaj" : "Odesláno")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(picked.isEmpty ? "Poslat" : "Poslat (\(picked.count))") { Task { await send() } }
                        .disabled(picked.isEmpty || sending)
                }
            }
            .overlay {
                if let sent {
                    VStack(spacing: 10) {
                        Image(systemName: "paperplane.circle.fill").font(.system(size: 56)).foregroundStyle(Theme.positive)
                        Text(sent == 1 ? "Pozvánka odešla." : "Odesláno \(sent)×.").font(.headline)
                        Button("Hotovo") { dismiss() }.buttonStyle(.borderedProminent).tint(Theme.accent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.regularMaterial)
                }
            }
        }
        .task { await load() }
    }

    private func row(key: String, title: String, subtitle: String, group: Bool) -> some View {
        Button {
            if picked.contains(key) { picked.remove(key) } else if picked.count < 20 { picked.insert(key) }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(Theme.accent.opacity(0.16))
                    if group {
                        Image(systemName: "person.3.fill").font(.caption).foregroundStyle(Theme.accent)
                    } else {
                        Text(String(title.prefix(1)).uppercased()).font(.headline).foregroundStyle(Theme.accent)
                    }
                }
                .frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).foregroundStyle(.primary)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: picked.contains(key) ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(picked.contains(key) ? Theme.accent : .secondary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(picked.contains(key) ? .isSelected : [])
    }

    private func load() async {
        defer { loading = false }
        async let convs = SocialAPI()?.conversations()
        async let book = DartiqoAccount.shared.api?.friendBook()
        let page = try? await convs
        let list = (page?.conversations ?? []).filter { $0.state == .active }
        conversations = Array(list.prefix(30))
        let talked = Set(list.filter { !$0.isGroup }.map(\.other.publicId))
        friends = ((try? await book)?.friends ?? []).map(\.user).filter { $0.publicId != nil && !talked.contains($0.publicId!) }
    }

    private func send() async {
        sending = true
        error = nil
        defer { sending = false }
        var count = 0
        var failures: [String] = []
        if let api = SocialAPI() {
            for c in conversations where picked.contains("c:" + c.id) {
                do {
                    _ = try await api.sendAttachment(target: c.isGroup ? .group(c.id) : .player(c.other.publicId), clientId: UUID().uuidString.lowercased(),
                                                     caption: "", attachment: .tournament(tournament.share))
                    count += 1
                } catch {
                    failures.append(error.localizedDescription)
                }
            }
        }
        let friendIds = picked.filter { $0.hasPrefix("f:") }.map { String($0.dropFirst(2)) }
        if !friendIds.isEmpty, let api = model.api {
            do {
                count += try await api.invite(tournament.id, friends: friendIds)
            } catch {
                failures.append(error.localizedDescription)
            }
        }
        if count > 0 { sent = count }
        if let first = failures.first { error = first }
    }
}

// MARK: - Sdílet do feedu

struct TournamentFeedShareSheet: View {
    var tournament: Tournament
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var busy = false
    @State private var error: String?
    @State private var done = false
    /// Opakované klepnutí (síť) nevytvoří druhý příspěvek.
    @State private var uuid = UUID().uuidString.lowercased()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Napiš něco k turnaji…", text: $text, axis: .vertical).lineLimit(2...6)
                }
                Section {
                    TournamentShareCard(share: tournament.share)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
                if let error { Text(error).foregroundStyle(Theme.negative) }
            }
            .navigationTitle(done ? "Sdíleno" : "Sdílet do feedu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(done ? "Hotovo" : "Sdílet") {
                        if done { dismiss() } else { Task { await share() } }
                    }
                    .disabled(busy)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func share() async {
        guard let api = SocialAPI() else { return }
        busy = true
        defer { busy = false }
        do {
            try await api.shareTournament(tournament.id, uuid: uuid, body: text.trimmingCharacters(in: .whitespacesAndNewlines))
            done = true
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}

extension SocialAPI {
    /// Sdílí turnaj do feedu. Údaje doplní server; `uuid` dělá sdílení idempotentní.
    func shareTournament(_ id: String, uuid: String, body: String) async throws {
        _ = try await request(OK.self, "api/v1/social/posts/\(uuid)", body: ["kind": "tournament", "tournament": id, "body": body])
    }
}

// MARK: - Komentáře a chat

struct TournamentCommentsView: View {
    var tournament: Tournament
    var channel: TournamentChannel
    @Environment(\.dismiss) private var dismiss
    private let model = TournamentHubModel.shared
    @State private var comments: [TournamentComment] = []
    @State private var draft = ""
    @State private var error: String?
    @State private var loading = true
    @State private var sending = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    List {
                        if channel == .chat {
                            Text("Chat je pro hráče, kteří jdou nebo mají zájem. Domluvte se na cestě nebo spolujízdě.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if !loading && comments.isEmpty {
                            Text(channel == .chat ? "Zatím tu nikdo nepsal." : "Zatím žádné komentáře.").foregroundStyle(.secondary)
                        }
                        ForEach(comments) { c in
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(c.author?.displayName ?? "Smazaný hráč").font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(HubFormat.relative(c.createdAt)).font(.caption).foregroundStyle(.secondary)
                                }
                                Text(c.body)
                            }
                            .id(c.id)
                            .swipeActions {
                                if c.mine {
                                    Button("Smazat", systemImage: "trash", role: .destructive) { Task { await delete(c) } }
                                }
                            }
                        }
                    }
                    .onChange(of: comments.count) { _, _ in
                        if let last = comments.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                    }
                }
                if let error {
                    Text(error).font(.caption).foregroundStyle(Theme.negative).padding(.horizontal)
                }
                HStack(spacing: 10) {
                    TextField(channel == .chat ? "Zpráva" : "Komentář", text: $draft, axis: .vertical)
                        .lineLimit(1...4)
                        .textFieldStyle(.roundedBorder)
                    Button("Odeslat", systemImage: "arrow.up.circle.fill") { Task { await post() } }
                        .labelStyle(.iconOnly)
                        .font(.title)
                        .foregroundStyle(Theme.accent)
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || sending)
                }
                .padding(12)
                .background(.bar)
            }
            .navigationTitle(channel == .chat ? "Chat turnaje" : "Komentáře")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { dismiss() } } }
        }
        .task { await load() }
    }

    private func load() async {
        defer { loading = false }
        guard let api = model.api else { return }
        do {
            comments = try await api.comments(tournament.id, channel: channel)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func post() async {
        guard let api = model.api else { return }
        sending = true
        defer { sending = false }
        do {
            comments = try await api.postComment(tournament.id, channel: channel, body: draft.trimmingCharacters(in: .whitespacesAndNewlines))
            draft = ""
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func delete(_ c: TournamentComment) async {
        guard let api = model.api else { return }
        do {
            try await api.deleteComment(c.id)
            comments.removeAll { $0.id == c.id }
        } catch {
            self.error = error.localizedDescription
        }
    }
}

// MARK: - Nahlásit chybu

struct TournamentReportSheet: View {
    var tournament: Tournament
    @Environment(\.dismiss) private var dismiss
    private let model = TournamentHubModel.shared
    @State private var reason = "wrong_info"
    @State private var note = ""
    @State private var busy = false
    @State private var result: String?
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Co nesedí?") {
                    Picker("Důvod", selection: $reason) {
                        ForEach(model.meta?.reportReasons ?? [TournamentMeta.Option(key: "wrong_info", label: "Chybné údaje")]) {
                            Text($0.label).tag($0.key)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section {
                    TextField("Co je správně? Odkaz na zdroj pomůže.", text: $note, axis: .vertical).lineLimit(3...6)
                }
                if let result { Label(result, systemImage: "checkmark.circle.fill").foregroundStyle(Theme.positive) }
                if let error { Text(error).foregroundStyle(Theme.negative) }
            }
            .navigationTitle("Nahlásit chybu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(result == nil ? "Odeslat" : "Hotovo") {
                        if result != nil { dismiss(); return }
                        Task {
                            guard let api = model.api else { return }
                            busy = true
                            defer { busy = false }
                            do {
                                result = try await api.report(tournament.id, reason: reason, note: note)
                                error = nil
                            } catch {
                                self.error = error.localizedDescription
                            }
                        }
                    }
                    .disabled(busy)
                }
            }
        }
    }
}

// MARK: - Claim Tournament

struct TournamentClaimSheet: View {
    var tournament: Tournament
    var onDone: () -> Void
    @Environment(\.dismiss) private var dismiss
    private let model = TournamentHubModel.shared
    @State private var organization = ""
    @State private var role = ""
    @State private var contact = ""
    @State private var evidence = ""
    @State private var busy = false
    @State private var result: String?
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Ověřený pořadatel může upravovat údaje, rušit nebo odkládat turnaj a psát hráčům novinky. Jeho úpravy automatický import nepřepíše.")
                        .font(.subheadline)
                }
                Section("Pořadatel") {
                    TextField("Klub, podnik nebo svaz", text: $organization)
                    TextField("Tvoje role (např. předseda klubu)", text: $role)
                    TextField("Kontakt pro ověření (e-mail nebo telefon)", text: $contact)
                        .textInputAutocapitalization(.never)
                }
                Section {
                    TextField("Jak to můžeme ověřit? Odkaz na web klubu, kde jsi uvedený, apod.", text: $evidence, axis: .vertical).lineLimit(3...6)
                } footer: {
                    Text("Kontakt uvidí jen tým Dartiqo kvůli ověření.")
                }
                if let result { Label(result, systemImage: "checkmark.circle.fill").foregroundStyle(Theme.positive) }
                if let error { Text(error).foregroundStyle(Theme.negative) }
            }
            .navigationTitle("Jsem pořadatel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(result == nil ? "Odeslat" : "Hotovo") {
                        if result != nil { onDone(); dismiss(); return }
                        Task {
                            guard let api = model.api else { return }
                            busy = true
                            defer { busy = false }
                            do {
                                result = try await api.claim(tournament.id, organization: organization, role: role, contact: contact, evidence: evidence)
                                error = nil
                            } catch {
                                self.error = error.localizedDescription
                            }
                        }
                    }
                    .disabled(busy || (result == nil && (organization.trimmingCharacters(in: .whitespaces).isEmpty || contact.trimmingCharacters(in: .whitespaces).isEmpty)))
                }
            }
        }
    }
}

// MARK: - Správa pořadatelem

struct TournamentEditSheet: View {
    var tournament: Tournament
    var onDone: () -> Void
    @Environment(\.dismiss) private var dismiss
    private let model = TournamentHubModel.shared
    @State private var form: TournamentForm
    @State private var original: TournamentForm
    @State private var busy = false
    @State private var error: String?

    init(tournament: Tournament, onDone: @escaping () -> Void) {
        self.tournament = tournament
        self.onDone = onDone
        let f = TournamentForm(tournament)
        _form = State(initialValue: f)
        _original = State(initialValue: f)
    }

    var body: some View {
        NavigationStack {
            Form {
                TournamentFormFields(form: $form, showsOrganizer: false)
                if let error { Text(error).foregroundStyle(Theme.negative) }
            }
            .navigationTitle("Upravit turnaj")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zrušit") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Uložit") { Task { await save() } }.disabled(busy || form == original)
                }
            }
        }
    }

    private func save() async {
        guard let api = model.api else { return }
        busy = true
        defer { busy = false }
        // Jen změněná pole: co formulář neukazuje, zůstane beze změny.
        let before = original.payload
        let changed = form.payload.filter { key, value in
            !NSDictionary(dictionary: [key: value]).isEqual(to: [key: before[key] ?? NSNull()])
        }
        do {
            _ = try await api.edit(tournament.id, payload: changed)
            onDone()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct TournamentStatusSheet: View {
    var tournament: Tournament
    var onDone: () -> Void
    @Environment(\.dismiss) private var dismiss
    private let model = TournamentHubModel.shared
    @State private var status = "postponed"
    @State private var reason = ""
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Picker("Stav", selection: $status) {
                    Text("Odložit").tag("postponed")
                    Text("Zrušit").tag("cancelled")
                    if tournament.isCancelled || tournament.isPostponed { Text("Obnovit").tag("published") }
                }
                .pickerStyle(.inline)
                Section {
                    TextField("Důvod pro hráče", text: $reason, axis: .vertical).lineLimit(2...4)
                } footer: {
                    Text("Hráči, kteří jdou nebo mají turnaj uložený, dostanou upozornění.")
                }
                if let error { Text(error).foregroundStyle(Theme.negative) }
            }
            .navigationTitle("Stav turnaje")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Potvrdit", role: status == "cancelled" ? .destructive : nil) {
                        Task {
                            guard let api = model.api else { return }
                            busy = true
                            defer { busy = false }
                            do {
                                try await api.setStatus(tournament.id, status: status, reason: reason)
                                onDone()
                                dismiss()
                            } catch {
                                self.error = error.localizedDescription
                            }
                        }
                    }
                    .disabled(busy)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct TournamentUpdateSheet: View {
    var tournament: Tournament
    var onDone: () -> Void
    @Environment(\.dismiss) private var dismiss
    private let model = TournamentHubModel.shared
    @State private var text = ""
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Např. Prezence se posouvá na 13:00.", text: $text, axis: .vertical).lineLimit(3...8)
                } footer: {
                    Text("Novinku uvidí všichni v detailu turnaje.")
                }
                if let error { Text(error).foregroundStyle(Theme.negative) }
            }
            .navigationTitle("Novinka pro hráče")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zveřejnit") {
                        Task {
                            guard let api = model.api else { return }
                            busy = true
                            defer { busy = false }
                            do {
                                try await api.postUpdate(tournament.id, body: text)
                                onDone()
                                dismiss()
                            } catch {
                                self.error = error.localizedDescription
                            }
                        }
                    }
                    .disabled(busy || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
