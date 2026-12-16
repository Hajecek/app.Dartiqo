import SwiftUI

// MARK: Úprava odeslané zprávy

/// Lišta nad polem při úpravě: žlutá tužka, kolik minut ještě jde upravovat, původní text a „Zrušit“.
struct SocialChatEditBar: View {
    var original: String
    var createdAt: String
    var cancel: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "pencil")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(.black)
                .frame(width: 30, height: 30)
                .background(Theme.brand, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text("Úprava zprávy")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Theme.brand)
                    TimelineView(.periodic(from: .now, by: 15)) { context in
                        if let left = Self.minutesLeft(createdAt, now: context.date) {
                            Text("· ještě \(left) min")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.5))
                                .contentTransition(.numericText(countsDown: true))
                        }
                    }
                }
                Text(original)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Button(action: cancel) {
                Text("Zrušit")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 32)
                    .background(.white.opacity(0.12), in: Capsule())
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Zrušit úpravu")
        }
        .padding(.leading, 8)
        .padding(.trailing, 6)
        .padding(.vertical, 2)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(colors: [Theme.brand.opacity(0.16), Theme.brand.opacity(0.05)],
                                     startPoint: .leading, endPoint: .trailing))
        }
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Theme.brand.opacity(0.35), lineWidth: 1)
        }
    }

    /// Celé minuty, které zbývají z 15 min na úpravu (nejméně 1), nebo `nil`, když už vypršelo.
    static func minutesLeft(_ createdAt: String, now: Date) -> Int? {
        let left = SocialChatModel.editWindow - now.timeIntervalSince(SocialDate.parse(createdAt))
        guard left > 0 else { return nil }
        return max(1, Int((left / 60).rounded(.up)))
    }
}

/// Zpráva, která se právě upravuje: žlutý obrys kousek od bubliny a odznak s tužkou.
struct SocialChatEditingHighlight: ViewModifier {
    var active: Bool

    func body(content: Content) -> some View {
        content
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Theme.brand, lineWidth: 2)
                    .padding(-4)
                    .opacity(active ? 1 : 0)
                    .scaleEffect(active ? 1 : 1.06)
                    .allowsHitTesting(false)
            }
            .overlay(alignment: .topLeading) {
                if active {
                    Image(systemName: "pencil")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.black)
                        .frame(width: 22, height: 22)
                        .background(Theme.brand, in: Circle())
                        .overlay(Circle().stroke(.black, lineWidth: 2))
                        .offset(x: -10, y: -10)
                        .transition(.scale(scale: 0.2).combined(with: .opacity))
                        .accessibilityHidden(true)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: active)
            .accessibilityValue(active ? "Upravuje se" : "")
    }
}

/// Lehký odznak upravené zprávy: kapsle s tužkou a „upraveno“, visí přes spodní okraj bubliny.
struct SocialChatEditedBadge: View {
    var mine: Bool

    /// O kolik odznak přesahuje pod bublinu (řádek si na to nechá místo).
    static let overhang: CGFloat = 11

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "pencil")
                .font(.system(size: 8, weight: .heavy))
            Text("upraveno")
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(mine ? Theme.brand : .white.opacity(0.7))
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(Color(white: 0.1), in: Capsule())
        .overlay(Capsule().strokeBorder(mine ? Theme.brand.opacity(0.35) : .white.opacity(0.14), lineWidth: 1))
        // Okraj v barvě pozadí chatu odsadí odznak od bubliny.
        .padding(2)
        .background(Color(white: 0.05), in: Capsule())
        .accessibilityHidden(true)
    }

    /// Kdy byla zpráva upravená (verze zprávy ze serveru), nebo `nil`, když to nejde říct.
    static func editedAt(_ message: SocialMessage) -> Date? {
        guard let stamp = message.updatedAt, stamp != SocialMessage.finalVersion,
              let date = ISO8601DateFormatter.withFractions.date(from: stamp) ?? ISO8601DateFormatter().date(from: stamp)
        else { return nil }
        return date
    }
}

private extension ISO8601DateFormatter {
    static let withFractions: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
}

extension String {
    /// „Dnes 13:42“ → „dnes 13:42“ (do věty „Upraveno dnes 13:42“).
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}
