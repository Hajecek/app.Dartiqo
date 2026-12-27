import XCTest
@testable import Dartiqo

/// Odehrané „Moje checkouty“ musí v historii zůstat i poté, co uživatel checkouty v chatu odebere.
@MainActor
final class SavedCheckoutsTests: XCTestCase {
    private var saved: [Int] = []

    override func setUp() async throws {
        saved = SavedCheckouts.scores
        SavedCheckouts.scores = [121, 80]
    }

    override func tearDown() async throws {
        SavedCheckouts.scores = saved
    }

    func testPlayedGameKeepsItsDefinitionAfterCheckoutsAreRemoved() throws {
        let game = try XCTUnwrap(SavedCheckouts.definition)
        let session = completed(game, owner: UUID())

        SavedCheckouts.scores = []
        XCTAssertNil(TrainingCatalog.find(session.definitionID), "v nabídce hra být nemá")
        XCTAssertEqual(session.definition?.title, "Moje checkouty")
        XCTAssertEqual(session.definition?.category, .checkout)
    }

    func testPlayedGameKeepsTheScoresThatWerePlayed() throws {
        let game = try XCTUnwrap(SavedCheckouts.definition)
        let session = completed(game, owner: UUID())

        SavedCheckouts.scores = [40]
        XCTAssertEqual(session.definition, game)
    }

    func testPlayedGameKeepsItsXPAfterCheckoutsAreRemoved() throws {
        let profile = Profile(name: "Já")
        var stored = StoredData()
        stored.profiles = [profile]
        stored.selectedProfile = profile.id
        let store = AppStore(preview: stored)
        let session = completed(try XCTUnwrap(SavedCheckouts.definition), owner: profile.id)
        let expected = store.trainingXP(for: session).total
        XCTAssertGreaterThan(expected, 0)

        SavedCheckouts.scores = []
        XCTAssertEqual(store.commitTraining(session), expected)
    }

    /// Dohraná hra: na každé skóre jedna návštěva, všechny šipky mimo.
    private func completed(_ game: TrainingDefinition, owner: UUID) -> TrainingSession {
        let start = Date()
        var session = TrainingEngine.start(definition: game, config: TrainingConfig(), owner: owner, seed: 1, now: start)
        for _ in 0..<6 { TrainingEngine.record(.dart(.miss), into: &session, at: start) }
        XCTAssertEqual(session.status, .completed)
        return session
    }
}
