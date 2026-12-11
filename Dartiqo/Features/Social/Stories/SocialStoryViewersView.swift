import SwiftUI

/// Sheet s diváky vlastní Story: avatar, jméno, relativní čas a případná reakce.
/// Klepnutí na diváka vrátí odkaz na jeho profil; zavření přehrávače řeší volající.
struct SocialStoryViewersView: View {
    let storyID: String
    var onOpen: (SocialLink) -> Void

    private enum Phase: Equatable {
        case loading
        case loaded([SocialStoryViewer])
        case failed
    }

    @State private var phase: Phase = .loading

    init(storyID: String, onOpen: @escaping (SocialLink) -> Void = { _ in }) {
        self.storyID = storyID
        self.onOpen = onOpen
    }

    var body: some View {
        NavigationStack {
            Group {
                switch phase {
                case .loading:
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .failed:
                    VStack(spacing: 12) {
                        Text("Diváky se nepodařilo načíst.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button("Zkusit znovu") { Task { await load() } }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.accentFill)
                            .foregroundStyle(Theme.onAccent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .loaded(let viewers) where viewers.isEmpty:
                    Text("Zatím to nikdo neviděl.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .loaded(let viewers):
                    List(viewers) { viewer in
                        Button {
                            onOpen(.user(viewer.author.publicId))
                        } label: {
                            row(viewer)
                        }
                        .buttonStyle(.plain)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Diváci")
            .navigationBarTitleDisplayMode(.inline)
        }
        .task { await load() }
    }

    private func row(_ viewer: SocialStoryViewer) -> some View {
        HStack(spacing: 12) {
            SocialAvatar(author: viewer.author, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(viewer.author.displayName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(SocialDate.relative(SocialDate.parse(viewer.viewedAt)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if let reaction = viewer.reaction {
                Text(reaction)
                    .font(.title2)
                    .accessibilityLabel("Reakce \(reaction)")
            }
        }
        .contentShape(Rectangle())
    }

    private func load() async {
        phase = .loading
        guard let api = SocialAPI() else {
            phase = .failed
            return
        }
        do {
            phase = .loaded(try await api.storyViewers(storyID))
        } catch {
            phase = .failed
        }
    }
}
