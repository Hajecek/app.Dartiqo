import Foundation
import Network

/// Najde Mac, na kterém běží místní Dartiqo, a vrátí jeho IPv4 ve Wi-Fi.
/// Adresa z Bonjour endpointu bývá `fe80::…%en0`. Na té se telefon nepřipojí.
nonisolated enum LocalServerDiscovery {
    private static let serviceType = "_dartiqo._tcp"

    static func find(timeout: TimeInterval = 2.5) async -> String? {
        let probe = Probe()
        return await withCheckedContinuation { continuation in
            probe.start(timeout: timeout) { url in
                continuation.resume(returning: url)
            }
        }
    }

    /// Odpoví na adrese opravdu Dartiqo? Bez tokenu vrací `/api/v1/me` JSON s `ok` a stavem 401.
    static func responds(_ base: String, timeout: TimeInterval = 1.5) async -> Bool {
        let root = base.hasSuffix("/") ? String(base.dropLast()) : base
        guard let url = URL(string: root + "/api/v1/me") else { return false }
        var request = URLRequest(url: url)
        request.timeoutInterval = timeout
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("close", forHTTPHeaderField: "Connection")
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout + 0.5
        config.waitsForConnectivity = false
        config.urlCache = nil
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        guard let (data, response) = try? await session.data(for: request),
              let status = (response as? HTTPURLResponse)?.statusCode,
              status == 200 || status == 401,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              json["ok"] != nil else { return false }
        return true
    }

    /// Záloha, když Bonjour mlčí: projde adresy `x.y.z.1–254` ve Wi-Fi telefonu a zkusí na nich Dartiqo.
    /// Funguje i bez ohlašování služby na Macu. Vyžaduje stejné povolení místní sítě jako Bonjour.
    static func scan(path: String = "/dartiqo", timeout: TimeInterval = 1.2) async -> String? {
        guard let prefix = wifiPrefix() else { return nil }
        let root = path.hasPrefix("/") ? path : "/" + path
        return await withTaskGroup(of: String?.self) { group in
            for last in 1...254 {
                let url = "http://\(prefix)\(last)\(root)"
                group.addTask { await responds(url, timeout: timeout) ? url : nil }
            }
            for await found in group {
                if let found {
                    group.cancelAll()
                    return found
                }
            }
            return nil
        }
    }

    /// `192.168.1.` z IPv4 adresy Wi-Fi (`en0`). Síť se bere jako /24, jako u domácích routerů.
    private static func wifiPrefix() -> String? {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0, let first = list else { return nil }
        defer { freeifaddrs(list) }
        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let entry = cursor {
            defer { cursor = entry.pointee.ifa_next }
            guard let address = entry.pointee.ifa_addr,
                  address.pointee.sa_family == sa_family_t(AF_INET),
                  String(cString: entry.pointee.ifa_name) == "en0" else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard getnameinfo(address, socklen_t(address.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 else { continue }
            let parts = String(cString: host).split(separator: ".")
            guard parts.count == 4 else { continue }
            return parts[0...2].joined(separator: ".") + "."
        }
        return nil
    }

    private final class Probe: @unchecked Sendable {
        private let lock = NSLock()
        private var finished = false
        private var startedResolve = false
        private var browser: NWBrowser?
        private var connection: NWConnection?
        private var onFinish: ((String?) -> Void)?

        func start(timeout: TimeInterval, finish: @escaping (String?) -> Void) {
            onFinish = finish
            let parameters = NWParameters.tcp
            parameters.includePeerToPeer = false
            let browser = NWBrowser(for: .bonjourWithTXTRecord(type: LocalServerDiscovery.serviceType, domain: nil), using: parameters)
            self.browser = browser
            browser.browseResultsChangedHandler = { [weak self] results, _ in
                self?.consider(results)
            }
            browser.stateUpdateHandler = { [weak self] state in
                if case .failed = state { self?.complete(nil) }
            }
            browser.start(queue: .global(qos: .userInitiated))
            DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + timeout) { [weak self] in
                self?.complete(nil)
            }
        }

        private func consider(_ results: Set<NWBrowser.Result>) {
            for result in results {
                guard case let .bonjour(record) = result.metadata else { continue }
                let path = Self.path(from: record)
                if let ip = Self.string(record, key: "ip") {
                    let url = Self.formatted(host: ip, port: 80, path: path)
                    if ServerConfig.isUsableLocal(url) {
                        complete(url)
                        return
                    }
                }
                if let host = Self.string(record, key: "host"), host.lowercased().hasSuffix(".local") {
                    resolve(host: host, path: path)
                }
            }
        }

        /// Spojení jde na jméno `.local` a jen po IPv4. Endpoint služby samotné je `fe80::` a ten se nedá použít.
        private func resolve(host: String, path: String) {
            lock.lock()
            let busy = finished || startedResolve
            if !busy { startedResolve = true }
            lock.unlock()
            guard !busy else { return }
            let connection = NWConnection(to: .hostPort(host: NWEndpoint.Host(host), port: 80), using: Self.v4Parameters())
            self.connection = connection
            connection.stateUpdateHandler = { [weak self] state in
                guard let self else { return }
                switch state {
                case .ready:
                    let address = Self.ipv4(from: connection.currentPath?.remoteEndpoint)
                    connection.cancel()
                    if let address {
                        let url = Self.formatted(host: address, port: 80, path: path)
                        if ServerConfig.isUsableLocal(url) {
                            self.complete(url)
                            return
                        }
                    }
                    self.allowAnotherResolve()
                case .failed:
                    connection.cancel()
                    self.allowAnotherResolve()
                default:
                    break
                }
            }
            connection.start(queue: .global(qos: .userInitiated))
        }

        private func allowAnotherResolve() {
            lock.lock()
            startedResolve = false
            lock.unlock()
        }

        private static func v4Parameters() -> NWParameters {
            let parameters = NWParameters.tcp
            parameters.includePeerToPeer = false
            parameters.requiredInterfaceType = .wifi
            if let ip = parameters.defaultProtocolStack.internetProtocol as? NWProtocolIP.Options {
                ip.version = NWProtocolIP.Options.Version.v4
            }
            return parameters
        }

        private static func ipv4(from endpoint: NWEndpoint?) -> String? {
            guard case let .hostPort(host, _) = endpoint else { return nil }
            if case let .ipv4(address) = host { return "\(address)" }
            return nil
        }

        private func complete(_ value: String?) {
            lock.lock()
            let done = finished
            finished = true
            let finish = onFinish
            lock.unlock()
            guard !done else { return }
            browser?.cancel()
            connection?.cancel()
            finish?(value)
        }

        private static func path(from record: NWTXTRecord) -> String {
            guard let path = string(record, key: "path"), !path.isEmpty else { return "/dartiqo" }
            return path.hasPrefix("/") ? path : "/" + path
        }

        private static func string(_ record: NWTXTRecord, key: String) -> String? {
            for item in record where item.key.compare(key, options: .caseInsensitive) == .orderedSame {
                if case let .string(value) = item.value {
                    let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
                    return text.isEmpty ? nil : text
                }
                return nil
            }
            return nil
        }

        private static func formatted(host: String, port: UInt16, path: String) -> String {
            var root = path
            if !root.hasPrefix("/") { root = "/" + root }
            while root.count > 1 && root.hasSuffix("/") { root.removeLast() }
            let suffix = (port == 80 || port == 443) ? "" : ":\(port)"
            return "http://\(host)\(suffix)\(root)"
        }
    }
}
