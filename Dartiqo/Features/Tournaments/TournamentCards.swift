import SwiftUI

/// Štítek typu šipek (STEEL modrá, SOFT růžová, oba fialová).
struct TournamentTypeBadge: View {
    var type: TournamentDartType
    var body: some View {
        Text(type == .unknown ? "?" : type.title)
            .font(.system(size: 11, weight: .heavy))
            .kerning(0.6)
            .foregroundStyle(type == .unknown ? Color.secondary : Color.white)
            .padding(.horizontal, 7)
            .frame(height: 20)
            .background(type == .unknown ? Color.secondary.opacity(0.15) : type.color, in: Capsule())
            .accessibilityLabel(type == .unknown ? "Typ šipek neuveden" : type.title)
    }
}

/// Datum jako „kalendářní lístek“: den v týdnu, číslo, měsíc.
struct TournamentDateTile: View {
    var date: Date?
    var tint: Color
    var body: some View {
        VStack(spacing: 0) {
            if let date {
                Text(date.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier: "cs_CZ"))).uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(tint)
                Text(date.formatted(.dateTime.day()))
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                Text(date.formatted(.dateTime.month(.abbreviated).locale(Locale(identifier: "cs_CZ"))))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
            } else {
                Image(systemName: "calendar.badge.questionmark")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 52, height: 62)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityHidden(true)
    }
}

/// Karta turnaje v seznamu.
struct TournamentRow: View {
    var tournament: Tournament

    var body: some View {
        let t = tournament
        HStack(alignment: .top, spacing: 12) {
            TournamentDateTile(date: t.start, tint: t.dartType.color)
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    TournamentTypeBadge(type: t.dartType)
                    if let badge = t.statusBadge {
                        Text(badge.text)
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .frame(height: 18)
                            .background(badge.color, in: Capsule())
                    }
                    Spacer(minLength: 0)
                    if t.saved == true {
                        Image(systemName: "bookmark.fill")
                            .font(.caption)
                            .foregroundStyle(Theme.accent)
                            .accessibilityLabel("Uloženo")
                    }
                }
                Text(t.title)
                    .font(.headline)
                    .strikethrough(t.isCancelled)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Label(t.startTime ?? "Čas bude upřesněn", systemImage: "clock")
                    .font(.subheadline)
                    .foregroundStyle(t.startTime == nil ? .secondary : .primary)
                Label(t.placeText, systemImage: "mappin.and.ellipse")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                HStack(spacing: 10) {
                    if let km = t.distanceKm {
                        Text(HubFormat.distance(km))
                    }
                    if let fee = t.feeText {
                        Text("Startovné \(fee)")
                    }
                    if let label = t.categoryLabel {
                        Text(label)
                    }
                    let going = t.goingCount ?? 0
                    if going > 0 {
                        Label("\(going)", systemImage: "person.2.fill")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surface()
        .opacity(t.isCancelled ? 0.7 : 1)
        .accessibilityElement(children: .combine)
    }
}

/// Malá karta do vodorovného pruhu na Objevit.
struct TournamentTile: View {
    var tournament: Tournament

    var body: some View {
        let t = tournament
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TournamentTypeBadge(type: t.dartType)
                Spacer()
                if let badge = t.statusBadge {
                    Text(badge.text)
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(badge.color)
                }
            }
            Text(t.title)
                .font(.headline)
                .lineLimit(2, reservesSpace: true)
                .multilineTextAlignment(.leading)
                .strikethrough(t.isCancelled)
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 3) {
                Text(t.start.map(HubFormat.longDay) ?? "Termín bude upřesněn")
                    .font(.subheadline.weight(.semibold))
                Text(t.startTime ?? "Čas bude upřesněn")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text([t.city, t.distanceKm.map(HubFormat.distance)].compactMap { $0 }.joined(separator: " · ").nilIfEmpty ?? "Místo bude upřesněno")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(width: 220, height: 170, alignment: .topLeading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(alignment: .top) {
            Rectangle().fill(t.dartType.color).frame(height: 3)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 16, topTrailingRadius: 16))
        }
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.stroke, lineWidth: 0.5))
        .accessibilityElement(children: .combine)
    }
}

/// Tournament Message Card: turnaj sdílený ve zprávách, feedu nebo Story.
struct TournamentShareCard: View {
    var share: SocialTournamentShare
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "flag.2.crossed.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.brand)
                Text("TURNAJ")
                    .font(.system(size: 11, weight: .heavy))
                    .kerning(1)
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                TournamentTypeBadge(type: share.dartType)
            }
            Text(share.title)
                .font(.headline)
                .foregroundStyle(.white)
                .lineLimit(2)
                .strikethrough(share.status == "cancelled")
            Label(share.whenText, systemImage: "calendar")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
            Label(share.placeText, systemImage: "mappin.and.ellipse")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(1)
            if let status = share.statusText {
                Text(status)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(share.status == "cancelled" || share.isUnavailable ? Theme.negative : Theme.warning)
            } else if !compact {
                Text("Otevřít v Tournament Hubu")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.brand)
            }
        }
        .padding(14)
        .frame(maxWidth: compact ? 280 : .infinity, alignment: .leading)
        .background(HeroCardBackground(cornerRadius: 18, glow: share.dartType.color))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Turnaj \(share.title), \(share.whenText), \(share.placeText)\(share.statusText.map { ", \($0)" } ?? "")")
    }
}

/// Načte turnaj podle id a ukáže detail (z karty ve zprávě, feedu, pushe nebo odkazu).
struct TournamentLinkView: View {
    var id: String
    private let model = TournamentHubModel.shared

    var body: some View {
        TournamentDetailView(id: id)
            
    }
}

/// Otevření turnaje odkudkoli (push, odkaz): detail se ukáže v listu nad aplikací.
@MainActor @Observable final class TournamentDeepLink {
    static let shared = TournamentDeepLink()
    struct Target: Identifiable, Equatable { let id: String }
    var target: Target?

    func open(_ id: String) {
        guard id.range(of: "^[0-9a-f-]{36}$", options: .regularExpression) != nil else { return }
        target = Target(id: id)
    }
}

private struct TournamentDeepLinkModifier: ViewModifier {
    @State private var link = TournamentDeepLink.shared

    func body(content: Content) -> some View {
        content.sheet(item: $link.target) { target in
            NavigationStack {
                TournamentLinkView(id: target.id)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { link.target = nil } }
                    }
            }
        }
    }
}

extension View {
    func tournamentDeepLinks() -> some View { modifier(TournamentDeepLinkModifier()) }
}
