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
    @State private var showAllHistory = false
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
                links
                transparency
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
        .steadySheet(item: $appealing) { restriction in
            NavigationStack {
                SafetyAppealForm { statement in
                    guard let api = SocialAPI() else { throw APIError.unauthorized(SafetyText.signIn) }
                    _ = try await api.appeal(restrictionId: restriction.id, statement: statement.trimmingCharacters(in: .whitespacesAndNewlines))
                    await load()
                }
            }
            .presentationDetents([.large])
        }
        .steadySheet(item: $safari) { page in SafariView(url: page.url).ignoresSafeArea() }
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

    /// Stav účtu jedním pohledem: omezení (něco opravdu nejde), varování (jen informuje), v pořádku.
    private enum Mood { case fine, warned, limited }

    private func mood(_ standing: SafetyStanding) -> Mood {
        if standing.activeRestrictions().contains(where: { SafetyCenter.blockingTypes.contains($0.type.lowercased()) }) { return .limited }
        return standing.activeStrikes > 0 ? .warned : .fine
    }

    /// Kdy vyprší nejbližší aktivní prohřešek.
    private func nextExpiry(_ standing: SafetyStanding) -> Date? {
        standing.strikes
            .filter { $0.status.lowercased() == "active" }
            .compactMap { SafetyDate.parse($0.expiresAt) }
            .filter { $0 > .now }
            .min()
    }

    /// Velká karta nahoře: svítící štít, stav a tři čísla.
    private func hero(_ standing: SafetyStanding) -> some View {
        let mood = mood(standing)
        let tint = mood == .fine ? Theme.positive : Theme.warning
        let title = mood == .limited ? SafetyText.standingLimitedTitle : mood == .warned ? "Máš aktivní prohřešek" : SafetyText.standingGoodTitle
        let body = mood == .limited ? SafetyText.standingLimitedBody : mood == .warned ? "Všechno můžeš používat dál. Další prohřešek ale přinese přísnější sankci." : SafetyText.standingGoodBody
        let expiry = nextExpiry(standing)
        return VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [tint.opacity(0.28), tint.opacity(0)], center: .center, startRadius: 10, endRadius: 80))
                    .frame(width: 160, height: 160)
                Circle()
                    .strokeBorder(tint.opacity(0.22), lineWidth: 1)
                    .frame(width: 118, height: 118)
                Circle()
                    .fill(tint.opacity(0.16))
                    .overlay(Circle().strokeBorder(tint.opacity(0.45), lineWidth: 1.5))
                    .frame(width: 86, height: 86)
                Image(systemName: mood == .fine ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(tint)
                    .shadow(color: tint.opacity(0.6), radius: 14)
            }
            .frame(height: 130)
            .accessibilityHidden(true)

            VStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundStyle(.white)
                Text(body)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)

            HStack(spacing: 8) {
                heroStat("\(standing.activeStrikes)", SafetyText.standingStrikes, tint: standing.activeStrikes > 0 ? Theme.warning : .white)
                heroStat(expiry.map { $0.formatted(.dateTime.day().month(.abbreviated)) } ?? "–", "Nejbližší vyprší")
                heroStat(standing.nextStrikeValidity ?? "–", "Další by platil")
            }
        }
        .padding(.top, 6)
        .padding([.horizontal, .bottom], 16)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color(white: 0.07).opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .fill(LinearGradient(colors: [tint.opacity(0.16), tint.opacity(0.02)], startPoint: .top, endPoint: .bottom))
                )
                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(tint.opacity(0.22)))
        }
        .accessibilityElement(children: .combine)
    }

    private func heroStat(_ value: String, _ label: String, tint: Color = .white) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 20, weight: .heavy).monospacedDigit())
                .foregroundStyle(tint)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 66)
        .padding(.horizontal, 6)
        .background(.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: Co teď můžeš

    /// Co hráč teď smí a co ne (mřížka dlaždic), a co by přinesl další prohřešek.
    private func abilities(_ standing: SafetyStanding) -> some View {
        let blocking = standing.activeRestrictions().filter { SafetyCenter.blockingTypes.contains($0.type.lowercased()) }
        let block = blocking.max { ($0.ends ?? .distantFuture) < ($1.ends ?? .distantFuture) }
        let locked = blocking.contains { ["suspension", "permanent_ban"].contains($0.type.lowercased()) }
        let until: String = {
            guard let block else { return "" }
            if block.kind == .accountReview { return "Do rozhodnutí týmu" }
            return block.ends.map { "Znovu \(SafetyBlockTime.when($0))" } ?? "Bez data konce"
        }()
        let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Co teď můžeš")
            LazyVGrid(columns: columns, spacing: 10) {
                ability("square.and.pencil", "Příspěvky a ankety", allowed: block == nil, until: until)
                ability("bubble.left.and.bubble.right.fill", "Komentáře a odpovědi", allowed: block == nil, until: until)
                ability("circle.dashed", "Story", allowed: block == nil, until: until)
                ability("person.crop.circle", "Jméno, fotka a bio", allowed: block == nil, until: until)
                ability("heart.fill", "Lajky, sledování a zprávy", allowed: !locked, until: until)
                ability("target", "Hraní a trénink", allowed: true, until: "")
            }
            if let next = standing.nextSanction {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.warning)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Při dalším prohřešku: \(Text(Self.sanctionText(next)).foregroundStyle(Theme.warning))")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                        if let validity = standing.nextStrikeValidity {
                            Text(validity == "trvale"
                                 ? "Další prohřešek by platil trvale. Hrubé porušení znamená okamžitou kontrolu účtu."
                                 : "Další prohřešek by platil \(validity), každý další déle a opakovaný trvale. Hrubé porušení znamená okamžitou kontrolu účtu.")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.55))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .background(Theme.warning.opacity(0.09), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.warning.opacity(0.25)))
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func ability(_ icon: String, _ title: String, allowed: Bool, until: String) -> some View {
        let tint = allowed ? Theme.positive : Theme.negative
        return HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(allowed ? .white : .white.opacity(0.4))
                .frame(width: 34, height: 34)
                .background(.white.opacity(allowed ? 0.09 : 0.04), in: Circle())
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: allowed ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(tint)
                        .background(Circle().fill(Color(white: 0.1)).padding(1))
                        .offset(x: 3, y: 3)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(allowed ? .white : .white.opacity(0.55))
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: false, vertical: true)
                Text(allowed ? "Můžeš" : until.isEmpty ? "Nemůžeš" : until)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .background(allowed ? Color.white.opacity(0.05) : Theme.negative.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(allowed ? .white.opacity(0.07) : Theme.negative.opacity(0.3)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(allowed ? "Můžeš" : ["Nemůžeš", until].filter { !$0.isEmpty }.joined(separator: ", "))
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.heavy))
            .kerning(0.6)
            .textCase(.uppercase)
            .foregroundStyle(.white.opacity(0.5))
            .padding(.leading, 4)
            .accessibilityAddTraits(.isHeader)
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

    /// Historie prohřešků jako časová osa; delší je sbalená na první tři.
    private func history(_ standing: SafetyStanding) -> some View {
        let shown = showAllHistory ? standing.strikes : Array(standing.strikes.prefix(3))
        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SafetyText.standingHistory)
            VStack(alignment: .leading, spacing: 0) {
                if standing.strikes.isEmpty {
                    Label(SafetyText.standingNoHistory, systemImage: "sparkles")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.55))
                } else {
                    ForEach(Array(shown.enumerated()), id: \.element.id) { index, strike in
                        let active = strike.status.lowercased() == "active"
                        timelineItem(
                            dot: active ? Theme.warning : .white.opacity(0.3),
                            last: index == shown.count - 1,
                            title: SafetyText.reason(strike.reason),
                            detail: [
                                SafetyText.day(strike.createdAt).map(SafetyText.standingCreated),
                                active ? SafetyText.day(strike.expiresAt).map(SafetyText.standingExpires) : nil,
                            ].compactMap { $0 }.joined(separator: " · "),
                            chip: SafetyText.strikeStatus(strike.status),
                            chipTint: active ? Theme.warning : .white.opacity(0.55)
                        )
                    }
                    if standing.strikes.count > 3 {
                        Button {
                            withAnimation(.snappy) { showAllHistory.toggle() }
                        } label: {
                            HStack(spacing: 6) {
                                Text(showAllHistory ? "Skrýt starší" : "Zobrazit vše (\(standing.strikes.count))")
                                Image(systemName: "chevron.down")
                                    .rotationEffect(.degrees(showAllHistory ? 180 : 0))
                            }
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(Theme.brand)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.07)))
        }
    }

    /// Řádek časové osy: tečka s čárou dolů k dalšímu, text a barevný štítek stavu.
    private func timelineItem(dot: Color, last: Bool, title: String, detail: String, chip: String, chipTint: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 4) {
                Circle()
                    .fill(dot)
                    .frame(width: 10, height: 10)
                    .overlay(Circle().strokeBorder(dot.opacity(0.35), lineWidth: 4).frame(width: 18, height: 18))
                    .frame(width: 18, height: 18)
                if !last {
                    Capsule().fill(.white.opacity(0.1)).frame(width: 2)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                    Spacer(minLength: 4)
                    statusChip(chip, tint: chipTint)
                }
                if !detail.isEmpty {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .padding(.bottom, last ? 0 : 18)
        }
        .accessibilityElement(children: .combine)
    }

    private func statusChip(_ text: String, tint: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .heavy))
            .foregroundStyle(tint)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(tint.opacity(0.14), in: Capsule())
            .fixedSize()
    }

    private func appeals(_ standing: SafetyStanding) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SafetyText.standingAppeals)
            VStack(alignment: .leading, spacing: 0) {
                if standing.appeals.isEmpty {
                    Label(SafetyText.standingNoAppeals, systemImage: "tray")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.55))
                } else {
                    ForEach(Array(standing.appeals.enumerated()), id: \.element.id) { index, appeal in
                        let tint = appeal.status == .overturned ? Theme.positive : appeal.status == .pending ? Theme.sky : .white.opacity(0.55)
                        timelineItem(
                            dot: tint,
                            last: index == standing.appeals.count - 1,
                            title: [appeal.targetType.map(SafetyText.target)].compactMap { $0 }.first(where: { !$0.isEmpty }) ?? "Žádost o přezkum",
                            detail: SafetyText.day(appeal.createdAt).map(SafetyText.standingSent) ?? "",
                            chip: SafetyText.appeal(appeal.status),
                            chipTint: tint
                        )
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.07)))
        }
    }

    /// Jak moderace funguje: jen poznámka pod odkazy, ne další karta.
    private var transparency: some View {
        let automated = guidelines?.automatedModeration
        return HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(.white.opacity(0.35))
            VStack(alignment: .leading, spacing: 6) {
                Text(automated?.enabled == false ? SafetyText.transparencyManual : SafetyText.transparencyAutomated)
                if automated?.enabled != false, let provider = automated?.externalProvider {
                    Text(SafetyText.transparencyProvider(provider))
                }
                Text(SafetyText.transparencyAppeal)
            }
        }
        .font(.caption)
        .foregroundStyle(.white.opacity(0.45))
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 6)
    }

    /// Zásady, podmínky, soukromí a kontakt jako dlaždice ve dvou sloupcích.
    private var links: some View {
        let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle(SafetyText.linksTitle)
            LazyVGrid(columns: columns, spacing: 10) {
                linkTile(SafetyText.linkGuidelines, icon: "book.closed.fill", url: guidelines?.guidelinesURL)
                linkTile(SafetyText.linkTerms, icon: "doc.text.fill", url: guidelines?.termsURL)
                linkTile(SafetyText.linkPrivacy, icon: "hand.raised.square.fill", url: guidelines?.privacyURL)
                if let email = guidelines?.contactEmail, let url = URL(string: "mailto:\(email)") {
                    tileButton(SafetyText.linkContact, icon: "envelope.fill", trailing: "arrow.up.right") { openURL(url) }
                        .accessibilityHint(email)
                }
            }
        }
    }

    @ViewBuilder
    private func linkTile(_ title: String, icon: String, url: URL?) -> some View {
        if let url {
            tileButton(title, icon: icon, trailing: "chevron.right") { safari = SafetyWebPage(url: url) }
                .accessibilityAddTraits(.isLink)
        }
    }

    private func tileButton(_ title: String, icon: String, trailing: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.brand)
                    .frame(width: 32, height: 32)
                    .background(Theme.brand.opacity(0.14), in: Circle())
                Text(title)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: trailing)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white.opacity(0.35))
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.07)))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(SocialTileStyle())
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
