import SwiftUI

/// Stránka skupiny: stejná jako profil chatu (dlaždice skupiny, která při scrollu vteče do Dynamic Islandu,
/// akce a sdílené fotky a videa), navíc počet členů a kdo ve skupině je. Úpravy jen pro správce,
/// opuštění skupiny v menu nahoře. Všechno čte a mění server.
struct SocialGroupInfoView: View {
    let model: SocialChatModel
    /// Klepnutí na výsledek hledání: chat se vrátí a odscrolluje na zprávu.
    var onJump: (SocialMessage) -> Void
    /// Odešel jsem ze skupiny.
    var onLeft: () -> Void

    @State private var media = SocialChatSharedMedia()
    @State private var group: SocialGroupInfo?
    @State private var error: String?
    @State private var busy: Set<String> = []
    @State private var groupEdit: SocialGroupEdit?
    @State private var confirmLeave = false
    @State private var showAllMembers = false
    @State private var showSearch = false
    @State private var profile: SocialAuthor?
    @State private var mediaTarget: SocialChatMediaTarget?
    // Dynamic Island (stejně jako profil chatu).
    @State private var offset: CGFloat = 0
    @State private var avatarY: CGFloat = 0
    @State private var nameBottom: CGFloat = .infinity
    @State private var viewport: CGFloat = 0

    /// Kolik členů je vidět, než se seznam rozbalí.
    private static let collapsedMembers = 5
    private var api: SocialAPI? { SocialAPI() }
    private var info: SocialGroupInfo? { group ?? model.group }
    private var title: String { info?.title ?? model.other.displayName }

    var body: some View {
        let island = SocialChatIsland.rect
        let targetY = island?.midY ?? SocialChatIsland.topInset / 2
        let restY = avatarY + offset
        let travel = max(1, restY - targetY)
        let progress = min(1, max(0, offset / travel))

        ScrollView {
            VStack(spacing: 0) {
                Color.clear
                    .frame(width: SocialChatInfoView.avatarSize, height: SocialChatInfoView.avatarSize)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).midY } action: { avatarY = $0 }
                    .padding(.top, 4)
                Text(title)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .modifier(SocialChatFadeUnderBar())
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { nameBottom = $0 }
                    .padding(.top, 14)
                    .padding(.horizontal, 24)
                status
                    .modifier(SocialChatFadeUnderBar())
                    .padding(.top, 4)
                actions
                    .modifier(SocialChatFadeUnderBar())
                    .padding(.top, 22)
                    .padding(.horizontal, 16)
                if let info {
                    members(info)
                        .padding(.top, 28)
                        .padding(.horizontal, 16)
                }
                if let error {
                    Text(error)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.negative)
                        .padding(.top, 10)
                        .padding(.horizontal, 24)
                }
                SocialChatMediaSection(media: media, conversationId: model.conversationId,
                                       sender: { $0.mine ? SocialChatInfoView.me : $0.author }, onOpen: { mediaTarget = $0 })
                    .padding(.top, 28)
            }
            .readableWidth()
            .padding(.bottom, 40)
            .frame(minHeight: viewport + travel + 100, alignment: .top)
        }
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, new in
            offset = new
        }
        .onScrollGeometryChange(for: CGFloat.self) { $0.containerSize.height } action: { _, new in
            viewport = new
        }
        .overlay(alignment: .top) {
            GeometryReader { proxy in
                let originY = proxy.frame(in: .global).minY
                SocialChatIslandAvatar(
                    author: model.other,
                    group: (title, info?.avatar),
                    size: SocialChatInfoView.avatarSize,
                    centerX: proxy.size.width / 2,
                    naturalY: avatarY - originY,
                    restY: restY - originY,
                    progress: progress,
                    stretch: max(0, -offset),
                    island: island.map { $0.offsetBy(dx: 0, dy: -originY) }
                )
            }
            // Jen svisle: do stran by vrstva na iPadu zasahovala i pod postranní panel a střed by neseděl.
            .ignoresSafeArea(edges: .vertical)
            .allowsHitTesting(false)
        }
        .background { SocialProfileBackground().ignoresSafeArea() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .opacity(Double(SocialChatIslandAvatar.smooth(SocialChatIsland.topInset + 44 - nameBottom, 0, 16)))
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    SocialGroupEditMenuItems(group: info, edit: $groupEdit)
                    Section {
                        Button("Opustit skupinu", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                            confirmLeave = true
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .tint(.white)
                .disabled(info == nil)
                .accessibilityLabel("Možnosti skupiny")
            }
        }
        .scrollEdgeEffectHidden(true, for: .top)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .navigationDestination(isPresented: $showSearch) {
            SocialChatSearchView(conversationId: model.conversationId, other: model.other, onPick: onJump)
        }
        .navigationDestination(item: $profile) { author in
            SocialHomeView(tab: .profile, profileID: author.publicId, profileAuthor: author)
        }
        .steadyCover(item: $mediaTarget) { target in
            SocialChatMediaViewer(target: target)
        }
        .socialGroupEditor(conversationId: model.conversationId ?? "", group: info, edit: $groupEdit) { conversation in
            model.applyGroup(conversation)
            Task { await load() }
        }
        .socialConfirm(isPresented: $confirmLeave, icon: "rectangle.portrait.and.arrow.right", title: "Opustit skupinu?",
                       message: "Přestaneš dostávat zprávy skupiny. Zpátky tě může přidat jen správce.", confirm: "Opustit") {
            Task { await leave() }
        }
        .task {
            async let members: Void = load()
            await media.load(model.conversationId)
            await members
        }
    }

    // MARK: Části

    private var status: some View {
        Group {
            if let info {
                Text(SocialGroupFormat.members(info.memberCount) + (info.isAdmin ? " · \(info.role?.title.lowercased() ?? "")" : ""))
            } else {
                Text("Skupina")
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.white.opacity(0.55))
    }

    private var actions: some View {
        HStack(spacing: 10) {
            if let info, info.isAdmin {
                action("Přidat", icon: "person.badge.plus") { groupEdit = .addMembers }
                    .disabled(info.memberCount >= info.maxMembers)
            }
            action("Hledat", icon: "magnifyingglass") { showSearch = true }
                .disabled(model.conversationId == nil)
            action(model.muted ? "Zapnout" : "Ztlumit", icon: model.muted ? "bell.slash.fill" : "bell.fill") {
                Task { await model.setMuted(!model.muted) }
            }
            .disabled(model.conversationId == nil)
            if let info, info.isAdmin {
                Menu {
                    Button("Přejmenovat skupinu", systemImage: "pencil") { groupEdit = .rename }
                    if info.avatar == nil {
                        Button("Nastavit fotku", systemImage: "photo") { groupEdit = .photo }
                    } else {
                        Button("Vybrat novou fotku", systemImage: "photo.on.rectangle") { groupEdit = .photo }
                        Button("Odebrat fotku", systemImage: "trash", role: .destructive) { groupEdit = .removePhoto }
                    }
                } label: {
                    tile("Upravit", icon: "slider.horizontal.3")
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func action(_ title: String, icon: String, run: @escaping () -> Void) -> some View {
        Button(action: run) { tile(title, icon: icon) }
            .buttonStyle(.plain)
    }

    private func tile(_ title: String, icon: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .contentTransition(.symbolEffect(.replace))
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: Členové

    private func members(_ info: SocialGroupInfo) -> some View {
        let shown = showAllMembers ? info.members : Array(info.members.prefix(Self.collapsedMembers))
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Členové")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Text("\(info.memberCount) z \(info.maxMembers)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.4))
                    .contentTransition(.numericText())
            }
            .modifier(SocialChatFadeUnderBar())
            VStack(spacing: 0) {
                ForEach(Array(shown.enumerated()), id: \.element.id) { index, member in
                    if index > 0 {
                        Divider().overlay(.white.opacity(0.08)).padding(.leading, 64)
                    }
                    memberRow(member, info: info)
                }
                if info.members.count > Self.collapsedMembers {
                    Divider().overlay(.white.opacity(0.08))
                    Button {
                        withAnimation(.snappy) { showAllMembers.toggle() }
                    } label: {
                        HStack(spacing: 6) {
                            Text(showAllMembers ? "Méně" : "Zobrazit všechny (\(info.members.count))")
                            Image(systemName: showAllMembers ? "chevron.up" : "chevron.down")
                                .font(.caption.weight(.bold))
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.brand)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .modifier(SocialChatFadeUnderBar())
            if info.isAdmin {
                Text("Podrž člena pro správu role nebo odebrání.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.4))
                    .padding(.horizontal, 4)
                    .modifier(SocialChatFadeUnderBar())
            }
        }
    }

    private func memberRow(_ member: SocialGroupInfo.Member, info: SocialGroupInfo) -> some View {
        Button { if !member.me { profile = member.player } } label: {
            HStack(spacing: 12) {
                SocialAvatar(author: member.player, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(member.me ? "\(member.player.displayName) (ty)" : member.player.displayName)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text("@\(member.player.username)")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if busy.contains(member.id) {
                    ProgressView().tint(.white).controlSize(.small)
                } else if member.role != .member {
                    Text(member.role.title)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(member.role == .owner ? .black : .white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(member.role == .owner ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.15)), in: Capsule())
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu { memberMenu(member, group: info) }
        .accessibilityElement(children: .combine)
        .accessibilityHint(member.me ? "" : "Otevře profil hráče.")
    }

    @ViewBuilder
    private func memberMenu(_ member: SocialGroupInfo.Member, group: SocialGroupInfo) -> some View {
        if !member.me {
            Button("Zobrazit profil", systemImage: "person.crop.circle") { profile = member.player }
        }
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

    // MARK: Akce

    private func load() async {
        guard let api, let id = model.conversationId else { return }
        do {
            group = try await api.groupHub(id).group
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
        guard let api, let id = model.conversationId else { return }
        await perform(member.id) {
            model.applyGroup(try await api.removeGroupMember(id, publicId: member.id))
        }
        await load()
    }

    private func setAdmin(_ member: SocialGroupInfo.Member, admin: Bool) async {
        guard let api, let id = model.conversationId else { return }
        await perform(member.id) {
            model.applyGroup(try await api.setGroupRole(id, publicId: member.id, admin: admin))
        }
        await load()
    }

    private func leave() async {
        await perform("leave") { onLeft() }
    }
}

/// Porovnání jako u profilu chatu (`SocialChatInfoView`): nové akce samy o sobě stránku nepřekreslí.
extension SocialGroupInfoView: Equatable {
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.model === rhs.model }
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
