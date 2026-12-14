import SwiftUI

/// Kdy zákaz skončí, lidsky: „dnes v 18:30“, „zítra v 11:24“, „pátek 19. 12. v 9:00“.
enum SafetyBlockTime {
    static func when(_ date: Date, now: Date = .now) -> String {
        let calendar = Calendar.current
        let time = date.formatted(date: .omitted, time: .shortened)
        if calendar.isDate(date, inSameDayAs: now) { return "dnes v \(time)" }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now), calendar.isDate(date, inSameDayAs: tomorrow) {
            return "zítra v \(time)"
        }
        let day = date.formatted(.dateTime.weekday(.wide).day().month(.defaultDigits))
        return "\(day) v \(time)"
    }

    /// Kolik zbývá: „23 h 40 min“, „12 min“, „3 dny“.
    static func remaining(until date: Date, now: Date = .now) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(now)))
        let days = seconds / 86_400
        if days >= 2 { return days < 5 ? "\(days) dny" : "\(days) dní" }
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        if hours == 0 { return "\(max(1, minutes)) min" }
        return minutes == 0 ? "\(hours) h" : "\(hours) h \(minutes) min"
    }

    static func title(_ block: SafetyCenter.PublishBlock) -> String {
        switch block.kind {
        case .publishBan: "Teď nemůžeš zveřejňovat"
        case .accountReview: "Tvůj účet kontroluje tým"
        case .suspension: "Účet je pozastavený"
        }
    }

    static func body(_ block: SafetyCenter.PublishBlock) -> String {
        switch block.kind {
        case .accountReview:
            return "Dokud tým účet neprojde, nejde nic zveřejnit. Ozveme se, jakmile bude rozhodnuto."
        case .publishBan, .suspension:
            if let ends = block.endsAt {
                return "Znovu můžeš zveřejňovat \(when(ends)). Je to kvůli opakovanému porušení pravidel komunity."
            }
            return "Zveřejňování máš omezené kvůli opakovanému porušení pravidel komunity."
        }
    }
}

/// Karta v editoru, když zveřejňovat nejde. Hlavní je odpočet: prstenec ukazuje, kolik zákazu
/// už uběhlo, vedle velký zbývající čas a kdy přesně to zase půjde. Dole cesta ke stavu účtu.
struct SafetyPublishBlockCard: View {
    var block: SafetyCenter.PublishBlock
    var onStanding: () -> Void

    private var icon: String { block.kind == .accountReview ? "person.badge.clock.fill" : "hand.raised.fill" }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TimelineView(.periodic(from: .now, by: 30)) { context in
                HStack(alignment: .center, spacing: 16) {
                    ring(now: context.date)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(heading)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.warning)
                        Text(headline(now: context.date))
                            .font(.system(size: block.endsAt == nil ? 20 : 26, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                            .fixedSize(horizontal: false, vertical: true)
                        Text(detail)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.62))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(18)
            }

            Rectangle().fill(.white.opacity(0.08)).frame(height: 1)

            Button(action: onStanding) {
                HStack(spacing: 10) {
                    Image(systemName: "text.cursor")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))
                    Text("Text si můžeš dopsat a odeslat potom.")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(2)
                    Spacer(minLength: 8)
                    HStack(spacing: 4) {
                        Text("Stav účtu")
                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .heavy))
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.warning)
                    .fixedSize()
                }
                .padding(.horizontal, 18)
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Stav účtu")
        }
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(white: 0.09))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(RadialGradient(colors: [Theme.warning.opacity(0.2), .clear], center: UnitPoint(x: 0.12, y: 0.3), startRadius: 0, endRadius: 190))
                )
        )
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(.white.opacity(0.08)))
        .accessibilityElement(children: .contain)
    }

    private var heading: String {
        switch block.kind {
        case .publishBan: "Zveřejňování pozastaveno"
        case .accountReview: "Účet kontroluje tým"
        case .suspension: "Účet je pozastavený"
        }
    }

    private func headline(now: Date) -> String {
        guard let ends = block.endsAt else { return "Do rozhodnutí týmu" }
        return "ještě \(SafetyBlockTime.remaining(until: ends, now: now))"
    }

    private var detail: String {
        if let ends = block.endsAt { return "Znovu \(SafetyBlockTime.when(ends))" }
        return block.kind == .accountReview ? "Ozveme se, jakmile bude rozhodnuto." : "Bez data konce"
    }

    /// Kolik zákazu už uběhlo (0…1); bez začátku nebo konce nil.
    private func progress(now: Date) -> Double? {
        guard let ends = block.endsAt, let starts = block.startsAt, ends > starts else { return nil }
        return min(1, max(0, now.timeIntervalSince(starts) / ends.timeIntervalSince(starts)))
    }

    private func ring(now: Date) -> some View {
        let done = progress(now: now)
        return ZStack {
            Circle().stroke(.white.opacity(0.1), lineWidth: 5)
            if let done {
                Circle()
                    .trim(from: 0, to: max(0.02, done))
                    .stroke(Theme.warning, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            } else {
                Circle()
                    .stroke(Theme.warning.opacity(0.7), style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [2, 7]))
            }
            Image(systemName: icon)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.warning)
        }
        .frame(width: 66, height: 66)
        .accessibilityHidden(true)
    }
}

/// Úzká verze místo pole pro komentář.
struct SafetyPublishBlockBar: View {
    var block: SafetyCenter.PublishBlock
    var onStanding: () -> Void

    var body: some View {
        Button(action: onStanding) {
            HStack(spacing: 12) {
                Image(systemName: block.kind == .accountReview ? "person.badge.clock.fill" : "hand.raised.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 32, height: 32)
                    .background(Theme.warning, in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text(block.kind == .publishBan ? "Teď nemůžeš komentovat" : SafetyBlockTime.title(block))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                    Text(block.endsAt.map { "Znovu \(SafetyBlockTime.when($0))" } ?? "Do rozhodnutí týmu")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
                Spacer(minLength: 0)
                Text("Stav účtu")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.warning)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.warning)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .glassEffect(.regular.tint(Theme.warning.opacity(0.15)), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Stav účtu na vlastním profilu. V pořádku: nenápadný řádek. S prohřešky: oranžová karta
/// s počtem, platným omezením a kdy nejbližší prohřešek vyprší. Klepnutí otevře Stav účtu.
struct SafetyStandingSummary: View {
    var standing: SafetyStanding
    var block: SafetyCenter.PublishBlock?
    var onOpen: () -> Void

    private var strikes: Int { standing.activeStrikes }
    private var fine: Bool { strikes == 0 && block == nil }

    /// Kdy vyprší nejbližší aktivní prohřešek.
    private var nextExpiry: Date? {
        standing.strikes
            .filter { $0.status.lowercased() == "active" }
            .compactMap { SafetyDate.parse($0.expiresAt) }
            .filter { $0 > .now }
            .min()
    }

    var body: some View {
        Button(action: onOpen) {
            if fine { okRow } else { warningCard }
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityHint("Otevře stav účtu")
    }

    private var okRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.shield.fill")
                .foregroundStyle(Theme.positive)
            Text("Účet v pořádku")
                .foregroundStyle(.white.opacity(0.85))
            Text("bez prohřešků")
                .foregroundStyle(.white.opacity(0.45))
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white.opacity(0.35))
        }
        .font(.system(size: 13, weight: .semibold))
        .padding(.horizontal, 14)
        .frame(minHeight: 40)
        .background(.white.opacity(0.05), in: Capsule())
        .contentShape(Capsule())
    }

    private var warningCard: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                Circle().fill(Theme.warning.opacity(0.18))
                Image(systemName: "exclamationmark.shield.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Theme.warning)
            }
            .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("Stav účtu")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                    if strikes > 0 {
                        Text(Self.strikesLabel(strikes))
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Theme.warning, in: Capsule())
                            .fixedSize()
                    }
                }
                if let block {
                    Text(block.endsAt.map { "Zveřejňovat můžeš znovu \(SafetyBlockTime.when($0))" } ?? SafetyBlockTime.title(block))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.warning)
                }
                if let nextExpiry {
                    Text("Nejbližší prohřešek vyprší \(nextExpiry.formatted(date: .abbreviated, time: .omitted))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white.opacity(0.4))
        }
        .padding(14)
        .background(Theme.warning.opacity(0.08), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.warning.opacity(0.3)))
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    static func strikesLabel(_ count: Int) -> String {
        count == 1 ? "1 prohřešek" : (2...4).contains(count) ? "\(count) prohřešky" : "\(count) prohřešků"
    }
}

/// Karta v editoru: příspěvek neprošel kontrolou. Nic se nezveřejnilo, text zůstal k opravě.
struct SafetyComposerVerdictCard: View {
    var moderation: SafetyModeration
    var kind: String
    var onDetails: () -> Void

    private var reason: SafetyReason { moderation.reason ?? .communityGuidelines }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Theme.negative, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(kind) neprošel kontrolou")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                    Label(SafetyText.reason(reason), systemImage: SafetySheetView.reasonIcon(reason))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(red: 1, green: 0.62, blue: 0.62))
                    Text("Nic se nezveřejnilo. Uprav text níž a zkus to znovu.")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.68))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Button(action: onDetails) {
                Label(moderation.canAppeal && moderation.appeal == nil ? "Proč a požádat o schválení" : "Proč?", systemImage: "questionmark.circle")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 40)
                    .background(.white.opacity(0.12), in: Capsule())
            }
            .buttonStyle(SocialTileStyle())
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [Color(red: 0.42, green: 0.09, blue: 0.11), Color(red: 0.24, green: 0.05, blue: 0.07)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.negative.opacity(0.45)))
        .accessibilityElement(children: .combine)
    }
}
