import Foundation
import XCTest
@testable import SnakeCoach

final class SnakeRotationEngineTests: XCTestCase {
    // Source: Nederlandse Basketball Bond, "NBB Wisseltechniek U8-U10-U12".
    // Version: June 2025 PDF, current link on the NBB 2026-2027 documents page.
    // Fixture columns were transcribed from the PDF's X cell coordinates.
    private struct Fixture: Decodable {
        let periodAssignments: [String: [[Int]]]
    }

    private var fixture: Fixture {
        let url = Bundle(for: Self.self).url(forResource: "official-patterns", withExtension: "json")!
        return try! JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
    }

    private func players(_ count: Int) -> [RotationPlayer] {
        (0..<count).map { index in
            RotationPlayer(id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index + 1))!,
                           name: "Speler \(index + 1)", jerseyNumber: nil)
        }
    }

    func testEveryOfficialPatternExactlyMatchesFixture() throws {
        XCTAssertEqual(Set(fixture.periodAssignments.keys), Set((6...12).map { String($0) }))
        for count in 6...12 {
            let input = players(count)
            let rotation = try SnakeRotationEngine().generate(players: input, periods: 8)
            let actual = rotation.periods.map { period in
                period.players.map { player in input.firstIndex(where: { $0.id == player.id })! }
            }
            XCTAssertEqual(actual, fixture.periodAssignments[String(count)], "NBB mismatch for \(count) players")
            XCTAssertEqual(rotation.periods.count, 8)
            XCTAssertTrue(rotation.periods.allSatisfy { $0.players.count == 5 })
            XCTAssertTrue(rotation.periods.allSatisfy { Set($0.players.map(\.id)).count == 5 })
            XCTAssertEqual(rotation.periods.flatMap(\.players).count, 40)
            XCTAssertEqual(Set(rotation.periods.flatMap(\.players).map(\.id)), Set(input.map(\.id)))
            for (position, stat) in rotation.playerStatistics.enumerated() {
                let expected = actual.filter { $0.contains(position) }.count
                XCTAssertEqual(stat.periodsPlayed, expected)
                XCTAssertEqual(stat.minutesPlayed, expected * 4)
            }
        }
    }

    func testOrderOnlyChangesPlayerMappedToOfficialPosition() throws {
        let input = players(8)
        let reversed = Array(input.reversed())
        let rotation = try SnakeRotationEngine().generate(players: reversed, periods: 8)
        let positions = rotation.periods.map { $0.players.map { reversed.firstIndex(of: $0)! } }
        XCTAssertEqual(positions, fixture.periodAssignments["8"])
    }

    func testUnsupportedCountsAndInvalidInputFailClearly() {
        for count in [0, 1, 5, 13] {
            XCTAssertThrowsError(try SnakeRotationEngine().generate(players: players(count))) { error in
                XCTAssertEqual(error as? RotationError, .unsupportedPlayerCount(count))
            }
        }
        XCTAssertThrowsError(try SnakeRotationEngine().generate(players: players(6), periods: 7))
        let duplicate = Array(repeating: players(1)[0], count: 6)
        XCTAssertThrowsError(try SnakeRotationEngine().generate(players: duplicate))
    }
}
