import Combine
import SwiftUI
import UIKit

/// Krátké potvrzení z Dynamic Islandu („Uloženo“): z ostrůvku vyteče kapka, roztáhne se na pilulku s textem
/// a po chvíli se zase vtáhne zpátky. Kreslí se ve vlastním okně, aby byla vidět i nad otevřeným listem; dotyky propouští.
@MainActor
final class IslandToast: ObservableObject {
    static let shared = IslandToast()

    @Published private(set) var text = ""
    /// Kapka je venku; obrazovka pod ní může schovat, co by překryla.
    @Published private(set) var visible = false
    /// 0 = schovaná v ostrůvku, 1 = visí pod ním.
    @Published fileprivate var drop: CGFloat = 0
    /// 0 = kulička, 1 = roztažená pilulka.
    @Published fileprivate var open: CGFloat = 0

    private var window: UIWindow?
    private var task: Task<Void, Never>?

    /// Další zpráva během zobrazené jen vymění text a prodlouží čas.
    func show(_ message: String) {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive }),
              let key = scene.keyWindow else { return }
        if window == nil {
            let w = UIWindow(windowScene: scene)
            w.windowLevel = .normal + 1
            w.backgroundColor = .clear
            w.isUserInteractionEnabled = false
            let host = IslandToastHost(rootView: IslandToastView(toast: self))
            host.view.backgroundColor = .clear
            host.safeAreaRegions = []
            w.rootViewController = host
            window = w
        }
        // Stavový řádek má zůstat stejně světlý nebo tmavý jako v appce pod oknem
        var top = key.rootViewController
        while let next = top?.presentedViewController { top = next }
        window?.overrideUserInterfaceStyle = (top?.traitCollection ?? key.traitCollection).userInterfaceStyle
        if let host = window?.rootViewController as? IslandToastHost, window?.isHidden != false, let style = scene.statusBarManager?.statusBarStyle { host.style = style }
        window?.isHidden = false

        UIAccessibility.post(notification: .announcement, argument: message)
        task?.cancel()
        task = Task { await run(message) }
    }

    private func run(_ message: String) async {
        let calm = UIAccessibility.isReduceMotionEnabled
        withAnimation(visible ? .snappy(duration: 0.25) : nil) { text = message }
        visible = true
        // První snímek okna s kapkou schovanou v ostrůvku
        try? await Task.sleep(for: .milliseconds(40))
        guard !Task.isCancelled else { return }
        withAnimation(calm ? .easeOut(duration: 0.2) : .spring(duration: 0.42, bounce: 0.3)) { drop = 1 }
        try? await Task.sleep(for: .milliseconds(calm ? 0 : 170))
        guard !Task.isCancelled else { return }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        withAnimation(calm ? .easeOut(duration: 0.2) : .spring(duration: 0.45, bounce: 0.28)) { open = 1 }
        try? await Task.sleep(for: .milliseconds(1500))
        guard !Task.isCancelled else { return }
        withAnimation(.smooth(duration: 0.26)) { open = 0 }
        try? await Task.sleep(for: .milliseconds(170))
        guard !Task.isCancelled else { return }
        withAnimation(.smooth(duration: 0.34)) { drop = 0 }
        try? await Task.sleep(for: .milliseconds(340))
        guard !Task.isCancelled else { return }
        visible = false
        window?.isHidden = true
        window = nil
    }
}

/// Převezme styl stavového řádku obrazovky pod sebou, jinak by s oknem přeblikl.
private final class IslandToastHost: UIHostingController<IslandToastView> {
    var style: UIStatusBarStyle = .default { didSet { setNeedsStatusBarAppearanceUpdate() } }
    override var preferredStatusBarStyle: UIStatusBarStyle { style }
}

private struct IslandToastView: View {
    @ObservedObject var toast: IslandToast
    @State private var width: CGFloat = 120

    var body: some View {
        ZStack(alignment: .topLeading) {
            IslandPill(drop: toast.drop, open: toast.open, width: width)
            Label {
                Text(toast.text).contentTransition(.opacity)
            } icon: {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.brand)
            }
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .padding(.horizontal, 16)
            .frame(height: IslandDrop.ball)
            .fixedSize()
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .scaleEffect(0.7 + 0.3 * toast.open)
            .opacity(Double(max(0, toast.open * 1.6 - 0.6)))
            .position(IslandDrop.center(toast.drop))
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: IslandDrop.band, alignment: .top)
        .frame(maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .environment(\.colorScheme, .dark)
    }
}

/// Ostrůvek, krk a pilulka jako jedna tekutá hmota (rozmazání + práh alfy). Na černém pozadí ji drží tenký obrys.
private struct IslandPill: View, Animatable {
    var drop: CGFloat
    var open: CGFloat
    var width: CGFloat

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(drop, AnimatablePair(open, width)) }
        set { drop = newValue.first; open = newValue.second.first; width = newValue.second.second }
    }

    var body: some View {
        let island = IslandDrop.island
        let center = IslandDrop.center(drop)
        let ball = IslandDrop.ball * (0.35 + 0.65 * min(1, max(0, drop) * 1.6))
        let w = ball + (max(width, ball) - ball) * max(0, open)
        let pill = CGRect(x: center.x - w / 2, y: center.y - ball / 2, width: w, height: ball)
        Canvas { context, _ in
            guard drop > 0.001 else { return }
            context.drawLayer { goo in
                goo.addFilter(.alphaThreshold(min: 0.5, color: .black))
                goo.addFilter(.blur(radius: 9))
                goo.drawLayer { layer in
                    layer.fill(Path(roundedRect: island.insetBy(dx: 4, dy: 0), cornerRadius: island.height / 2), with: .color(.black))
                    // Krk se ke konci pádu utrhne
                    let neck = max(0, 30 * (1 - max(0, drop) * 1.15))
                    if neck > 0.5 {
                        layer.fill(Path(roundedRect: CGRect(x: island.midX - neck / 2, y: island.midY, width: neck, height: max(0, center.y - island.midY)), cornerRadius: neck / 2),
                                   with: .color(.black))
                    }
                    layer.fill(Path(roundedRect: pill, cornerRadius: ball / 2), with: .color(.black))
                }
            }
            let edge = min(1, max(0, open))
            context.stroke(Path(roundedRect: pill.insetBy(dx: 0.5, dy: 0.5), cornerRadius: ball / 2), with: .color(.white.opacity(0.16 * edge)), lineWidth: 1)
        }
        .frame(height: IslandDrop.band)
        .accessibilityHidden(true)
    }
}
