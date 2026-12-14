import SwiftUI

// MARK: - Přezkum týmem: živý stav a výsledek

/// Pruh u vlastního obsahu, který posuzuje tým: pulzující tečka ukazuje, že appka výsledek hlídá
/// a ukáže ho hned, jak tým rozhodne.
struct SafetyReviewLiveStrip: View {
    var ref: SafetyContentRef
    var moderation: SafetyModeration
    var compact = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Theme.brand.opacity(0.35))
                    .frame(width: 18, height: 18)
                    .scaleEffect(pulse ? 1.25 : 0.6)
                    .opacity(pulse ? 0 : 1)
                Circle()
                    .fill(Theme.brand)
                    .frame(width: 8, height: 8)
            }
            .frame(width: 20, height: 20)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(moderation.appeal == .pending ? "Žádost o schválení posuzuje tým" : SafetyText.reviewLiveTitle)
                    .font(.system(size: compact ? 12 : 13, weight: .bold))
                    .foregroundStyle(.white)
                Text(SafetyText.reviewLiveBody)
                    .font(.system(size: compact ? 11 : 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, compact ? 8 : 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.brand.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.brand.opacity(0.25)))
        .accessibilityElement(children: .combine)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) { pulse = true }
        }
        .task(id: moderation.state) { SafetyCenter.shared.watchReview(ref, moderation) }
    }
}

/// Výsledek přezkumu přes celou obrazovku: schváleno (zelená pečeť), nebo rozhodnutí zůstává.
struct SafetyReviewOutcomeView: View {
    var outcome: SafetyCenter.ReviewOutcome
    var onClose: () -> Void

    @State private var shown = false

    private var tint: Color { outcome.approved ? Theme.positive : Theme.negative }

    /// „Tvůj komentář prošel…“ ve správném rodě.
    private var approvedText: String {
        switch outcome.ref.type {
        case .post: "Tvůj příspěvek prošel kontrolou týmu a je teď vidět všem."
        case .comment: "Tvůj komentář prošel kontrolou týmu a je teď vidět všem."
        case .story: "Tvoje story prošla kontrolou týmu a je teď vidět všem."
        case .bio: "Tvoje bio prošlo kontrolou týmu a je teď vidět všem."
        case .profileName: "Tvoje jméno prošlo kontrolou týmu a je teď vidět všem."
        case .avatar: "Tvoje fotka prošla kontrolou týmu a je teď vidět všem."
        }
    }

    private var message: String {
        outcome.approved ? approvedText : "Člověk z týmu se na to podíval a rozhodnutí zůstává. Pořád to vidíš jen ty, můžeš to upravit nebo smazat."
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.6)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(tint.opacity(0.16))
                        .frame(width: 104, height: 104)
                        .scaleEffect(shown ? 1 : 0.4)
                    Image(systemName: outcome.approved ? "checkmark.seal.fill" : "xmark.seal.fill")
                        .font(.system(size: 54, weight: .bold))
                        .foregroundStyle(tint)
                        .symbolEffect(.bounce, value: shown)
                        .scaleEffect(shown ? 1 : 0.2)
                }
                .accessibilityHidden(true)
                VStack(spacing: 8) {
                    Text(outcome.approved ? SafetyText.reviewApprovedTitle : SafetyText.reviewUpheldTitle)
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    if !outcome.approved, let reason = outcome.moderation?.reason {
                        Label(SafetyText.reason(reason), systemImage: SafetySheetView.reasonIcon(reason))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(red: 1, green: 0.62, blue: 0.62))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Theme.negative.opacity(0.16), in: Capsule())
                    }
                    Text(message)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.68))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(spacing: 8) {
                    if !outcome.approved, outcome.moderation?.canEdit == true, SafetyCenter.shared.canEdit(outcome.ref) {
                        Button {
                            onClose()
                            SafetyCenter.shared.edit(outcome.ref)
                        } label: {
                            Label("Upravit", systemImage: "square.and.pencil")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .background(.white, in: Capsule())
                        }
                        .buttonStyle(SocialTileStyle())
                    }
                    Button(action: onClose) {
                        Text(outcome.approved ? "Super" : "Rozumím")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(outcome.approved ? .black : .white)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(outcome.approved ? AnyShapeStyle(Theme.positive) : AnyShapeStyle(.white.opacity(0.12)), in: Capsule())
                    }
                    .buttonStyle(SocialTileStyle())
                }
                .padding(.top, 4)
            }
            .padding(24)
            .frame(maxWidth: 420)
            .background(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(Color(white: 0.09))
                    .overlay(
                        RoundedRectangle(cornerRadius: 30, style: .continuous)
                            .fill(RadialGradient(colors: [tint.opacity(0.22), .clear], center: .top, startRadius: 0, endRadius: 260))
                    )
            )
            .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(.white.opacity(0.1)))
            .padding(.horizontal, 22)
            .scaleEffect(shown ? 1 : 0.92)
            .opacity(shown ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { shown = true }
        }
        .accessibilityAddTraits(.isModal)
    }
}
