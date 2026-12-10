import SwiftUI
import PhotosUI

/// Nový příspěvek. Nahoře lišta se Zavřít a Přidat, pod ní tvůj avatar a text
/// jako ve vlákně, pod textem příloha nebo editor ankety. Dole nad klávesnicí
/// plovoucí dok s přílohami: fotka, Moment, zápas a anketa.
struct SocialComposerView: View {
    var onPosted: (SocialPost) -> Void

    @EnvironmentObject private var store: AppStore
    @ObservedObject private var account = DartiqoAccount.shared
    @ObservedObject private var moments = MomentStore.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Jedna příloha příspěvku. Bez přílohy je příspěvek textový.
    enum Attachment: Equatable {
        case photo(Data)
        case moment(UUID)
        case match(UUID)
        case poll

        var kind: SocialPostKind {
            switch self {
            case .photo: .photo
            case .moment: .moment
            case .match: .match
            case .poll: .poll
            }
        }
    }

    /// Výběr Momentu nebo zápasu (otevře se zespodu).
    private enum Picker: String, Identifiable {
        case moments, matches
        var id: String { rawValue }
    }

    private enum Field: Hashable {
        case text
        case option(Int)
    }

    @State private var text = ""
    @State private var attachment: Attachment?
    @State private var poll = SocialPollDraft()
    @State private var picker: Picker?
    @State private var photoItem: PhotosPickerItem?
    @State private var loadingPhoto = false
    @State private var sending = false
    @State private var failure: String?
    @State private var posted = 0
    @State private var confirmDiscard = false
    @State private var showAllMatches = false
    /// Stejné id i při opakovaném pokusu, server pak příspěvek nezdvojí.
    @State private var postID = UUID()
    @FocusState private var focus: Field?

    private static let limit = 2000

    private var finishedMatches: [Match] {
        // Jen opravdu dohrané: opuštěný zápas 0 : 0 nemá co ukázat.
        Array(store.matches.filter { $0.finished && $0.winner != nil && $0.states.contains { $0.legs > 0 || $0.sets > 0 } }.prefix(30))
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var dirty: Bool { !trimmed.isEmpty || attachment != nil }

    private var canSend: Bool {
        guard !sending, trimmed.count <= Self.limit else { return false }
        switch attachment {
        case .poll: return !trimmed.isEmpty && poll.isValid
        case nil: return !trimmed.isEmpty
        default: return true
        }
    }

    private var spring: Animation? {
        reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86)
    }

    var body: some View {
        ScrollView {
            HStack(alignment: .top, spacing: 12) {
                avatarColumn
                VStack(alignment: .leading, spacing: 14) {
                    nameRow
                    editor
                    if loadingPhoto {
                        loadingCard
                    }
                    if let attachment {
                        Group {
                            if attachment == .poll {
                                pollEditor
                            } else {
                                preview(attachment)
                            }
                        }
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.94, anchor: .top).combined(with: .opacity))
                    }
                    if let failure {
                        Label(failure, systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.orange)
                            .transition(.opacity)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) { dock }
        .background { backdrop }
        .navigationTitle("Nový příspěvek")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Zavřít", systemImage: "xmark") {
                    if dirty { confirmDiscard = true } else { dismiss() }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await send() }
                } label: {
                    if sending {
                        ProgressView().tint(.black)
                    } else {
                        Text("Přidat").fontWeight(.bold)
                    }
                }
                .buttonStyle(.glassProminent)
                .tint(Theme.brand)
                .foregroundStyle(.black)
                .disabled(!canSend)
            }
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
        .preferredColorScheme(.dark)
        .animation(spring, value: attachment)
        .animation(spring, value: poll.options.count)
        .animation(.easeOut(duration: 0.2), value: failure)
        .onAppear { focus = .text }
        .onChange(of: photoItem) { _, item in
            Task { await loadPhoto(item) }
        }
        .sheet(item: $picker) { picker in
            pickerSheet(picker)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color(white: 0.06))
        }
        .socialConfirm(
            isPresented: $confirmDiscard,
            icon: "trash.fill",
            title: "Zahodit příspěvek?",
            message: "Rozepsaný text i vybraná příloha se ztratí.",
            confirm: "Zahodit",
            cancel: "Psát dál"
        ) { dismiss() }
        .sensoryFeedback(.selection, trigger: attachment?.kind)
        .sensoryFeedback(.success, trigger: posted)
    }

    // MARK: Autor a text

    /// Avatar a pod ním svislá linka vlákna až k příloze.
    private var avatarColumn: some View {
        VStack(spacing: 8) {
            if let user = account.user {
                SocialAvatar(author: SocialAuthor(publicId: user.publicId ?? "", username: user.username, first: user.first, last: user.last, photo: user.photo), size: 42)
            }
            Capsule()
                .fill(LinearGradient(colors: [.white.opacity(0.18), .white.opacity(0)], startPoint: .top, endPoint: .bottom))
                .frame(width: 2)
                .frame(minHeight: 40)
        }
        .frame(width: 42)
    }

    private var nameRow: some View {
        HStack(spacing: 8) {
            if let user = account.user {
                Text(user.fullName.isEmpty ? user.username : user.fullName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            Label("Všichni hráči", systemImage: "globe.europe.africa.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Theme.brand)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Theme.brand.opacity(0.14), in: Capsule())
                .fixedSize()
            Spacer(minLength: 0)
        }
        .frame(minHeight: 22)
    }

    private var editor: some View {
        TextField(placeholder, text: $text, axis: .vertical)
            .font(.system(size: 20, weight: attachment == .poll ? .semibold : .regular))
            .lineLimit(attachment == nil ? 5... : 1...)
            .focused($focus, equals: .text)
            .tint(Theme.brand)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel(attachment == .poll ? "Otázka ankety" : "Text příspěvku")
    }

    private var placeholder: String {
        switch attachment?.kind {
        case .photo: "Napiš něco k fotce…"
        case .moment: "Co se v tom kole stalo?"
        case .match: "Jak se hrálo?"
        case .poll: "Na co se chceš zeptat?"
        default: "Co je nového u terče?"
        }
    }

    /// Počet znaků s kroužkem. Číslo se ukáže až těsně před limitem.
    private var counter: some View {
        let count = trimmed.count
        let progress = min(1, Double(count) / Double(Self.limit))
        let left = Self.limit - count
        return HStack(spacing: 6) {
            if left < 200 {
                Text("\(left)")
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .foregroundStyle(left < 0 ? .red : .orange)
            }
            ZStack {
                Circle().stroke(.white.opacity(0.14), lineWidth: 2.5)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(left < 0 ? .red : (left < 200 ? .orange : Theme.brand), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 22, height: 22)
        }
        .opacity(count == 0 ? 0.35 : 1)
        .animation(.snappy, value: progress)
        .accessibilityLabel("Zbývá \(left) znaků")
    }

    // MARK: Dok s přílohami

    /// Plovoucí skleněný dok nad klávesnicí. Aktivní příloha svítí žlutě.
    private var dock: some View {
        HStack(spacing: 4) {
            PhotosPicker(selection: $photoItem, matching: .images) {
                dockIcon("photo.on.rectangle.angled", "Fotka", active: attachment?.kind == .photo)
            }
            Button { picker = .moments } label: {
                dockIcon("video.fill", "Moment", active: attachment?.kind == .moment)
            }
            Button { picker = .matches } label: {
                dockIcon("target", "Zápas", active: attachment?.kind == .match)
            }
            Button {
                if attachment == .poll {
                    attachment = nil
                } else {
                    attachment = .poll
                    photoItem = nil
                    if poll.filled.isEmpty { focus = .text }
                }
            } label: {
                dockIcon("chart.bar.xaxis", "Anketa", active: attachment == .poll)
            }
            Spacer(minLength: 8)
            counter
                .padding(.trailing, 10)
        }
        .buttonStyle(SocialTileStyle())
        .padding(6)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private func dockIcon(_ icon: String, _ title: String, active: Bool) -> some View {
        Image(systemName: icon)
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(active ? .black : .white.opacity(0.85))
            .frame(width: 46, height: 46)
            .background(active ? Theme.brand : .clear, in: Circle())
            .contentShape(Circle())
            .animation(.snappy, value: active)
            .accessibilityLabel(title)
            .accessibilityAddTraits(active ? .isSelected : [])
    }

    // MARK: Anketa

    private var pollEditor: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Anketa", systemImage: "chart.bar.xaxis")
                    .font(.system(size: 13, weight: .heavy))
                    .kerning(0.6)
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.brand)
                Spacer()
                Button("Odebrat anketu", systemImage: "xmark") { attachment = nil }
                    .labelStyle(.iconOnly)
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 28, height: 28)
                    .background(.white.opacity(0.08), in: Circle())
            }

            VStack(spacing: 8) {
                ForEach(poll.options.indices, id: \.self) { index in
                    optionField(index)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                if poll.options.count < SocialPollDraft.maxOptions {
                    Button {
                        poll.options.append("")
                        focus = .option(poll.options.count - 1)
                    } label: {
                        Label("Přidat odpověď", systemImage: "plus")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.brand)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 14)
                            .frame(height: 48)
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Theme.brand.opacity(0.45), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
                            }
                    }
                    .buttonStyle(SocialTileStyle())
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Délka hlasování")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white.opacity(0.55))
                HStack(spacing: 6) {
                    ForEach(SocialPollDraft.durations, id: \.hours) { duration in
                        let selected = poll.hours == duration.hours
                        Button {
                            poll.hours = duration.hours
                        } label: {
                            Text(duration.title)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(selected ? .black : .white.opacity(0.8))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                                .background(selected ? Theme.brand : .white.opacity(0.07), in: Capsule())
                        }
                        .buttonStyle(SocialTileStyle())
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .animation(.snappy, value: poll.hours)
                .sensoryFeedback(.selection, trigger: poll.hours)
            }

            VStack(spacing: 0) {
                settingRow("Více odpovědí", detail: "Hráč může vybrat víc možností.", icon: "checklist", isOn: $poll.multiple)
                Divider().overlay(.white.opacity(0.06)).padding(.leading, 52)
                settingRow("Anonymní hlasování", detail: "Nikdo neuvidí, kdo jak hlasoval.", icon: "eye.slash.fill", isOn: $poll.anonymous)
                Divider().overlay(.white.opacity(0.06)).padding(.leading, 52)
                settingRow("Hlas jde změnit", detail: "Do konce hlasování si to může rozmyslet.", icon: "arrow.triangle.2.circlepath", isOn: $poll.changeable)
            }
            .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .padding(16)
        .background(SocialCardBackground())
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.brand.opacity(0.25), lineWidth: 1)
        }
    }

    private func optionField(_ index: Int) -> some View {
        let focused = focus == .option(index)
        let value = poll.options[index].trimmingCharacters(in: .whitespacesAndNewlines)
        let duplicate = !value.isEmpty && poll.options.indices.contains { $0 < index && poll.options[$0].trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == value.lowercased() }
        return HStack(spacing: 10) {
            Text("\(index + 1)")
                .font(.system(size: 13, weight: .heavy).monospacedDigit())
                .foregroundStyle(focused ? .black : .white.opacity(0.6))
                .frame(width: 24, height: 24)
                .background(focused ? Theme.brand : .white.opacity(0.08), in: Circle())
            TextField(index < 2 ? "Odpověď \(index + 1)" : "Odpověď \(index + 1) (nepovinná)", text: Binding(
                get: { poll.options.indices.contains(index) ? poll.options[index] : "" },
                set: { value in
                    guard poll.options.indices.contains(index) else { return }
                    poll.options[index] = String(value.replacingOccurrences(of: "\n", with: " ").prefix(SocialPollDraft.optionLimit))
                }
            ))
            .font(.system(size: 16, weight: .medium))
            .foregroundStyle(.white)
            .tint(Theme.brand)
            .focused($focus, equals: .option(index))
            .submitLabel(index + 1 < poll.options.count ? .next : .done)
            .onSubmit {
                focus = index + 1 < poll.options.count ? .option(index + 1) : nil
            }
            if duplicate {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.orange)
                    .accessibilityLabel("Stejná odpověď už je v anketě")
            }
            if poll.options.count > 2 {
                Button("Odebrat odpověď", systemImage: "minus.circle.fill") {
                    poll.options.remove(at: index)
                    if case .option(let current) = focus, current >= poll.options.count { focus = nil }
                }
                .labelStyle(.iconOnly)
                .font(.system(size: 18))
                .foregroundStyle(.white.opacity(0.35))
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 48)
        .background(.white.opacity(focused ? 0.08 : 0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(duplicate ? .orange : (focused ? Theme.brand : .white.opacity(0.1)), lineWidth: focused || duplicate ? 1.5 : 1)
        }
        .animation(.easeOut(duration: 0.15), value: focused)
    }

    private func settingRow(_ title: String, detail: String, icon: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(isOn.wrappedValue ? .black : Theme.brand)
                    .frame(width: 30, height: 30)
                    .background(isOn.wrappedValue ? Theme.brand : Theme.brand.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(detail)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .tint(Theme.brand)
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .animation(.snappy, value: isOn.wrappedValue)
        .sensoryFeedback(.selection, trigger: isOn.wrappedValue)
    }

    // MARK: Náhled přílohy

    @ViewBuilder
    private func preview(_ attachment: Attachment) -> some View {
        switch attachment {
        case .photo(let data):
            if let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(alignment: .topTrailing) { removeButton }
            }
        case .moment(let id):
            if let moment = moments.moments.first(where: { $0.id == id }) {
                momentCard(moment)
                    .overlay(alignment: .topTrailing) { removeButton }
            }
        case .match(let id):
            if let match = finishedMatches.first(where: { $0.id == id }) {
                SocialMatchCardView(match: SocialMatchCard(match: match))
                    .padding(.top, 6)
                    .overlay(alignment: .topTrailing) {
                        // Křížek sedí na rohu karty, ať nepřekryje skóre.
                        removeButton.offset(x: 14, y: -14)
                    }
            }
        case .poll:
            EmptyView()
        }
    }

    private var removeButton: some View {
        Button {
            attachment = nil
            photoItem = nil
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(.black.opacity(0.7), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.2)))
        }
        .padding(10)
        .accessibilityLabel("Odebrat přílohu")
    }

    private var loadingCard: some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(.white.opacity(0.06))
            .frame(height: 220)
            .overlay { ProgressView().tint(.white) }
    }

    private func momentCard(_ moment: Moment) -> some View {
        Color.white.opacity(0.05)
            .aspectRatio(16 / 10, contentMode: .fit)
            .overlay {
                if let image = moments.thumbnail(moment) {
                    Image(uiImage: image).resizable().scaledToFill()
                }
            }
            .overlay {
                LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .center, endPoint: .bottom)
            }
            .overlay(alignment: .topLeading) { MomentBadge(kind: moment.kind, large: true).padding(12) }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(moment.darts.joined(separator: " · "))
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                    Text(moment.matchTitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .padding(12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: Výběr Momentu a zápasu

    private func pickerSheet(_ picker: Picker) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    switch picker {
                    case .moments:
                        if moments.moments.isEmpty {
                            emptyHint("Zatím nemáš žádný Moment. Vznikají samy při zápase přes kameru.")
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 14) {
                                ForEach(moments.moments) { moment in
                                    Button {
                                        attachment = .moment(moment.id)
                                        self.picker = nil
                                    } label: {
                                        momentTile(moment, selected: attachment == .moment(moment.id))
                                    }
                                    .buttonStyle(SocialTileStyle())
                                }
                            }
                        }
                    case .matches:
                        if finishedMatches.isEmpty {
                            emptyHint("Zatím nemáš dohraný zápas. Po zápase ho tu najdeš.")
                        } else {
                            LazyVStack(spacing: 10) {
                                ForEach(showAllMatches ? finishedMatches : Array(finishedMatches.prefix(8))) { match in
                                    Button {
                                        attachment = .match(match.id)
                                        self.picker = nil
                                    } label: {
                                        matchRow(match, selected: attachment == .match(match.id))
                                    }
                                    .buttonStyle(SocialTileStyle())
                                }
                                if !showAllMatches && finishedMatches.count > 8 {
                                    Button("Zobrazit další (\(finishedMatches.count - 8))") {
                                        withAnimation(spring) { showAllMatches = true }
                                    }
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Theme.brand)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle(picker == .moments ? "Tvoje Moments" : "Dohrané zápasy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark") { self.picker = nil }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func momentTile(_ moment: Moment, selected: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Color.white.opacity(0.06)
                .frame(height: 120)
                .frame(maxWidth: .infinity)
                .overlay {
                    if let image = moments.thumbnail(moment) {
                        Image(uiImage: image).resizable().scaledToFill()
                    }
                }
                .overlay(alignment: .topLeading) { MomentBadge(kind: moment.kind).padding(8) }
                .overlay(alignment: .bottomLeading) {
                    Text("\(moment.credited)")
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.6), radius: 4)
                        .padding(8)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Theme.brand, lineWidth: selected ? 3 : 0)
                }
            Text(moment.matchTitle)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
            Text(moment.createdAt.formatted(date: .abbreviated, time: .shortened))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func matchRow(_ match: Match, selected: Bool) -> some View {
        let card = SocialMatchCard(match: match)
        let winner = card.players.first(where: \.winner)?.name
        return HStack(spacing: 12) {
            Image(systemName: "target")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(selected ? .black : Theme.brand)
                .frame(width: 40, height: 40)
                .background(selected ? Theme.brand : Theme.brand.opacity(0.14), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(card.title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text([card.mode, card.scoreLabel, winner.map { "vyhrál \($0)" }].compactMap { $0 }.joined(separator: " · "))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Text((match.completedAt ?? match.createdAt).formatted(.dateTime.day().month(.abbreviated)))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
        }
        .padding(12)
        .background(SocialCardBackground())
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.brand, lineWidth: selected ? 1.5 : 0)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func emptyHint(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(.white.opacity(0.55))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(SocialCardBackground())
    }

    // MARK: Odeslání

    private var backdrop: some View {
        ZStack(alignment: .top) {
            Color.black
            // Teplá záře shora, ať stránka navazuje na feed.
            LinearGradient(colors: [Theme.brand.opacity(0.22), Theme.brand.opacity(0.06), .clear], startPoint: .top, endPoint: .center)
                .frame(height: 360)
            Circle()
                .fill(Color(red: 1, green: 0.62, blue: 0).opacity(0.16))
                .frame(width: 320, height: 240)
                .blur(radius: 90)
                .offset(x: -120, y: -60)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    /// Fotka zmenšená na nejvýše 2048 px a jako JPEG, ať nahrání netrvá.
    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        loadingPhoto = true
        defer { loadingPhoto = false }
        guard let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
            failure = "Fotku se nepodařilo načíst."
            return
        }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, 2048 / max(longest, 1))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        if let jpeg = resized.jpegData(compressionQuality: 0.85) {
            failure = nil
            attachment = .photo(jpeg)
        }
    }

    private func send() async {
        guard canSend, let api = SocialAPI() else {
            failure = "Přihlas se k účtu Dartiqo."
            return
        }
        focus = nil
        sending = true
        failure = nil
        defer { sending = false }
        var draft = SocialDraft(kind: attachment?.kind ?? .text, body: trimmed)
        do {
            switch attachment {
            case nil:
                break
            case .photo(let data):
                draft.photo = data
            case .moment(let id):
                guard let moment = moments.moments.first(where: { $0.id == id }) else { return }
                try await uploadMoment(moment)
                draft.momentID = moment.id
            case .match(let id):
                guard let match = finishedMatches.first(where: { $0.id == id }) else { return }
                draft.match = SocialMatchCard(match: match)
            case .poll:
                draft.poll = poll
            }
            let post = try await api.create(id: postID, draft: draft)
            posted += 1
            onPosted(post)
            dismiss()
        } catch {
            failure = error.localizedDescription
        }
    }

    /// Server sdílí jen Moment, který má u sebe. Když tam ještě není, pošle se teď.
    private func uploadMoment(_ moment: Moment) async throws {
        guard let api = account.api else { throw APIError.unauthorized("Přihlas se k účtu Dartiqo.") }
        if let accountID = account.user?.id, let owner = store.profile?.accountID, owner != accountID {
            throw APIError.server("Moment patří jinému účtu, než ke kterému jsi přihlášený.")
        }
        let remote = try await api.moments().first { $0.uuid == moment.id }
        if remote == nil {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            try await api.saveMoment(id: moment.id, body: try encoder.encode(moment))
        }
        if remote?.hasVideo != true {
            try await api.uploadMomentMedia(id: moment.id, video: moments.videoURL(moment), thumbnail: moments.thumbnailURL(moment))
        }
    }
}

/// Lehké zmáčknutí dlaždice: zmenší se a ztmavne, ať je klepnutí cítit.
struct SocialTileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
