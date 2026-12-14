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

/// Stav účtu v toolbaru vlastního profilu: barevný štítek se štítem a krátkým stavem.
/// V pořádku zeleně, s prohřešky nebo omezením oranžově. Klepnutí otevře Stav účtu.
struct SafetyStandingToolbarButton: View {
    var standing: SafetyStanding
    var block: SafetyCenter.PublishBlock?
    var onOpen: () -> Void

    private var strikes: Int { standing.activeStrikes }
    private var fine: Bool { strikes == 0 && block == nil }
    private var tint: Color { fine ? Theme.positive : Theme.warning }
    private var label: String {
        if fine { return "V pořádku" }
        if strikes > 0 { return SafetyStandingSummary.strikesLabel(strikes) }
        return "Omezeno"
    }

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 6) {
                Image(systemName: fine ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                    .font(.system(size: 14, weight: .bold))
                    .symbolRenderingMode(.hierarchical)
                    .contentTransition(.symbolEffect(.replace))
                Text(label)
                    .font(.system(size: 13, weight: .bold))
                    .contentTransition(.numericText())
            }
            .foregroundStyle(tint)
            .lineLimit(1)
            .fixedSize()
            .padding(.leading, 10)
            .padding(.trailing, 12)
            .frame(height: 34)
            .background {
                Capsule()
                    .fill(tint.opacity(0.14))
                    .overlay(Capsule().strokeBorder(tint.opacity(0.35), lineWidth: 1))
            }
            .glassEffect(.regular.tint(tint.opacity(0.12)).interactive(), in: Capsule())
            .contentShape(Capsule())
            .animation(.snappy, value: label)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Stav účtu")
        .accessibilityValue(fine ? "v pořádku, bez prohřešků" : label)
        .accessibilityHint("Otevře stav účtu")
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

/// Celá stránka místo editoru příspěvku nebo story, když zveřejňovat nejde. Nahoře velký odpočet,
/// pod ním co teď nejde a co jde, dole cesta ke stavu účtu a zavření.
struct SafetyPublishBlockedScreen: View {
    var block: SafetyCenter.PublishBlock
    /// Co chtěl uživatel vytvořit (1. pád): „příspěvek“, „story“.
    var subject: String
    /// Totéž ve 4. pádě s přívlastkem: „nový příspěvek“, „novou story“.
    var newSubject: String
    var onClose: () -> Void

    @State private var showingStanding = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            RadialGradient(colors: [Theme.warning.opacity(0.26), .clear], center: UnitPoint(x: 0.5, y: 0.22), startRadius: 0, endRadius: 360)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                    }
                    .glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel("Zavřít")
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                ScrollView {
                    VStack(spacing: 28) {
                        TimelineView(.periodic(from: .now, by: 30)) { context in
                            VStack(spacing: 18) {
                                SafetyBlockRing(block: block, now: context.date, size: 148, lineWidth: 9, iconSize: 46)
                                VStack(spacing: 8) {
                                    Text(SafetyBlockTime.title(block))
                                        .font(.system(size: 28, weight: .heavy))
                                        .foregroundStyle(.white)
                                        .multilineTextAlignment(.center)
                                    if let ends = block.endsAt {
                                        Text("ještě \(SafetyBlockTime.remaining(until: ends, now: context.date))")
                                            .font(.system(size: 20, weight: .bold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(Theme.warning)
                                            .contentTransition(.numericText())
                                    }
                                    Text(lead)
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.62))
                                        .multilineTextAlignment(.center)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .padding(.top, 24)

                        abilities
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
                .scrollBounceBehavior(.basedOnSize)

                VStack(spacing: 10) {
                    Button { showingStanding = true } label: {
                        Label("Stav účtu", systemImage: "shield.lefthalf.filled")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .background(.white, in: Capsule())
                    }
                    .buttonStyle(SocialTileStyle())
                    Button("Zavřít", action: onClose)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingStanding) {
            NavigationStack { SafetyStandingView() }
                .presentationDragIndicator(.visible)
        }
    }

    private var lead: String {
        switch block.kind {
        case .accountReview:
            "Než tým účet projde, \(subject) nejde zveřejnit. Ozveme se, jakmile bude rozhodnuto."
        case .publishBan, .suspension:
            if let ends = block.endsAt {
                "\(newSubject.prefix(1).uppercased() + newSubject.dropFirst()) můžeš přidat \(SafetyBlockTime.when(ends)). Je to kvůli opakovanému porušení Zásad komunity."
            } else {
                "Zveřejňování máš omezené kvůli opakovanému porušení Zásad komunity."
            }
        }
    }

    private var socialBlocked: Bool { block.kind == .suspension }

    private var abilities: some View {
        VStack(spacing: 0) {
            row("Příspěvky, ankety a story", icon: "square.and.pencil", allowed: false)
            row("Komentáře a odpovědi", icon: "bubble.left.and.bubble.right", allowed: false)
            row("Jméno, fotka a bio", icon: "person.crop.circle", allowed: false)
            row("Lajky, sledování a zprávy", icon: "heart", allowed: !socialBlocked)
            row("Hraní a trénink", icon: "target", allowed: true)
        }
        .padding(.vertical, 6)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.08)))
    }

    private func row(_ title: String, icon: String, allowed: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(allowed ? 0.85 : 0.45))
                .frame(width: 26)
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(allowed ? 0.92 : 0.5))
                .strikethrough(!allowed, color: .white.opacity(0.35))
            Spacer(minLength: 8)
            Label(allowed ? "Můžeš" : "Nemůžeš", systemImage: allowed ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(allowed ? Theme.positive : Theme.negative)
                .fixedSize()
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 46)
        .accessibilityElement(children: .combine)
    }
}

/// Prstenec odpočtu: kolik zákazu už uběhlo; bez konce čárkovaný.
struct SafetyBlockRing: View {
    var block: SafetyCenter.PublishBlock
    var now: Date
    var size: CGFloat = 66
    var lineWidth: CGFloat = 5
    var iconSize: CGFloat = 22

    private var done: Double? {
        guard let ends = block.endsAt, let starts = block.startsAt, ends > starts else { return nil }
        return min(1, max(0, now.timeIntervalSince(starts) / ends.timeIntervalSince(starts)))
    }

    var body: some View {
        ZStack {
            Circle().stroke(.white.opacity(0.1), lineWidth: lineWidth)
            if let done {
                Circle()
                    .trim(from: 0, to: max(0.02, done))
                    .stroke(Theme.warning, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            } else {
                Circle()
                    .stroke(Theme.warning.opacity(0.7), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, dash: [2, lineWidth + 2]))
            }
            Image(systemName: block.kind == .accountReview ? "person.badge.clock.fill" : "hand.raised.fill")
                .font(.system(size: iconSize, weight: .bold))
                .foregroundStyle(Theme.warning)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
