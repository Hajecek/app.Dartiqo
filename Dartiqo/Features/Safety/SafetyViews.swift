import SwiftUI
import SafariServices

// MARK: - Proužek kontroly

/// „Probíhá bezpečnostní kontrola“ nahoře: pulzující štít a věta, podle čeho se kontroluje.
struct SafetyCheckBanner: View {
    var check: SafetyCenter.Check
    var count: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Theme.brand.opacity(0.18))
                Image(systemName: check.stillChecking ? "clock.badge.checkmark.fill" : "checkmark.shield.fill")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion && !check.stillChecking)
                    .contentTransition(.symbolEffect(.replace))
            }
            .frame(width: 38, height: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(check.stillChecking ? SafetyText.checkStillTitle : SafetyText.checkTitle)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Text(check.stillChecking ? SafetyText.checkStillBody : SafetyText.checkBody)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if count > 1 {
                Text("\(count)")
                    .font(.caption.weight(.heavy).monospacedDigit())
                    .foregroundStyle(Theme.onAccent)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Theme.brand, in: Capsule())
                    .accessibilityHidden(true)
            }
            if check.stillChecking {
                Button {
                    SafetyCenter.shared.dismissCheck(check.ref)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 30, height: 30)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(SafetyText.hideBanner)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            if !check.stillChecking { SafetyProgressSweep().padding(.horizontal, 18) }
        }
        .background(Color(white: 0.09).opacity(0.92), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }
}

/// Tenký pruh, který pomalu běží zleva doprava (s omezeným pohybem stojí).
private struct SafetyProgressSweep: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = false

    var body: some View {
        GeometryReader { geo in
            Capsule()
                .fill(LinearGradient(colors: [.clear, Theme.brand.opacity(0.9), .clear], startPoint: .leading, endPoint: .trailing))
                .frame(width: geo.size.width * 0.35, height: 2)
                .offset(x: reduceMotion ? geo.size.width * 0.325 : (phase ? geo.size.width : -geo.size.width * 0.35))
                .animation(reduceMotion ? nil : .easeInOut(duration: 1.6).repeatForever(autoreverses: false), value: phase)
        }
        .frame(height: 2)
        .clipped()
        .onAppear { phase = true }
        .accessibilityHidden(true)
    }
}

// MARK: - Potvrzení dole

struct SafetyToastView: View {
    var toast: SafetyCenter.Toast

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: toast.icon)
                .foregroundStyle(Theme.brand)
            Text(toast.text)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
            if let action = toast.actionTitle {
                Button(action) { SafetyCenter.shared.runToastAction() }
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(Theme.brand)
                    .padding(.leading, 4)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(Color(white: 0.1).opacity(0.94), in: Capsule())
        .glassEffect(.regular, in: Capsule())
        .shadow(color: .black.opacity(0.35), radius: 12, y: 4)
        .padding(.horizontal, 24)
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: toast.actionTitle ?? SafetyText.ok) {
            if toast.actionTitle != nil { SafetyCenter.shared.runToastAction() } else { SafetyCenter.shared.hideToast() }
        }
        .onAppear { AccessibilityNotification.Announcement(toast.text).post() }
    }
}

// MARK: - Štítek stavu

/// Malý štítek u vlastního neschváleného obsahu. Klepnutí vysvětlí stav.
struct SafetyStatusChip: View {
    var kind: SafetyChipKind
    var compact = false

    var body: some View {
        Label {
            if !compact { Text(SafetyText.chip(kind)) }
        } icon: {
            Image(systemName: Self.icon(kind))
        }
        .labelStyle(.titleAndIcon)
        .font(.caption2.weight(.bold))
        .foregroundStyle(Self.tint(kind))
        .padding(.horizontal, compact ? 6 : 8)
        .padding(.vertical, 4)
        .background(Self.tint(kind).opacity(0.16), in: Capsule())
        .overlay(Capsule().strokeBorder(Self.tint(kind).opacity(0.35)))
        .lineLimit(1)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SafetyText.chip(kind))
    }

    static func icon(_ kind: SafetyChipKind) -> String {
        switch kind {
        case .pending: "checkmark.shield"
        case .review: "person.badge.shield.checkmark"
        case .rejected: "xmark.shield"
        }
    }

    static func tint(_ kind: SafetyChipKind) -> Color {
        switch kind {
        case .pending: Theme.brand
        case .review: Theme.sky
        case .rejected: Theme.negative
        }
    }
}

/// Štítek, který otevře vysvětlení (pro karty a řádky vlastního obsahu).
struct SafetyStatusButton: View {
    var ref: SafetyContentRef
    var moderation: SafetyModeration
    var compact = false

    var body: some View {
        if let kind = moderation.chip {
            Button {
                SafetyCenter.shared.explain(ref, moderation)
            } label: {
                SafetyStatusChip(kind: kind, compact: compact)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(SafetyText.chip(kind))
            .accessibilityHint(SafetyText.notPublic)
            // Posuzuje tým: appka hlídá výsledek a ukáže ho hned (i po novém spuštění).
            .task(id: moderation.state) { SafetyCenter.shared.watchReview(ref, moderation) }
        }
    }
}

// MARK: - List s výsledkem

/// List po kontrole: neschváleno, posuzuje se, nebo omezení účtu.
struct SafetySheetView: View {
    var sheet: SafetyCenter.Sheet

    @Environment(\.dismiss) private var dismiss
    @State private var appealing = false
    @State private var safari: SafetyWebPage?
    @State private var standing = false
    /// Výška obsahu: list se otevře přesně tak vysoký, aby byla vidět všechna tlačítka.
    @State private var contentHeight: CGFloat = 0
    @State private var detent: PresentationDetent = .medium

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    content
                }
                .padding(.horizontal, 22)
                .padding(.top, 26)
                .padding(.bottom, 24)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                    // První průchod měří text bez šířky (výška přes celou obrazovku): ten se přeskočí.
                    guard height > 0, height < 1000 else { return }
                    contentHeight = height
                    // Dokud hráč list sám nevytáhl nahoru, drží výšku podle obsahu.
                    Task { @MainActor in if detent != .large { detent = .height(height + 12) } }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Color(white: 0.07).ignoresSafeArea())
            .navigationDestination(isPresented: $appealing) {
                if case .decision(let ref, let moderation) = sheet {
                    SafetyAppealForm { statement in
                        _ = try await SafetyCenter.shared.appeal(moderation, ref: ref, statement: statement)
                    }
                }
            }
            .navigationDestination(isPresented: $standing) { SafetyStandingView() }
            .toolbar(.hidden, for: .navigationBar)
        }
        .presentationDetents(detents, selection: $detent)
        // Přezkum a stav účtu jsou formuláře: potřebují celou výšku.
        .onChange(of: appealing || standing) { _, open in if open { detent = .large } }
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
        .sheet(item: $safari) { page in
            SafariView(url: page.url).ignoresSafeArea()
        }
        .task { await SafetyCenter.shared.loadGuidelines() }
        .sensoryFeedback(.warning, trigger: isNegative) { _, now in now }
    }

    private var detents: Set<PresentationDetent> {
        guard contentHeight > 0 else { return [.medium, .large, detent] }
        return [.height(contentHeight + 12), .large, detent]
    }

    private var isNegative: Bool {
        switch sheet {
        case .decision(_, let moderation): moderation.state.isRejected && !moderation.support
        case .failure: true
        }
    }

    @ViewBuilder
    private var content: some View {
        switch sheet {
        case .decision(let ref, let moderation):
            decision(ref: ref, moderation: moderation)
        case .failure(let failure):
            failureContent(failure)
        }
    }

    // MARK: Rozhodnutí

    @ViewBuilder
    private func decision(ref: SafetyContentRef?, moderation: SafetyModeration) -> some View {
        if moderation.state.isRejected && !moderation.support {
            RejectionScreen(
                ref: ref,
                moderation: moderation,
                canEdit: moderation.canEdit && SafetyCenter.shared.canEdit(ref),
                guidelines: SafetyCenter.shared.guidelines?.guidelinesURL,
                onEdit: { if ref == nil { dismiss() } else { SafetyCenter.shared.edit(ref) } },
                onAppeal: { appealing = true },
                onGuidelines: { url in safari = SafetyWebPage(url: url) },
                onClose: { dismiss() }
            )
        } else {
            standardDecision(ref: ref, moderation: moderation)
        }
    }

    @ViewBuilder
    private func standardDecision(ref: SafetyContentRef?, moderation: SafetyModeration) -> some View {
        if moderation.support {
            hero(icon: "heart.fill", tint: Theme.sky, title: SafetyText.supportTitle, body: SafetyText.supportBody)
            Text(SafetyText.supportResources)
                .font(.callout)
                .foregroundStyle(.white.opacity(0.85))
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.sky.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .fixedSize(horizontal: false, vertical: true)
        } else if moderation.state.isRejected {
            hero(icon: "xmark.shield.fill", tint: Theme.negative, title: SafetyText.rejectedTitle, body: SafetyText.rejectedBody)
        } else if moderation.state.isInReview {
            hero(icon: "person.badge.shield.checkmark.fill", tint: Theme.sky, title: SafetyText.reviewTitle, body: SafetyText.reviewBody)
            note(SafetyText.reviewHint)
        } else {
            hero(icon: "checkmark.shield.fill", tint: Theme.brand, title: SafetyText.checkTitle, body: SafetyText.checkBody)
            note(SafetyText.notPublic)
        }
        if let appeal = moderation.appeal {
            Label(SafetyText.appeal(appeal), systemImage: appeal == .pending ? "hourglass" : appeal == .overturned ? "checkmark.seal.fill" : "seal.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(appeal == .overturned ? Theme.positive : .white.opacity(0.8))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.white.opacity(0.07), in: Capsule())
        }
        let rejected = moderation.state.isRejected && !moderation.support
        let canEdit = moderation.canEdit && SafetyCenter.shared.canEdit(ref)
        VStack(spacing: 10) {
            if canEdit {
                primaryButton(SafetyText.actionEdit, icon: "pencil") {
                    if ref == nil { dismiss() } else { SafetyCenter.shared.edit(ref) }
                }
            } else if rejected {
                primaryButton(SafetyText.understood, icon: nil) { dismiss() }
            }
            if moderation.canAppeal, moderation.appeal == nil, moderation.jobId != nil {
                secondaryButton(SafetyText.actionAppeal, icon: "person.fill.questionmark") { appealing = true }
            }
            if rejected {
                if canEdit { secondaryButton(SafetyText.actionDismiss, icon: nil) { dismiss() } }
                guidelinesLink
            } else {
                guidelinesButton
                secondaryButton(SafetyText.actionDismiss, icon: nil) { dismiss() }
            }
        }
        .padding(.top, 6)
    }

    // MARK: Omezení a rychlost

    @ViewBuilder
    private func failureContent(_ failure: SafetyFailure) -> some View {
        switch failure {
        case .restricted:
            hero(icon: "hand.raised.fill", tint: Theme.warning, title: SafetyText.restrictedTitle, body: failure.message)
            VStack(spacing: 10) {
                primaryButton(SafetyText.actionStanding, icon: "shield.lefthalf.filled") { standing = true }
                guidelinesButton
                secondaryButton(SafetyText.ok, icon: nil) { dismiss() }
            }
            .padding(.top, 6)
        case .rateLimited:
            hero(icon: "timer", tint: Theme.warning, title: SafetyText.rateTitle, body: failure.message)
            primaryButton(SafetyText.ok, icon: nil) { dismiss() }
                .padding(.top, 6)
        case .moderation(let moderation):
            decision(ref: nil, moderation: moderation ?? SafetyModeration(state: .rejected))
        }
    }

    // MARK: Zamítnutí

    static func reasonIcon(_ reason: SafetyReason) -> String {
        switch reason {
        case .offensiveLanguage, .harassment, .hateSpeech: "text.bubble.fill"
        case .sexualContent, .inappropriateImage, .textInImage: "photo.fill"
        case .violence, .selfHarm, .illicit: "exclamationmark.triangle.fill"
        case .spam, .scam, .suspiciousLink: "link"
        case .manualCheck, .communityGuidelines: "book.closed.fill"
        }
    }

    private var guidelinesLink: some View {
        let url = SafetyCenter.shared.guidelines?.guidelinesURL
        return Button { safari = url.map(SafetyWebPage.init) } label: {
            Text(SafetyText.actionGuidelines)
                .font(.subheadline.weight(.semibold))
                .underline()
                .foregroundStyle(.white.opacity(0.75))
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(url == nil)
        .opacity(url == nil ? 0.4 : 1)
    }

    // MARK: Části

    private func hero(icon: String, tint: Color, title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 56, height: 56)
                .background(tint.opacity(0.15), in: Circle())
                .overlay(Circle().strokeBorder(tint.opacity(0.3)))
                .accessibilityHidden(true)
            Text(title)
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Text(body)
                .font(.body)
                .foregroundStyle(.white.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func reasonRow(_ reason: SafetyReason) -> some View {
        Label(SafetyText.reasonLabel(SafetyText.reason(reason)), systemImage: "info.circle.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white.opacity(0.9))
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func note(_ text: String) -> some View {
        Label(text, systemImage: "eye.slash")
            .font(.footnote.weight(.medium))
            .foregroundStyle(.white.opacity(0.6))
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var guidelinesButton: some View {
        let url = SafetyCenter.shared.guidelines?.guidelinesURL
        secondaryButton(SafetyText.actionGuidelines, icon: "book.closed.fill") { safari = url.map(SafetyWebPage.init) }
            .disabled(url == nil)
            .opacity(url == nil ? 0.5 : 1)
    }

    private func primaryButton(_ title: String, icon: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label(title, icon: icon)
                .foregroundStyle(Theme.onAccent)
                .background(Theme.brand, in: Capsule())
        }
        .buttonStyle(SocialTileStyle())
    }

    private func secondaryButton(_ title: String, icon: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label(title, icon: icon)
                .foregroundStyle(.white)
                .background(.white.opacity(0.1), in: Capsule())
        }
        .buttonStyle(SocialTileStyle())
    }

    private func label(_ title: String, icon: String?) -> some View {
        HStack(spacing: 8) {
            if let icon { Image(systemName: icon) }
            Text(title)
        }
        .font(.headline)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 50)
        .contentShape(Capsule())
    }
}

// MARK: - Zamítnutí

/// Obsah neprošel kontrolou: ikona typu obsahu s křížkem, nadpis podle typu, důvod jako štítek,
/// a dvě cesty dál: upravit, nebo požádat člověka z týmu o schválení. Zavírá se křížkem.
private struct RejectionScreen: View {
    var ref: SafetyContentRef?
    var moderation: SafetyModeration
    var canEdit: Bool
    var guidelines: URL?
    var onEdit: () -> Void
    var onAppeal: () -> Void
    var onGuidelines: (URL) -> Void
    var onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    private var reason: SafetyReason { moderation.reason ?? .communityGuidelines }
    private var removed: Bool { moderation.state == .removed }
    private var canAppeal: Bool { moderation.canAppeal && moderation.appeal == nil && moderation.jobId != nil }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 34, height: 34)
                        .background(.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(SafetyText.actionDismiss)
            }
            .padding(.top, -8)

            badge
                .padding(.top, 4)

            Text(SafetyText.verdictTitle(ref?.type, removed: removed))
                .font(.system(size: 26, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 22)
                .accessibilityAddTraits(.isHeader)

            Label(SafetyText.reason(reason), systemImage: SafetySheetView.reasonIcon(reason))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.negative)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Theme.negative.opacity(0.14), in: Capsule())
                .padding(.top, 12)
                .accessibilityLabel(SafetyText.reasonLabel(SafetyText.reason(reason)))

            Text(SafetyText.verdictBody(ref?.type, canEdit: canEdit, canAppeal: canAppeal))
                .font(.system(size: 15))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.62))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 14)
                .padding(.horizontal, 8)

            if let appeal = moderation.appeal {
                Label(SafetyText.appeal(appeal), systemImage: appeal == .pending ? "hourglass" : appeal == .overturned ? "checkmark.seal.fill" : "seal.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(appeal == .overturned ? Theme.positive : .white.opacity(0.85))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(.white.opacity(0.07), in: Capsule())
                    .padding(.top, 16)
            }

            VStack(spacing: 10) {
                if canEdit {
                    action(SafetyText.verdictEdit(ref?.type), icon: "square.and.pencil", primary: true, run: onEdit)
                }
                if canAppeal {
                    action(SafetyText.actionAskApproval, icon: "person.badge.shield.checkmark", primary: !canEdit, run: onAppeal)
                }
                if !canEdit && !canAppeal {
                    action(SafetyText.understood, icon: nil, primary: true, run: onClose)
                }
            }
            .padding(.top, 26)

            if let guidelines {
                Button { onGuidelines(guidelines) } label: {
                    Text(SafetyText.actionGuidelines)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.55))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .onAppear {
            if reduceMotion { shown = true } else { withAnimation(.spring(duration: 0.55, bounce: 0.35)) { shown = true } }
        }
    }

    /// Ikona typu obsahu v zaobleném čtverci, vpravo dole červený odznak s křížkem.
    private var badge: some View {
        ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [Color.white.opacity(0.12), Color.white.opacity(0.04)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.12)))
                .frame(width: 88, height: 88)
                .overlay {
                    Image(systemName: Self.contentIcon(ref?.type))
                        .font(.system(size: 36, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                }
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Theme.negative, in: Circle())
                .overlay(Circle().strokeBorder(Color(white: 0.07), lineWidth: 4))
                .offset(x: 10, y: 10)
                .scaleEffect(shown ? 1 : 0.2)
                .opacity(shown ? 1 : 0)
        }
        .frame(width: 98, height: 98)
        .accessibilityHidden(true)
    }

    private func action(_ title: String, icon: String?, primary: Bool, run: @escaping () -> Void) -> some View {
        Button(action: run) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(primary ? Theme.onAccent : .white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(primary ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(Color.white.opacity(0.1)), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(SocialTileStyle())
    }

    static func contentIcon(_ type: SafetyContentType?) -> String {
        switch type {
        case .comment: "bubble.left.fill"
        case .post: "text.rectangle.fill"
        case .story: "circle.dashed"
        case .bio: "text.quote"
        case .profileName: "person.text.rectangle.fill"
        case .avatar: "person.crop.circle.fill"
        case nil: "doc.text.fill"
        }
    }
}

// MARK: - Žádost o přezkum

/// Vysvětlení k přezkumu (5–1000 znaků). Po odeslání ukáže „Žádost odeslána“.
struct SafetyAppealForm: View {
    var onSubmit: (String) async throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var statement = ""
    @State private var sending = false
    @State private var failure: String?
    @State private var sent = false
    @FocusState private var focused: Bool

    private var length: Int { statement.trimmingCharacters(in: .whitespacesAndNewlines).count }
    private var valid: Bool { SafetyCenter.appealLength.contains(length) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if sent {
                    VStack(alignment: .leading, spacing: 12) {
                        Image(systemName: "paperplane.circle.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(Theme.brand)
                            .symbolEffect(.bounce, value: sent)
                            .accessibilityHidden(true)
                        Text(SafetyText.appealSentTitle)
                            .font(.title2.weight(.bold))
                            .accessibilityAddTraits(.isHeader)
                        Text(SafetyText.appealSentBody)
                            .foregroundStyle(.white.opacity(0.7))
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            dismiss()
                        } label: {
                            Text(SafetyText.done)
                                .font(.headline)
                                .foregroundStyle(Theme.onAccent)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 50)
                                .background(Theme.brand, in: Capsule())
                        }
                        .buttonStyle(SocialTileStyle())
                        .padding(.top, 8)
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                } else {
                    Text(SafetyText.appealPrompt)
                        .font(.callout)
                        .foregroundStyle(.white.opacity(0.7))
                        .fixedSize(horizontal: false, vertical: true)
                    TextField(SafetyText.appealPlaceholder, text: $statement, axis: .vertical)
                        .lineLimit(5...12)
                        .focused($focused)
                        .padding(14)
                        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .onChange(of: statement) { _, value in
                            if value.count > SafetyCenter.appealLength.upperBound { statement = String(value.prefix(SafetyCenter.appealLength.upperBound)) }
                        }
                    HStack {
                        if let failure {
                            Text(failure).foregroundStyle(Theme.negative)
                        } else if length > 0 && length < SafetyCenter.appealLength.lowerBound {
                            Text(SafetyText.appealTooShort).foregroundStyle(Theme.warning)
                        }
                        Spacer()
                        Text("\(length)/\(SafetyCenter.appealLength.upperBound)")
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    .font(.caption.weight(.semibold))
                    Button {
                        Task { await submit() }
                    } label: {
                        HStack(spacing: 8) {
                            if sending { ProgressView().tint(Theme.onAccent) }
                            Text(SafetyText.appealSend)
                        }
                        .font(.headline)
                        .foregroundStyle(Theme.onAccent)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 50)
                        .background(Theme.brand.opacity(valid ? 1 : 0.35), in: Capsule())
                    }
                    .buttonStyle(SocialTileStyle())
                    .disabled(!valid || sending)
                }
            }
            .padding(22)
        }
        .background(Color(white: 0.07).ignoresSafeArea())
        .navigationTitle(SafetyText.appealTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .preferredColorScheme(.dark)
        .animation(.snappy, value: sent)
        .sensoryFeedback(.success, trigger: sent) { _, now in now }
        .onAppear { focused = true }
    }

    private func submit() async {
        guard valid else { return }
        sending = true
        failure = nil
        defer { sending = false }
        do {
            try await onSubmit(statement)
            focused = false
            sent = true
        } catch {
            failure = error.localizedDescription
        }
    }
}

// MARK: - Safari

/// Webová stránka (Zásady komunity, podmínky) v appce.
struct SafariView: UIViewControllerRepresentable {
    var url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.dismissButtonStyle = .close
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}

/// Stránka k otevření v `SafariView` (položka pro `.sheet(item:)`).
struct SafetyWebPage: Identifiable, Hashable {
    var url: URL
    var id: URL { url }
}
