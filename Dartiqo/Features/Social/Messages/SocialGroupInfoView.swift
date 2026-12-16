import SwiftUI

/// Stránka skupiny: fotka, název, úpravy (správci) a členové. Opuštění skupiny je v menu nahoře.
/// Všechno čte a mění server; appka nabízí jen to, co role dovolí.
struct SocialGroupInfoView: View {
    let conversationId: String
    /// Skupina se změnila (název, členové, fotka): chat si obnoví hlavičku.
    var onGroupChanged: (SocialConversation) -> Void
    /// Odešel jsem ze skupiny.
    var onLeft: () -> Void

    @State private var group: SocialGroupInfo?
    @State private var loading = true
    @State private var error: String?
    @State private var busy: Set<String> = []
    /// Úprava skupiny (členové, název, fotka).
    @State private var groupEdit: SocialGroupEdit?
    @State private var confirmLeave = false

    private var api: SocialAPI? { SocialAPI() }

    var body: some View {
        List {
            if loading && group == nil {
                ProgressView().tint(.white).frame(maxWidth: .infinity).listRowBackground(Color.clear)
            } else if let error, group == nil {
                hint(error)
            } else if let group {
                header(group)
                members(group)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background { SocialProfileBackground().ignoresSafeArea() }
        .navigationTitle("Skupina")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    SocialGroupEditMenuItems(group: group, edit: $groupEdit)
                    Section {
                        Button("Opustit skupinu", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                            confirmLeave = true
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .tint(.white)
                .disabled(group == nil)
                .accessibilityLabel("Možnosti skupiny")
            }
        }
        .refreshable { await load() }
        .task { await load() }
        .socialGroupEditor(conversationId: conversationId, group: group, edit: $groupEdit) { conversation in
            onGroupChanged(conversation)
            Task { await load() }
        }
        .socialConfirm(isPresented: $confirmLeave, icon: "rectangle.portrait.and.arrow.right", title: "Opustit skupinu?",
                       message: "Přestaneš dostávat zprávy skupiny. Zpátky tě může přidat jen správce.", confirm: "Opustit") {
            Task { await leave() }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: Hlavička

    private func header(_ group: SocialGroupInfo) -> some View {
        Section {
            VStack(spacing: 10) {
                SocialGroupAvatar(title: group.title, photo: group.avatar, size: 96)
                    .overlay(alignment: .bottomTrailing) {
                        if group.isAdmin {
                            photoMenu(group) {
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.black)
                                    .frame(width: 32, height: 32)
                                    .background(Theme.brand, in: Circle())
                                    .overlay(Circle().strokeBorder(.black, lineWidth: 2.5))
                            }
                            .offset(x: 8, y: 8)
                            .accessibilityLabel(group.avatar == nil ? "Nastavit fotku skupiny" : "Fotka skupiny")
                        }
                    }
                Text(group.title)
                    .font(.title3.weight(.bold))
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
                Text(SocialGroupFormat.members(group.memberCount))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.55))
                if group.isAdmin {
                    HStack(spacing: 10) {
                        Button { groupEdit = .addMembers } label: {
                            tile("Přidat", icon: "person.badge.plus")
                        }
                        .buttonStyle(.plain)
                        .disabled(group.memberCount >= group.maxMembers)
                        .opacity(group.memberCount >= group.maxMembers ? 0.4 : 1)
                        Button { groupEdit = .rename } label: {
                            tile("Název", icon: "pencil")
                        }
                        .buttonStyle(.plain)
                        photoMenu(group) {
                            tile("Fotka", icon: group.avatar == nil ? "photo.badge.plus" : "photo", chevron: group.avatar != nil)
                        }
                    }
                    .padding(.top, 6)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .listRowBackground(Color.clear)
        }
    }

    /// Fotka skupiny: bez fotky rovnou výběr, s fotkou menu „Vybrat novou“ / „Odebrat“.
    @ViewBuilder
    private func photoMenu(_ group: SocialGroupInfo, @ViewBuilder label: () -> some View) -> some View {
        if group.avatar == nil {
            Button { groupEdit = .photo } label: { label() }
                .buttonStyle(.plain)
        } else {
            Menu {
                Button("Vybrat novou fotku", systemImage: "photo.on.rectangle") { groupEdit = .photo }
                Button("Odebrat fotku", systemImage: "trash", role: .destructive) { groupEdit = .removePhoto }
            } label: {
                label()
            }
            .buttonStyle(.plain)
        }
    }

    /// Dlaždice úprav pod fotkou skupiny.
    private func tile(_ title: String, icon: String, chevron: Bool = false) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
            HStack(spacing: 3) {
                Text(title)
                if chevron {
                    Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold)).opacity(0.6)
                }
            }
            .font(.caption.weight(.semibold))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: Členové

    private func members(_ group: SocialGroupInfo) -> some View {
        Section {
            ForEach(group.members) { member in
                HStack(spacing: 12) {
                    SocialAvatar(author: member.player, size: 40)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(member.me ? "\(member.player.displayName) (ty)" : member.player.displayName)
                            .font(.body.weight(.semibold))
                            .lineLimit(1)
                        Text("@\(member.player.username)")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    Spacer()
                    if member.role != .member {
                        Text(member.role.title)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(member.role == .owner ? .black : .white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(member.role == .owner ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.15)), in: Capsule())
                    }
                }
                .listRowBackground(Color.white.opacity(0.05))
                .contextMenu { memberMenu(member, group: group) }
                .swipeActions {
                    if canRemove(member, group: group) {
                        Button("Odebrat", role: .destructive) { Task { await remove(member) } }
                    }
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            Text("\(group.memberCount) z \(group.maxMembers) členů")
        } footer: {
            if group.isAdmin { Text("Podrž člena pro správu role nebo ho odeber tažením doleva.") }
        }
    }

    @ViewBuilder
    private func memberMenu(_ member: SocialGroupInfo.Member, group: SocialGroupInfo) -> some View {
        if group.role == .owner, !member.me, member.role != .owner {
            Button(member.role == .admin ? "Odebrat správce" : "Udělat správcem", systemImage: "star") {
                Task { await setAdmin(member, admin: member.role != .admin) }
            }
        }
        if canRemove(member, group: group) {
            Button("Odebrat ze skupiny", systemImage: "person.badge.minus", role: .destructive) {
                Task { await remove(member) }
            }
        }
    }

    /// Stejné pravidlo jako server: zakladatele nikdo, správce jen zakladatel.
    private func canRemove(_ member: SocialGroupInfo.Member, group: SocialGroupInfo) -> Bool {
        guard !member.me, member.role != .owner, group.isAdmin else { return false }
        return member.role == .member || group.role == .owner
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.white.opacity(0.6))
            .listRowBackground(Color.clear)
    }

    // MARK: Akce

    private func load() async {
        guard let api else { return }
        defer { loading = false }
        do {
            group = try await api.groupHub(conversationId).group
            error = nil
        } catch {
            self.error = (error as? SocialHTTPError)?.message ?? error.localizedDescription
        }
    }

    private func perform(_ key: String, _ work: () async throws -> Void) async {
        guard !busy.contains(key) else { return }
        busy.insert(key)
        defer { busy.remove(key) }
        do {
            try await work()
            error = nil
        } catch {
            self.error = (error as? SocialHTTPError)?.message ?? error.localizedDescription
        }
    }

    private func remove(_ member: SocialGroupInfo.Member) async {
        guard let api else { return }
        await perform(member.id) {
            onGroupChanged(try await api.removeGroupMember(conversationId, publicId: member.id))
        }
        await load()
    }

    private func setAdmin(_ member: SocialGroupInfo.Member, admin: Bool) async {
        guard let api else { return }
        await perform(member.id) {
            onGroupChanged(try await api.setGroupRole(conversationId, publicId: member.id, admin: admin))
        }
        await load()
    }

    private func leave() async {
        guard let api else { return }
        await perform("leave") {
            try await api.leaveGroup(conversationId)
            onLeft()
        }
    }
}

/// Texty skupin.
enum SocialGroupFormat {
    static func members(_ count: Int) -> String {
        count == 1 ? "1 člen" : (2...4).contains(count) ? "\(count) členové" : "\(count) členů"
    }
}

// MARK: - Výběr přátel (nová skupina, přidání členů)

/// Výběr více přátel. Do skupiny jde přidat jen přátele (hlídá i server).
struct SocialFriendPickerSheet: View {
    let title: String
    let confirm: String
    var excluded: Set<String> = []
    var limit = 31
    /// Nová skupina: pole pro název.
    var askTitle = false
    var onDone: ([SocialAuthor]) async -> String?
    /// Nová skupina: název předaný spolu s výběrem.
    var onDoneWithTitle: ((String, [SocialAuthor]) async -> String?)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var friends: [SocialAuthor] = []
    @State private var loaded = false
    @State private var picked: [SocialAuthor] = []
    @State private var query = ""
    @State private var groupTitle = ""
    @State private var sending = false
    @State private var error: String?

    private var filtered: [SocialAuthor] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return friends }
        return friends.filter { $0.displayName.lowercased().contains(q) || $0.username.lowercased().contains(q) }
    }

    var body: some View {
        NavigationStack {
            List {
                if askTitle {
                    Section("Název skupiny") {
                        TextField("Např. Úterní šipky", text: $groupTitle)
                    }
                    .listRowBackground(Color.white.opacity(0.05))
                }
                if let error {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.red)
                        .listRowBackground(Color.clear)
                }
                Section {
                    if !loaded {
                        ProgressView().tint(.white).frame(maxWidth: .infinity).listRowBackground(Color.clear)
                    } else if friends.isEmpty {
                        Text("Do skupiny jde přidat jen přátele. Zatím tu nikdo není.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.6))
                            .listRowBackground(Color.clear)
                    } else {
                        ForEach(filtered, id: \.publicId) { friend in row(friend) }
                    }
                } header: {
                    Text(picked.isEmpty ? "Přátelé" : "Vybráno \(picked.count)")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color(white: 0.07).ignoresSafeArea())
            .searchable(text: $query, prompt: "Hledat přítele")
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if sending {
                        ProgressView()
                    } else {
                        Button(confirm) { done() }
                            .disabled(picked.isEmpty || (askTitle && groupTitle.trimmingCharacters(in: .whitespaces).isEmpty))
                    }
                }
            }
            .task { await load() }
        }
        .preferredColorScheme(.dark)
        .presentationDragIndicator(.visible)
        .sensoryFeedback(.selection, trigger: picked.count)
    }

    private func row(_ friend: SocialAuthor) -> some View {
        let selected = picked.contains(friend)
        return Button {
            if selected {
                picked.removeAll { $0 == friend }
            } else if picked.count < limit {
                picked.append(friend)
            }
        } label: {
            HStack(spacing: 12) {
                SocialAvatar(author: friend, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(friend.displayName).font(.body.weight(.semibold)).foregroundStyle(.white)
                    Text("@\(friend.username)").font(.caption).foregroundStyle(.white.opacity(0.5))
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Theme.brand : .white.opacity(0.3))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.white.opacity(0.05))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func load() async {
        defer { loaded = true }
        guard let api = DartiqoAccount.shared.api, let book = try? await api.friendBook() else { return }
        friends = book.friends.compactMap { link -> SocialAuthor? in
            guard let id = link.user.publicId, !excluded.contains(id), !SafetyCenter.shared.isBlocked(id) else { return nil }
            return SocialAuthor(publicId: id, username: link.user.username, first: link.user.first, last: link.user.last, photo: link.user.photo)
        }
        .sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    private func done() {
        guard !sending else { return }
        sending = true
        error = nil
        Task {
            let failure: String?
            if let onDoneWithTitle {
                failure = await onDoneWithTitle(groupTitle.trimmingCharacters(in: .whitespacesAndNewlines), picked)
            } else {
                failure = await onDone(picked)
            }
            sending = false
            if let failure { error = failure } else { dismiss() }
        }
    }
}

// MARK: - Skupina

/// Avatar skupiny: zaoblený čtverec (hráč má kruh), takže skupina je na první pohled jiná než chat 1:1.
/// Fotka skupiny, když ji správce nastavil; jinak barevná dlaždice s iniciálami názvu.
/// `badge` přidá do rohu odznak se dvěma postavami (seznam konverzací).
struct SocialGroupAvatar: View {
    var title: String = ""
    var photo: String? = nil
    var size: CGFloat = 44
    var badge = false

    @State private var image: UIImage?

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: size * 0.3, style: .continuous) }

    var body: some View {
        ZStack {
            if let image = image ?? cached {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                tile
            }
        }
        .frame(width: size, height: size)
        .clipShape(shape)
        .overlay(shape.strokeBorder(.white.opacity(0.14), lineWidth: 1))
        .overlay(alignment: .bottomTrailing) {
            if badge {
                Image(systemName: "person.2.fill")
                    .font(.system(size: size * 0.17, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: size * 0.4, height: size * 0.4)
                    .background(Theme.brand, in: Circle())
                    .overlay(Circle().strokeBorder(.black, lineWidth: max(2, size * 0.045)))
                    .offset(x: size * 0.1, y: size * 0.1)
            }
        }
        .task(id: photo) {
            guard let photo else {
                image = nil
                return
            }
            if let data = await SocialMediaCache.shared.messageImage(path: photo) {
                image = UIImage(data: data)
            }
        }
        .accessibilityHidden(true)
    }

    /// Fotka už v mezipaměti: ukáže se hned, bez probliknutí dlaždice.
    private var cached: UIImage? {
        guard let photo, let data = SocialMediaCache.shared.cachedMessageImage(path: photo) else { return nil }
        return UIImage(data: data)
    }

    private var tile: some View {
        let colors = Self.palette[Self.seed(title) % Self.palette.count]
        return ZStack {
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            if let initials = Self.initials(title) {
                Text(initials)
                    .font(.system(size: size * (initials.count > 1 ? 0.36 : 0.42), weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.5)
            } else {
                Image(systemName: "person.3.fill")
                    .font(.system(size: size * 0.32))
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
    }

    /// Dvě písmena: první dvou slov názvu („Úterní šipky“ → ÚŠ), u jednoho slova jedno.
    static func initials(_ title: String) -> String? {
        let words = title.split(whereSeparator: { $0.isWhitespace }).compactMap { word in word.first { $0.isLetter || $0.isNumber } }
        guard !words.isEmpty else { return nil }
        return String(words.prefix(2)).uppercased()
    }

    /// Stálá barva podle názvu (stejná skupina má vždy stejnou dlaždici).
    static func seed(_ title: String) -> Int {
        title.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
    }

    private static let palette: [[Color]] = [
        [Color(red: 0.16, green: 0.45, blue: 0.95), Color(red: 0.10, green: 0.25, blue: 0.62)],
        [Color(red: 0.55, green: 0.30, blue: 0.95), Color(red: 0.32, green: 0.16, blue: 0.62)],
        [Color(red: 0.05, green: 0.66, blue: 0.62), Color(red: 0.02, green: 0.38, blue: 0.40)],
        [Color(red: 0.96, green: 0.45, blue: 0.20), Color(red: 0.70, green: 0.22, blue: 0.10)],
        [Color(red: 0.90, green: 0.25, blue: 0.48), Color(red: 0.58, green: 0.10, blue: 0.30)],
        [Color(red: 0.25, green: 0.70, blue: 0.35), Color(red: 0.10, green: 0.42, blue: 0.20)],
    ]
}
