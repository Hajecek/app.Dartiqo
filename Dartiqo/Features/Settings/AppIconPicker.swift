import SwiftUI
import UIKit

/// Varianty ikony aplikace. `iconName` je název alternativní ikony v katalogu, `nil` je výchozí ikona.
struct DartiqoIcon: Identifiable, Equatable {
    var id: String
    var title: String
    var detail: String
    var iconName: String?

    var preview: String { "IconPreview-\(id)" }

    static let all: [DartiqoIcon] = [
        DartiqoIcon(id: "Default", title: "Klasik", detail: "Žlutá jako křída na tabuli. S tou Dartiqo začalo.", iconName: nil),
        DartiqoIcon(id: "Night", title: "Noc", detail: "Žluté D na černé. Pro hraní po setmění.", iconName: "AppIcon-Night"),
        DartiqoIcon(id: "Ember", title: "Žár", detail: "Rozžhavená červená, jako po sto osmdesátce.", iconName: "AppIcon-Ember"),
        DartiqoIcon(id: "Chrome", title: "Chrom", detail: "Leštěný kov hrotu šipky.", iconName: "AppIcon-Chrome"),
        DartiqoIcon(id: "Gold", title: "Zlato", detail: "Pro ty, kdo jdou po trofeji.", iconName: "AppIcon-Gold"),
        DartiqoIcon(id: "Ocean", title: "Oceán", detail: "Klidná modř před rozhodujícím legem.", iconName: "AppIcon-Ocean"),
        DartiqoIcon(id: "Mint", title: "Máta", detail: "Svěží zelená jako sukno pod terčem.", iconName: "AppIcon-Mint"),
        DartiqoIcon(id: "Violet", title: "Fialka", detail: "Fialová záře turnajových světel.", iconName: "AppIcon-Violet"),
        DartiqoIcon(id: "Chalk", title: "Křída", detail: "Čistá bílá, černé D.", iconName: "AppIcon-Chalk"),
        DartiqoIcon(id: "Shadow", title: "Stín", detail: "Bílé D v temném přítmí.", iconName: "AppIcon-Shadow")
    ]

    @MainActor
    static var current: DartiqoIcon {
        let name = UIApplication.shared.alternateIconName
        return all.first { $0.iconName == name } ?? all[0]
    }
}

/// Výběr ikony: telefon s velkou ikonou, listování do stran, tečky, název a popis.
struct AppIconPicker: View {
    @EnvironmentObject private var store: AppStore
    /// Vedle seznamu nastavení má stránka vlastní tlačítka, systémová lišta by šla pod celé okno.
    @Environment(\.settingsPlace) private var place
    @State private var selection = DartiqoIcon.current.id
    @State private var current = DartiqoIcon.current.id
    /// Směr posledního přepnutí: 1 = na další ikonu, -1 = na předchozí. Text podle něj odjíždí na správnou stranu.
    @State private var direction: CGFloat = 1
    @State private var applying = false
    @State private var error: String?
    /// Posun prstu při listování ikon, v bodech.
    @State private var drag: CGFloat = 0
    /// Úvodní animace: telefon přijede a ikony se rozsvítí až po otevření stránky.
    @State private var appeared = false

    private static let settle = Animation.spring(response: 0.38, dampingFraction: 0.88)

    private var icons: [DartiqoIcon] { DartiqoIcon.all }

    private var selected: DartiqoIcon { icons.first { $0.id == selection } ?? icons[0] }

    /// Rozložení podle předlohy, v bodech na obrazovce vysoké 874 bodů. Na jiných výškách se škáluje.
    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let k = size.height / 874
            ZStack(alignment: .topLeading) {
                // Telefon a ikony jsou jedna scéna se stejným natočením, ať ikony leží na displeji.
                ZStack(alignment: .topLeading) {
                    PhoneBody(size: size)
                    IconCarousel(icons: icons, selection: $selection, direction: $direction, size: size, drag: $drag)
                        // Ikony se při otevření vynoří z hloubky displeje, chvíli po telefonu.
                        .scaleEffect(appeared ? 1 : 0.82)
                        .opacity(appeared ? 1 : 0)
                        .blur(radius: appeared ? 0 : 8)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.22), value: appeared)
                        // Ikony jsou jen na displeji telefonu, vlevo za rámem mizí.
                        .mask(
                            LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .clear, location: 112 / 402), .init(color: .black, location: 135 / 402)], startPoint: .leading, endPoint: .trailing)
                        )
                        .position(x: size.width / 2, y: 314 * k)
                }
                .frame(width: size.width, height: size.height, alignment: .topLeading)
                // Pohled zleva: levý bok blíž, displej ubíhá doprava do hloubky.
                .rotation3DEffect(
                    .degrees(appeared ? 16 : 38),
                    axis: (x: 0, y: 1, z: 0),
                    anchor: UnitPoint(x: 55 / 402, y: 0.4),
                    perspective: 0.55
                )
                // Při otevření telefon přijede zprava a dotočí se do klidové polohy.
                .offset(x: appeared ? 0 : 90 * k)
                .opacity(appeared ? 1 : 0)
                .animation(.spring(response: 0.75, dampingFraction: 0.86), value: appeared)
                dots
                    .position(x: size.width / 2, y: 593 * k)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.35), value: appeared)
                VStack(spacing: 0) {
                    // Název a popis se při přepnutí vymění posunem ve směru tažení.
                    ZStack {
                        VStack(spacing: 0) {
                            Text(selected.title)
                                .font(.system(size: 38, weight: .black).width(.expanded))
                                .kerning(-1.1)
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Text(selected.detail)
                                .font(.system(size: 15))
                                .foregroundStyle(.white.opacity(0.55))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .padding(.horizontal, 40)
                                .padding(.top, 8)
                        }
                        .id(selection)
                        // Starý text rychle zmizí, nový přijede až potom. Nikdy nejsou vidět oba naráz.
                        .transition(.asymmetric(
                            insertion: .offset(x: 28 * direction)
                                .combined(with: .opacity)
                                .animation(.spring(response: 0.32, dampingFraction: 0.9).delay(0.11)),
                            removal: .opacity
                                .animation(.easeIn(duration: 0.1))
                        ))
                    }
                    .frame(height: 86, alignment: .top)
                    .clipped()
                    // Že je ikona aktivní, říká tlačítko „Používáš“ ve spodní liště.
                }
                .frame(width: size.width)
                .position(x: size.width / 2, y: 702 * k)
                .offset(y: appeared ? 0 : 14)
                .opacity(appeared ? 1 : 0)
                .animation(.spring(response: 0.55, dampingFraction: 0.9).delay(0.3), value: appeared)
            }
            .frame(width: size.width, height: size.height)
            // Listovat jde tažením kdekoli na stránce: přes telefon, tečky i text, ne jen přes řadu ikon.
            .contentShape(Rectangle())
            .gesture(swipe(spacing: 138 * k))
        }
        .ignoresSafeArea()
        .animation(.spring(response: 0.36, dampingFraction: 0.9), value: selection)

        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        // Nativní spodní lišta z Liquid Glass: systém kreslí sklo i tvar tlačítek sám.
        .toolbar {
            if place == nil {
                ToolbarItem(placement: .bottomBar) { resetButton }
                ToolbarSpacer(.flexible, placement: .bottomBar)
                ToolbarItem(placement: .bottomBar) { applyButton }
            }
        }
        .toolbarVisibility(place == nil ? .visible : .automatic, for: .bottomBar)
        .overlay(alignment: .bottom) {
            if place != nil { paneBar }
        }
        .environment(\.colorScheme, .dark)
        .sensoryFeedback(.selection, trigger: selection)
        .onAppear {
            guard !appeared else { return }
            appeared = true
        }
        .alert("Ikonu se nepodařilo změnit", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") {}
        } message: {
            Text(error ?? "")
        }
    }

    private var resetButton: some View {
        Button {
            resetToClassic()
        } label: {
            Label("Klasik", systemImage: "arrow.counterclockwise")
        }
        .disabled(selection == DartiqoIcon.all[0].id)
        .accessibilityLabel("Zpět na klasickou ikonu")
    }

    private var applyButton: some View {
        Button {
            apply(selected)
        } label: {
            Text(selection == current ? "Používáš" : (applying ? "Měním…" : "Použít ikonu"))
                .font(.system(size: 17, weight: .semibold))
                .padding(.horizontal, 6)
        }
        .buttonStyle(.glassProminent)
        .tint(Theme.brand)
        .disabled(selection == current || applying)
    }

    private var paneBar: some View {
        HStack {
            resetButton
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
            Spacer()
            applyButton
        }
        .controlSize(.large)
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .readableWidth()
    }

    private var dots: some View {
        HStack(spacing: 6) {
            ForEach(icons) { icon in
                Capsule()
                    .fill(icon.id == selection ? Color.white : Color.white.opacity(0.28))
                    .frame(width: icon.id == selection ? 18 : 6, height: 6)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: selection)
        .accessibilityHidden(true)
    }

    /// Tažení do stran listuje ikonami. Za první a poslední ikonou pruží, švihnutí přeskočí až tři ikony.
    private func swipe(spacing: CGFloat) -> some Gesture {
        let index = CGFloat(icons.firstIndex { $0.id == selection } ?? 0)
        return DragGesture(minimumDistance: 6)
            .onChanged { value in
                var t = value.translation.width
                let maxRight = index * spacing
                let maxLeft = -(CGFloat(icons.count - 1) - index) * spacing
                if t > maxRight { t = maxRight + rubber(t - maxRight, spacing) }
                if t < maxLeft { t = maxLeft - rubber(maxLeft - t, spacing) }
                drag = t
            }
            .onEnded { value in
                // Cíl podle toho, kam by tažení doletělo, nejvýš tři ikony na jedno švihnutí.
                let predicted = index - value.predictedEndTranslation.width / spacing
                let current = index - value.translation.width / spacing
                var target = max(index - 3, min(index + 3, predicted.rounded()))
                // Krátké pomalé tažení přes čtvrtinu ikony už přepne, ať listování nevyžaduje sílu.
                if target == index, abs(current - index) > 0.25 {
                    target = current > index ? index + 1 : index - 1
                }
                let clamped = Int(max(0, min(CGFloat(icons.count - 1), target)))
                // Nový výběr a vynulování posunu v jedné transakci: ikony jedou plynule z místa, kde je prst pustil.
                withAnimation(Self.settle) {
                    direction = CGFloat(clamped) >= index ? 1 : -1
                    selection = icons[clamped].id
                    drag = 0
                }
            }
    }

    /// Odpor za krajní ikonou: čím dál, tím méně se pohne.
    private func rubber(_ overshoot: CGFloat, _ dimension: CGFloat) -> CGFloat {
        (1 - 1 / (overshoot * 0.55 / dimension + 1)) * dimension
    }

    /// Posune výběr na klasickou ikonu. Potvrzuje se stejně jako ostatní.
    private func resetToClassic() {
        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
            direction = -1
            selection = DartiqoIcon.all[0].id
        }
    }

    private func apply(_ icon: DartiqoIcon) {
        guard UIApplication.shared.supportsAlternateIcons else {
            error = "Tohle zařízení měnit ikonu nedovolí."
            return
        }
        applying = true
        UIApplication.shared.setAlternateIconName(icon.iconName) { failure in
            Task { @MainActor in
                applying = false
                if let failure {
                    error = failure.localizedDescription
                } else {
                    current = icon.id
                    store.tapHaptic(.medium)
                }
            }
        }
    }
}

/// Telefon z předlohy, kreslený přímo v souřadnicích obrazovky 402 × 874 bodů (na jiných rozměrech se škáluje).
/// Rozměry a jasy jsou změřené z předlohy: bok 55–74, horní hrana 84, displej od 102/100, roh ~112,
/// anténa 224–240, tlačítka 390–450 a od 515, telefon dohasíná mezi 450 a 600.
private struct PhoneBody: View {
    var size: CGSize

    var body: some View {
        let kx = size.width / 402
        let ky = size.height / 874
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
                    CGRect(x: x * kx, y: y * ky, width: w * kx, height: h * ky)
                }
                func gray(_ v: Double) -> Color { Color(white: v) }
                func xLoc(_ x: CGFloat) -> CGFloat { (x - 55) / 347 }

                // Bok a horní hrana: kov se světlou linkou u x 70, roh světlý, doprava tmavne.
                let body = Path(roundedRect: rect(55, 84, 560, 720), cornerRadius: 112 * kx, style: .continuous)
                context.fill(body, with: .linearGradient(
                    Gradient(stops: [
                        .init(color: gray(0.32), location: xLoc(55)),
                        .init(color: gray(0.44), location: xLoc(59)),
                        .init(color: gray(0.47), location: xLoc(66)),
                        .init(color: gray(0.58), location: xLoc(70)),
                        .init(color: gray(0.4), location: xLoc(74)),
                        .init(color: gray(0.46), location: xLoc(95)),
                        .init(color: gray(0.27), location: xLoc(140)),
                        .init(color: gray(0.15), location: xLoc(200)),
                        .init(color: gray(0.04), location: xLoc(300)),
                        .init(color: gray(0), location: 1)
                    ]),
                    startPoint: CGPoint(x: 55 * kx, y: 0),
                    endPoint: CGPoint(x: 402 * kx, y: 0)
                ))
                // Roh a horní hrana jsou v předloze tmavší než rovný bok (~0,25 proti 0,5).
                context.drawLayer { layer in
                    layer.clip(to: body)
                    layer.fill(Path(rect(55, 84, 560, 130)), with: .linearGradient(
                        Gradient(stops: [
                            .init(color: .black.opacity(0.55), location: 0),
                            .init(color: .black.opacity(0.45), location: 0.4),
                            .init(color: .clear, location: 1)
                        ]),
                        startPoint: CGPoint(x: 0, y: 84 * ky),
                        endPoint: CGPoint(x: 0, y: 214 * ky)
                    ))
                }
                // Tenký odlesk na vnitřní hraně rámu, nejsilnější v rohu, doprava mizí.
                let rim = Path(roundedRect: rect(70, 86, 550, 720), cornerRadius: 106 * kx, style: .continuous)
                context.stroke(rim, with: .linearGradient(
                    Gradient(stops: [
                        .init(color: gray(0.6), location: 0),
                        .init(color: gray(0.5), location: (140 - 70) / 332),
                        .init(color: gray(0.15), location: (200 - 70) / 332),
                        .init(color: .clear, location: 1)
                    ]),
                    startPoint: CGPoint(x: 70 * kx, y: 0),
                    endPoint: CGPoint(x: 402 * kx, y: 0)
                ), lineWidth: 2 * kx)
                // Anténní proužek přes bok.
                context.fill(Path(rect(55, 224, 20, 16)), with: .color(.black.opacity(0.43)))

                // Čelní sklo a tmavý rámeček kolem displeje.
                let front = Path(roundedRect: rect(74, 88, 540, 716), cornerRadius: 100 * kx, style: .continuous)
                context.fill(front, with: .color(gray(0.012)))
                context.stroke(front, with: .color(.black), lineWidth: 1.5 * kx)

                // Displej: skoro černý, vlevo nahoře rozsvícený na ~0,10.
                let screen = Path(roundedRect: rect(87, 101, 514, 690), cornerRadius: 87 * kx, style: .continuous)
                context.fill(screen, with: .color(gray(0.006)))
                context.drawLayer { layer in
                    layer.clip(to: screen)
                    layer.fill(Path(rect(87, 101, 175, 400)), with: .linearGradient(
                        Gradient(stops: [
                            .init(color: gray(0.08), location: 0),
                            .init(color: gray(0.08), location: (150 - 87) / 175),
                            .init(color: gray(0.08).opacity(0.25), location: (185 - 87) / 175),
                            .init(color: .clear, location: (230 - 87) / 175)
                        ]),
                        startPoint: CGPoint(x: 87 * kx, y: 0),
                        endPoint: CGPoint(x: 262 * kx, y: 0)
                    ))
                    layer.blendMode = .destinationIn
                    layer.fill(Path(rect(87, 101, 175, 400)), with: .linearGradient(
                        Gradient(stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black, location: (370 - 100) / 400),
                            .init(color: .black.opacity(0.3), location: (420 - 100) / 400),
                            .init(color: .clear, location: (470 - 100) / 400)
                        ]),
                        startPoint: CGPoint(x: 0, y: 100 * ky),
                        endPoint: CGPoint(x: 0, y: 500 * ky)
                    ))
                }

                // Boční tlačítka jako na skutečném iPhonu: krátké Action, pod ním hlasitost nahoru a dolů.
                // Stejný titan jako rám, vystupují kousek z boku, nahoře odlesk, dole stín, kolem tenká spára.
                func sideButton(top: CGFloat, length: CGFloat) {
                    let x: CGFloat = 51.5, width: CGFloat = 8.5
                    let face = Path(roundedRect: rect(x, top, width, length), cornerRadius: 3.2 * kx, style: .continuous)
                    // Stín, který tlačítko vrhá na bok pod sebe.
                    context.drawLayer { layer in
                        layer.addFilter(.blur(radius: 2.5 * kx))
                        layer.fill(Path(roundedRect: rect(x + 2, top + 3, width, length), cornerRadius: 3.2 * kx), with: .color(.black.opacity(0.55)))
                    }
                    // Spára mezi tlačítkem a rámem.
                    context.stroke(Path(roundedRect: rect(x - 0.6, top - 0.6, width + 1.2, length + 1.2), cornerRadius: 3.6 * kx, style: .continuous),
                                   with: .color(.black.opacity(0.7)), lineWidth: 1 * kx)
                    // Kovová plocha: zleva světlejší, k tělu tmavne, uprostřed lehký lesk.
                    context.fill(face, with: .linearGradient(
                        Gradient(stops: [
                            .init(color: gray(0.30), location: 0),
                            .init(color: gray(0.56), location: 0.35),
                            .init(color: gray(0.47), location: 0.7),
                            .init(color: gray(0.28), location: 1)
                        ]),
                        startPoint: CGPoint(x: x * kx, y: 0),
                        endPoint: CGPoint(x: (x + width) * kx, y: 0)
                    ))
                    // Odlesk na horní hraně a tmavší spodek.
                    context.fill(face, with: .linearGradient(
                        Gradient(stops: [
                            .init(color: .white.opacity(0.45), location: 0),
                            .init(color: .white.opacity(0.0), location: 0.12),
                            .init(color: .clear, location: 0.8),
                            .init(color: .black.opacity(0.35), location: 1)
                        ]),
                        startPoint: CGPoint(x: 0, y: top * ky),
                        endPoint: CGPoint(x: 0, y: (top + length) * ky)
                    ))
                    // Tenká světlá linka po vnější hraně.
                    context.stroke(Path(rect(x + 0.8, top + 4, 0.1, length - 8)), with: .color(.white.opacity(0.35)), lineWidth: 0.9 * kx)
                }
                sideButton(top: 330, length: 46)   // Action
                sideButton(top: 410, length: 76)   // hlasitost +
                sideButton(top: 506, length: 76)   // hlasitost −
            }

        }
        // Kreslí se širší než obrazovka: po natočení do perspektivy se pravý okraj přiblíží
        // a telefon i displej musí pořád sahat až za okraj obrazovky, jinak je vidět useknutá hrana.
        .frame(width: size.width * 1.5, height: size.height, alignment: .topLeading)
        // Celý telefon dohasíná jako v předloze: plný do ~450, na 500 asi 60 %, na 600 nic.
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0),
                    .init(color: .black, location: 450 / 874),
                    .init(color: .black.opacity(0.6), location: 500 / 874),
                    .init(color: .black.opacity(0.3), location: 550 / 874),
                    .init(color: .clear, location: 600 / 874)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Ikony uvnitř telefonu: vybraná ostře uprostřed, sousední vedle rozostřené jako v hloubce ostrosti.
private struct IconCarousel: View {
    var icons: [DartiqoIcon]
    @Binding var selection: String
    @Binding var direction: CGFloat
    var size: CGSize
    /// Posun prstu v bodech. Gesto je na celé horní části obrazovky v `AppIconPicker`, sem jen přichází posun.
    @Binding var drag: CGFloat

    var body: some View {
        let k = size.height / 874
        let spacing = 138 * k
        let index = CGFloat(icons.firstIndex { $0.id == selection } ?? 0)
        let position = index - drag / spacing
        ZStack {
            ForEach(Array(icons.enumerated()), id: \.element.id) { offset, icon in
                let distance = CGFloat(offset) - position
                if abs(distance) < 2.2 {
                    // Předloha: soused je o ~10 % menší a rozostřený, ale stejně jasný.
                    GlossyIcon(icon: icon, side: 96 * k)
                        .scaleEffect(1 - min(1, abs(distance)) * 0.1)
                        .blur(radius: min(1, abs(distance)) * 5)
                        .offset(x: distance * spacing)
                        .zIndex(-Double(abs(distance)))
                }
            }
        }
        .frame(width: size.width, height: 200 * k)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ikona \(icons.first { $0.id == selection }?.title ?? "")")
        .accessibilityAdjustableAction { adjustment in
            let current = Int(index)
            let next = adjustment == .increment ? current + 1 : current - 1
            if icons.indices.contains(next) {
                direction = next >= current ? 1 : -1
                selection = icons[next].id
            }
        }
    }
}

/// Ikona s objemem: odlesk zleva shora, tmavší spodní hrana a hluboký stín.
private struct GlossyIcon: View {
    var icon: DartiqoIcon
    var side: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: side * 0.225, style: .continuous)
        VStack(spacing: side * 0.125) {
            Image(icon.preview)
                .resizable()
                .scaledToFill()
                .frame(width: side, height: side)
                .overlay {
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.28), location: 0),
                            .init(color: .white.opacity(0.06), location: 0.35),
                            .init(color: .clear, location: 0.55),
                            .init(color: .black.opacity(0.28), location: 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.05), .black.opacity(0.4)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 1
                    )
                }
                .shadow(color: .black.opacity(0.7), radius: side * 0.12, y: side * 0.1)
                // Jen ikona se lehce natočí jako telefon, popisek zůstane rovně.
                .rotation3DEffect(.degrees(12), axis: (x: 0, y: 1, z: 0), anchor: .center, perspective: 0.4)
            Text("Dartiqo")
                .font(.system(size: side * 0.19, weight: .medium))
                .frame(height: side * 0.22)
                .foregroundStyle(.white)
        }

    }
}

#if DEBUG
#Preview {
    NavigationStack { AppIconPicker() }.dartiqoPreview()
}
#endif
