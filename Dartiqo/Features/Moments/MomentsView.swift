import SwiftUI
import AVKit

/// Galerie Moments: klipy z kamery seskupené podle zápasu, nejnovější nahoře.
struct MomentsView: View {
    @ObservedObject private var store = MomentStore.shared

    private struct Group: Identifiable {
        var id: UUID
        var title: String
        var date: Date
        var moments: [Moment]
    }

    private var groups: [Group] {
        var order: [UUID] = []
        var byMatch: [UUID: [Moment]] = [:]
        for moment in store.moments {
            if byMatch[moment.matchID] == nil { order.append(moment.matchID) }
            byMatch[moment.matchID, default: []].append(moment)
        }
        return order.compactMap { id in
            guard let list = byMatch[id], let first = list.first else { return nil }
            return Group(id: id, title: first.matchTitle, date: first.matchStartedAt, moments: list.sorted { $0.createdAt < $1.createdAt })
        }
    }

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            if store.moments.isEmpty {
                empty
            } else {
                LazyVStack(alignment: .leading, spacing: 28) {
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(group.title)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text(group.date.formatted(.dateTime.day().month().year().hour().minute()))
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(group.moments) { moment in
                                    NavigationLink {
                                        MomentDetailView(momentID: moment.id)
                                    } label: {
                                        MomentTile(moment: moment)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle("Moments")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var empty: some View {
        VStack(spacing: 14) {
            Image(systemName: "film.stack")
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(Theme.brand)
            Text("Zatím žádné Moments")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
            Text("Zahraj zápas se zápisem Kamera. Dartiqo samo nahraje 180, velká kola, vysoká zavření, vyhrané legy a sem tam i náhodný hod.")
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.55))
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 32)
        .padding(.top, 120)
        .frame(maxWidth: .infinity)
    }
}

private struct MomentTile: View {
    var moment: Moment

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .bottomLeading) {
                Color(white: 0.12)
                if let image = MomentStore.shared.thumbnail(moment) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                }
                LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
                HStack(spacing: 6) {
                    MomentBadge(kind: moment.kind)
                    Spacer(minLength: 0)
                    Text(Duration.seconds(moment.duration).formatted(.time(pattern: .minuteSecond)))
                        .font(.system(size: 12, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding(8)
            }
            .aspectRatio(3 / 4, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            Text(moment.comment)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Text(moment.whenInMatch)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.45))
                .lineLimit(1)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private struct MomentBadge: View {
    var kind: MomentKind

    var body: some View {
        Label(kind.title, systemImage: kind.symbol)
            .font(.system(size: 11, weight: .bold))
            .labelStyle(BadgeLabelStyle())
            .foregroundStyle(.black)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Theme.brand, in: Capsule())
    }
}

private struct BadgeLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
            configuration.title
        }
    }
}

/// Jeden Moment: video se přehrává dokola, pod ním komentář a kdy v zápase vznikl.
struct MomentDetailView: View {
    @ObservedObject private var store = MomentStore.shared
    @Environment(\.dismiss) private var dismiss
    var momentID: UUID
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    @State private var comment = ""
    @State private var confirmDelete = false
    @FocusState private var editing: Bool

    private var moment: Moment? { store.moments.first { $0.id == momentID } }

    var body: some View {
        ScrollView {
            if let moment {
                VStack(alignment: .leading, spacing: 20) {
                    video
                    VStack(alignment: .leading, spacing: 8) {
                        MomentBadge(kind: moment.kind)
                        TextField("Komentář", text: $comment, axis: .vertical)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.white)
                            .focused($editing)
                            .submitLabel(.done)
                            .onSubmit { editing = false }
                            .onChange(of: editing) { _, focused in
                                if !focused { store.updateComment(momentID, to: comment.trimmingCharacters(in: .whitespacesAndNewlines)) }
                            }
                    }
                    info(moment)
                    actions(moment)
                }
                .padding(20)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.black.ignoresSafeArea())
        .navigationTitle(moment?.kind.title ?? "Moment")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if editing {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hotovo") { editing = false }
                }
            }
        }
        .onAppear {
            guard let moment, player == nil else { return }
            comment = moment.comment
            let queue = AVQueuePlayer()
            queue.isMuted = false
            looper = AVPlayerLooper(player: queue, templateItem: AVPlayerItem(url: store.videoURL(moment)))
            player = queue
            queue.play()
        }
        .onDisappear {
            player?.pause()
            if editing { store.updateComment(momentID, to: comment.trimmingCharacters(in: .whitespacesAndNewlines)) }
        }
        .confirmationDialog("Smazat tenhle Moment?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Smazat", role: .destructive) {
                if let moment { store.delete(moment) }
                dismiss()
            }
        } message: {
            Text("Video se smaže z telefonu a nejde vrátit.")
        }
    }

    private var video: some View {
        VideoPlayer(player: player)
            .aspectRatio(3 / 4, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .background(Color(white: 0.08))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func info(_ moment: Moment) -> some View {
        VStack(spacing: 0) {
            row("calendar", "Datum", moment.createdAt.formatted(.dateTime.day().month().year().hour().minute()))
            row("sportscourt.fill", "Zápas", moment.matchTitle)
            row("clock.fill", "Kdy", moment.whenInMatch)
            row("person.fill", "Hráč", moment.playerName)
            if !moment.darts.isEmpty {
                row("target", "Šipky", moment.darts.joined(separator: " · "))
            }
            row("number", "Kolo", "\(moment.credited), zbývá \(moment.remaining)")
            row("chart.bar.fill", "Stav zápasu", moment.score, last: true)
        }
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func row(_ symbol: String, _ title: String, _ value: String, last: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.brand)
                    .frame(width: 22)
                Text(title)
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.6))
                Spacer(minLength: 12)
                Text(value)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.trailing)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            if !last {
                Rectangle().fill(.white.opacity(0.07)).frame(height: 1).padding(.leading, 50)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func actions(_ moment: Moment) -> some View {
        HStack(spacing: 12) {
            ShareLink(item: store.videoURL(moment)) {
                Label("Sdílet", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(white: 0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            Button(role: .destructive) {
                confirmDelete = true
            } label: {
                Label("Smazat", systemImage: "trash")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(white: 0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .font(.system(size: 16, weight: .semibold))
        .foregroundStyle(.white)
    }
}

/// Krátké oznámení v zápase, že se uložil Moment.
struct MomentSavedToast: View {
    @ObservedObject private var store = MomentStore.shared
    @State private var shown: Moment?

    var body: some View {
        ZStack {
            if let shown {
                HStack(spacing: 8) {
                    Image(systemName: "film.fill")
                        .foregroundStyle(Theme.brand)
                    Text("Moment uložen · \(shown.kind.title)")
                        .foregroundStyle(.white)
                }
                .font(.system(size: 14, weight: .semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(.ultraThinMaterial, in: Capsule())
                .environment(\.colorScheme, .dark)
                .transition(.move(edge: .top).combined(with: .opacity))
                .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .animation(.snappy, value: shown?.id)
        .allowsHitTesting(false)
        .onChange(of: store.justSaved?.id) { _, id in
            guard id != nil, let saved = store.justSaved else { return }
            store.justSaved = nil
            shown = saved
            Task {
                try? await Task.sleep(for: .seconds(2.2))
                if shown?.id == saved.id { shown = nil }
            }
        }
    }
}
