import SwiftUI

/// Výběry obsahu nálepek v `StoryStickerTray`: @hráč, #hashtag a zápas.

// MARK: - @hráč

/// Hledání hráče pro zmínku: 250 ms po posledním znaku přes `/users/search`, bez přihlášeného hráče.
struct StoryMentionPicker: View {
    let onPick: (SocialAuthor) -> Void

    @State private var query = ""
    @State private var users: [SocialAuthor] = []
    @State private var searching = false
    @State private var failed = false
    @FocusState private var focused: Bool

    private var trimmed: String { query.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        List {
            if trimmed.isEmpty {
                hint("Napiš jméno hráče.")
            } else if failed {
                hint("Hledání se nepovedlo. Zkus to znovu.")
            } else if users.isEmpty, !searching {
                hint("Nic jsme nenašli.")
            }
            ForEach(users, id: \.publicId) { user in
                Button { onPick(user) } label: { row(user) }
                    .listRowBackground(Color.white.opacity(0.05))
            }
        }
        .scrollContentBackground(.hidden)
        .overlay {
            if searching && users.isEmpty { ProgressView().tint(.white) }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hledat hráče")
        .searchFocused($focused)
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .navigationTitle("Hráč")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: trimmed) { await search() }
        .onAppear { focused = true }
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .foregroundStyle(.white.opacity(0.6))
            .listRowBackground(Color.clear)
    }

    private func row(_ user: SocialAuthor) -> some View {
        HStack(spacing: 10) {
            SocialAvatar(author: user, size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text(user.displayName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("@\(user.username)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    /// Server zmínku sebe sama odmítne; účet bez `publicId` se pozná podle jména.
    private static func isMe(_ user: SocialAuthor) -> Bool {
        guard let me = DartiqoAccount.shared.user else { return false }
        if let id = me.publicId, !id.isEmpty { return user.publicId == id }
        return user.username == me.username
    }

    /// Nový dotaz předchozí zruší; staré řádky se hned schovají.
    private func search() async {
        users = []
        failed = false
        let text = trimmed
        guard !text.isEmpty else {
            searching = false
            return
        }
        searching = true
        do {
            try await Task.sleep(for: .milliseconds(250))
        } catch {
            return
        }
        defer { if !Task.isCancelled { searching = false } }
        guard let api = SocialAPI() else {
            failed = true
            return
        }
        do {
            let found = try await api.searchUsers(text)
            guard !Task.isCancelled else { return }
            users = found.filter { !Self.isMe($0) }
        } catch {
            guard !Task.isCancelled else { return }
            failed = true
        }
    }
}

// MARK: - #hashtag

/// Hashtag bez `#`; „Přidat“ jen pro tag, který server přijme (uloží se malými písmeny).
struct StoryHashtagPicker: View {
    let onPick: (String) -> Void

    @State private var text = ""
    @FocusState private var focused: Bool

    private var tag: String? { SocialStoryHashtag.normalized(text) }
    private var invalid: Bool { !text.isEmpty && tag == nil }

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 6) {
                Text("#")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white.opacity(0.5))
                TextField("hashtag", text: $text)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.done)
                    .focused($focused)
                    .onSubmit(submit)
            }
            .padding(.horizontal, 16)
            .frame(height: 54)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            // Neplatný tag: pravidla se zbarví, aby bylo vidět, proč „Přidat“ nejde.
            Text("Písmena, číslice a podtržítko, nejvýš 40 znaků.")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(invalid ? AnyShapeStyle(Theme.warning) : AnyShapeStyle(.white.opacity(0.5)))
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: submit) {
                Text("Přidat")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(Theme.brand, in: Capsule())
            }
            .disabled(tag == nil)
            .opacity(tag == nil ? 0.4 : 1)
            Spacer()
        }
        .padding(16)
        .navigationTitle("Hashtag")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { focused = true }
    }

    private func submit() {
        guard let tag else { return }
        onPick(tag)
    }
}

// MARK: - Zápas

/// Dohrané zápasy se stejným filtrem a řádkem jako výběr v příspěvku.
struct StoryMatchPicker: View {
    let onPick: (Match) -> Void

    @EnvironmentObject private var store: AppStore

    var body: some View {
        let matches = SocialMatchForm.finishedMatches(store.matches)
        ScrollView {
            if matches.isEmpty {
                SocialComposerEmptyHint(text: "Zatím nemáš dohraný zápas. Po zápase ho tu najdeš.")
                    .padding(16)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(matches) { match in
                        Button {
                            onPick(match)
                        } label: {
                            SocialMatchForm.matchRow(match, selected: false)
                        }
                        .buttonStyle(SocialTileStyle())
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle("Zápas")
        .navigationBarTitleDisplayMode(.inline)
    }
}
