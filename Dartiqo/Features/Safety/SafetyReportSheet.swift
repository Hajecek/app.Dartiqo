import SwiftUI

/// Nahlášení příspěvku, komentáře, Story nebo profilu: 9 důvodů, nepovinná poznámka
/// a potvrzení „Děkujeme, prověříme to“.
struct SafetyReportSheet: View {
    var target: SafetyReportTarget

    @Environment(\.dismiss) private var dismiss
    @State private var reason: SafetyReportReason?
    @State private var note = ""
    @State private var sending = false
    @State private var failure: String?
    @State private var done = false

    private static let noteLimit = 500

    var body: some View {
        NavigationStack {
            ScrollView {
                if done {
                    confirmation
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                } else {
                    form
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(white: 0.07).ignoresSafeArea())
            .navigationTitle(SafetyText.reportTitle(target))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !done {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(SafetyText.cancel) { dismiss() }
                    }
                }
            }
            .animation(.snappy, value: done)
            .animation(.snappy, value: reason)
        }
        .presentationDetents(done ? [.medium] : [.large])
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
        .sensoryFeedback(.success, trigger: done) { _, now in now }
        .sensoryFeedback(.selection, trigger: reason)
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(SafetyText.reportQuestion)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(SafetyReportReason.allCases) { option in
                    Button {
                        reason = option
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: Self.icon(option))
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(reason == option ? Theme.onAccent : Theme.brand)
                                .frame(width: 32, height: 32)
                                .background(reason == option ? Theme.brand : Theme.brand.opacity(0.14), in: Circle())
                            Text(SafetyText.report(option))
                                .font(.body.weight(.medium))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 8)
                            Image(systemName: reason == option ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 20))
                                .foregroundStyle(reason == option ? Theme.brand : .white.opacity(0.25))
                                .contentTransition(.symbolEffect(.replace))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(reason == option ? .isSelected : [])
                    if option != SafetyReportReason.allCases.last {
                        Divider().overlay(.white.opacity(0.06)).padding(.leading, 58)
                    }
                }
            }
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.07)))

            VStack(alignment: .leading, spacing: 8) {
                Text(SafetyText.reportNote)
                    .font(.footnote.weight(.heavy))
                    .textCase(.uppercase)
                    .foregroundStyle(.white.opacity(0.5))
                TextField(SafetyText.reportNotePlaceholder, text: $note, axis: .vertical)
                    .lineLimit(2...5)
                    .padding(14)
                    .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .onChange(of: note) { _, value in
                        if value.count > Self.noteLimit { note = String(value.prefix(Self.noteLimit)) }
                    }
            }

            Label(SafetyText.reportAnonymous, systemImage: "lock.fill")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.5))

            if let failure {
                Label(failure, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.warning)
            }

            Button {
                Task { await send() }
            } label: {
                HStack(spacing: 8) {
                    if sending { ProgressView().tint(Theme.onAccent) }
                    Text(SafetyText.reportSend)
                }
                .font(.headline)
                .foregroundStyle(Theme.onAccent)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 50)
                .background(Theme.brand.opacity(reason == nil ? 0.35 : 1), in: Capsule())
            }
            .buttonStyle(SocialTileStyle())
            .disabled(reason == nil || sending)
        }
        .padding(20)
    }

    private var confirmation: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Theme.onAccent)
                .frame(width: 72, height: 72)
                .background(Theme.brand, in: Circle())
                .symbolEffect(.bounce, value: done)
                .accessibilityHidden(true)
            Text(SafetyText.reportDoneTitle)
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text(SafetyText.reportDoneBody)
                .font(.callout)
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                dismiss()
            } label: {
                Text(SafetyText.done)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 50)
                    .background(.white.opacity(0.1), in: Capsule())
            }
            .buttonStyle(SocialTileStyle())
            .padding(.top, 6)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
    }

    private func send() async {
        guard let reason else { return }
        guard let api = SocialAPI() else {
            failure = SafetyText.signIn
            return
        }
        sending = true
        failure = nil
        defer { sending = false }
        do {
            try await api.report(target, reason: reason, note: note)
            done = true
        } catch {
            failure = error.localizedDescription
        }
    }

    nonisolated static func icon(_ reason: SafetyReportReason) -> String {
        switch reason {
        case .spam: "megaphone.fill"
        case .offensiveLanguage: "text.badge.xmark"
        case .harassment: "person.fill.xmark"
        case .hateSpeech: "exclamationmark.bubble.fill"
        case .nudity: "eye.slash.fill"
        case .violence: "bolt.trianglebadge.exclamationmark.fill"
        case .impersonation: "person.2.badge.key.fill"
        case .scam: "creditcard.trianglebadge.exclamationmark"
        case .other: "ellipsis.circle.fill"
        }
    }
}

extension View {
    /// Potvrzení zablokování / odblokování hráče s vysvětlením, co to udělá.
    func safetyBlockConfirm(author: Binding<SocialAuthor?>, unblock: Bool = false, onConfirm: @escaping (SocialAuthor) -> Void) -> some View {
        let username = author.wrappedValue?.username ?? ""
        let target = author.wrappedValue
        return socialConfirm(
            isPresented: Binding(get: { author.wrappedValue != nil }, set: { if !$0 { author.wrappedValue = nil } }),
            icon: unblock ? "hand.raised.slash.fill" : "hand.raised.fill",
            title: unblock ? SafetyText.unblockTitle(username) : SafetyText.blockTitle(username),
            message: unblock ? SafetyText.unblockMessage : SafetyText.blockMessage,
            confirm: unblock ? SafetyText.unblock : SafetyText.block,
            cancel: SafetyText.cancel,
            onConfirm: { if let target { onConfirm(target) } }
        )
    }
}
