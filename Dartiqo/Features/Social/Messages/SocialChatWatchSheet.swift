import SwiftUI

/// Watch Together: výběr zápasu ke sdílení. Zdroje dodává server; nenapojený zdroj (profesionální zápasy)
/// jen řekne, že data nejsou, a nic si nevymýšlí.
struct SocialChatWatchSheet: View {
    var onPick: (SocialWatchMatch) -> Void
    var onClose: () -> Void

    @State private var sources: [SocialWatchSource] = []
    @State private var loaded = false
    @State private var error: String?

    var body: some View {
        SocialComposerPickerSheet(title: "Sledujme spolu", onClose: onClose) {
            Text("Sdílej zápas do chatu: všichni uvidí skóre a můžou tipnout vítěze.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
            if !loaded {
                ProgressView().tint(.white).frame(maxWidth: .infinity).padding(.top, 30)
            } else if let error, sources.isEmpty {
                notice("wifi.exclamationmark", error)
            } else {
                ForEach(sources) { source in
                    section(source)
                }
            }
        }
        .task { await load() }
    }

    @ViewBuilder
    private func section(_ source: SocialWatchSource) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(source.label.uppercased())
                .font(.caption.weight(.heavy))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.5))
                .padding(.top, 8)
            if !source.available {
                notice("antenna.radiowaves.left.and.right.slash", source.message ?? "Zdroj zatím není napojený.")
            } else if source.matches.isEmpty {
                notice("figure.dart", "Teď neběží žádný tvůj zápas. Rozehraj online zápas nebo zapni živý přenos a vrať se sem.")
            } else {
                ForEach(source.matches) { match in
                    Button { onPick(match) } label: { row(match) }
                        .buttonStyle(SocialTileStyle())
                }
            }
        }
    }

    private func row(_ match: SocialWatchMatch) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: -8) {
                SocialAvatar(author: match.home.author, size: 34)
                SocialAvatar(author: match.away.author, size: 34)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(match.home.name) vs \(match.away.name)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("\(match.tournament) · \(match.title)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Text(SocialChatWatchCard.statusText(match.status))
                .font(.caption2.weight(.bold))
                .foregroundStyle(match.status == "live" ? .red : .white.opacity(0.6))
        }
        .padding(12)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Sdílí zápas do chatu.")
    }

    private func notice(_ icon: String, _ text: String) -> some View {
        Label(text, systemImage: icon)
            .font(.footnote.weight(.medium))
            .foregroundStyle(.white.opacity(0.6))
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func load() async {
        defer { loaded = true }
        guard let api = SocialAPI() else { return }
        do {
            sources = try await api.watchSources()
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}
