import Foundation
import Testing
@testable import Dartiqo

/// Most KVO → `AsyncStream`: žádná změna se nesmí ztratit (na rozdíl od `publisher(for:).values`).
@MainActor
struct KVOStreamTests {
    final class Box: NSObject {
        @objc dynamic var value = 0
    }

    /// Počáteční hodnota a všechny změny před čtením si stream podrží.
    @Test func buffersEveryChange() async {
        let box = Box()
        let stream = KVOStream.values(box, \.value)
        box.value = 1
        box.value = 2
        box.value = 3
        var seen: [Int] = []
        for await value in stream {
            seen.append(value)
            if seen.count == 4 { break }
        }
        #expect(seen == [0, 1, 2, 3])
    }

    /// Změna, která přijde až během čekání, se doručí.
    @Test func deliversLaterChange() async {
        let box = Box()
        let waiting = Task { @MainActor in
            for await value in KVOStream.values(box, \.value) where value == 7 { return true }
            return false
        }
        try? await Task.sleep(for: .milliseconds(50))
        box.value = 5
        box.value = 7
        #expect(await waiting.value)
    }

    /// Zrušená úloha čekání ukončí (pozorování se zruší).
    @Test func cancellationEndsStream() async {
        let box = Box()
        let waiting = Task { @MainActor in
            for await value in KVOStream.values(box, \.value) where value == 99 { return true }
            return false
        }
        try? await Task.sleep(for: .milliseconds(50))
        waiting.cancel()
        #expect(await waiting.value == false)
    }

    /// Časový limit: pomalá práce dá `onTimeout`, rychlá svůj výsledek, zrušení nil.
    @Test func timeout() async {
        let slow = await KVOStream.first(within: .milliseconds(50), timeout: false) {
            try? await Task.sleep(for: .seconds(5))
            return true
        }
        #expect(slow == false)
        let fast = await KVOStream.first(within: .seconds(5), timeout: false) { true }
        #expect(fast == true)
        let cancelled = Task { @MainActor in
            await KVOStream.first(within: .seconds(5), timeout: false) {
                try? await Task.sleep(for: .seconds(5))
                return nil
            }
        }
        try? await Task.sleep(for: .milliseconds(50))
        cancelled.cancel()
        #expect(await cancelled.value == nil)
    }
}
