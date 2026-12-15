import SwiftUI

/// Profil hráče otevřený z hlavičky chatu (jako info o kontaktu v Telegramu):
/// velký avatar, který se při scrollu vsákne do Dynamic Islandu, jméno, kdy byl aktivní,
/// rychlé akce a pod tím údaje z profilu.
struct SocialChatInfoView: View {
    let model: SocialChatModel
    /// Zablokování řeší chat: po něm se zavře i konverzace.
    var onBlock: (SocialAuthor) -> Void

    @State private var profile: SocialProfileModel
    @State private var islandMerge = IslandAvatarMerge()
    @State private var reporting: SocialChatView.ReportItem?
    @State private var confirmBlock: SocialAuthor?
    @State private var showProfile = false
    @State private var mutePulse = 0

    private static let avatarSize: CGFloat = 120

    init(model: SocialChatModel, onBlock: @escaping (SocialAuthor) -> Void) {
        self.model = model
        self.onBlock = onBlock
        _profile = State(initialValue: SocialProfileModel(publicId: model.other.publicId))
    }

    private var other: SocialAuthor { profile.profile?.author ?? model.other }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 0) {
                    hero
                    actions
                        .padding(.top, 26)
                    details
                        .padding(.top, 22)
                    blockButton
                        .padding(.top, 14)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 40)
                // Obsah jde vždycky odscrollovat tak daleko, aby se avatar celý vsákl do ostrůvku.
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity, minHeight: geo.size.height + 220, alignment: .top)
            }
            .scrollIndicators(.hidden)
            .islandAvatarScroll(islandMerge)
        }
        .overlay {
            IslandAvatarOverlay(merge: islandMerge) {
                SocialAvatar(author: other, size: Self.avatarSize)
            }
        }
        .background { SocialProfileBackground().ignoresSafeArea() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .navigationDestination(isPresented: $showProfile) {
            SocialHomeView(tab: .profile, profileID: model.other.publicId, profileAuthor: model.other)
        }
        .sheet(item: $reporting) { item in
            SafetyReportSheet(target: item.target)
        }
        .safetyBlockConfirm(author: $confirmBlock) { author in onBlock(author) }
        .sensoryFeedback(.selection, trigger: mutePulse)
        .task { await profile.load() }
    }

    // MARK: Hlavička

    private var hero: some View {
        VStack(spacing: 0) {
            SocialAvatar(author: other, size: Self.avatarSize)
                .islandAvatarAnchor(islandMerge)
                .padding(.top, 24)
            Text(other.displayName)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.top, 16)
            TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                let active = SocialLastActive.text(model.lastActiveAt, now: context.date)
                Text(active ?? "@\(other.username)")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(SocialLastActive.isNow(model.lastActiveAt, now: context.date)
                                     ? Theme.positive : .white.opacity(0.55))
                    .lineLimit(1)
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    // MARK: Akce

    private var actions: some View {
        HStack(spacing: 10) {
            actionTile("Profil", systemImage: "person.crop.circle") { showProfile = true }
            actionTile(model.muted ? "Zapnout" : "Ztlumit",
                       systemImage: model.muted ? "bell.fill" : "bell.slash.fill") {
                mutePulse += 1
                Task { await model.setMuted(!model.muted) }
            }
            .disabled(model.conversationId == nil)
            actionTile(SafetyText.menuReport, systemImage: "flag.fill") {
                reporting = SocialChatView.ReportItem(target: .profile(model.other.publicId))
            }
        }
    }

    private func actionTile(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Theme.brand)
                    .frame(height: 24)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(SocialChatInfoPressStyle())
    }

    // MARK: Údaje

    private var details: some View {
        VStack(alignment: .leading, spacing: 0) {
            infoRow("Uživatelské jméno") {
                Text("@\(other.username)")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white)
            }
            if let info = profile.profile {
                if !info.bio.isEmpty {
                    divider
                    infoRow("Bio") {
                        Text(info.bio)
                            .font(.system(size: 16))
                            .foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                divider
                HStack(spacing: 0) {
                    stat(info.posts, SocialProfileHeader.plural(info.posts, "příspěvek", "příspěvky", "příspěvků"))
                    stat(info.followers, "sledující")
                    stat(info.following, "sledovaní")
                }
                .padding(.vertical, 14)
            } else if profile.error == nil {
                divider
                ProgressView()
                    .tint(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
        }
        .padding(.horizontal, 16)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func infoRow(_ label: String, @ViewBuilder value: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            value()
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
    }

    private func stat(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(SocialProfileHeader.count(value))
                .font(.system(size: 18, weight: .bold).monospacedDigit())
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var divider: some View {
        Rectangle()
            .fill(.white.opacity(0.08))
            .frame(height: 1)
    }

    private var blockButton: some View {
        Button { confirmBlock = model.other } label: {
            Label(SafetyText.blockMenu(other.username), systemImage: "hand.raised.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.negative)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(SocialChatInfoPressStyle())
    }
}

private struct SocialChatInfoPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
