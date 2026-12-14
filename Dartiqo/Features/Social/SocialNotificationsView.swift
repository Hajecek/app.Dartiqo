import SwiftUI
import UserNotifications

/// Upozornění Social: seznam a počet nepřečtených pro zvoneček v liště feedu.
@MainActor @Observable
final class SocialNotificationsModel {
    static let shared = SocialNotificationsModel()

    private(set) var items: [SocialNotification] = []
    private(set) var unread = 0
    private(set) var loaded = false
    var error: String?
    /// Klepnutí na push: zvýší se, Dartiqo přepne na Social a feed otevře upozornění.
    private(set) var openRequest = 0
    /// Push se má otevřít, feed ho ještě nepřevzal (aplikace se teprve spouští).
    var pendingOpen = false

    func requestOpen() {
        pendingOpen = true
        openRequest += 1
    }

    func reload() async {
        guard let api = SocialAPI() else { return }
        do {
            let page = try await api.notifications()
            items = page.notifications
            setUnread(page.unread)
            loaded = true
            error = nil
        } catch {
            if !loaded { self.error = error.localizedDescription }
            loaded = true
        }
    }

    /// Jen počet pro zvoneček; chyba nic nemění.
    func refreshBadge() async {
        guard let api = SocialAPI(), let page = try? await api.notifications() else { return }
        setUnread(page.unread)
        if loaded { items = page.notifications }
    }

    /// Seznam je otevřený: na serveru přečteno, tečky v řádcích zůstanou do příštího načtení.
    func markSeen() async {
        guard unread > 0, let api = SocialAPI() else { return }
        setUnread(0)
        try? await api.markNotificationsSeen()
    }

    /// Počet pro zvoneček i číslo na ikoně aplikace (server ho posílá i v pushi).
    private func setUnread(_ count: Int) {
        unread = count
        UNUserNotificationCenter.current().setBadgeCount(count) { _ in }
    }

    func reset() {
        items = []
        setUnread(0)
        loaded = false
        error = nil
    }
}

/// Zvoneček v liště feedu, s počtem nepřečtených.
struct SocialNotificationsBell: View {
    var unread: Int
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: unread > 0 ? "bell.fill" : "bell")
                .font(.system(size: 17, weight: .semibold))
                .symbolEffect(.wiggle, value: unread)
                .overlay(alignment: .topTrailing) {
                    if unread > 0 {
                        Text(unread > 9 ? "9+" : "\(unread)")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 4)
                            .frame(minWidth: 16, minHeight: 16)
                            .background(Theme.brand, in: Capsule())
                            .offset(x: 9, y: -8)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.snappy, value: unread)
        }
        .tint(.white)
        .accessibilityLabel(unread > 0 ? "Upozornění, \(unread) nových" : "Upozornění")
    }
}

/// Kdo ti dal lajk, okomentoval, odpověděl, sdílel, začal sledovat nebo tě zmínil.
struct SocialNotificationsView: View {
    @State private var model = SocialNotificationsModel.shared
    @State private var profileFor: SocialAuthor?
    @State private var commentsFor: SocialPost?
    @State private var opening: String?
    @State private var openError: String?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                if !model.loaded {
                    ProgressView().tint(.white).frame(maxWidth: .infinity).padding(.top, 60)
                } else if let error = model.error, model.items.isEmpty {
                    message(icon: "wifi.exclamationmark", title: "Nepodařilo se načíst", text: error)
                } else if model.items.isEmpty {
                    message(icon: "bell", title: "Zatím nic nového", text: "Až ti někdo dá lajk, okomentuje příspěvek nebo tě začne sledovat, uvidíš to tady.")
                } else {
                    let fresh = model.items.filter(\.unread)
                    let older = model.items.filter { !$0.unread }
                    if !fresh.isEmpty {
                        section("Nové")
                        ForEach(fresh) { row($0) }
                    }
                    if !older.isEmpty {
                        section(fresh.isEmpty ? "Poslední" : "Dříve")
                        ForEach(older) { row($0) }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 40)
            .animation(.snappy, value: model.items.map(\.id))
        }
        .scrollIndicators(.hidden)
        .refreshable { await model.reload() }
        .background { SocialProfileBackground().ignoresSafeArea() }
        .navigationTitle("Upozornění")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task {
            await model.reload()
            await model.markSeen()
        }
        .navigationDestination(item: $profileFor) { author in
            SocialHomeView(tab: .profile, profileID: author.publicId, profileAuthor: author)
        }
        .sheet(item: $commentsFor) { post in
            SocialCommentsView(post: post) { _ in }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .alert("Social", isPresented: Binding(get: { openError != nil }, set: { if !$0 { openError = nil } })) {
            Button("OK") { openError = nil }
        } message: {
            Text(openError ?? "")
        }
    }

    private func section(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .heavy))
            .textCase(.uppercase)
            .foregroundStyle(.white.opacity(0.45))
            .padding(.top, 10)
            .padding(.leading, 4)
    }

    private func row(_ item: SocialNotification) -> some View {
        Button { open(item) } label: {
            HStack(alignment: .top, spacing: 12) {
                Button { profileFor = item.actor } label: {
                    SocialAvatar(author: item.actor, size: 44)
                        .overlay(alignment: .bottomTrailing) { badge(item) }
                }
                .buttonStyle(.plain)
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(Text(item.actor.displayName).fontWeight(.bold).foregroundStyle(.white)) \(Text(Self.action(item)).foregroundStyle(.white.opacity(0.8)))")
                        .font(.system(size: 15))
                        .fixedSize(horizontal: false, vertical: true)
                    if let quote = Self.quote(item) {
                        Text(quote)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(2)
                    }
                    TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                        Text(SocialDate.relative(item.date, now: context.date))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.4))
                    }
                }
                Spacer(minLength: 0)
                if opening == item.id {
                    ProgressView().tint(.white)
                } else if item.unread {
                    Circle().fill(Theme.brand).frame(width: 8, height: 8).padding(.top, 6)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(item.unread ? Theme.brand.opacity(0.08) : .white.opacity(0.04))
            }
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityElement(children: .combine)
    }

    private func badge(_ item: SocialNotification) -> some View {
        let (icon, color) = Self.badgeStyle(item)
        return Group {
            if item.type == .like, let emoji = item.emoji, !item.hasPhoto {
                Text(emoji).font(.system(size: 12))
            } else {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundStyle(.black)
            }
        }
        .frame(width: 20, height: 20)
        .background(color, in: Circle())
        .overlay(Circle().strokeBorder(.black, lineWidth: 2))
        .offset(x: 4, y: 4)
    }

    private func open(_ item: SocialNotification) {
        guard let postId = item.postId else {
            profileFor = item.actor
            return
        }
        guard opening == nil, let api = SocialAPI() else { return }
        opening = item.id
        Task {
            defer { opening = nil }
            do {
                commentsFor = try await api.post(postId)
            } catch {
                openError = "Příspěvek už tu není."
            }
        }
    }

    private func message(icon: String, title: String, text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.brand)
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.top, 60)
    }

    // Přítomný čas: v češtině tak není potřeba znát rod hráče.
    private static func action(_ item: SocialNotification) -> String {
        switch item.type {
        case .like: item.hasPhoto ? "reaguje selfie na tvůj příspěvek" : "reaguje na tvůj příspěvek"
        case .comment: "komentuje tvůj příspěvek"
        case .reply: "odpovídá na tvůj komentář"
        case .repost: "sdílí tvůj příspěvek"
        case .follow: "tě teď sleduje"
        case .mention: "tě zmiňuje v příspěvku"
        case .commentLike: "lajkuje tvůj komentář"
        case .unknown: "má pro tebe novinku"
        }
    }

    private static func quote(_ item: SocialNotification) -> String? {
        switch item.type {
        case .comment, .reply, .commentLike: item.commentPreview.map { "„\($0)“" }
        case .like, .repost, .mention: item.postPreview
        case .follow, .unknown: nil
        }
    }

    private static func badgeStyle(_ item: SocialNotification) -> (String, Color) {
        switch item.type {
        case .like: (item.hasPhoto ? "camera.fill" : "heart.fill", Color(red: 1, green: 0.36, blue: 0.42))
        case .comment, .reply: ("bubble.left.fill", Color(red: 0.36, green: 0.78, blue: 1))
        case .repost: ("arrow.2.squarepath", Color(red: 0.3, green: 0.85, blue: 0.55))
        case .follow: ("person.fill.badge.plus", Theme.brand)
        case .mention: ("at", Color(red: 0.72, green: 0.55, blue: 1))
        case .commentLike: ("heart.fill", Color(red: 1, green: 0.36, blue: 0.42))
        case .unknown: ("bell.fill", Theme.brand)
        }
    }
}
