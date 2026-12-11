import SwiftUI

/// Reakce na příspěvek jako balíček karet. Každá karta má svůj náklon, horní jde
/// chytit a odhodit do strany. Dole je pás všech, kdo reagovali: kdo je navrchu,
/// koho už jsem odhodil, a klepnutím jde kdokoli vytáhnout nahoru.
struct SocialReactionsView: View {
    var post: SocialPost
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var entries: [SocialReactionEntry] = []
    @State private var loading = true
    @State private var failure: String?
    /// Karty v balíčku, první je navrchu.
    @State private var deck: [String] = []
    /// Odhozené karty, poslední odhozená je na konci.
    @State private var thrown: [String] = []
    @State private var drag: CGSize = .zero
    /// Karta, která právě odlétá. Už není v balíčku, kreslí se zvlášť,
    /// takže balíček se posune hned a odletující karta neskočí zpátky.
    @State private var flying: String?
    @State private var flyOffset: CGSize = .zero
    @State private var flyFlipped = false
    @State private var throwTick = 0
    @State private var stripWidth: CGFloat = 0
    /// Kde drží prst horní kartu, -1…1 v obou osách (pro náklon a odlesk).
    @State private var touch: CGPoint?
    @State private var pressing = false
    /// Horní karta je otočená rubem nahoru.
    @State private var flipped = false
    /// Karta je dost daleko na to, aby po puštění odletěla.
    @State private var armed = false
    @State private var bursts: [SocialReactionBurst] = []

    /// Kolik karet je v balíčku vidět pod sebou.
    private static let visible = 4

    private var top: SocialReactionEntry? { deck.first.flatMap(entry) }

    private func entry(_ id: String) -> SocialReactionEntry? { entries.first { $0.id == id } }

    var body: some View {
        ZStack {
            backdrop
            if loading && entries.isEmpty {
                ProgressView().tint(.white)
            } else if entries.isEmpty {
                ContentUnavailableView("Zatím bez reakcí", systemImage: "heart", description: Text(failure ?? "Podrž srdíčko a reaguj selfie."))
            } else {
                GeometryReader { geo in
                    let width = min(geo.size.width - 72, geo.size.height * 0.62)
                    ZStack {
                        if deck.isEmpty { finished.transition(.scale(scale: 0.9).combined(with: .opacity)) }
                        ForEach(Array(deck.prefix(Self.visible).enumerated().reversed()), id: \.element) { depth, id in
                            if let entry = entry(id) {
                                card(entry, width: width, depth: depth)
                            }
                        }
                        if let flying, let entry = entry(flying) {
                            flyer(entry, width: width)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .safeAreaInset(edge: .top) { topBar }
        .safeAreaInset(edge: .bottom) { strip }
        .preferredColorScheme(.dark)
        .task { await load() }
        .sensoryFeedback(.impact(weight: .medium), trigger: throwTick)
        .sensoryFeedback(.selection, trigger: armed)
        .sensoryFeedback(.impact(weight: .light), trigger: flipped)
        .onChange(of: deck.first) { _, _ in flipped = false }
    }

    // MARK: Pozadí

    /// Živý gradient v barvě horní reakce, poletující emoji a navrch
    /// rozmazaná fotka horní karty, ať obrazovka hraje její barvou.
    private var backdrop: some View {
        ZStack {
            SocialReactionsAmbient(
                tint: SocialReactionTint.color(for: top?.emoji),
                emojis: Array(Set(entries.map { $0.emoji ?? "❤️" })).sorted(),
                bursts: bursts,
                still: reduceMotion
            )
            if let top, top.hasPhoto {
                SocialReactionPhoto(postID: post.id, reaction: reaction(top))
                    .blur(radius: 70)
                    // Rozmazání se spočítá jednou do textury, prolínání je pak levné.
                    .drawingGroup()
                    .opacity(0.3)
                    .scaleEffect(1.15)
                    .id(top.id)
                    .transition(.opacity)
                    .allowsHitTesting(false)
            }
            LinearGradient(colors: [.black.opacity(0.5), .clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.45), value: deck.first)
    }

    // MARK: Karty

    /// Náklon karty podle jejího id: pokaždé stejný, každá karta jiný.
    private func tilt(_ id: String) -> Double {
        let hash = id.unicodeScalars.reduce(UInt32(5381)) { ($0 &* 33) &+ $1.value }
        let degrees = Double(Int(hash % 17) - 8) // -8° … +8°
        // Žádná karta úplně rovně, ať balíček vypadá rozházeně.
        return abs(degrees) < 3 ? (degrees < 0 ? -3.5 : 3.5) : degrees
    }

    private func card(_ entry: SocialReactionEntry, width: CGFloat, depth: Int) -> some View {
        let isTop = depth == 0
        let moving = isTop ? drag : .zero
        // Čím dál je horní karta tažená, tím víc se karty pod ní posunou nahoru.
        let pull = min(abs(drag.width) / (width * 0.32), 1)
        let level = isTop ? 0 : max(CGFloat(depth) - pull, 0)
        let rotation = tilt(entry.id) * (isTop ? 0.6 : 1) * (isTop ? 1 : Double(level) / Double(depth)) + Double(moving.width / 16)
        let lean = isTop ? (touch ?? .zero) : .zero
        return SocialReactionCard(postID: post.id, entry: entry, reaction: reaction(entry))
            .modifier(SocialCardFlip(angle: isTop && flipped ? 180 : 0, back: SocialReactionCardBack(entry: entry)))
            .overlay { if isTop { sheen(lean) } }
            .frame(width: width)
            // Karta se nakloní k prstu, jako by se pod ním prohnula.
            .rotation3DEffect(.degrees(Double(lean.y) * -9), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            .rotation3DEffect(.degrees(Double(lean.x) * 11), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .scaleEffect((1 - level * 0.045) * (isTop && pressing ? 1.035 : 1))
            .offset(x: moving.width + level * tilt(entry.id) * 1.2, y: moving.height * 0.6 + level * -14)
            .rotationEffect(.degrees(rotation), anchor: .bottom)
            .modifier(SocialIdleFloat(active: isTop && !pressing && !reduceMotion))
            .opacity(depth >= Self.visible - 1 ? 0.6 + 0.4 * Double(pull) : 1)
            .shadow(color: .black.opacity(isTop ? 0.55 : 0.35), radius: isTop ? (pressing ? 40 : 28) : 14, y: isTop ? (pressing ? 26 : 16) : 8)
            .overlay(alignment: .top) {
                if isTop { throwHint.offset(y: -42) }
            }
            .zIndex(Double(Self.visible - depth))
            .allowsHitTesting(isTop)
            .gesture(isTop ? throwGesture(entry.id, width: width) : nil)
            // Odhozenou kartu převezme flyer, z balíčku zmizí beze stopy.
            .transition(.asymmetric(
                insertion: .scale(scale: 1.08).combined(with: .opacity),
                removal: .identity
            ))
            .accessibilityElement(children: .combine)
            .accessibilityAction(named: "Odhodit") { throwCard(entry.id, direction: 1) }
            .accessibilityAction(named: "Otočit") { flip() }
    }

    /// Odhozená karta na cestě z obrazovky. Navazuje přesně na místo,
    /// kde ji prst pustil, a s balíčkem už nic nesdílí.
    private func flyer(_ entry: SocialReactionEntry, width: CGFloat) -> some View {
        SocialReactionCard(postID: post.id, entry: entry, reaction: reaction(entry))
            .modifier(SocialCardFlip(angle: flyFlipped ? 180 : 0, back: SocialReactionCardBack(entry: entry)))
            .frame(width: width)
            .offset(x: flyOffset.width, y: flyOffset.height * 0.6)
            .rotationEffect(.degrees(tilt(entry.id) * 0.6 + Double(flyOffset.width / 16)), anchor: .bottom)
            .shadow(color: .black.opacity(0.55), radius: 28, y: 16)
            .zIndex(100)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .transition(.identity)
    }

    /// Odlesk, který přejíždí po kartě podle prstu.
    private func sheen(_ lean: CGPoint) -> some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: .white.opacity(touch == nil ? 0 : 0.22), location: 0.5),
                .init(color: .clear, location: 1),
            ],
            startPoint: UnitPoint(x: -0.2 - lean.x * 0.5, y: -0.2 - lean.y * 0.5),
            endPoint: UnitPoint(x: 1.0 - lean.x * 0.5, y: 1.0 - lean.y * 0.5)
        )
        .blendMode(.plusLighter)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .allowsHitTesting(false)
    }

    private func flip() {
        withAnimation(.spring(response: 0.55, dampingFraction: 0.72)) { flipped.toggle() }
    }

    /// Šipky nad horní kartou podle směru tahu.
    @ViewBuilder
    private var throwHint: some View {
        let strength = min(abs(drag.width) / 110, 1)
        if strength > 0.05 {
            Image(systemName: drag.width > 0 ? "arrow.right" : "arrow.left")
                .font(.system(size: 15, weight: .black))
                .foregroundStyle(.black)
                .frame(width: 34, height: 34)
                .background(Theme.brand, in: Circle())
                .opacity(strength)
                .scaleEffect(0.7 + strength * 0.3)
        }
    }

    /// Dotyk kartu nadzvedne a nakloní k prstu, klepnutí ji otočí,
    /// tah do strany ji odhodí.
    private func throwGesture(_ id: String, width: CGFloat) -> some Gesture {
        let height = width * 1.42
        return DragGesture(minimumDistance: 0)
            .onChanged { value in
                if !pressing {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { pressing = true }
                }
                let lean = CGPoint(
                    x: min(max(value.location.x / width * 2 - 1, -1), 1),
                    y: min(max(value.location.y / height * 2 - 1, -1), 1)
                )
                withAnimation(.interactiveSpring(response: 0.22, dampingFraction: 0.8)) { touch = lean }
                drag = value.translation
                let far = abs(value.translation.width) > width * 0.32
                if far != armed { armed = far }
            }
            .onEnded { value in
                withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) {
                    pressing = false
                    touch = nil
                }
                armed = false
                let moved = hypot(value.translation.width, value.translation.height)
                if moved < 8 {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { drag = .zero }
                    flip()
                    return
                }
                let far = abs(value.translation.width) > width * 0.32
                let fast = abs(value.predictedEndTranslation.width) > width * 0.9
                if far || fast {
                    throwCard(id, direction: value.translation.width >= 0 ? 1 : -1, lift: value.translation.height)
                } else {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) { drag = .zero }
                }
            }
    }

    /// Karta odletí do strany. Balíček se posune hned, ne až po doletu,
    /// takže další karta vyjíždí nahoru souběžně s letem.
    private func throwCard(_ id: String, direction: CGFloat, lift: CGFloat = 0) {
        guard deck.first == id else { return }
        // Předchozí karta ještě letí: hned ji uklidit, ať se dá házet rychle za sebou.
        flying = nil
        throwTick += 1

        if reduceMotion {
            var plain = Transaction()
            plain.disablesAnimations = true
            withTransaction(plain) { drag = .zero }
            withAnimation(.easeOut(duration: 0.2)) {
                deck.removeAll { $0 == id }
                thrown.append(id)
            }
            return
        }

        let now = Date.now
        bursts.removeAll { now.timeIntervalSince($0.start) > SocialReactionBurst.duration }
        bursts.append(SocialReactionBurst(start: now, emoji: entry(id)?.emoji ?? "❤️", direction: direction))

        // Flyer převezme kartu přesně tam, kde je, a balíček se v témže
        // okamžiku začne posouvat.
        var plain = Transaction()
        plain.disablesAnimations = true
        withTransaction(plain) {
            flyOffset = drag
            flyFlipped = flipped
            flying = id
            drag = .zero
        }
        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
            deck.removeAll { $0 == id }
            thrown.append(id)
        }
        let target = CGSize(width: direction * 760, height: lift * 1.5 - 80)
        withAnimation(.easeIn(duration: 0.32)) {
            flyOffset = target
        } completion: {
            if flying == id { flying = nil }
        }
    }

    /// Poslední odhozená karta zpátky navrch.
    private func undo() {
        guard let id = thrown.popLast() else { return }
        if flying == id { flying = nil }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
            deck.insert(id, at: 0)
        }
    }

    /// Klepnutí na hráče v pásu: jeho karta přijde navrch.
    private func bringToTop(_ id: String) {
        guard deck.first != id else { return }
        if flying == id { flying = nil }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
            deck.removeAll { $0 == id }
            thrown.removeAll { $0 == id }
            deck.insert(id, at: 0)
        }
    }

    private func reshuffle() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.78)) {
            deck = entries.map(\.id)
            thrown = []
        }
    }

    /// Všechny karty odhozené.
    private var finished: some View {
        VStack(spacing: 14) {
            Image(systemName: "rectangle.stack.badge.person.crop")
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(Theme.brand)
            Text(finishedTitle)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
            Button {
                reshuffle()
            } label: {
                Label("Zamíchat znovu", systemImage: "arrow.trianglehead.2.clockwise")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 18)
                    .frame(height: 44)
                    .background(Theme.brand, in: Capsule())
            }
            .buttonStyle(SocialTileStyle())
        }
    }

    private var finishedTitle: String {
        switch entries.count {
        case 1: "To je jediná reakce"
        case 2: "Obě reakce prohlédnuté"
        case 3, 4: "Všechny \(entries.count) reakce prohlédnuté"
        default: "Všech \(entries.count) reakcí prohlédnuto"
        }
    }

    // MARK: Lišty

    private var topBar: some View {
        HStack {
            Button("Zavřít", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .glassEffect(.regular.interactive(), in: .circle)
            Spacer()
            VStack(spacing: 1) {
                Text("Reakce")
                    .font(.system(size: 16, weight: .bold))
                if !entries.isEmpty {
                    Text(deck.isEmpty ? "vše prohlédnuto" : "zbývá \(deck.count) z \(entries.count)")
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.55))
                        .contentTransition(.numericText())
                }
            }
            .foregroundStyle(.white)
            Spacer()
            Button("Vrátit kartu", systemImage: "arrow.uturn.backward") { undo() }
                .labelStyle(.iconOnly)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(thrown.isEmpty ? .white.opacity(0.3) : .white)
                .frame(width: 44, height: 44)
                .glassEffect(.regular.interactive(), in: .circle)
                .disabled(thrown.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .animation(.snappy, value: deck.count)
    }

    /// Všichni, kdo reagovali: navrchu žlutý kroužek, odhození ztlumení.
    @ViewBuilder
    private var strip: some View {
        if !entries.isEmpty {
            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    HStack(spacing: 14) {
                        ForEach(entries) { entry in
                            reactor(entry).id(entry.id)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    // Pár lidí stojí uprostřed, víc jich jde posouvat.
                    .frame(minWidth: stripWidth)
                }
                .scrollBounceBehavior(.basedOnSize)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { stripWidth = $0 }
                .scrollIndicators(.hidden)
                .onChange(of: deck.first) { _, id in
                    guard let id else { return }
                    withAnimation(.snappy) { proxy.scrollTo(id, anchor: .center) }
                }
            }
            .padding(.bottom, 6)
        }
    }

    private func reactor(_ entry: SocialReactionEntry) -> some View {
        let onTop = deck.first == entry.id
        let gone = thrown.contains(entry.id)
        return Button { bringToTop(entry.id) } label: {
            VStack(spacing: 5) {
                SocialAvatar(author: entry.author, size: 50)
                    .padding(3)
                    .overlay(Circle().strokeBorder(onTop ? Theme.brand : .white.opacity(0.15), lineWidth: onTop ? 2.5 : 1))
                    .overlay(alignment: .bottomTrailing) {
                        Text(entry.emoji ?? "❤️")
                            .font(.system(size: 15))
                            .frame(width: 24, height: 24)
                            .background(Color(white: 0.12), in: Circle())
                            .overlay(alignment: .topTrailing) {
                                if entry.hasPhoto {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 7, weight: .black))
                                        .foregroundStyle(.black)
                                        .frame(width: 12, height: 12)
                                        .background(Theme.brand, in: Circle())
                                        .offset(x: 3, y: -3)
                                }
                            }
                            .offset(x: 4, y: 4)
                    }
                Text(entry.mine ? "Ty" : entry.author.first.isEmpty ? entry.author.username : entry.author.first)
                    .font(.system(size: 11, weight: onTop ? .bold : .medium))
                    .foregroundStyle(onTop ? .white : .white.opacity(0.6))
                    .lineLimit(1)
                    .frame(maxWidth: 62)
            }
            .scaleEffect(onTop ? 1.08 : 1)
            .opacity(gone ? 0.35 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: onTop)
            .animation(.easeOut(duration: 0.2), value: gone)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(entry.author.displayName), \(entry.emoji ?? "❤️")")
        .accessibilityAddTraits(onTop ? .isSelected : [])
    }

    private func reaction(_ entry: SocialReactionEntry) -> SocialReaction {
        SocialReaction(author: entry.author, photoKey: entry.photoKey ?? entry.at)
    }

    private func load() async {
        guard let api = SocialAPI() else { loading = false; return }
        do {
            // Nejnovější navrchu.
            entries = try await api.reactions(post.id).sorted { SocialDate.parse($0.at) > SocialDate.parse($1.at) }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.8)) {
                deck = entries.map(\.id)
            }
        } catch {
            failure = error.localizedDescription
        }
        loading = false
    }
}

/// Jedna karta reakce: fotka (nebo velký avatar) a pod ní kdo a jak reagoval.
struct SocialReactionCard: View {
    var postID: String
    var entry: SocialReactionEntry
    var reaction: SocialReaction

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if entry.hasPhoto {
                    SocialReactionPhoto(postID: postID, reaction: reaction)
                } else {
                    ZStack {
                        LinearGradient(colors: [Color(white: 0.17), Color(white: 0.08)], startPoint: .top, endPoint: .bottom)
                        Circle()
                            .fill(Theme.brand.opacity(0.2))
                            .frame(width: 200, height: 200)
                            .blur(radius: 55)
                        SocialAvatar(author: entry.author, size: 130)
                    }
                }
            }
            .aspectRatio(4 / 5, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(alignment: .topTrailing) {
                Text(entry.emoji ?? "❤️")
                    .font(.system(size: entry.hasPhoto ? 30 : 46))
                    .rotationEffect(.degrees(12))
                    .shadow(color: .black.opacity(0.4), radius: 6, y: 3)
                    .padding(12)
            }

            HStack(spacing: 10) {
                SocialAvatar(author: entry.author, size: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.mine ? "Ty" : entry.author.displayName)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                        Text("\(entry.hasPhoto ? "Selfie reakce" : "Reakce \(entry.emoji ?? "❤️")") · \(SocialDate.relative(SocialDate.parse(entry.at), now: context.date))")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5))
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .padding(.top, 12)
            .padding(.bottom, 4)
        }
        .padding(10)
        .background(Color(white: 0.1), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(entry.mine ? Theme.brand.opacity(0.9) : .white.opacity(0.1), lineWidth: entry.mine ? 2 : 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

/// Selfie reakce přes celou plochu karty.
struct SocialReactionPhoto: View {
    var postID: String
    var reaction: SocialReaction
    @State private var data: Data?

    var body: some View {
        Color.white.opacity(0.06)
            .overlay {
                if let data, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    ProgressView().tint(.white)
                }
            }
            .task(id: reaction.photoKey) {
                data = SocialMediaCache.shared.cachedReaction(postID, reaction)
                if data == nil { data = await SocialMediaCache.shared.reaction(postID, reaction) }
            }
    }
}

/// Horní karta v klidu jemně dýchá: trochu se zvedne a pootočí.
struct SocialIdleFloat: ViewModifier {
    var active: Bool

    func body(content: Content) -> some View {
        content.phaseAnimator([false, true]) { view, up in
            view
                .offset(y: active && up ? -6 : 0)
                .rotationEffect(.degrees(active && up ? 0.8 : 0))
        } animation: { _ in
            .easeInOut(duration: 2.2)
        }
    }
}
