import ImageIO
import SwiftUI

extension SocialPoll {
    /// Nejmenší šířka poloviny po hlasování, aby text zůstal čitelný.
    static let thisOrThatMinShare = 0.25

    /// Podíl šířky první poloviny podle hlasů (0,25…0,75). Bez hlasů a při remíze 0,5.
    var thisOrThatSplit: Double {
        guard options.count == 2 else { return 0.5 }
        let first = options[0].votes, total = options[0].votes + options[1].votes
        guard total > 0 else { return 0.5 }
        let share = Double(first) / Double(total)
        return min(max(share, Self.thisOrThatMinShare), 1 - Self.thisOrThatMinShare)
    }

    /// Vítězná možnost (id). Při remíze (i 0:0) nikdo.
    var thisOrThatWinner: Int? {
        guard options.count == 2, options[0].votes != options[1].votes else { return nil }
        return options[0].votes > options[1].votes ? options[0].id : options[1].id
    }
}

/// Texty This or That na jednom místě.
enum SocialThisOrThatCopy {
    static let title = "This or That"
    static let icon = "rectangle.split.2x1.fill"
    static let over = "Ukončeno"
    static let pick = "Klepni na svou volbu"
    static let change = "Klepnutím na druhou stranu hlas změníš"
    static let mine = "tvoje volba"
    static let winner = "vede"
    static let vs = "VS"

    static func percent(_ share: Double) -> String { "\(Int((share * 100).rounded())) procent" }
}

extension EnvironmentValues {
    /// Lokální JPEGy možností This or That (náhled v composeru), podle pořadí možností.
    @Entry var socialLocalOptionPhotos: [Data?]? = nil
}

/// This or That v kartě příspěvku: dvě poloviny vedle sebe a mezi nimi „VS“.
/// Otázka je text příspěvku. Klepnutí na polovinu hlasuje; po hlasu (nebo po konci)
/// se šířky přelijí podle procent, vítěz dostane žlutý okraj a moje volba ✓.
/// Dokud hlasování běží, klepnutí na druhou polovinu hlas změní.
struct SocialThisOrThatCard: View {
    let postID: String
    let poll: SocialPoll
    /// Hlas; skončí, až server odpoví (nebo feed po chybě vrátí zálohu).
    let onVote: ([Int]) async -> Void
    /// Seznam hlasujících (otevírá se z menu ⋯ v kartě).
    var showVoters: Binding<Bool> = .constant(false)
    /// Náhled v composeru: lokální JPEGy podle pořadí možností místo fotek ze serveru.
    var localPhotos: [Data?]? = nil

    /// Totéž z prostředí: náhled v composeru kreslí kartu přes `SocialPostCard`.
    @Environment(\.socialLocalOptionPhotos) private var environmentPhotos
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Hlas právě letí na server: další klepnutí nic nepošle, dokud `onVote` neskončí.
    @State private var sending = false
    @State private var voted = 0

    private static let height: CGFloat = 240
    private static let gap: CGFloat = 4

    var body: some View {
        TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
            content(now: context.date)
        }
        .sensoryFeedback(.success, trigger: voted)
        .steadySheet(isPresented: showVoters) {
            SocialPollVotersSheet(postID: postID, poll: poll)
                .presentationDetents([.medium, .large])
                .presentationBackground(.black)
        }
    }

    private func content(now: Date) -> some View {
        let over = poll.isOver(now)
        let results = poll.voted || over
        let split = results ? poll.thisOrThatSplit : 0.5
        return VStack(alignment: .leading, spacing: 12) {
            header
            GeometryReader { geo in
                let width = geo.size.width - Self.gap
                HStack(spacing: Self.gap) {
                    ForEach(Array(poll.options.prefix(2).enumerated()), id: \.element.id) { index, option in
                        half(option, index: index, results: results, over: over)
                            .frame(width: max(0, width * (index == 0 ? split : 1 - split)))
                    }
                }
                .overlay(alignment: .leading) {
                    vsBadge
                        .offset(x: width * split + Self.gap / 2 - 20)
                }
            }
            .frame(height: Self.height)
            footer(results: results, over: over, now: now)
        }
        .socialAttachmentFrame()
        .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.82), value: split)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: results)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: poll.myVotes)
    }

    private var header: some View {
        Label(SocialThisOrThatCopy.title, systemImage: SocialThisOrThatCopy.icon)
            .font(.system(size: 12, weight: .heavy))
            .kerning(0.6)
            .textCase(.uppercase)
            .foregroundStyle(Theme.thisOrThat)
    }

    // MARK: Polovina

    private func half(_ option: SocialPoll.Option, index: Int, results: Bool, over: Bool) -> some View {
        let mine = poll.myVotes.contains(option.id)
        let winner = results && poll.thisOrThatWinner == option.id
        let share = poll.share(option)
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return Button {
            tap(option)
        } label: {
            SocialThisOrThatSide(option: option, index: index, local: local(index))
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 2) {
                        if results {
                            Text(share, format: .percent.precision(.fractionLength(0)))
                                .font(.system(size: 28, weight: .black).monospacedDigit())
                                .foregroundStyle(winner ? Theme.brand : .white)
                                .contentTransition(.numericText(value: share))
                                .transition(.opacity)
                        }
                        Text(option.label)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(3)
                            .minimumScaleFactor(0.8)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(10)
                }
                .overlay(alignment: .topTrailing) {
                    if mine {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22, weight: .bold))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.black, Theme.brand)
                            .padding(8)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(winner ? Theme.brand : .clear, lineWidth: 3)
                }
                .contentShape(shape)
        }
        .buttonStyle(SocialTileStyle())
        .disabled(over)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            option.label
                + (results ? ", " + SocialThisOrThatCopy.percent(share) : "")
                + (winner ? ", " + SocialThisOrThatCopy.winner : "")
                + (mine ? ", " + SocialThisOrThatCopy.mine : "")
        )
        .accessibilityAddTraits(.isButton)
        .accessibilityAddTraits(mine ? .isSelected : [])
    }

    private func local(_ index: Int) -> Data? {
        guard let photos = localPhotos ?? environmentPhotos, photos.indices.contains(index) else { return nil }
        return photos[index]
    }

    /// Hlas, nebo změna hlasu na druhou polovinu. Moje volba ani letící hlas nic nepošlou.
    private func tap(_ option: SocialPoll.Option) {
        guard !sending, !poll.isOver(), poll.myVotes != [option.id] else { return }
        guard !poll.voted || poll.changeable else { return }
        sending = true
        voted += 1
        Task {
            await onVote([option.id])
            sending = false
        }
    }

    private var vsBadge: some View {
        Text(SocialThisOrThatCopy.vs)
            .font(.system(size: 13, weight: .black).width(.expanded))
            .foregroundStyle(.white)
            .frame(width: 40, height: 40)
            .background(Circle().fill(.black))
            .overlay(Circle().strokeBorder(.white.opacity(0.85), lineWidth: 2))
            .shadow(color: .black.opacity(0.4), radius: 6)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    // MARK: Pata

    private func footer(results: Bool, over: Bool, now: Date) -> some View {
        var parts = [SocialPollView.votes(poll.voters)]
        if over {
            parts.append(SocialThisOrThatCopy.over)
        } else {
            if let close = poll.closeDate { parts.append(SocialPollView.remaining(until: close, now: now)) }
            if !poll.voted {
                parts.append(SocialThisOrThatCopy.pick)
            } else if poll.changeable {
                parts.append(SocialThisOrThatCopy.change)
            }
        }
        return Text(parts.joined(separator: " · "))
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white.opacity(0.55))
            .contentTransition(.numericText())
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

/// Plocha jedné strany: fotka (s autorizací, nebo lokální data v náhledu), jinak barva.
/// Dole ztmavení, aby text přes fotku šel přečíst. Sdílí ji karta i dlaždice profilu.
struct SocialThisOrThatSide: View {
    var option: SocialPoll.Option
    var index: Int
    var local: Data? = nil
    /// Zmenšená fotka, dekódovaná mimo hlavní vlákno (body ji jen kreslí).
    @State private var image: UIImage?
    /// Fotku se nepodařilo načíst: zůstane barevná plocha bez kolečka.
    @State private var failed = false

    static func tint(_ index: Int) -> Color { index == 0 ? Theme.thisOrThat : Theme.sky }

    var body: some View {
        let tint = Self.tint(index)
        Color.clear
            .background {
                LinearGradient(colors: [tint.opacity(0.85), tint.opacity(0.45)], startPoint: .top, endPoint: .bottom)
            }
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                } else if (option.photo != nil || local != nil) && !failed {
                    ProgressView().tint(.white.opacity(0.7))
                }
            }
            .overlay {
                LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
            }
            .clipped()
            // Klíč i z lokálních dat (velikost stačí): composer může fotku vyměnit.
            .task(id: "\(option.photo?.url ?? "")#\(local?.count ?? 0)") {
                failed = false
                if let local {
                    image = await SocialThisOrThatThumbnail.make(local)
                    failed = image == nil
                    return
                }
                guard let path = option.photo?.url else { image = nil; return }
                var data = SocialMediaCache.shared.cachedImage(path: path)
                if data == nil { data = await SocialMediaCache.shared.image(path: path) }
                var decoded: UIImage?
                if let data { decoded = await SocialThisOrThatThumbnail.make(data) }
                withAnimation(.easeOut(duration: 0.25)) {
                    image = decoded
                    failed = decoded == nil
                }
            }
    }
}

/// Zmenšený obrázek strany This or That: ImageIO dekóduje rovnou menší bitmapu mimo hlavní vlákno.
enum SocialThisOrThatThumbnail {
    /// Delší strana v pixelech: zhruba dvojnásobek největší zobrazené poloviny karty.
    static let maxPixels = 720

    @concurrent nonisolated static func make(_ data: Data) async -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

/// Dlaždice v mřížce profilu: obě poloviny zmenšeně, bez výsledků.
struct SocialThisOrThatTile: View {
    var poll: SocialPoll

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(poll.options.prefix(2).enumerated()), id: \.element.id) { index, option in
                SocialThisOrThatSide(option: option, index: index)
                    .overlay(alignment: .bottomLeading) {
                        Text(option.label)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .padding(.horizontal, 6)
                            .padding(.bottom, 34)
                    }
            }
        }
        .overlay {
            Text(SocialThisOrThatCopy.vs)
                .font(.system(size: 9, weight: .black).width(.expanded))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Circle().fill(.black))
                .overlay(Circle().strokeBorder(.white.opacity(0.8), lineWidth: 1.5))
        }
    }
}

#Preview("This or That") {
    func poll(_ votes: [Int], mine: [Int] = [], photos: [SocialPollPhoto?] = [nil, nil], closed: Bool = false) -> SocialPoll {
        let labels = ["Steel", "Soft tip"]
        return SocialPoll(
            options: votes.enumerated().map { SocialPoll.Option(id: $0.offset + 1, label: labels[$0.offset], votes: $0.element, photo: photos[$0.offset]) },
            voters: votes.reduce(0, +), myVotes: mine, multiple: false, anonymous: false, changeable: true,
            closesAt: nil, closed: closed, mode: .thisOrThat
        )
    }
    func jpeg(_ color: UIColor) -> Data? {
        UIGraphicsImageRenderer(size: CGSize(width: 300, height: 400)).image { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 300, height: 400))
            UIColor.white.withAlphaComponent(0.3).setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 60, y: 110, width: 180, height: 180))
        }.jpegData(compressionQuality: 0.85)
    }
    let photo = SocialPollPhoto(url: "local", width: 300, height: 400)
    return ScrollView {
        VStack(spacing: 16) {
            // Bez fotek, před hlasem.
            SocialThisOrThatCard(postID: "1", poll: poll([3, 1]), onVote: { _ in })
            // Jedna fotka (lokálně), druhá polovina barevná.
            SocialThisOrThatCard(postID: "2", poll: poll([3, 1], photos: [photo, nil]), onVote: { _ in },
                                 localPhotos: [jpeg(.systemOrange), nil])
            // Po hlasu: 9 : 1 → menší strana drží 25 %.
            SocialThisOrThatCard(postID: "3", poll: poll([9, 1], mine: [2]), onVote: { _ in })
            // Remíza 50/50 po konci: bez vítěze.
            SocialThisOrThatCard(postID: "4", poll: poll([4, 4], mine: [1], closed: true), onVote: { _ in })
            SocialThisOrThatTile(poll: poll([2, 1]))
                .aspectRatio(3 / 4, contentMode: .fit)
                .frame(width: 130)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding()
    }
    .background(.black)
    .preferredColorScheme(.dark)
}
