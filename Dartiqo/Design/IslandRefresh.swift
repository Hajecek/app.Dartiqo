import SwiftUI
import UIKit

/// Horní okraj obsahu a přetažení dolů.
struct IslandPull: Equatable {
    var top: CGFloat = 0
    var overscroll: CGFloat = 0
}

/// Pull-to-refresh vycházející z Dynamic Islandu: kapka se „gumově“ odtrhne od ostrůvku (rozmazání + práh alfy).
struct IslandPullRefresh: View {
    var progress: CGFloat
    var refreshing: Bool

    /// Střed ostrůvku v bodech obrazovky; kreslený tvar je menší než skutečný, ať se vždy schová v jeho černé.
    /// Na telefonech bez ostrůvku kapka vytéká z horního okraje.
    private var island: CGRect {
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        let top = scene?.keyWindow?.safeAreaInsets.top ?? 0
        let screen = scene?.screen.bounds.width ?? 402
        if top >= 51 {
            return CGRect(x: (screen - 84) / 2, y: 14, width: 84, height: 30)
        }
        return CGRect(x: (screen - 84) / 2, y: -30, width: 84, height: 30)
    }

    private var drop: CGFloat { refreshing ? 1 : progress }
    private let ball: CGFloat = 38
    private var ballCenter: CGPoint {
        CGPoint(x: island.midX, y: island.midY + 6 + drop * 52)
    }


    var body: some View {
        let visible = refreshing || progress > 0
        ZStack(alignment: .topLeading) {
            IslandBlob(island: island, ball: ball, drop: drop, neckShown: !refreshing)
            Group {
                if refreshing {
                    ProgressView()
                        .controlSize(.small)
                        .tint(.white)
                        .environment(\.colorScheme, .dark)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Image(systemName: "arrow.down")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(Theme.brand)
                        .rotationEffect(.degrees(progress >= 1 ? 180 : 0))
                        .opacity(max(0, (progress - 0.45) / 0.4))
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: progress >= 1)
                }
            }
            .frame(width: ball, height: ball)
            .position(ballCenter)
        }
        .opacity(visible ? 1 : 0)
        .animation(.easeOut(duration: 0.2).delay(refreshing ? 0 : 0.35), value: visible)
        .sensoryFeedback(.impact(weight: .light), trigger: progress >= 1) { _, armed in armed }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel("Načítání")
        .accessibilityHidden(!refreshing)
    }
}

/// Ostrůvek a kapka jako jedna „tekutá“ hmota. Animovatelné, ať se kapka po načtení plynule vtáhne zpět.
struct IslandBlob: View, Animatable {
    var island: CGRect
    var ball: CGFloat
    var drop: CGFloat
    var neckShown: Bool

    var animatableData: CGFloat {
        get { drop }
        set { drop = newValue }
    }

    var body: some View {
        Canvas { context, _ in
            let center = CGPoint(x: island.midX, y: island.midY + 6 + drop * 52)
            context.addFilter(.alphaThreshold(min: 0.5, color: .black))
            context.addFilter(.blur(radius: 9))
            context.drawLayer { layer in
                layer.fill(Path(roundedRect: island.insetBy(dx: 4, dy: 0), cornerRadius: island.height / 2), with: .color(.black))
                // Krk mezi ostrůvkem a kapkou: s délkou se ztenčuje, až se kapka odtrhne.
                if neckShown {
                    let neck = max(0, 30 - drop * 26)
                    layer.fill(
                        Path(roundedRect: CGRect(x: island.midX - neck / 2, y: island.midY, width: neck, height: center.y - island.midY), cornerRadius: neck / 2),
                        with: .color(.black)
                    )
                }
                let size = ball * (0.35 + 0.65 * min(1, drop * 1.6))
                layer.fill(
                    Path(ellipseIn: CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)),
                    with: .color(.black)
                )
            }
        }
    }
}


/// Obnova potažením dolů jako na domovské obrazovce: kapka vyteče z Dynamic Islandu,
/// za přetaženým obsahem svítí barva značky. Patří přímo na ScrollView místo `.refreshable`.
private struct IslandRefreshModifier: ViewModifier {
    let action: () async -> Void

    /// Kolik je obsah přetažený dolů pod horní hranou; z toho žlutá za scrollem a kapka.
    @State private var pull = IslandPull()
    @State private var refreshing = false
    /// Prst táhl až na práh: po puštění se spustí obnova.
    @State private var pullArmed = false

    private var pullProgress: CGFloat { min(1, max(0, (pull.overscroll - 8) / 90)) }

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: IslandPull.self) { geo in
                IslandPull(top: geo.contentInsets.top, overscroll: max(0, -(geo.contentOffset.y + geo.contentInsets.top)))
            } action: { _, value in
                if value != pull { pull = value }
            }
            .onScrollPhaseChange { old, new in
                if new == .interacting { pullArmed = false; return }
                if old == .interacting, pullArmed || pullProgress >= 1, !refreshing {
                    start()
                }
                pullArmed = false
            }
            .onChange(of: pullProgress >= 1) { _, full in
                if full { pullArmed = true }
            }
            .background(alignment: .top) {
                // Žlutá za obsahem až po začátek přechodu v hlavičce, ať černá nevykoukne.
                Theme.brand
                    .frame(height: max(0, pull.top + pull.overscroll - HomeHeroBackground.overhang + 2))
                    .frame(maxWidth: .infinity)
                    .ignoresSafeArea()
            }
            .overlay {
                IslandPullRefresh(progress: pullProgress, refreshing: refreshing)
            }
    }

    private func start() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) { refreshing = true }
        Task { @MainActor in
            async let minimum: Void? = try? await Task.sleep(for: .milliseconds(1100))
            await action()
            _ = await minimum
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { refreshing = false }
        }
    }
}

extension View {
    /// Obnova potažením s kapkou z Dynamic Islandu (jako na domovské obrazovce).
    func islandRefresh(_ action: @escaping () async -> Void) -> some View {
        modifier(IslandRefreshModifier(action: action))
    }
}
