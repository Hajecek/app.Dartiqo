import SwiftUI

// MARK: - Společné části

/// Skupina s nadpisem, stejná jako v Soukromí na Social.
private struct SafetyGroup<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption.weight(.heavy))
                .kerning(0.6)
                .textCase(.uppercase)
                .foregroundStyle(.white.opacity(0.5))
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 12) { content }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.07)))
        }
    }
}

private struct SafetyRow<Trailing: View>: View {
    var icon: String
    var tint: Color = Theme.brand
    var title: String
    var detail: String?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.14), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            trailing
        }
        .accessibilityElement(children: .combine)
    }
}

extension SafetyRow where Trailing == EmptyView {
    init(icon: String, tint: Color = Theme.brand, title: String, detail: String?) {
        self.init(icon: icon, tint: tint, title: title, detail: detail) { EmptyView() }
    }
}

private struct SafetyFailureNotice: View {
    var message: String
    var retry: () async -> Void

    var body: some View {
        VStack(spacing: 12) {
            Label(SafetyText.loadFailed, systemImage: "wifi.exclamationmark")
                .font(.headline)
                .foregroundStyle(.white)
            Text(message)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
            Button(SafetyText.retry) { Task { await retry() } }
                .font(.subheadline.weight(.bold))
                .tint(Theme.brand)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 30)
    }
}

private extension View {
    func safetyScreen(_ title: String) -> some View {
        self
            .background { SocialBackground().ignoresSafeArea() }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .preferredColorScheme(.dark)
    }
}

// MARK: - Bezpečnost a stav účtu

/// Stav účtu: aktivní prohřešky a omezení, historie, žádosti o přezkum, zásady a kontakt.
struct SafetyStandingView: View {
    @State private var standing: SafetyStanding?
    @State private var failure: String?
    @State private var appealing: SafetyRestriction?
    @State private var safari: SafetyWebPage?
    @Environment(\.openURL) private var openURL

    private var guidelines: SafetyGuidelines? { SafetyCenter.shared.guidelines }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if let standing {
                    hero(standing)
                    abilities(standing)
                    restrictions(standing)
                    history(standing)
                    appeals(standing)
                } else if let failure {
                    SafetyFailureNotice(message: failure) { await load() }
                } else {
                    ProgressView().tint(.white).frame(maxWidth: .infinity).padding(.top, 30)
                }
                transparency
                links
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 40)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .refreshable { await load() }
        .safetyScreen(SafetyText.settingsStanding)
        .task { await load() }
        .task { await SafetyCenter.shared.loadGuidelines() }
        .sheet(item: $appealing) { restriction in
            NavigationStack {
                SafetyAppealForm { statement in
                    guard let api = SocialAPI() else { throw APIError.unauthorized(SafetyText.signIn) }
                    _ = try await api.appeal(restrictionId: restriction.id, statement: statement.trimmingCharacters(in: .whitespacesAndNewlines))
                    await load()
                }
            }
            .presentationDetents([.large])
        }
        .sheet(item: $safari) { page in SafariView(url: page.url).ignoresSafeArea() }
    }

    private func load() async {
        guard let api = SocialAPI() else {
            failure = SafetyText.signIn
            return
        }
        do {
            let fresh = try await api.safetyStanding()
            withAnimation(.snappy) { standing = fresh }
            failure = nil
        } catch {
            if standing == nil { failure = error.localizedDescription }
        }
    }

    private func hero(_ standing: SafetyStanding) -> some View {
        // Omezení = něco opravdu nejde. Upozornění a varování jen informují.
        let limited = standing.activeRestrictions().contains { SafetyCenter.blockingTypes.contains($0.type.lowercased()) }
        let warned = !limited && standing.activeStrikes > 0
        let tint = limited || warned ? Theme.warning : Theme.positive
        let title = limited ? SafetyText.standingLimitedTitle : warned ? "Máš aktivní prohřešek" : SafetyText.standingGoodTitle
        let body = limited ? SafetyText.standingLimitedBody : warned ? "Všechno můžeš používat dál. Další prohřešek ale přinese přísnější sankci." : SafetyText.standingGoodBody
        return HStack(spacing: 16) {
            Image(systemName: limited || warned ? "exclamationmark.shield.fill" : "checkmark.shield.fill")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 62, height: 62)
                .background(tint.opacity(0.16), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(.white)
                Text(body)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            VStack(spacing: 0) {
                Text("\(standing.activeStrikes)")
                    .font(.title.weight(.heavy).monospacedDigit())
                    .foregroundStyle(standing.activeStrikes > 0 ? Theme.warning : .white)
                    .contentTransition(.numericText(value: Double(standing.activeStrikes)))
                Text(SafetyText.standingStrikes)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.55))
                    .multilineTextAlignment(.center)
            }
            .frame(minWidth: 64)
            .accessibilityElement(children: .combine)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Co teď můžeš

    /// Co hráč teď smí a co ne, a co by přinesl další prohřešek.
    private func abilities(_ standing: SafetyStanding) -> some View {
        let blocking = standing.activeRestrictions().filter { SafetyCenter.blockingTypes.contains($0.type.lowercased()) }
        let block = blocking.max { ($0.ends ?? .distantFuture) < ($1.ends ?? .distantFuture) }
        let locked = blocking.contains { ["suspension", "permanent_ban"].contains($0.type.lowercased()) }
        let until: String = {
            guard let block else { return "" }
            if block.kind == .accountReview { return "Do rozhodnutí týmu" }
            return block.ends.map { "Znovu \(SafetyBlockTime.when($0))" } ?? "Bez data konce"
        }()
        return SafetyGroup(title: "Co teď můžeš") {
            ability("square.and.pencil", "Příspěvky a ankety", allowed: block == nil, until: until)
            ability("bubble.left.and.bubble.right.fill", "Komentáře a odpovědi", allowed: block == nil, until: until)
            ability("circle.dashed", "Story", allowed: block == nil, until: until)
            ability("person.crop.circle", "Jméno, fotka a bio", allowed: block == nil, until: until)
            ability("heart.fill", "Lajky, sledování a zprávy", allowed: !locked, until: until)
            ability("target", "Hraní a trénink", allowed: true, until: "")
            if let next = standing.nextSanction {
                Divider().overlay(.white.opacity(0.08))
                SafetyRow(
                    icon: "exclamationmark.triangle.fill", tint: Theme.warning,
                    title: "Při dalším prohřešku: \(Self.sanctionText(next))",
                    detail: standing.strikeExpiryDays.map { "Prohřešky vyprší po \($0) dnech. Hrubé porušení znamená okamžitou kontrolu účtu." }
                ) { EmptyView() }
            }
        }
    }

    private func ability(_ icon: String, _ title: String, allowed: Bool, until: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(allowed ? .white.opacity(0.8) : .white.opacity(0.35))
                .frame(width: 34, height: 34)
                .background(.white.opacity(allowed ? 0.08 : 0.04), in: Circle())
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(allowed ? .white : .white.opacity(0.5))
            Spacer(minLength: 8)
            if allowed {
                Label("Můžeš", systemImage: "checkmark.circle.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.positive)
            } else {
                VStack(alignment: .trailing, spacing: 1) {
                    Label("Nemůžeš", systemImage: "xmark.circle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.negative)
                    if !until.isEmpty {
                        Text(until)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
            }
        }
        .labelStyle(SocialTightLabelStyle(tint: allowed ? Theme.positive : Theme.negative))
        .accessibilityElement(children: .combine)
    }

    static func sanctionText(_ next: SafetyStanding.NextSanction) -> String {
        switch next.type.lowercased() {
        case "notice": return "upozornění"
        case "warning": return "oficiální varování"
        case "publish_ban":
            guard let hours = next.hours else { return "zákaz zveřejňování" }
            if hours % 24 == 0 {
                let days = hours / 24
                return days == 1 ? "zákaz zveřejňování na 24 h" : "zákaz zveřejňování na \(days) \(days < 5 ? "dny" : "dní")"
            }
            return "zákaz zveřejňování na \(hours) h"
        case "account_review": return "kontrola účtu týmem"
        case "suspension": return "pozastavení účtu"
        default: return "další omezení"
        }
    }

    @ViewBuilder
    private func restrictions(_ standing: SafetyStanding) -> some View {
        let active = standing.activeRestrictions()
        if !active.isEmpty {
            SafetyGroup(title: SafetyText.standingRestrictions) {
                ForEach(active) { restriction in
                    VStack(alignment: .leading, spacing: 10) {
                        SafetyRow(
                            icon: Self.restrictionIcon(restriction), tint: restriction.isNoticeOnly ? .white.opacity(0.7) : Theme.warning,
                            title: Self.restrictionTitle(restriction),
                            detail: restrictionDetail(restriction)
                        )
                        if let appeal = restriction.appeal {
                            Label(SafetyText.appeal(appeal), systemImage: "hourglass")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.7))
                        } else if restriction.canAppeal {
                            Button {
                                appealing = restriction
                            } label: {
                                Label(SafetyText.actionAppeal, systemImage: "person.fill.questionmark")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.onAccent)
                                    .padding(.horizontal, 14)
                                    .frame(minHeight: 38)
                                    .background(Theme.brand, in: Capsule())
                            }
                            .buttonStyle(SocialTileStyle())
                        }
                    }
                    if restriction.id != active.last?.id { Divider().overlay(.white.opacity(0.08)) }
                }
            }
        }
    }

    private func restrictionDetail(_ restriction: SafetyRestriction) -> String {
        var parts: [String] = []
        if let reason = restriction.reason { parts.append(SafetyText.reason(SafetyReason(lenient: reason))) }
        // Upozornění a varování nic nezakazují, konec u nich nedává smysl.
        if !restriction.isNoticeOnly {
            parts.append(restriction.ends.map { SafetyText.standingEnds(SafetyText.format($0)) } ?? SafetyText.standingNoEnd)
        }
        return parts.joined(separator: " · ")
    }

    static func restrictionTitle(_ restriction: SafetyRestriction) -> String {
        switch restriction.type.lowercased() {
        case "notice": "Upozornění"
        case "warning": "Oficiální varování"
        case "permanent_ban": "Trvalý zákaz"
        default: SafetyText.restriction(restriction.kind)
        }
    }

    static func restrictionIcon(_ restriction: SafetyRestriction) -> String {
        switch restriction.type.lowercased() {
        case "notice": "bell.fill"
        case "warning": "exclamationmark.bubble.fill"
        case "account_review": "person.badge.clock.fill"
        default: "hand.raised.fill"
        }
    }

    private func history(_ standing: SafetyStanding) -> some View {
        SafetyGroup(title: SafetyText.standingHistory) {
            if standing.strikes.isEmpty {
                Text(SafetyText.standingNoHistory)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.55))
            } else {
                ForEach(standing.strikes) { strike in
                    let active = strike.status.lowercased() == "active"
                    SafetyRow(
                        icon: active ? "exclamationmark.triangle.fill" : "clock.arrow.circlepath",
                        tint: active ? Theme.warning : .white.opacity(0.6),
                        title: SafetyText.reason(strike.reason),
                        detail: [
                            SafetyText.day(strike.createdAt).map(SafetyText.standingCreated),
                            active ? SafetyText.day(strike.expiresAt).map(SafetyText.standingExpires) : nil,
                        ].compactMap { $0 }.joined(separator: " · ")
                    ) {
                        Text(SafetyText.strikeStatus(strike.status))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(active ? Theme.warning : .white.opacity(0.5))
                    }
                }
            }
        }
    }

    private func appeals(_ standing: SafetyStanding) -> some View {
        SafetyGroup(title: SafetyText.standingAppeals) {
            if standing.appeals.isEmpty {
                Text(SafetyText.standingNoAppeals)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.55))
            } else {
                ForEach(standing.appeals) { appeal in
                    SafetyRow(
                        icon: appeal.status == .overturned ? "checkmark.seal.fill" : appeal.status == .pending ? "hourglass" : "seal.fill",
                        tint: appeal.status == .overturned ? Theme.positive : Theme.sky,
                        title: SafetyText.appeal(appeal.status),
                        detail: [appeal.targetType.map(SafetyText.target), SafetyText.day(appeal.createdAt).map(SafetyText.standingSent)]
                            .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
                    )
                }
            }
        }
    }

    private var transparency: some View {
        SafetyGroup(title: SafetyText.transparencyTitle) {
            let automated = guidelines?.automatedModeration
            VStack(alignment: .leading, spacing: 8) {
                Text(automated?.enabled == false ? SafetyText.transparencyManual : SafetyText.transparencyAutomated)
                if automated?.enabled != false, let provider = automated?.externalProvider {
                    Text(SafetyText.transparencyProvider(provider))
                }
                Text(SafetyText.transparencyAppeal)
            }
            .font(.footnote)
            .foregroundStyle(.white.opacity(0.7))
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var links: some View {
        SafetyGroup(title: SafetyText.linksTitle) {
            linkRow(SafetyText.linkGuidelines, icon: "book.closed.fill", url: guidelines?.guidelinesURL)
            linkRow(SafetyText.linkTerms, icon: "doc.text.fill", url: guidelines?.termsURL)
            linkRow(SafetyText.linkPrivacy, icon: "hand.raised.square.fill", url: guidelines?.privacyURL)
            if let email = guidelines?.contactEmail, let url = URL(string: "mailto:\(email)") {
                Button {
                    openURL(url)
                } label: {
                    SafetyRow(icon: "envelope.fill", title: SafetyText.linkContact, detail: email) {
                        Image(systemName: "arrow.up.right").font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.4))
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func linkRow(_ title: String, icon: String, url: URL?) -> some View {
        if let url {
            Button {
                safari = SafetyWebPage(url: url)
            } label: {
                SafetyRow(icon: icon, title: title, detail: nil) {
                    Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.4))
                }
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isLink)
        }
    }
}

// MARK: - Blokované účty

struct SafetyBlockedView: View {
    @State private var users: [SocialAuthor]?
    @State private var failure: String?
    @State private var unblocking: SocialAuthor?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let users {
                    if users.isEmpty {
                        ContentUnavailableView(SafetyText.blockedEmptyTitle, systemImage: "hand.raised", description: Text(SafetyText.blockedEmptyBody))
                            .padding(.top, 40)
                    } else {
                        SafetyGroup(title: SafetyText.settingsBlocked) {
                            ForEach(users, id: \.publicId) { user in
                                HStack(spacing: 12) {
                                    SocialAvatar(author: user, size: 40)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(user.displayName)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white)
                                        Text("@\(user.username)")
                                            .font(.caption)
                                            .foregroundStyle(.white.opacity(0.5))
                                    }
                                    .accessibilityElement(children: .combine)
                                    Spacer(minLength: 8)
                                    Button(SafetyText.unblock) { unblocking = user }
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 14)
                                        .frame(minHeight: 36)
                                        .background(.white.opacity(0.1), in: Capsule())
                                        .buttonStyle(SocialTileStyle())
                                        .accessibilityLabel(SafetyText.unblockTitle(user.username))
                                }
                                .transition(.opacity.combined(with: .move(edge: .leading)))
                            }
                        }
                    }
                } else if let failure {
                    SafetyFailureNotice(message: failure) { await load() }
                } else {
                    ProgressView().tint(.white).frame(maxWidth: .infinity).padding(.top, 30)
                }
            }
            .padding(16)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
            .animation(.snappy, value: users?.map(\.publicId))
        }
        .refreshable { await load() }
        .safetyScreen(SafetyText.settingsBlocked)
        .task { await load() }
        .safetyBlockConfirm(author: $unblocking, unblock: true) { user in
            Task {
                if await SafetyCenter.shared.setBlocked(user, false) {
                    users?.removeAll { $0.publicId == user.publicId }
                }
            }
        }
    }

    private func load() async {
        guard SocialAPI() != nil else {
            failure = SafetyText.signIn
            return
        }
        if let fresh = await SafetyCenter.shared.loadBlocks(force: true) {
            users = fresh
            failure = nil
        } else if users == nil {
            failure = SafetyText.loadFailed
        }
    }
}

// MARK: - Moje nahlášení

struct SafetyReportsView: View {
    @State private var reports: [SafetyReport]?
    @State private var failure: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let reports {
                    if reports.isEmpty {
                        ContentUnavailableView(SafetyText.reportsEmptyTitle, systemImage: "flag", description: Text(SafetyText.reportsEmptyBody))
                            .padding(.top, 40)
                    } else {
                        SafetyGroup(title: SafetyText.settingsReports) {
                            ForEach(reports) { report in
                                SafetyRow(
                                    icon: report.reportReason.map(SafetyReportSheet.icon) ?? "flag.fill",
                                    tint: Self.tint(report.status),
                                    title: report.reportReason.map(SafetyText.report) ?? SafetyText.target(report.targetType),
                                    detail: [SafetyText.target(report.targetType), SafetyText.day(report.createdAt) ?? ""]
                                        .filter { !$0.isEmpty }.joined(separator: " · ")
                                ) {
                                    Text(SafetyText.reportStatus(report.status))
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(Self.tint(report.status))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Self.tint(report.status).opacity(0.14), in: Capsule())
                                }
                                if report.id != reports.last?.id { Divider().overlay(.white.opacity(0.08)) }
                            }
                        }
                    }
                } else if let failure {
                    SafetyFailureNotice(message: failure) { await load() }
                } else {
                    ProgressView().tint(.white).frame(maxWidth: .infinity).padding(.top, 30)
                }
            }
            .padding(16)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .refreshable { await load() }
        .safetyScreen(SafetyText.settingsReports)
        .task { await load() }
    }

    private func load() async {
        guard let api = SocialAPI() else {
            failure = SafetyText.signIn
            return
        }
        do {
            reports = try await api.myReports()
            failure = nil
        } catch {
            if reports == nil { failure = error.localizedDescription }
        }
    }

    static func tint(_ status: SafetyReportStatus) -> Color {
        switch status {
        case .inReview: Theme.sky
        case .actionTaken: Theme.positive
        case .noViolation: .white.opacity(0.6)
        }
    }
}
