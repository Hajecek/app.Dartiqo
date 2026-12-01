import SwiftUI

/// Vlastní zoom profilu z avataru na domovské obrazovce.
/// Na rozdíl od systémového zoomu zůstává zavírací X pevně na místě avataru,
/// karta jde za prstem a při zavření se stáhne do kolečka avataru.
@Observable
final class ProfileZoom {
    enum Source: Hashable { case toolbar, card }

    /// Polohy avatarů na obrazovce, ze kterých profil vyjíždí.
    var sources: [Source: CGRect] = [:]
    var source: Source = .toolbar
    /// Karta je na obrazovce, i během zavírací animace.
    private(set) var visible = false
    /// Poloha karty na obrazovce.
    var rect: CGRect = .zero
    var screen: CGSize = .zero
    /// Prst táhne kartu dolů.
    private(set) var dragging = false
    /// 0 = profil přes celou obrazovku, 1 = karta stažená na maximum.
    private(set) var dragProgress: CGFloat = 0
    /// Kořen profilu je vidět (není otevřená podstránka).
    var rootVisible = true
    /// Čísla do profilu spočítaná předem, když je domovská obrazovka v klidu.
    var summary: ProfileSummary?

    private var dragAnchor: CGPoint = .zero
    private var opening = false
    private static let minDragScale: CGFloat = 0.5

    var sourceRect: CGRect {
        if let rect = sources[source], rect.width > 0 { return rect }
        if let rect = sources[.toolbar], rect.width > 0 { return rect }
        return CGRect(x: max(0, screen.width - 62), y: 64, width: 40, height: 40)
    }

    var toolbarRect: CGRect {
        if let rect = sources[.toolbar], rect.width > 0 { return rect }
        return CGRect(x: max(0, screen.width - 62), y: 64, width: 40, height: 40)
    }

    var fullRect: CGRect { CGRect(origin: .zero, size: screen) }

    // MARK: Otevření a zavření

    func present() {
        dragging = false
        dragProgress = 0
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            rect = sourceRect
            visible = true
        }
        opening = true
    }

    /// Zoom se rozjede až po prvním vykreslení profilu. Jinak by první těžký snímek animaci přeskočil.
    func cardDidAppear() {
        guard opening else { return }
        DispatchQueue.main.async {
            guard self.opening else { return }
            self.opening = false
            withAnimation(.spring(response: 0.46, dampingFraction: 0.86)) {
                self.rect = self.fullRect
            }
        }
    }

    func dismiss(stillClosed: @escaping () -> Bool, completion: @escaping () -> Void) {
        dragging = false
        opening = false
        withAnimation(.spring(response: 0.4, dampingFraction: 0.9), completionCriteria: .logicallyComplete) {
            rect = sourceRect
            dragProgress = 1
        } completion: {
            guard stillClosed() else { return }
            self.visible = false
            self.dragProgress = 0
            completion()
        }
    }

    // MARK: Tah

    func dragChanged(start: CGPoint, translation: CGSize) {
        if !dragging {
            dragging = true
            dragAnchor = start
        }
        let dy = max(0, translation.height)
        let scale = max(Self.minDragScale, 1 - dy / max(1, screen.height * 1.25))
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            rect = CGRect(
                x: dragAnchor.x - dragAnchor.x * scale + translation.width,
                y: dragAnchor.y - dragAnchor.y * scale + dy,
                width: screen.width * scale,
                height: screen.height * scale
            )
            dragProgress = (1 - scale) / (1 - Self.minDragScale)
        }
    }

    /// Vrátí true, když se má profil zavřít. Jinak karta odpruží zpátky.
    func dragEnded(translation: CGSize, predicted: CGSize) -> Bool {
        guard dragging else { return false }
        let close = translation.height > 110 || predicted.height > 320
        dragging = false
        if !close { springBack() }
        return close
    }

    /// Systém tah zrušil (třeba ho převzal scroll). Karta se nesmí zaseknout v půlce.
    func dragCancelled() {
        guard dragging else { return }
        dragging = false
        springBack()
    }

    private func springBack() {
        withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
            rect = fullRect
            dragProgress = 0
        }
    }
}

/// Vrstva nad celou aplikací: karta profilu a pevné zavírací X.
struct ProfileZoomHost: View {
    @EnvironmentObject private var store: AppStore
    @Environment(ProfileZoom.self) private var zoom

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                if zoom.visible {
                    ProfileZoomCard(rect: zoom.rect, screen: proxy.size, sourceWidth: zoom.sourceRect.width) {
                        NavigationStack { ProfileView() }
                            .environment(\.colorScheme, .dark)
                            .onAppear { zoom.cardDidAppear() }
                    }
                    closeButton
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            .onAppear { zoom.screen = proxy.size }
            .onChange(of: proxy.size) { _, size in
                zoom.screen = size
                if zoom.visible && !zoom.dragging && store.showProfile { zoom.rect = zoom.fullRect }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(zoom.visible)
        .onChange(of: store.showProfile) { _, show in
            if show {
                zoom.present()
            } else if zoom.visible {
                zoom.dismiss(stillClosed: { !store.showProfile }) {
                    store.openFriends = false
                }
            }
        }
        .onAppear {
            if store.showProfile && !zoom.visible { zoom.present() }
        }
    }

    private var closeButton: some View {
        let frame = zoom.toolbarRect
        let shown = store.showProfile && zoom.rootVisible
        return Button {
            store.showProfile = false
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.onAccent)
                .frame(width: frame.width, height: frame.height)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(Theme.brand).interactive(), in: .circle)
        .position(x: frame.midX, y: frame.midY)
        .opacity(shown ? max(0, 1 - zoom.dragProgress * 1.7) : 0)
        .animation(.easeOut(duration: 0.18), value: shown)
        .allowsHitTesting(shown)
        .accessibilityLabel("Zavřít profil")
    }
}

/// Profil vykreslený v plné velikosti, zmenšený a oříznutý do aktuální polohy karty.
/// Obsah se při animaci nepřepočítává: každý snímek mění jen ořez, měřítko a posun.
private struct ProfileZoomCard<Content: View>: View {
    var rect: CGRect
    var screen: CGSize
    var sourceWidth: CGFloat
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(width: screen.width, height: screen.height)
            .modifier(ProfileZoomPlacement(rect: rect, screen: screen, sourceWidth: sourceWidth))
    }
}

private struct ProfileZoomPlacement: ViewModifier, Animatable {
    var rect: CGRect
    var screen: CGSize
    var sourceWidth: CGFloat

    var animatableData: CGRect.AnimatableData {
        get { rect.animatableData }
        set { rect.animatableData = newValue }
    }

    func body(content: Content) -> some View {
        let width = max(1, screen.width)
        let scale = max(0.001, rect.width / width)
        let collapse = min(1, max(0, (width - rect.width) / max(1, width - sourceWidth)))
        let open = rect.width >= width - 0.5 && abs(rect.minY) < 0.5
        let radius = open ? 0 : 55 * (1 - collapse) + sourceWidth / 2 * collapse
        // Karta zůstane vidět až do velikosti avataru, pak ji rovnou vystřídá avatar na domovské obrazovce.
        let alpha = min(1, max(0, (rect.width - sourceWidth) / max(1, sourceWidth * 0.12)))
        content
            .clipShape(ProfileZoomClip(width: width, height: rect.height / scale, radius: radius / scale))
            .scaleEffect(scale, anchor: .topLeading)
            .offset(x: rect.minX, y: rect.minY)
            .opacity(alpha)
    }
}

/// Ořez karty v souřadnicích nezmenšeného profilu: horní část obrazovky s kulatými rohy.
private struct ProfileZoomClip: Shape {
    var width: CGFloat
    var height: CGFloat
    var radius: CGFloat

    func path(in bounds: CGRect) -> Path {
        let h = min(bounds.height, max(1, height))
        let r = min(radius, width / 2, h / 2)
        return Path(roundedRect: CGRect(x: 0, y: 0, width: width, height: h), cornerRadius: r, style: .continuous)
    }
}
