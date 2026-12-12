import Foundation

/// Most z KVO do `AsyncStream`.
/// Pozor: `publisher(for:).values` na iOS 27.2 doručí jen první hodnotu a další změny ztratí
/// (např. `AVPlayerItem.status` → `.readyToPlay`). Proto přímé `observe` s `.initial`,
/// jehož stream si každou změnu podrží, dokud ji smyčka nepřečte.
enum KVOStream {
    /// Počáteční hodnota a pak každá změna. Pozorování skončí se smyčkou (konec, `break`, zrušení úlohy).
    static func values<Object: NSObject, Value>(
        _ object: Object,
        _ keyPath: KeyPath<Object, Value>
    ) -> AsyncStream<Value> {
        AsyncStream(bufferingPolicy: .unbounded) { continuation in
            let observation = object.observe(keyPath, options: [.initial, .new]) { object, _ in
                continuation.yield(object[keyPath: keyPath])
            }
            continuation.onTermination = { _ in observation.invalidate() }
        }
    }

    /// Kdo dřív: výsledek `work`, nebo po `limit` hodnota `timeout`. nil = úloha zrušena (nebo nil z `work`).
    static func first<T: Sendable>(
        within limit: Duration,
        timeout: T,
        _ work: @escaping @MainActor () async -> T?
    ) async -> T? {
        await withTaskGroup(of: T?.self) { group in
            group.addTask { @MainActor in await work() }
            group.addTask {
                do {
                    try await Task.sleep(for: limit)
                    return timeout
                } catch {
                    return nil
                }
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return Task.isCancelled ? nil : first
        }
    }
}
