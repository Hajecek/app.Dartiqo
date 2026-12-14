import SwiftUI

// MARK: - Přezkum týmem: živý stav a výsledek

/// Panel u vlastního obsahu, který posuzuje tým: kroky Odesláno → Posuzuje tým → Výsledek.
/// Prostřední krok pulzuje, appka mezitím výsledek hlídá a ukáže ho hned, jak tým rozhodne.
struct SafetyReviewLiveStrip: View {
    var ref: SafetyContentRef
    var moderation: SafetyModeration
    var compact = false
    /// Bez vlastního podkladu (leží v kartě, která už je obarvená).
    var bare = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var spin = false
    @State private var pulse = false

    private var tint: Color { Theme.sky }

    private var title: String {
        moderation.appeal == .pending ? "Žádost posuzuje člověk z týmu" : "Posuzuje člověk z týmu"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 10 : 12) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(tint.opacity(0.14))
                    Circle()
                        .trim(from: 0, to: 0.28)
                        .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .rotationEffect(.degrees(spin ? 360 : 0))
                    Image(systemName: "person.badge.clock.fill")
                        .font(.system(size: compact ? 12 : 14, weight: .semibold))
                        .foregroundStyle(tint)
                }
                .frame(width: compact ? 32 : 38, height: compact ? 32 : 38)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: compact ? 13 : 14, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Výsledek uvidíš hned, jak rozhodne.")
                        .font(.system(size: compact ? 11.5 : 12.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer(minLength: 0)
            }
            steps
        }
        .padding(bare ? 0 : (compact ? 10 : 12))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if !bare {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(tint.opacity(0.07))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(tint.opacity(0.22)))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title). Výsledek uvidíš hned, jak rozhodne.")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: 1.1).repeatForever(autoreverses: false)) { spin = true }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
        }
        .task(id: moderation.state) { SafetyCenter.shared.watchReview(ref, moderation) }
    }

    /// Tři kroky přezkumu; hotový, právě probíhající a čekající.
    private var steps: some View {
        HStack(spacing: 6) {
            step("Odesláno", state: .done)
            connector(filled: true)
            step("Kontrola", state: .active)
            connector(filled: false)
            step("Výsledek", state: .waiting)
        }
    }

    private enum StepState { case done, active, waiting }

    private func step(_ label: String, state: StepState) -> some View {
        HStack(spacing: 5) {
            ZStack {
                switch state {
                case .done:
                    Circle().fill(tint)
                    Image(systemName: "checkmark")
                        .font(.system(size: 7, weight: .black))
                        .foregroundStyle(.black)
                case .active:
                    Circle().fill(tint.opacity(0.25)).scaleEffect(pulse ? 1.35 : 0.9)
                    Circle().fill(tint).frame(width: 7, height: 7)
                case .waiting:
                    Circle().strokeBorder(.white.opacity(0.25), lineWidth: 1.5)
                }
            }
            .frame(width: 13, height: 13)
            Text(label)
                .font(.system(size: 11, weight: state == .active ? .bold : .semibold))
                .foregroundStyle(state == .waiting ? .white.opacity(0.4) : (state == .active ? tint : .white.opacity(0.75)))
                .lineLimit(1)
                .fixedSize()
        }
    }

    private func connector(filled: Bool) -> some View {
        Capsule()
            .fill(filled ? tint.opacity(0.7) : .white.opacity(0.14))
            .frame(height: 1.5)
            .frame(minWidth: 8, maxWidth: .infinity)
    }
}

/// Podklad karty vlastního komentáře, který posuzuje tým (modrá obdoba červené karty zamítnutí).
struct SafetyReviewCardBackground: View {
    var radius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        shape
            .fill(LinearGradient(
                colors: [Color(red: 0.07, green: 0.17, blue: 0.27), Color(red: 0.05, green: 0.09, blue: 0.15)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ))
            .overlay(shape.strokeBorder(Theme.sky.opacity(0.4), lineWidth: 1))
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
