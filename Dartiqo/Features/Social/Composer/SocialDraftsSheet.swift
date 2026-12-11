import SwiftUI

/// Seznam uložených konceptů, nejnovější první (otevírá ho Koncepty v composeru). Klepnutí otevře koncept v composeru,
/// potažením doleva se smaže.
struct SocialDraftsSheet: View {
    var onOpen: (SocialSavedDraft) -> Void

    @ObservedObject private var store = SocialDraftStore.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if store.drafts.isEmpty {
                    ContentUnavailableView("Žádné koncepty", systemImage: "doc.text", description: Text("Rozepsaný příspěvek si při zavření můžeš uložit."))
                        .foregroundStyle(.white)
                } else {
                    List {
                        ForEach(store.drafts) { draft in
                            Button { onOpen(draft) } label: { row(draft) }
                                .listRowBackground(Color.white.opacity(0.05))
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button("Smazat", systemImage: "trash", role: .destructive) {
                                        store.delete(draft.id)
                                    }
                                    .tint(.red)
                                }
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Koncepty")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                }
            }
            .background(Color(white: 0.07))
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(white: 0.07))
        .preferredColorScheme(.dark)
        .sensoryFeedback(.success, trigger: store.drafts.count) { old, new in new < old }
    }

    private func row(_ draft: SocialSavedDraft) -> some View {
        let info = SocialPostTypes.info(draft.kind) ?? SocialPostTypes.info(.post)
        let tint = info?.tint ?? Theme.brand
        let line = draft.body
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty }
        return HStack(spacing: 12) {
            Image(systemName: info?.icon ?? "square.and.pencil")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 38, height: 38)
                .background(tint.opacity(0.16), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(line ?? "Bez textu")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(line == nil ? .white.opacity(0.5) : .white)
                    .lineLimit(1)
                Text(SocialDate.relative(draft.updatedAt))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Otevře koncept")
    }
}
