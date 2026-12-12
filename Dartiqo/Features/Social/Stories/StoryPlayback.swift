import Foundation
import Observation

/// Čistý stav přehrávače Stories: kde jsem, co je další a kolik času uběhlo.
/// `storyCounts[i]` je aktuální počet Stories autora `authorIDs[i]`; autor s 0 se přeskočí.
nonisolated struct StoryPlayback: Equatable {
    enum Step: Equatable { case story, close }

    /// Po chybě média se Story přeskočí po této době.
    static let failureSkip: TimeInterval = 5

    /// Pořadí autorů při otevření.
    var authorIDs: [String]
    var authorIndex: Int
    var storyIndex: Int
    /// Sekundy aktuální Story.
    var elapsed: Double = 0
    /// Dokud je false, čas neběží.
    var mediaReady = false
    /// Chyba média: Story se přeskočí po 5 s od chyby.
    var mediaFailedAt: Date?
    /// Kolikrát se aktuální Story pustila znovu od začátku (pohled podle toho načte plátno znovu).
    var restarts = 0

    /// Start u autora; u autora začne první neviděnou Story (všechny viděné → první).
    /// Autor, který v řadě už není, dá prázdné přehrávání: nehraje se nikdo jiný a první krok je `.close`.
    init(authors: [SocialStoryTrayAuthor], start authorID: String) {
        guard let index = authors.firstIndex(where: { $0.id == authorID }) else {
            authorIDs = []
            authorIndex = 0
            storyIndex = 0
            return
        }
        authorIDs = authors.map(\.id)
        authorIndex = index
        storyIndex = authors[index].stories.firstIndex { !$0.seen } ?? 0
    }

    /// Prázdné přehrávání (start u neznámého autora) se hned zavře.
    var isEmpty: Bool { authorIDs.isEmpty }

    /// Další Story, pak další autor, za posledním `.close`.
    mutating func next(storyCounts: [Int]) -> Step {
        guard !isEmpty else { return .close }
        if storyIndex + 1 < Self.count(storyCounts, authorIndex) {
            move(author: authorIndex, story: storyIndex + 1)
            return .story
        }
        return nextAuthor(storyCounts: storyCounts)
    }

    /// Předchozí Story, poslední Story předchozího autora, u úplně první Story začne znovu.
    mutating func previous(storyCounts: [Int]) {
        let count = Self.count(storyCounts, authorIndex)
        if storyIndex > 0, count > 0 {
            move(author: authorIndex, story: min(storyIndex, count) - 1)
            return
        }
        if let author = (0..<authorIndex).last(where: { Self.count(storyCounts, $0) > 0 }) {
            move(author: author, story: Self.count(storyCounts, author) - 1)
            return
        }
        reset()
        restarts += 1
    }

    /// Posune čas. Bez připraveného média stojí; po chybě média se po 5 s přejde dál.
    /// Po dosažení `duration` zavolá `next`.
    mutating func advance(by dt: Double, duration: Double, storyCounts: [Int], now: Date = .now) -> Step {
        guard !isEmpty else { return .close }
        guard mediaReady else {
            if let failed = mediaFailedAt, now.timeIntervalSince(failed) >= Self.failureSkip {
                return next(storyCounts: storyCounts)
            }
            return .story
        }
        elapsed += dt
        return elapsed >= duration ? next(storyCounts: storyCounts) : .story
    }

    /// Po smazání aktuální Story: stejný index teď ukazuje na další Story autora;
    /// když autorovi nic nezbylo za indexem, jde se na dalšího autora, nebo se zavře.
    mutating func storyRemoved(storyCounts: [Int]) -> Step {
        guard !isEmpty else { return .close }
        if storyIndex < Self.count(storyCounts, authorIndex) {
            move(author: authorIndex, story: storyIndex)
            return .story
        }
        return nextAuthor(storyCounts: storyCounts)
    }

    // MARK: - Pomocné

    private mutating func nextAuthor(storyCounts: [Int]) -> Step {
        guard let author = authorIDs.indices.first(where: { $0 > authorIndex && Self.count(storyCounts, $0) > 0 }) else {
            return .close
        }
        move(author: author, story: 0)
        return .story
    }

    private mutating func move(author: Int, story: Int) {
        authorIndex = author
        storyIndex = story
        reset()
    }

    private mutating func reset() {
        elapsed = 0
        mediaReady = false
        mediaFailedAt = nil
    }

    private static func count(_ counts: [Int], _ index: Int) -> Int {
        counts.indices.contains(index) ? counts[index] : 0
    }
}

/// Stav přehrávače pro pohled. Čas (`elapsed`) je oddělený od pozice (`playback`):
/// tik 30× za sekundu mění jen `elapsed`, které čtou proužky průběhu, a tělo přehrávače
/// se překreslí jen při přechodu na jinou Story nebo změně připravenosti média.
@MainActor
@Observable
final class StoryPlayerState {
    /// Pozice bez času (`elapsed` je tu vždy 0).
    private(set) var playback: StoryPlayback
    /// Sekundy aktuální Story.
    private(set) var elapsed: Double = 0

    init(_ playback: StoryPlayback) {
        var position = playback
        elapsed = position.elapsed
        position.elapsed = 0
        self.playback = position
    }

    /// Změna nad úplným stavem; zapíše se jen to, co se opravdu změnilo.
    @discardableResult
    func mutate<Result>(_ change: (inout StoryPlayback) -> Result) -> Result {
        var copy = playback
        copy.elapsed = elapsed
        let result = change(&copy)
        let time = copy.elapsed
        copy.elapsed = 0
        if copy != playback { playback = copy }
        if time != elapsed { elapsed = time }
        return result
    }
}
