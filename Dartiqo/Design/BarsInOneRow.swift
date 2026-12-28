import SwiftUI

/// Tlačítka lišty ve stejném řádku, ve kterém má iPad záložky.
///
/// Když se záložka poprvé ukáže zrovna ve chvíli, kdy lišta mění barvy (světlý banner klubu, tmavý žebříček),
/// systém jí nechá místo, jako by se k záložkám nevešla: tlačítka i celý obsah skončí o řádek níž a zůstanou tam.
/// Srovná to až nové přeměření celého tab baru, stačí změna šířky o bod a zpět.
extension View {
    @ViewBuilder func barsInOneRow() -> some View {
        if WideLayout.usesColumns { background { BarsInOneRow().allowsHitTesting(false).accessibilityHidden(true) } } else { self }
    }
}

private struct BarsInOneRow: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> BarRowKeeper { BarRowKeeper() }
    func updateUIViewController(_ keeper: BarRowKeeper, context: Context) {}
}

final class BarRowKeeper: UIViewController {
    /// Kolikrát se smí tab bar přeměřit, než se posun objeví znovu. Kdyby to nepomohlo, lišta zůstane, jak je.
    private static let pauses: [Duration] = [.zero, .milliseconds(80), .milliseconds(300)]
    private var fixing: Task<Void, Never>?

    /// Navigace má nahoře o řádek víc místa než tab bar, ve kterém leží.
    static func isPushedDown(_ navigation: UINavigationController?) -> Bool {
        guard let navigation, let tabs = navigation.tabBarController, navigation.view.window != nil else { return false }
        return navigation.view.safeAreaInsets.top - tabs.view.safeAreaInsets.top > 30
    }

    override func loadView() {
        view = UIView()
        view.isUserInteractionEnabled = false
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        check()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        check()
    }

    private func check() {
        guard fixing == nil, Self.isPushedDown(navigationController) else { return }
        fixing = Task { [weak self] in
            for pause in Self.pauses {
                if pause > .zero { try? await Task.sleep(for: pause) } else { await Task.yield() }
                guard let self, Self.isPushedDown(self.navigationController) else { break }
                self.remeasure()
            }
            self?.fixing = nil
        }
    }

    private func remeasure() {
        guard let tabs = navigationController?.tabBarController?.view else { return }
        let frame = tabs.frame
        UIView.performWithoutAnimation {
            tabs.frame.size.width = frame.width - 1
            tabs.layoutIfNeeded()
            tabs.frame = frame
            tabs.layoutIfNeeded()
        }
    }
}
