import SwiftUI

/// Vlákna komentářů pod příspěvkem: hlavní komentáře, pod nimi odpovědi,
/// lajky komentářů a pole pro nový komentář nebo odpověď dole.
struct SocialCommentsView: View {
    var post: SocialPost
    /// Nový počet komentářů, ať ho feed ukáže hned.
    var onCount: (Int) -> Void
    /// V detailu příspěvku: bez vlastní navigace, nad komentáři je příspěvek.
    var header: AnyView? = nil
    /// Otevřít rovnou s klávesnicí (klepnutí na ikonu komentářů ve feedu).
    var autoFocus = false
    /// Každá změna přesune kurzor do pole (ikona komentářů v kartě detailu).
    var focusRequest = 0
    var embedded: Bool { header != nil }

    @Environment(\.dismiss) private var dismiss
    @State private var comments: [SocialComment] = []
    @State private var loading = true
    @State private var draft = ""
    @State private var sending = false
    @State private var failure: String?
    @State private var reporting: SocialComment?
    @State private var blocking: SocialAuthor?
    /// Komentář, na který se odpovídá (hlavní nebo odpověď).
    @State private var replyingTo: SocialComment?
    /// Vlastní komentář, který se právě upravuje (text je v poli dole).
    @State private var editing: SocialComment?
    /// Vlákna, kde jsou rozbalené všechny odpovědi.
    @State private var expanded: Set<String> = []
    @State private var scrollTarget: String?
    @State private var likeTick = 0
    @FocusState private var focused: Bool

    /// Kolik odpovědí je vidět, než se vlákno rozbalí.
    private static let collapsedReplies = 1

    var body: some View {
        if embedded {
            thread
        } else {
            NavigationStack {
                thread
                    .navigationTitle("Komentáře")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Zavřít", systemImage: "xmark") { dismiss() }
                        }
                    }
                    .background(Color.black.ignoresSafeArea())
            }
            .preferredColorScheme(.dark)
            // Kontrola komentáře a případné zamítnutí se ukážou přímo v listu komentářů.
            .safetyHost()
        }
    }

    // MARK: Vlákna

    private struct Thread: Identifiable {
        var root: SocialComment
        var replies: [SocialComment]
        var id: String { root.id }
    }

    /// Hlavní komentáře v pořadí, pod každým jeho odpovědi. Odpověď bez rodiče se neukáže.
    private var threads: [Thread] {
        let replies = Dictionary(grouping: comments.filter { $0.parentId != nil }, by: { $0.parentId ?? "" })
        return comments.filter { $0.parentId == nil }.map { Thread(root: $0, replies: replies[$0.id] ?? []) }
    }

    private var visibleCount: Int {
        threads.reduce(0) { $0 + ($1.root.hidden ? 0 : 1) + $1.replies.filter { !$0.hidden }.count }
    }

    private var thread: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if let header {
                        header
                        HStack(spacing: 6) {
                            Image(systemName: "bubble.left.and.bubble.right.fill")
                                .foregroundStyle(Theme.brand)
                            Text("Komentáře")
                            if !comments.isEmpty {
                                Text("\(visibleCount)")
                                    .foregroundStyle(.white.opacity(0.45))
                                    .monospacedDigit()
                                    .contentTransition(.numericText())
                            }
                        }
                        .font(.system(size: 15, weight: .heavy))
                        .padding(.top, 6)
                    }
                    if loading && comments.isEmpty {
                        ProgressView().tint(.white).frame(maxWidth: .infinity).padding(.top, 40)
                    } else if comments.isEmpty {
                        ContentUnavailableView("Zatím bez komentářů", systemImage: "bubble.left.and.bubble.right", description: Text("Napiš první."))
                            .padding(.top, embedded ? 0 : 30)
                    }
                    ForEach(threads) { thread in
                        threadCard(thread)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .padding(embedded ? 16 : 20)
                .animation(.snappy, value: comments.map(\.id))
                .animation(.snappy, value: expanded)
            }
            .scrollIndicators(.hidden)
            .onChange(of: scrollTarget) { _, id in
                guard let id else { return }
                withAnimation { proxy.scrollTo(id, anchor: .center) }
                scrollTarget = nil
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            if post.canComment == false {
                Label((post.commentPolicy ?? .off).blockedHint, systemImage: "bubble.left.and.exclamationmark.bubble.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .glassEffect(.regular, in: Capsule())
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
            } else {
                composer
            }
        }
        .sheet(item: $reporting) { comment in
            SafetyReportSheet(target: .comment(postID: post.id, commentID: comment.id))
        }
        .safetyBlockConfirm(author: $blocking) { author in
            Task {
                guard await SafetyCenter.shared.setBlocked(author, true) else { return }
                withAnimation(.snappy) { comments.removeAll { $0.author.publicId == author.publicId } }
                onCount(visibleCount)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: likeTick)
        .onChange(of: focusRequest) { startComment() }
        .task {
            if autoFocus && post.canComment != false {
                // Až dojede přechod do detailu, ať klávesnice nepřeskakuje.
                try? await Task.sleep(for: .milliseconds(450))
                focused = true
            }
        }
        .task { await load() }
        // „Upravit“ v listu se zamítnutím otevře úpravu přímo tady v poli pro komentář.
        .safetyEditor(.comment) { ref in
            if let comment = comments.first(where: { $0.id == ref.id }) { startEdit(comment) }
        }
    }

    /// Hlavní komentář a pod ním odsazené odpovědi. Delší vlákno je sbalené.
    private func threadCard(_ thread: Thread) -> some View {
        let open = expanded.contains(thread.id) || thread.replies.count <= Self.collapsedReplies + 1
        let shown = open ? thread.replies : Array(thread.replies.prefix(Self.collapsedReplies))
        let more = thread.replies.count - shown.count
        return VStack(alignment: .leading, spacing: 12) {
            row(thread.root, reply: false)
            if !thread.replies.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(shown) { reply in
                        row(reply, reply: true)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    if more > 0 {
                        repliesToggle(more == 1 ? "Zobrazit další odpověď" : "Zobrazit další odpovědi (\(more))") {
                            expanded.insert(thread.id)
                        }
                    } else if expanded.contains(thread.id), thread.replies.count > Self.collapsedReplies + 1 {
                        repliesToggle("Skrýt odpovědi") { expanded.remove(thread.id) }
                    }
                }
                .padding(.leading, 44)
            }
        }
        .padding(12)
        .background(SocialCardBackground())
    }

    private func repliesToggle(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Capsule().fill(.white.opacity(0.25)).frame(width: 22, height: 1.5)
                Text(title)
            }
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white.opacity(0.55))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func row(_ comment: SocialComment, reply: Bool) -> some View {
        if comment.mine, let moderation = moderation(of: comment), moderation.state.isRejected {
            rejectedRow(comment, moderation: moderation, reply: reply)
        } else {
            standardRow(comment, reply: reply)
        }
    }

    /// Vlastní neschválený komentář: červený blok s důvodem a nabídkou opravy. Vidí ho jen autor.
    private func rejectedRow(_ comment: SocialComment, moderation: SafetyModeration, reply: Bool) -> some View {
        let ref = SafetyContentRef(.comment, comment.id)
        let reason = SafetyText.reason(moderation.reason ?? .communityGuidelines)
        let isEditing = editing?.id == comment.id
        return HStack(alignment: .top, spacing: 10) {
            SocialAvatar(author: comment.author, size: reply ? 26 : 34)
                .opacity(0.6)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "xmark.octagon.fill")
                    Text(moderation.state == .removed ? "Odstraněno" : "Neschváleno")
                        .fontWeight(.heavy)
                    Text(reason)
                        .foregroundStyle(Theme.negative.opacity(0.75))
                        .lineLimit(1)
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.negative)
                Text(comment.body)
                    .font(.system(size: reply ? 14 : 15))
                    .foregroundStyle(.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
                Text("Ostatní ho nevidí. Oprav ho a pošli znovu ke kontrole.")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    if moderation.canEdit {
                        Button {
                            startEdit(comment)
                        } label: {
                            Label(isEditing ? "Upravuješ" : "Upravit", systemImage: "pencil")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.black)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 34)
                                .background(Theme.negative, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(isEditing)
                    }
                    Button {
                        SafetyCenter.shared.explain(ref, moderation)
                    } label: {
                        Text("Proč?")
                            .font(.system(size: 13, weight: .bold))
                            .lineLimit(1)
                            .fixedSize()
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.horizontal, 14)
                            .frame(minHeight: 34)
                            .background(.white.opacity(0.08), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 0)
                    if comment.canDelete {
                        Button {
                            Task { await delete(comment) }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.55))
                                .frame(width: 34, height: 34)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Smazat komentář")
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.negative.opacity(isEditing ? 0.16 : 0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.negative.opacity(isEditing ? 0.7 : 0.35), lineWidth: 1)
            )
        }
        .id(comment.id)
        .accessibilityElement(children: .contain)
        .animation(.snappy, value: isEditing)
    }

    private func standardRow(_ comment: SocialComment, reply: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            SocialAvatar(author: comment.author, size: reply ? 26 : 34)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(comment.author.displayName)
                        .font(.system(size: reply ? 13 : 14, weight: .bold))
                        .lineLimit(1)
                    TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                        Text(SocialDate.relative(comment.date, now: context.date))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    // Vlastní neschválený komentář vidí jen autor.
                    if comment.mine, let moderation = moderation(of: comment) {
                        SafetyStatusButton(ref: SafetyContentRef(.comment, comment.id), moderation: moderation, compact: reply)
                    }
                }
                Text(Self.styled(comment.body))
                    .font(.system(size: reply ? 14 : 15))
                    .foregroundStyle(.white.opacity(comment.hidden ? 0.5 : 0.9))
                    .fixedSize(horizontal: false, vertical: true)
                // Skrytý kvůli moderaci vysvětluje štítek; tohle je jen skrytí po nahlášeních.
                if comment.hidden, !(comment.mine && moderation(of: comment) != nil) {
                    Text("Skryto po nahlášeních")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.orange)
                }
                if post.canComment != false {
                    Button {
                        startReply(to: comment)
                    } label: {
                        Text("Odpovědět")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(replyingTo?.id == comment.id ? Theme.brand : .white.opacity(0.5))
                            // Větší plocha pro prst, text zůstává na svém místě.
                            .padding(.vertical, 8)
                            .padding(.trailing, 16)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, -5)
                }
            }
            Spacer(minLength: 0)
            likeButton(comment)
        }
        .id(comment.id)
        .contentShape(Rectangle())
        // Dvojklik na komentář dá lajk, stejně jako u příspěvku.
        .onTapGesture(count: 2) {
            if comment.liked != true { Task { await toggleLike(comment) } }
        }
        .contextMenu {
            if post.canComment != false {
                Button("Odpovědět", systemImage: "arrowshape.turn.up.left") { startReply(to: comment) }
            }
            Button("Kopírovat text", systemImage: "doc.on.doc") { UIPasteboard.general.string = comment.body }
            if comment.mine, moderation(of: comment) == nil {
                Button("Upravit", systemImage: "pencil") { startEdit(comment) }
            }
            if comment.canDelete {
                Button(comment.parentId == nil ? "Smazat i s odpověďmi" : "Smazat", systemImage: "trash", role: .destructive) {
                    Task { await delete(comment) }
                }
            }
            if !comment.mine {
                Button(SafetyText.menuReport, systemImage: "flag") { reporting = comment }
                Button(SafetyText.blockMenu(comment.author.username), systemImage: "hand.raised", role: .destructive) { blocking = comment.author }
            }
        }
    }

    private func likeButton(_ comment: SocialComment) -> some View {
        let liked = comment.liked == true
        let likes = comment.likes ?? 0
        return Button {
            Task { await toggleLike(comment) }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: liked ? "heart.fill" : "heart")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(liked ? Theme.brand : .white.opacity(0.45))
                    .symbolEffect(.bounce, value: liked)
                Text(likes > 0 ? "\(likes)" : " ")
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.5))
                    .contentTransition(.numericText())
            }
            .frame(width: 30)
            .padding(.top, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(liked ? "Zrušit lajk komentáře" : "Lajknout komentář")
        .accessibilityValue(likes > 0 ? "\(likes)" : "")
    }

    /// Zmínka @hráč na začátku odpovědi je zvýrazněná.
    private static func styled(_ body: String) -> AttributedString {
        var text = AttributedString(body)
        guard body.hasPrefix("@") else { return text }
        let end = body.firstIndex(where: { $0 == " " || $0 == "\n" }) ?? body.endIndex
        guard let range = text.range(of: String(body[..<end])) else { return text }
        text[range].foregroundColor = Theme.brand
        text[range].inlinePresentationIntent = .stronglyEmphasized
        return text
    }

    // MARK: Pole pro komentář

    private var composer: some View {
        VStack(spacing: 6) {
            if let failure {
                Text(failure)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if editing != nil {
                HStack(spacing: 6) {
                    Image(systemName: "pencil")
                        .foregroundStyle(Theme.negative)
                    Text("Upravuješ komentář")
                    Spacer(minLength: 0)
                    Button {
                        cancelEdit()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 17))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Zrušit úpravu")
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.leading, 14)
                .padding(.trailing, 8)
                .padding(.vertical, 8)
                .glassEffect(.regular, in: Capsule())
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if let replyingTo {
                HStack(spacing: 6) {
                    Image(systemName: "arrowshape.turn.up.left.fill")
                        .foregroundStyle(Theme.brand)
                    Text("Odpovídáš \(Text(replyingTo.mine ? "na svůj komentář" : "@\(replyingTo.author.username)").bold())")
                    Spacer(minLength: 0)
                    Button {
                        cancelReply()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 17))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Zrušit odpověď")
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.leading, 14)
                .padding(.trailing, 8)
                .padding(.vertical, 8)
                // Vlastní podklad, ať se proužek nepere s komentáři, které pod ním jedou.
                .glassEffect(.regular, in: Capsule())
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            HStack(alignment: .bottom, spacing: 10) {
                TextField(editing != nil ? "Oprav komentář…" : replyingTo == nil ? "Napiš komentář…" : "Napiš odpověď…", text: $draft, axis: .vertical)
                    .lineLimit(1...5)
                    .focused($focused)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                Button {
                    Task { await send() }
                } label: {
                    Group {
                        if sending { ProgressView().tint(.black) } else { Image(systemName: editing != nil ? "checkmark" : "arrow.up") }
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 42, height: 42)
                    .background(Theme.brand.opacity(canSend ? 1 : 0.35), in: Circle())
                }
                .disabled(!canSend)
                .accessibilityLabel(editing != nil ? "Uložit úpravu" : replyingTo == nil ? "Odeslat komentář" : "Odeslat odpověď")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .animation(.snappy, value: replyingTo?.id)
        .animation(.snappy, value: editing?.id)
    }

    private var canSend: Bool {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        if let editing { return !sending && !text.isEmpty && text.count <= 1000 && text != editing.body }
        return !sending && !text.isEmpty && text.count <= 1000 && text != mentionPrefix?.trimmingCharacters(in: .whitespaces)
    }

    private var mentionPrefix: String? {
        guard let replyingTo, !replyingTo.mine else { return nil }
        return "@\(replyingTo.author.username) "
    }

    /// Pole je prázdné nebo v něm zůstala jen zmínka z minulé odpovědi.
    private var draftIsOnlyMention: Bool {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty || (text.hasPrefix("@") && !text.contains(" "))
    }

    private func startReply(to comment: SocialComment) {
        if editing != nil { cancelEdit() }
        let wasOnlyMention = draftIsOnlyMention
        replyingTo = comment
        if wasOnlyMention { draft = mentionPrefix ?? "" }
        focused = true
    }

    /// Text komentáře se přesune do pole dole; odeslání ho uloží místo nového komentáře.
    private func startEdit(_ comment: SocialComment) {
        replyingTo = nil
        editing = comment
        draft = comment.body
        failure = nil
        focused = true
    }

    private func cancelEdit() {
        editing = nil
        draft = ""
    }

    private func startComment() {
        if replyingTo != nil { cancelReply() }
        focused = true
    }

    private func cancelReply() {
        if draftIsOnlyMention { draft = "" }
        replyingTo = nil
    }

    // MARK: Server

    private func load() async {
        guard let api = SocialAPI() else { loading = false; return }
        do {
            comments = try await api.comments(post.id)
            onCount(visibleCount)
        } catch {
            failure = error.localizedDescription
        }
        loading = false
    }

    private func send() async {
        guard canSend, let api = SocialAPI() else { return }
        sending = true
        failure = nil
        defer { sending = false }
        if let editing {
            do {
                let updated = try await api.editComment(editing.id, body: draft.trimmingCharacters(in: .whitespacesAndNewlines))
                if let i = comments.firstIndex(where: { $0.id == updated.id }) { comments[i] = updated }
                // Kontrola upraveného textu: schválený zmizí z červeného bloku, zamítnutý v něm zůstane.
                SafetyCenter.shared.track(SafetyContentRef(.comment, updated.id), updated.moderation ?? SafetyModeration(state: .approved))
                self.editing = nil
                draft = ""
                focused = false
                scrollTarget = updated.id
                onCount(visibleCount)
            } catch {
                SafetyCenter.shared.handle(error)
                failure = error.localizedDescription
            }
            return
        }
        let parent = replyingTo.map { $0.parentId ?? $0.id }
        do {
            let comment = try await api.comment(post.id, id: UUID(), body: draft.trimmingCharacters(in: .whitespacesAndNewlines), parentID: parent)
            comments.append(comment)
            // Safety Shield: čekající komentář ukáže kontrolu a pak výsledek.
            SafetyCenter.shared.track(SafetyContentRef(.comment, comment.id), comment.moderation)
            if let root = comment.parentId { expanded.insert(root) }
            draft = ""
            replyingTo = nil
            scrollTarget = comment.id
            onCount(visibleCount)
        } catch {
            // Omezení, moc rychle nebo neschváleno: list s vysvětlením, text zůstane v poli.
            SafetyCenter.shared.handle(error)
            failure = error.localizedDescription
        }
    }

    /// Stav kontroly vlastního komentáře (nil = schválený).
    private func moderation(of comment: SocialComment) -> SafetyModeration? {
        SafetyCenter.shared.moderation(for: SafetyContentRef(.comment, comment.id), fallback: comment.moderation)
    }

    /// Lajk se ukáže hned, server pak vrátí skutečný počet.
    private func toggleLike(_ comment: SocialComment) async {
        guard let api = SocialAPI(), let index = comments.firstIndex(where: { $0.id == comment.id }) else { return }
        let like = comment.liked != true
        let before = comments[index]
        comments[index].liked = like
        comments[index].likes = max(0, (before.likes ?? 0) + (like ? 1 : -1))
        if like { likeTick += 1 }
        do {
            let likes = try await api.likeComment(comment.id, like)
            if let i = comments.firstIndex(where: { $0.id == comment.id }) { comments[i].likes = likes }
        } catch {
            if let i = comments.firstIndex(where: { $0.id == comment.id }) {
                comments[i].liked = before.liked
                comments[i].likes = before.likes
            }
            failure = error.localizedDescription
        }
    }

    private func delete(_ comment: SocialComment) async {
        guard let api = SocialAPI() else { return }
        do {
            try await api.deleteComment(comment.id)
            comments.removeAll { $0.id == comment.id || $0.parentId == comment.id }
            if replyingTo.map({ $0.id == comment.id || $0.parentId == comment.id }) == true { cancelReply() }
            if editing?.id == comment.id { cancelEdit() }
            onCount(visibleCount)
        } catch {
            failure = error.localizedDescription
        }
    }

}
