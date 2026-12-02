import Foundation
import SwiftData
import XCTest
@testable import Slangenwissel

final class PersistenceTests: XCTestCase {
    @MainActor
    func testGameSnapshotReviewAndSubstitutionsSurviveReopen() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let configuration = ModelConfiguration(url: directory.appendingPathComponent("store.sqlite"))
        let first = try ModelContainer(for: AppStore.schema, configurations: configuration)
        let team = Team(name: "Testteam")
        first.mainContext.insert(team)
        let players = (0..<6).map { index in
            RotationPlayer(id: UUID(), name: "Speler \(index)", jerseyNumber: index == 0 ? "7" : nil)
        }
        let rotation = try SnakeRotationEngine().generate(players: players)
        let tipOff = Date(timeIntervalSince1970: 1_800_000_000)
        let game = try Game(team: team, snapshot: GameSnapshot(selectedPlayers: players, orderedPlayers: players, rotation: rotation),
                            opponent: "  Lions U12 ", scheduledAt: tipOff)
        game.substitutions = [InjurySubstitution(period: 1, injuredID: players[2].id, replacementID: players[5].id)]
        game.apply(GameReview(stars: 4, note: "Goede wissels"))
        game.status = .finished
        first.mainContext.insert(game)
        try first.mainContext.save()

        let reopened = try ModelContainer(for: AppStore.schema, configurations: configuration)
        let games = try reopened.mainContext.fetch(FetchDescriptor<Game>())
        XCTAssertEqual(games.count, 1)
        let stored = try XCTUnwrap(games.first)
        XCTAssertEqual(stored.snapshot?.rotation, rotation)
        XCTAssertEqual(stored.opponent, "Lions U12")
        XCTAssertEqual(stored.scheduledAt, tipOff)
        XCTAssertEqual(stored.displayDate, tipOff)
        XCTAssertEqual(stored.review, GameReview(stars: 4, note: "Goede wissels"))
        XCTAssertEqual(stored.status, .finished)
        XCTAssertEqual(stored.substitutions.count, 1)
        XCTAssertEqual(rotation.lineup(for: 1, applying: stored.substitutions).map(\.id).contains(players[5].id), true)
    }

    @MainActor
    func testEmptyOpponentAndNoReviewStayNil() throws {
        let container = try AppStore.makeContainer(inMemory: true)
        let team = Team(name: "Team")
        container.mainContext.insert(team)
        let players = (0..<7).map { RotationPlayer(id: UUID(), name: "P\($0)", jerseyNumber: nil) }
        let game = try Game(team: team, snapshot: GameSnapshot(selectedPlayers: players, orderedPlayers: players,
                                                                 rotation: SnakeRotationEngine().generate(players: players)),
                            opponent: "   ")
        container.mainContext.insert(game)
        try container.mainContext.save()
        XCTAssertNil(game.opponent)
        XCTAssertNil(game.review)
        XCTAssertTrue(game.substitutions.isEmpty)
        XCTAssertNil(game.substitutionsData)
        XCTAssertEqual(game.displayDate, game.createdAt)
    }

    func testLocalTestStoreIsUsedUnderXCTest() {
        XCTAssertTrue(AppStore.usesLocalTestStore)
    }
}
