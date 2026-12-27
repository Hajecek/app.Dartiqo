import SwiftUI
import UIKit

/// Horní okraj obsahu a přetažení dolů.
struct IslandPull: Equatable {
    var top: CGFloat = 0
    var overscroll: CGFloat = 0
}

/// Geometrie kapky: ostrůvek, velikost kuličky a kam až kapka spadne.
enum IslandDrop {
    static let ball: CGFloat = 38
    static let fall: CGFloat = 52
    /// Pás nahoře, ve kterém se kreslí; rozmazání přes celou obrazovku by každý snímek zbytečně stálo výkon.
    static let band: CGFloat = 150

    /// Ostrůvek v bodech obrazovky; kreslený tvar je menší než skutečný, ať se vždy schová v jeho černé.
    /// Na telefonech bez ostrůvku kapka vytéká z horního okraje.
    @MainActor static var island: CGRect {
        isPhone ? phoneIsland : measured()
    }

    @MainActor private static let isPhone = UIDevice.current.userInterfaceIdiom == .phone
    /// Na telefonu se počítá jednou, ne v každém snímku.
    @MainActor private static let phoneIsland = measured()

    /// Podle okna, ne podle displeje: na iPadu může být okno užší.
    @MainActor private static func measured() -> CGRect {
        let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        let top = window?.safeAreaInsets.top ?? 0
        let width = window?.bounds.width ?? 402
        return CGRect(x: (width - 84) / 2, y: isPhone && top >= 51 ? 14 : -30, width: 84, height: 30)
    }

    @MainActor static func center(_ drop: CGFloat) -> CGPoint {
        CGPoint(x: island.midX, y: island.midY + 6 + drop * fall)
    }
}

/// Pull-to-refresh vycházející z Dynamic Islandu: kapka se „gumově“ odtrhne od ostrůvku (rozmazání + práh alfy).
struct IslandPullRefresh: View {
    var progress: CGFloat
    var armed: Bool
    var refreshing: Bool

    /// Kam kapka sahá: při táhnutí jde za prstem (s lehkým odporem ke konci), při obnově visí dole.
    private var drop: CGFloat {
        refreshing ? 1 : 1 - pow(1 - progress, 1.6)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Na prahu se kapka utrhne už při táhnutí; když prst povolí, zase se přilepí.
            IslandBlob(drop: drop, neck: refreshing || armed ? 0 : 1, tension: refreshing ? 0 : progress)
            // Šipka i kolečko jsou ve stromu pořád: odcházející pohled by zůstal viset dole,
            // zatímco se kapka vtahuje zpět. Takhle jedou s kapkou a jen se prolnou.
            ZStack {
                IslandSpinner(running: refreshing)
                    .scaleEffect(refreshing ? 1 : 0.4)
                    .opacity(refreshing ? 1 : 0)
                Image(systemName: "arrow.down")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(Theme.brand)
                    .rotationEffect(.degrees(armed ? 180 : 0))
                    .scaleEffect(refreshing ? 0.4 : 1)
                    .opacity(refreshing ? 0 : max(0, min(1, (progress - 0.4) / 0.35)))
            }
            .animation(.spring(response: 0.32, dampingFraction: 0.7), value: armed)
            .frame(width: IslandDrop.ball, height: IslandDrop.ball)
            .position(IslandDrop.center(drop))
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: IslandDrop.band, alignment: .top)
        .frame(maxHeight: .infinity, alignment: .top)
        // Bez prolínání celku: v klidu se kapka schová v černé ostrůvku (bez něj nad okrajem obrazovky).
        .sensoryFeedback(.impact(weight: .light), trigger: armed) { _, now in now }
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: refreshing) { was, _ in was }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel("Načítání")
        .accessibilityHidden(!refreshing)
    }
}

/// Ostrůvek a kapka jako jedna „tekutá“ hmota. Všechny tři hodnoty se animují,
/// takže se krk po puštění plynule utrhne a kapka se po načtení vtáhne zpět.
struct IslandBlob: View, Animatable {
    var drop: CGFloat
    /// 1 = kapka visí na krku, 0 = utržená.
    var neck: CGFloat
    /// Napětí při táhnutí: kapka se protahuje dolů, po utržení se zakulatí.
    var tension: CGFloat

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(drop, AnimatablePair(neck, tension)) }
        set {
            drop = newValue.first
            neck = newValue.second.first
            tension = newValue.second.second
        }
    }

    var body: some View {
        Canvas(rendersAsynchronously: true) { context, _ in
            guard drop > 0.001 else { return }
            let island = IslandDrop.island
            let center = IslandDrop.center(drop)
            context.addFilter(.alphaThreshold(min: 0.5, color: .black))
            context.addFilter(.blur(radius: 9))
            context.drawLayer { layer in
                layer.fill(Path(roundedRect: island.insetBy(dx: 4, dy: 0), cornerRadius: island.height / 2), with: .color(.black))
                // Krk mezi ostrůvkem a kapkou: s délkou se ztenčuje a na prahu se pružně utrhne.
                let width = max(0, 30 - drop * 14) * neck
                if width > 0.5 {
                    layer.fill(
                        Path(roundedRect: CGRect(x: island.midX - width / 2, y: island.midY, width: width, height: center.y - island.midY),
                             cornerRadius: width / 2),
                        with: .color(.black)
                    )
                }
                let size = IslandDrop.ball * (0.35 + 0.65 * min(1, drop * 1.6))
                let stretch = 1 + 0.12 * tension * neck
                layer.fill(
                    Path(ellipseIn: CGRect(x: center.x - size / (2 * stretch.squareRoot()),
                                           y: center.y - size * stretch / 2,
                                           width: size / stretch.squareRoot(),
                                           height: size * stretch)),
                    with: .color(.black)
                )
            }
        }
        .frame(height: IslandDrop.band)
    }
}

/// Točící se žlutý oblouček místo systémového kolečka; čas řídí TimelineView, ne nekonečná animace,
/// takže se nemíchá s pohybem kapky.
private struct IslandSpinner: View {
    var running: Bool

    var body: some View {
        TimelineView(.animation(paused: !running)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Circle()
                .trim(from: 0, to: 0.72)
                .stroke(Theme.brand, style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                .frame(width: 17, height: 17)
                .rotationEffect(.degrees(t.truncatingRemainder(dividingBy: 0.75) / 0.75 * 360))
        }
    }
}


/// Obnova potažením dolů jako na domovské obrazovce: kapka vyteče z Dynamic Islandu,
/// za přetaženým obsahem svítí barva značky. Patří přímo na ScrollView místo `.refreshable`.
private struct IslandRefreshModifier: ViewModifier {
    let action: () async -> Void
    /// Volitelně: true, dokud se táhne dolů nebo obnovuje (ať může obrazovka schovat, co by kapka překryla).
    var active: Binding<Bool>?
    /// Žlutá výplň za přetaženým obsahem; obrazovka s pevným pozadím ji vypne.
    var fill = true

    /// Kolik je obsah přetažený dolů pod horní hranou; z toho žlutá za scrollem a kapka.
    @State private var pull = IslandPull()
    @State private var refreshing = false
    /// Prst táhl až na práh; když ho vrátí zpátky nad práh, obnova se zruší.
    @State private var armed = false
    @State private var interacting = false

    private static let threshold: CGFloat = 90

    private var pullProgress: CGFloat { min(1, max(0, (pull.overscroll - 8) / Self.threshold)) }

    func body(content: Content) -> some View {
        content
            .environment(\.islandOverscroll, pull.overscroll)
            .onScrollGeometryChange(for: IslandPull.self) { geo in
                IslandPull(top: geo.contentInsets.top,
                           overscroll: max(0, (-(geo.contentOffset.y + geo.contentInsets.top) * 2).rounded() / 2))
            } action: { _, value in
                guard value != pull else { return }
                pull = value
                updateArm()
            }
            .onScrollPhaseChange { old, new in
                interacting = new == .interacting
                if new == .interacting { return }
                if old == .interacting, armed, !refreshing { start() }
                armed = false
            }
            .background(alignment: .top) {
                // Žlutá za obsahem až po začátek přechodu v hlavičce, ať černá nevykoukne.
                Theme.brand
                    .frame(height: fill ? max(0, pull.top + pull.overscroll - HomeHeroBackground.overhang + 2) : 0)
                    .frame(maxWidth: .infinity)
                    .ignoresSafeArea()
            }
            .overlay {
                IslandPullRefresh(progress: refreshing ? 0 : pullProgress, armed: armed, refreshing: refreshing)
            }
            .onChange(of: refreshing || pull.overscroll > 6) { _, busy in
                guard let active, active.wrappedValue != busy else { return }
                withAnimation(.easeOut(duration: 0.22)) { active.wrappedValue = busy }
            }
    }

    /// Práh s hysterezí: nahodí se na plném tahu, shodí až když prst povolí pod tři čtvrtiny.
    private func updateArm() {
        guard interacting, !refreshing else { return }
        // Pružina s překmitem: krk praskne, kapka se zhoupne a zakulatí.
        if pullProgress >= 1, !armed {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.5)) { armed = true }
        } else if pullProgress < 0.75, armed {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { armed = false }
        }
    }

    private func start() {
        withAnimation(.spring(response: 0.42, dampingFraction: 0.62)) { refreshing = true }
        Task { @MainActor in
            async let minimum: Void? = try? await Task.sleep(for: .milliseconds(900))
            await action()
            _ = await minimum
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { refreshing = false }
        }
    }
}

extension EnvironmentValues {
    /// O kolik je obsah právě přetažený dolů při obnově; pozadí hlavičky se tím drží na místě.
    @Entry var islandOverscroll: CGFloat = 0
}

extension View {
    /// Obnova potažením s kapkou z Dynamic Islandu (jako na domovské obrazovce).
    func islandRefresh(_ action: @escaping () async -> Void) -> some View {
        modifier(IslandRefreshModifier(action: action))
    }

    /// Totéž bez žluté výplně za přetaženým obsahem (obrazovka s vlastním pozadím).
    func islandRefresh(fill: Bool, _ action: @escaping () async -> Void) -> some View {
        modifier(IslandRefreshModifier(action: action, fill: fill))
    }

    /// Totéž, a `active` hlásí, kdy se táhne nebo obnovuje.
    func islandRefresh(active: Binding<Bool>, fill: Bool = true, _ action: @escaping () async -> Void) -> some View {
        modifier(IslandRefreshModifier(action: action, active: active, fill: fill))
    }
}
