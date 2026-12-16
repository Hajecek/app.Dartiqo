import Network
import SwiftUI

/// Je telefon připojený k internetu? Hlídá to systém (NWPathMonitor); chat podle toho ukáže
/// „Jsi offline“ a po návratu připojení odešle zprávy, které čekaly.
@MainActor
@Observable
final class SocialNetwork {
    static let shared = SocialNetwork()

    private(set) var online = true
    private let monitor = NWPathMonitor()

    private init() {
        monitor.pathUpdateHandler = { path in
            let online = path.status == .satisfied
            Task { @MainActor in SocialNetwork.shared.online = online }
        }
        monitor.start(queue: DispatchQueue(label: "SocialNetwork"))
    }
}
