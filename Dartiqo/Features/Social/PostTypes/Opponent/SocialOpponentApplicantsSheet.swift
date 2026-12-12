import SwiftUI

/// Zájemci o hru pro autora nabídky: profil a „Přijmout“ s potvrzením. Po přijetí se list zavře.
struct SocialOpponentApplicantsSheet: View {
    let applicants: [SocialOpponentSearch.Applicant]
    let onClose: () -> Void
    let onProfile: (SocialAuthor) -> Void
    /// Přijme zájemce; vrací, jestli se povedlo. Chybu ukáže feed.
    let onAccept: (SocialAuthor) async -> Bool

    @State private var pending: SocialAuthor?
    @State private var confirming = false
    @State private var accepting = false
    @State private var failure = 0

    var body: some View {
        SocialComposerPickerSheet(title: SocialOpponentCopy.title, onClose: onClose, detents: [.medium, .large]) {
            if applicants.isEmpty {
                SocialComposerEmptyHint(text: SocialOpponentCopy.noApplicants)
            } else {
                VStack(spacing: 2) {
                    ForEach(applicants) { applicant in row(applicant.author) }
                }
                .background(SocialCardBackground())
            }
        }
        .socialConfirm(
            isPresented: $confirming,
            icon: "person.2.fill",
            title: "Přijmout soupeře?",
            message: pending.map(SocialOpponentCopy.acceptMessage) ?? "",
            confirm: SocialOpponentCopy.accept,
            onConfirm: {
                guard let author = pending, !accepting else { return }
                accepting = true
                Task {
                    if await onAccept(author) { onClose() } else { failure += 1 }
                    accepting = false
                }
            }
        )
        .sensoryFeedback(.error, trigger: failure)
    }

    private func row(_ author: SocialAuthor) -> some View {
        HStack(spacing: 10) {
            Button { onProfile(author) } label: {
                HStack(spacing: 10) {
                    SocialAvatar(author: author, size: 36)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(author.displayName)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("@" + author.username)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 6)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Profil \(author.displayName)")
            Button {
                pending = author
                confirming = true
            } label: {
                Text(SocialOpponentCopy.accept)
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 34)
                    .background(Theme.opponent, in: Capsule())
                    .opacity(accepting ? 0.6 : 1)
            }
            .buttonStyle(SocialTileStyle())
            .disabled(accepting)
            .accessibilityLabel("\(SocialOpponentCopy.accept) \(author.displayName)")
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
    }
}

#Preview("Zájemci") {
    let applicants = [
        SocialOpponentSearch.Applicant(author: SocialAuthor(publicId: "u2", username: "jana", first: "Jana", last: "Nováková", photo: nil), status: "offered"),
        SocialOpponentSearch.Applicant(author: SocialAuthor(publicId: "u3", username: "petr", first: "Petr", last: "Svoboda", photo: nil), status: "offered")
    ]
    return Color.clear
        .sheet(isPresented: .constant(true)) {
            SocialOpponentApplicantsSheet(applicants: applicants, onClose: {}, onProfile: { _ in }, onAccept: { _ in true })
        }
        .preferredColorScheme(.dark)
}

#Preview("Zájemci: nikdo") {
    SocialOpponentApplicantsSheet(applicants: [], onClose: {}, onProfile: { _ in }, onAccept: { _ in true })
        .preferredColorScheme(.dark)
}

/// Online obrazovka otevřená ze Social (domluvená hra z „Hledám soupeře“) přes celou obrazovku.
private struct SocialOnlineCover: ViewModifier {
    let feed: SocialFeedModel
    @EnvironmentObject private var store: AppStore

    func body(content: Content) -> some View {
        content.fullScreenCover(item: Binding(get: { feed.onlineStart }, set: { feed.onlineStart = $0 }), onDismiss: {
            Task { await feed.refreshAfterOnline() }
        }) { start in
            OnlineHomeView(start: start)
                .environmentObject(store)
        }
    }
}

extension View {
    func socialOnlineCover(_ feed: SocialFeedModel) -> some View { modifier(SocialOnlineCover(feed: feed)) }
}
