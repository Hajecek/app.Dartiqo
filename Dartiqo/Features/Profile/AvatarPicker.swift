import SwiftUI
import PhotosUI
import UIKit

/// Jedna volba avataru v nabídce.
struct AvatarOption: Identifiable, Equatable {
    enum Kind: Equatable {
        /// Současná vlastní fotka.
        case photo
        /// Iniciály, tedy žádná fotka.
        case initials
        /// Vlastní obrázek z galerie.
        case gallery
        /// Kreslený avatar ze systémového symbolu.
        case symbol(String)
    }

    var id: String
    var kind: Kind
    var title: String
    var detail: String

    /// Kreslené avatary. Ukládají se jako obrázek profilové fotky, takže je uvidí i web.
    static let symbols: [AvatarOption] = [
        AvatarOption(id: "hare", kind: .symbol("hare.fill"), title: "Rychlý zajíc", detail: "Tři šipky dřív, než se nadechneš"),
        AvatarOption(id: "tortoise", kind: .symbol("tortoise.fill"), title: "Klidná želva", detail: "Pomalu, ale vždycky do dvojky"),
        AvatarOption(id: "cat", kind: .symbol("cat.fill"), title: "Kočka na lovu", detail: "Číhá na každou šestnáctku"),
        AvatarOption(id: "dog", kind: .symbol("dog.fill"), title: "Věrný pes", detail: "Hraje každý večer, za každého počasí"),
        AvatarOption(id: "bird", kind: .symbol("bird.fill"), title: "Orlí oko", detail: "Vidí trojitou dvacítku i potmě"),
        AvatarOption(id: "fish", kind: .symbol("fish.fill"), title: "Velká ryba", detail: "Hraje jen o velké body"),
        AvatarOption(id: "lizard", kind: .symbol("lizard.fill"), title: "Chameleon", detail: "Přizpůsobí se každé hře"),
        AvatarOption(id: "bear", kind: .symbol("teddybear.fill"), title: "Medvěd", detail: "Silné ruce, klidná hlava"),
        AvatarOption(id: "ladybug", kind: .symbol("ladybug.fill"), title: "Beruška", detail: "Nosí štěstí do rozhodujícího legu")
    ]
}

/// Plovoucí karta „Vyber si avatar“: karusel avatarů, uložení a náhodný výběr zatřesením.
struct AvatarPicker: View {
    @EnvironmentObject private var store: AppStore
    @Binding var isPresented: Bool
    /// Poloha avataru v profilu na obrazovce. Karta z něj vyroste a zpátky se do něj stáhne.
    var source: CGRect
    /// 0 = kolečko avataru v profilu, 1 = celá karta.
    @State private var morph: CGFloat = 0
    /// Rozmazání profilu za kartou.
    @State private var blurred = false
    /// Poloha hotové karty, změřená z rozvržení.
    @State private var cardFrame: CGRect = .zero
    @State private var closing = false
    /// Avatar zarovnaný uprostřed scrollu.
    @State private var scrollID: String?
    /// Plynulá poloha scrollu v počtu avatarů, z ní se počítá zvětšení a jas.
    @State private var position: CGFloat = 0
    @State private var shown = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var showingLibrary = false
    /// Obrázek vybraný z galerie, zatím neuložený.
    @State private var picked: UIImage?
    @State private var saving = false

    private var options: [AvatarOption] {
        var list: [AvatarOption] = []
        let hasOwnPhoto = store.profile?.photoJPEG != nil && store.profile?.avatarID == nil
        if hasOwnPhoto {
            list.append(AvatarOption(id: "photo", kind: .photo, title: "Tvoje fotka", detail: "Současná profilová fotka"))
        }
        if picked != nil {
            list.insert(AvatarOption(id: "gallery", kind: .gallery, title: "Nová fotka", detail: "Vybraná z galerie"), at: 0)
        }
        list.append(AvatarOption(id: "initials", kind: .initials, title: "Iniciály", detail: "První písmena tvého jména"))
        return list + AvatarOption.symbols
    }

    private var index: Int { options.firstIndex { $0.id == scrollID } ?? 0 }
    private var selected: AvatarOption { options[min(index, options.count - 1)] }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            // Poloha avataru převedená do souřadnic téhle vrstvy.
            let origin = proxy.frame(in: .global).origin
            let from = source.offsetBy(dx: -origin.x, dy: -origin.y)
            ZStack(alignment: .bottom) {
                // Rozmazané a ztmavené pozadí profilu.
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(Color.black.opacity(0.45))
                    .ignoresSafeArea()
                    .opacity(blurred ? 1 : 0)
                    .onTapGesture { close() }
                    .accessibilityHidden(true)

                // Hotová karta se jen rozvrhne a změří. Kreslí ji morf níž.
                card(width: size.width)
                    .padding(.horizontal, 9)
                    .padding(.bottom, 9)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("avatarPicker")) } action: { frame in
                        cardFrame = frame.insetBy(dx: 9, dy: 0).offsetBy(dx: 0, dy: 0)
                        cardFrame.size.height -= 9
                        if !shown && !closing { open() }
                    }
                    .opacity(0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)

                if cardFrame != .zero {
                    AvatarMorph(progress: morph, from: from, to: cardFrame) {
                        card(width: size.width)
                    } avatar: {
                        AvatarFace(option: selected, focus: 1, picked: picked)
                    }
                    .allowsHitTesting(shown && !closing)
                }
            }
            .frame(width: size.width, height: size.height)
            .coordinateSpace(.named("avatarPicker"))
        }
        // Vrstva přes celou obrazovku, ať rozostření i karta sahají až k dolnímu okraji.
        .ignoresSafeArea()
        .background(ShakeDetector { randomize() })
        .photosPicker(isPresented: $showingLibrary, selection: $pickerItem, matching: .images)
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                guard let data = try? await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else { return }
                picked = image
                withAnimation(.spring(response: 0.4, dampingFraction: 0.86)) { scrollID = "gallery" }
            }
        }
        .onAppear {
            scrollID = options[startIndex].id
        }
        .sensoryFeedback(.selection, trigger: scrollID)
    }

    /// Výchozí volba: to, co má hráč teď nastavené.
    private var startIndex: Int {
        let list = options
        if let id = store.profile?.avatarID, let match = list.firstIndex(where: { $0.id == id }) { return match }
        if store.profile?.photoJPEG != nil, let photo = list.firstIndex(where: { $0.kind == .photo }) { return photo }
        return list.firstIndex { $0.kind == .initials } ?? 0
    }

    // MARK: Karta

    private func card(width: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("Vyber si avatar")
                    .font(.system(size: 25, weight: .black).width(.expanded))
                    .kerning(-0.8)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 12)
                Button {
                    close()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(Color(white: 0.22), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Zavřít")
            }
            .padding(.leading, 22)
            .padding(.trailing, 16)
            .padding(.top, 22)

            carousel(width: width - 18)
                .frame(height: 190)
                .padding(.top, 34)

            ZStack {
                VStack(spacing: 8) {
                    Text(selected.title.uppercased())
                        .font(.system(size: 26, weight: .black).width(.expanded))
                        .kerning(-0.6)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                    Text(selected.detail)
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.45))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
                .padding(.horizontal, 28)
                .id(selected.id)
                .transition(.asymmetric(
                    insertion: .opacity.animation(.easeOut(duration: 0.22).delay(0.08)),
                    removal: .opacity.animation(.easeIn(duration: 0.08))
                ))
            }
            .frame(height: 104, alignment: .top)
            .padding(.top, 26)

            HStack(spacing: 10) {
                // Vlastní fotka z galerie, hned vedle uložení.
                Button {
                    showingLibrary = true
                } label: {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(Color(white: 0.2), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Vybrat fotku z galerie")

                Button(action: primaryAction) {
                    Text(saving ? "Ukládám…" : "Uložit")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.white, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(saving)
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)

            Text("Zatřes telefonem pro náhodný výběr")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.4))
                .padding(.top, 16)
                .padding(.bottom, 30)
        }
        .frame(maxWidth: .infinity)
        .environment(\.colorScheme, .dark)
    }


    // MARK: Karusel

    /// Nativní vodorovný scroll: táhne se plynule prstem a dobíhá na nejbližší avatar.
    private func carousel(width: CGFloat) -> some View {
        let spacing: CGFloat = 142
        let list = options
        return ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(Array(list.enumerated()), id: \.element.id) { offset, option in
                    let focus = max(0, 1 - abs(CGFloat(offset) - position))
                    AvatarFace(option: option, focus: focus, picked: picked)
                        .frame(width: spacing)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.86)) { scrollID = option.id }
                        }
                        .id(option.id)
                }
            }
            .scrollTargetLayout()
        }
        .scrollIndicators(.hidden)
        .scrollTargetBehavior(.viewAligned(limitBehavior: .alwaysByOne))
        .scrollPosition(id: $scrollID, anchor: .center)
        .contentMargins(.horizontal, (width - spacing) / 2, for: .scrollContent)
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            (geometry.contentOffset.x + geometry.contentInsets.leading) / spacing
        } action: { _, value in
            position = value
        }
        .frame(width: width)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Avatar \(selected.title)")
        .accessibilityAdjustableAction { adjustment in
            let next = adjustment == .increment ? index + 1 : index - 1
            if list.indices.contains(next) { scrollID = list[next].id }
        }
    }

    // MARK: Akce

    private func primaryAction() {
        let option = selected
        switch option.kind {
        case .photo:
            close()
        case .initials:
            store.setAvatar(nil, id: nil)
            store.tapHaptic(.medium)
            close()
        case .gallery:
            guard let picked else {
                showingLibrary = true
                return
            }
            store.setAvatar(picked, id: nil)
            store.tapHaptic(.medium)
            close()
        case .symbol(let name):
            saving = true
            let image = AvatarArtwork.render(symbol: name)
            store.setAvatar(image, id: option.id)
            store.tapHaptic(.medium)
            saving = false
            close()
        }
    }

    /// Zatřesení vybere náhodný kreslený avatar.
    private func randomize() {
        let list = options
        let candidates = list.indices.filter {
            if case .symbol = list[$0].kind { return $0 != index }
            return false
        }
        guard let next = candidates.randomElement() else { return }
        store.tapHaptic(.heavy)
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { scrollID = list[next].id }
    }

    /// Podle předlohy: kolečko avataru vyjede dolů a rozteče se do karty s lehkým dokmitem.
    private func open() {
        shown = true
        withAnimation(.easeOut(duration: 0.22)) { blurred = true }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.78)) { morph = 1 }
    }

    /// Zpátky: obsah zmizí, karta se stáhne do kolečka, to odletí k fotce v profilu, pak se rozostření rozplyne.
    private func close() {
        guard !closing else { return }
        closing = true
        withAnimation(.spring(response: 0.46, dampingFraction: 0.92)) {
            morph = 0
        } completion: {
            withAnimation(.easeOut(duration: 0.28)) { blurred = false } completion: {
                isPresented = false
            }
        }
    }
}

/// Avatar v karuselu: vybraný je velký v tmavém kruhu, sousedé jen šedá kresba.
private struct AvatarFace: View {
    @EnvironmentObject private var store: AppStore
    var option: AvatarOption
    /// 1 = vybraný uprostřed, 0 = soused.
    var focus: CGFloat
    var picked: UIImage?

    private let circle: CGFloat = 142

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(colors: [Color(white: 0.24), Color(white: 0.15)], center: UnitPoint(x: 0.4, y: 0.3), startRadius: 0, endRadius: circle * 0.7)
                )
                .overlay(Circle().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
                .shadow(color: .black.opacity(0.55), radius: 18, y: 12)
                .frame(width: circle, height: circle)
                .opacity(focus)
                .scaleEffect(0.6 + 0.4 * focus)
            content
        }
        .frame(width: circle, height: circle)
    }

    @ViewBuilder
    private var content: some View {
        let tint = Color(white: 0.55 + 0.45 * focus)
        switch option.kind {
        case .photo:
            if let image = ProfilePhoto.image(store.profile?.photoJPEG) {
                photo(image)
            }
        case .gallery:
            if let picked {
                photo(picked)
            } else {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 34 + 22 * focus, weight: .semibold))
                    .foregroundStyle(tint)
            }
        case .initials:
            Text(ProfileBadge.initials(store.profile?.name))
                .font(.system(size: 30 + 30 * focus, weight: .black).width(.expanded))
                .kerning(-1)
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(width: circle * (0.45 + 0.4 * focus))
        case .symbol(let name):
            Image(systemName: name)
                .font(.system(size: 34 + 30 * focus, weight: .semibold))
                .foregroundStyle(tint)
        }
    }

    private func photo(_ image: UIImage) -> some View {
        let side = 54 + (circle - 54) * focus
        return Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(width: side, height: side)
            .clipShape(Circle())
            .saturation(0.4 + 0.6 * focus)
            .opacity(0.6 + 0.4 * focus)
    }
}

/// Obrázek kresleného avataru pro profilovou fotku: bílý symbol na tmavém kruhu.
@MainActor
enum AvatarArtwork {
    static func render(symbol: String) -> UIImage? {
        let view = ZStack {
            RadialGradient(colors: [Color(white: 0.26), Color(white: 0.12)], center: UnitPoint(x: 0.4, y: 0.3), startRadius: 0, endRadius: 360)
            Image(systemName: symbol)
                .font(.system(size: 230, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: 512, height: 512)
        .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        return renderer.uiImage
    }
}

/// Zachytí zatřesení telefonem.
private struct ShakeDetector: UIViewRepresentable {
    var onShake: () -> Void

    func makeUIView(context: Context) -> ShakeView {
        let view = ShakeView()
        view.onShake = onShake
        return view
    }

    func updateUIView(_ uiView: ShakeView, context: Context) {
        uiView.onShake = onShake
    }

    final class ShakeView: UIView {
        var onShake: (() -> Void)?
        override var canBecomeFirstResponder: Bool { true }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { DispatchQueue.main.async { self.becomeFirstResponder() } }
        }
        override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
            if motion == .motionShake { onShake?() }
        }
    }
}

/// Tvar mezi kolečkem avataru a kartou. Rámeček, poloměr rohů a obsah se počítají z jednoho čísla,
/// takže kolečko plynule vyjede, rozteče se do karty a zase se do kolečka stáhne.
private struct AvatarMorph<Card: View, Avatar: View>: View, Animatable {
    var progress: CGFloat
    var from: CGRect
    var to: CGRect
    @ViewBuilder var card: Card
    @ViewBuilder var avatar: Avatar

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        // Ve videu jde kolečko nejdřív dolů a teprve pak se roztáhne do šířky.
        let p = min(1.06, max(-0.02, progress))
        let grow = smooth((p - 0.12) / 0.88)
        let travel = smooth(p / 0.7)
        let side = from.width + (min(to.width, to.height) * 0.62 - from.width) * min(1, travel) * (1 - grow)
        let ball = CGRect(
            x: from.midX + (to.midX - from.midX) * travel - side / 2,
            y: from.midY + (to.midY - 40 - from.midY) * travel - side / 2,
            width: side,
            height: side
        )
        let frame = CGRect(
            x: ball.minX + (to.minX - ball.minX) * grow,
            y: ball.minY + (to.minY - ball.minY) * grow,
            width: ball.width + (to.width - ball.width) * grow,
            height: ball.height + (to.height - ball.height) * grow
        )
        // Dokmit pružiny nad 1 jen trochu přifoukne kartu, nepřesune ji.
        let overshoot = max(0, progress - 1)
        let shown = frame.insetBy(dx: -overshoot * 30, dy: -overshoot * 30)
        let radius = min(shown.width, shown.height) / 2 * (1 - grow) + 46 * grow
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let contentAlpha = smooth((progress - 0.62) / 0.3)
        let avatarAlpha = 1 - smooth((progress - 0.15) / 0.35)

        ZStack(alignment: .topLeading) {
            shape
                .fill(Color(white: 0.09))
                .overlay(shape.strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
                .shadow(color: .black.opacity(0.4 * Double(grow)), radius: 30, y: 10)
                .frame(width: shown.width, height: shown.height)
                .offset(x: shown.minX, y: shown.minY)

            avatar
                .scaleEffect(max(0.2, side / 142))
                .frame(width: shown.width, height: shown.height)
                .offset(x: shown.minX, y: shown.minY)
                .opacity(avatarAlpha)

            card
                .frame(width: to.width + 18)
                .padding(.horizontal, -9)
                .scaleEffect(0.94 + 0.06 * contentAlpha, anchor: .top)
                .offset(x: to.minX, y: to.minY)
                .opacity(contentAlpha)
                .mask {
                    shape
                        .frame(width: shown.width, height: shown.height)
                        .offset(x: shown.minX, y: shown.minY)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func smooth(_ x: CGFloat) -> CGFloat {
        let t = min(1, max(0, x))
        return t * t * (3 - 2 * t)
    }
}
