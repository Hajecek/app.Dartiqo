import SwiftUI
import UIKit

/// Avatar v hlavičce profilu se při scrollu nahoru zmenšuje, tmavne, rozostřuje
/// a nakonec se jako kapka vsákne do Dynamic Islandu. Při scrollu zpátky z něj zase vykápne.
///
/// Použití: na avatar v obsahu `.islandAvatarAnchor(merge)`, na ScrollView `.islandAvatarScroll(merge)`
/// a nad obrazovku `IslandAvatarOverlay(merge: merge) { stejný avatar }`.
/// Dokud je obsah nahoře, vidíš skutečný avatar (jde na něj klepnout); jakmile se začne scrollovat,
/// schová se a místo něj jede jeho kopie v překryvné vrstvě nad celou obrazovkou.
@Observable @MainActor
final class IslandAvatarMerge {
    /// Kde je avatar teď, v bodech obrazovky.
    private(set) var frame: CGRect = .zero
    /// 0 = avatar v klidu na svém místě, 1 = celý vsáknutý v ostrůvku.
    private(set) var progress: CGFloat = 0
    /// Střed avataru, když je obsah odscrollovaný úplně nahoru.
    @ObservationIgnored private var restMidY: CGFloat?
    @ObservationIgnored private var atTop = true

    func update(frame: CGRect) {
        if self.frame != frame { self.frame = frame }
        if atTop { restMidY = frame.midY }
        recompute()
    }

    func update(atTop: Bool) {
        self.atTop = atTop
        if atTop, frame != .zero { restMidY = frame.midY }
        recompute()
    }

    private func recompute() {
        var value: CGFloat = 0
        if let restMidY, frame != .zero, !atTop {
            let distance = restMidY - IslandGeometry.target.midY
            if distance > 1 { value = min(1, max(0, (restMidY - frame.midY) / distance)) }
        }
        if value != progress { progress = value }
    }
}

/// Kde je Dynamic Island. Na telefonech bez něj se avatar schová nad horní okraj obrazovky.
enum IslandGeometry {
    static let hasIsland: Bool = {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return (scene?.keyWindow?.safeAreaInsets.top ?? 0) >= 51
            && UIDevice.current.userInterfaceIdiom == .phone
    }()

    private static var screenWidth: CGFloat {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return scene?.screen.bounds.width ?? 402
    }

    /// Kreslený ostrůvek je o kousek menší než skutečný, ať se vždy schová v jeho černé.
    static var island: CGRect {
        CGRect(x: (screenWidth - 116) / 2, y: 12, width: 116, height: 34)
    }

    /// Kruh, na který se avatar na konci zmenší: uprostřed ostrůvku, o něco nižší než on.
    static var target: CGRect {
        let size: CGFloat = 30
        let midY: CGFloat = hasIsland ? 29 : -24
        return CGRect(x: screenWidth / 2 - size / 2, y: midY - size / 2, width: size, height: size)
    }
}

extension View {
    /// Avatar v obsahu: hlásí svou polohu a během přechodu se schová (jede místo něj kopie).
    func islandAvatarAnchor(_ merge: IslandAvatarMerge?) -> some View {
        modifier(IslandAvatarAnchor(merge: merge))
    }

    /// Na ScrollView: jen u obsahu úplně nahoře se bere klidová poloha avataru.
    func islandAvatarScroll(_ merge: IslandAvatarMerge) -> some View {
        onScrollGeometryChange(for: Bool.self) { geo in
            geo.contentOffset.y + geo.contentInsets.top <= 0.5
        } action: { _, top in
            merge.update(atTop: top)
        }
    }
}

private struct IslandAvatarAnchor: ViewModifier {
    var merge: IslandAvatarMerge?

    func body(content: Content) -> some View {
        if let merge {
            content
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { merge.update(frame: $0) }
                .opacity(merge.progress > 0 ? 0 : 1)
        } else {
            content
        }
    }
}

/// Kopie avataru nad celou obrazovkou, která se při scrollu vsákne do ostrůvku.
struct IslandAvatarOverlay<Avatar: View>: View {
    var merge: IslandAvatarMerge
    @ViewBuilder var avatar: () -> Avatar
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let p = merge.progress
            if p > 0, p < 1, merge.frame.width > 1 {
                let origin = geo.frame(in: .global).origin
                let frame = merge.frame.offsetBy(dx: -origin.x, dy: -origin.y)
                let target = IslandGeometry.target.offsetBy(dx: -origin.x, dy: -origin.y)
                // Svisle avatar jede s obsahem (na konci je přesně v ostrůvku), vodorovně se stáčí ke středu.
                let x = frame.midX + (target.midX - frame.midX) * Self.ease(p)
                let center = CGPoint(x: x, y: frame.midY)
                let scale = 1 - (1 - target.width / frame.width) * p
                let size = frame.width * scale

                ZStack(alignment: .topLeading) {
                    if IslandGeometry.hasIsland, !reduceMotion, p > 0.2 {
                        IslandAvatarBlob(
                            island: IslandGeometry.island.offsetBy(dx: -origin.x, dy: -origin.y),
                            center: center,
                            diameter: size * 0.9,
                            height: min(geo.size.height, center.y + size / 2 + 40)
                        )
                    }
                    avatar()
                        .frame(width: frame.width, height: frame.height)
                        // Tmavne do černé ostrůvku, ke konci se rozostří a zmizí v kapce.
                        .overlay {
                            Circle()
                                .fill(.black)
                                .opacity(Self.ramp(p, from: 0.35, to: 0.85))
                        }
                        .blur(radius: reduceMotion ? 0 : 7 * Self.ramp(p, from: 0.4, to: 1))
                        .opacity(1 - Self.ramp(p, from: 0.8, to: 0.97))
                        .scaleEffect(scale)
                        .position(center)
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static func ramp(_ p: CGFloat, from: CGFloat, to: CGFloat) -> CGFloat {
        min(1, max(0, (p - from) / (to - from)))
    }

    private static func ease(_ p: CGFloat) -> CGFloat {
        p * p * (3 - 2 * p)
    }
}

/// Ostrůvek a černý kruh pod avatarem jako jedna tekutá hmota (rozmazání + práh alfy):
/// když se přiblíží, natáhne se mezi nimi krk a kruh se do ostrůvku vsákne.
private struct IslandAvatarBlob: View {
    var island: CGRect
    var center: CGPoint
    var diameter: CGFloat
    /// Kreslí se jen pás nahoře, ať rozmazání nestojí výkon přes celou obrazovku.
    var height: CGFloat

    var body: some View {
        Canvas { context, _ in
            context.addFilter(.alphaThreshold(min: 0.5, color: .black))
            context.addFilter(.blur(radius: 9))
            context.drawLayer { layer in
                layer.fill(Path(roundedRect: island, cornerRadius: island.height / 2), with: .color(.black))
                layer.fill(
                    Path(ellipseIn: CGRect(x: center.x - diameter / 2, y: center.y - diameter / 2,
                                           width: diameter, height: diameter)),
                    with: .color(.black)
                )
            }
        }
        .frame(height: max(0, height))
        .frame(maxWidth: .infinity)
    }
}
