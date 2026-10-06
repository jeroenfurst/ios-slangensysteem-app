import Foundation
import SwiftData
import XCTest
@testable import SnakeCoach

final class PersistenceTests: XCTestCase {
    @MainActor
    func testGameSnapshotSurvivesModelContainerReopen() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let configuration = ModelConfiguration(url: directory.appendingPathComponent("store.sqlite"))
        let schema = Schema([Team.self, Player.self, Game.self])
        let first = try ModelContainer(for: schema, configurations: configuration)
        let team = Team(name: "Testteam")
        first.mainContext.insert(team)
        let players = (0..<6).map { index in
            RotationPlayer(id: UUID(), name: "Speler \(index)", jerseyNumber: nil)
        }
        let rotation = try SnakeRotationEngine().generate(players: players)
        let game = try Game(team: team, snapshot: GameSnapshot(
            selectedPlayers: players, orderedPlayers: players, rotation: rotation
        ))
        first.mainContext.insert(game)
        try first.mainContext.save()

        let reopened = try ModelContainer(for: schema, configurations: configuration)
        let games = try reopened.mainContext.fetch(FetchDescriptor<Game>())
        XCTAssertEqual(games.count, 1)
        XCTAssertEqual(games.first?.snapshot?.rotation, rotation)
    }
}
