import SwiftUI

/// Vlákno komentářů pod příspěvkem, s polem pro nový komentář dole.
struct SocialCommentsView: View {
    var post: SocialPost
    /// Nový počet komentářů, ať ho feed ukáže hned.
    var onCount: (Int) -> Void
    /// V detailu příspěvku: bez vlastní navigace, nad komentáři je příspěvek.
    var header: AnyView? = nil
    var embedded: Bool { header != nil }

    @Environment(\.dismiss) private var dismiss
    @State private var comments: [SocialComment] = []
    @State private var loading = true
    @State private var draft = ""
    @State private var sending = false
    @State private var failure: String?
    @State private var reporting: SocialComment?
    @State private var reported = false
    @FocusState private var focused: Bool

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
        }
    }

    private var thread: some View {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) {
                        if let header {
                            header
                            HStack(spacing: 6) {
                                Image(systemName: "bubble.left.and.bubble.right.fill")
                                    .foregroundStyle(Theme.brand)
                                Text("Komentáře")
                                if !comments.isEmpty {
                                    Text("\(comments.count)")
                                        .foregroundStyle(.white.opacity(0.45))
                                        .monospacedDigit()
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
                        ForEach(comments) { comment in
                            row(comment).id(comment.id)
                        }
                    }
                    .padding(embedded ? 16 : 20)
                }
                .scrollIndicators(.hidden)
                .onChange(of: comments.last?.id) { old, id in
                    // V detailu se po načtení neroluje dolů, jen po novém komentáři.
                    guard let id, !(embedded && old == nil) else { return }
                    withAnimation { proxy.scrollTo(id, anchor: .bottom) }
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
            .confirmationDialog("Proč komentář nahlašuješ?", isPresented: Binding(get: { reporting != nil }, set: { if !$0 { reporting = nil } }), titleVisibility: .visible) {
                ForEach(SocialReportReason.allCases) { reason in
                    Button(reason.title) {
                        if let comment = reporting { Task { await report(comment, reason) } }
                    }
                }
            }
            .alert("Děkujeme, nahlášení jsme přijali.", isPresented: $reported) {}
            .task { await load() }
    }

    private func row(_ comment: SocialComment) -> some View {
        HStack(alignment: .top, spacing: 10) {
            SocialAvatar(author: comment.author, size: 34)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(comment.author.displayName).font(.system(size: 14, weight: .bold))
                    TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                        Text(SocialDate.relative(comment.date, now: context.date))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                }
                Text(comment.body)
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(comment.hidden ? 0.5 : 0.9))
                    .fixedSize(horizontal: false, vertical: true)
                if comment.hidden {
                    Text("Skryto po nahlášeních")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.orange)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(SocialCardBackground())
        .contextMenu {
            if comment.canDelete {
                Button("Smazat", systemImage: "trash", role: .destructive) { Task { await delete(comment) } }
            }
            if !comment.mine {
                Button("Nahlásit", systemImage: "flag") { reporting = comment }
            }
        }
    }

    private var composer: some View {
        VStack(spacing: 6) {
            if let failure {
                Text(failure)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(alignment: .bottom, spacing: 10) {
                TextField("Napiš komentář…", text: $draft, axis: .vertical)
                    .lineLimit(1...5)
                    .focused($focused)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                Button {
                    Task { await send() }
                } label: {
                    Group {
                        if sending { ProgressView().tint(.black) } else { Image(systemName: "arrow.up") }
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 42, height: 42)
                    .background(Theme.brand.opacity(canSend ? 1 : 0.35), in: Circle())
                }
                .disabled(!canSend)
                .accessibilityLabel("Odeslat komentář")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var canSend: Bool {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        return !sending && !text.isEmpty && text.count <= 1000
    }

    private func load() async {
        guard let api = SocialAPI() else { loading = false; return }
        do {
            comments = try await api.comments(post.id)
            onCount(comments.filter { !$0.hidden }.count)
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
        do {
            let comment = try await api.comment(post.id, id: UUID(), body: draft.trimmingCharacters(in: .whitespacesAndNewlines))
            comments.append(comment)
            draft = ""
            onCount(comments.filter { !$0.hidden }.count)
        } catch {
            failure = error.localizedDescription
        }
    }

    private func delete(_ comment: SocialComment) async {
        guard let api = SocialAPI() else { return }
        do {
            try await api.deleteComment(comment.id)
            comments.removeAll { $0.id == comment.id }
            onCount(comments.filter { !$0.hidden }.count)
        } catch {
            failure = error.localizedDescription
        }
    }

    private func report(_ comment: SocialComment, _ reason: SocialReportReason) async {
        guard let api = SocialAPI() else { return }
        do {
            try await api.report(post.id, commentID: comment.id, reason: reason)
            reported = true
        } catch {
            failure = error.localizedDescription
        }
    }
}
