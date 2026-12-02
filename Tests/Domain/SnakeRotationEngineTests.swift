import Foundation
import Testing
@testable import SlangenwisselDomain

// Source: Nederlandse Basketball Bond, "NBB Wisseltechniek U8-U10-U12".
// Version: June 2025 PDF, current link on the NBB 2026-2027 documents page.
// Fixture columns were transcribed from the PDF's X cells independently of SnakePatterns.swift.
private struct Fixture: Decodable {
    let periodAssignments: [String: [[Int]]]
}

private func loadFixture() throws -> Fixture {
    let url = try #require(Bundle.module.url(forResource: "official-patterns", withExtension: "json"))
    return try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
}

private func players(_ count: Int) -> [RotationPlayer] {
    (0..<count).map { index in
        RotationPlayer(id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index + 1))!,
                       name: "Speler \(index + 1)", jerseyNumber: nil)
    }
}

private func positions(_ rotation: Rotation, in input: [RotationPlayer]) -> [[Int]] {
    rotation.periods.map { period in
        period.players.map { player in input.firstIndex(where: { $0.id == player.id })! }
    }
}

@Test func fixtureCoversEveryOfficialPlayerCount() throws {
    let fixture = try loadFixture()
    #expect(Set(fixture.periodAssignments.keys) == Set(GameFormat.supportedPlayerCounts.map(String.init)))
}

@Test(arguments: Array(GameFormat.supportedPlayerCounts))
func officialPatternMatchesFixture(count: Int) throws {
    let fixture = try loadFixture()
    let input = players(count)
    let rotation = try SnakeRotationEngine().generate(players: input, periods: 8)
    let actual = positions(rotation, in: input)
    #expect(actual == fixture.periodAssignments[String(count)])
    #expect(rotation.periods.count == 8)
    #expect(rotation.periods.allSatisfy { $0.players.count == 5 })
    #expect(rotation.periods.allSatisfy { Set($0.players.map(\.id)).count == 5 })
    #expect(rotation.periods.flatMap(\.players).count == 40)
    #expect(Set(rotation.periods.flatMap(\.players).map(\.id)) == Set(input.map(\.id)))
    for (position, stat) in rotation.playerStatistics.enumerated() {
        let expected = actual.filter { $0.contains(position) }.count
        #expect(stat.periodsPlayed == expected)
        #expect(stat.minutesPlayed == expected * 4)
    }
    // The snake model spreads playing time: nobody plays more than one period more than anyone else.
    let played = rotation.playerStatistics.map(\.periodsPlayed)
    #expect(played.max()! - played.min()! <= 1)
}

@Test func orderOnlyChangesWhichPlayerTakesAnOfficialPosition() throws {
    let input = players(8)
    let reversed = Array(input.reversed())
    let rotation = try SnakeRotationEngine().generate(players: reversed, periods: 8)
    let fixture = try loadFixture()
    #expect(positions(rotation, in: reversed) == fixture.periodAssignments["8"])
}

@Test(arguments: [0, 1, 5, 13])
func unsupportedCountsFailClearly(count: Int) {
    #expect(throws: RotationError.unsupportedPlayerCount(count)) {
        try SnakeRotationEngine().generate(players: players(count))
    }
}

@Test func invalidPeriodsAndDuplicatesAreRejected() {
    #expect(throws: RotationError.invalidPeriodCount(7)) {
        try SnakeRotationEngine().generate(players: players(6), periods: 7)
    }
    let duplicate = Array(repeating: players(1)[0], count: 6)
    #expect(throws: RotationError.duplicatePlayer) {
        try SnakeRotationEngine().generate(players: duplicate)
    }
}

@Test func periodsMapToQuartersAndHalvesOfTheNBBForm() throws {
    let rotation = try SnakeRotationEngine().generate(players: players(6))
    #expect(rotation.periods.map(\.quarter) == [1, 1, 2, 2, 3, 3, 4, 4])
    #expect(rotation.periods.map(\.half) == [1, 1, 1, 1, 2, 2, 2, 2])
}

@Test func changesListIncomingAndOutgoingPlayers() throws {
    let input = players(6)
    let rotation = try SnakeRotationEngine().generate(players: input)
    // 6 players, NBB form: period 1 = positions 0-4, period 2 = positions 0,1,2,3,5.
    let change = rotation.change(into: 2)
    #expect(change.incoming.map(\.id) == [input[5].id])
    #expect(change.outgoing.map(\.id) == [input[4].id])
    #expect(rotation.change(into: 1) == PeriodChange(incoming: [], outgoing: []))
    #expect(rotation.change(into: 9) == PeriodChange(incoming: [], outgoing: []))
    for period in 2...8 {
        let step = rotation.change(into: period)
        #expect(step.incoming.count == step.outgoing.count)
    }
}

@Test func reviewClampsStarsAndNormalizesNote() {
    #expect(GameReview(stars: 0, note: nil).stars == 1)
    #expect(GameReview(stars: 9, note: nil).stars == 5)
    #expect(GameReview(stars: 4, note: "  \n ").note == nil)
    #expect(GameReview(stars: 4, note: "  Goede wissels ").note == "Goede wissels")
    #expect(GameReview(stars: 3, note: String(repeating: "a", count: 600)).note?.count == 500)
}

@Test func injuryReplacementIsTheNextScheduledBenchPlayer() throws {
    let input = players(8)
    let rotation = try SnakeRotationEngine().generate(players: input)
    // 8 players, NBB form: period 1 = positions 0-4; bench 5,6,7 all play period 2.
    let candidates = rotation.replacementCandidates(in: 1, applying: [], order: input)
    #expect(candidates.map(\.id) == [input[5].id, input[6].id, input[7].id])
    // Period 3 = positions 2,3,4,5,6; bench 0,1,7. Period 4 has 0,1,3,7 (rows 1,2,4,8 contain 4):
    // row1 [1,2,4,5,7] -> pos0 plays 4; row2 [1,2,4,6,7] -> pos1 plays 4; row8 [2,4,5,7,8] -> pos7 plays 4.
    #expect(rotation.replacementCandidates(in: 3, applying: [], order: input).map(\.id)
            == [input[0].id, input[1].id, input[7].id])
    // 12 players, period 2: positions 5-9 on court. Positions 0,1,2,10,11 play again in period 3,
    // positions 3 and 4 only in period 4, so they come last despite their earlier game order.
    let twelve = players(12)
    let large = try SnakeRotationEngine().generate(players: twelve)
    #expect(large.replacementCandidates(in: 2, applying: [], order: twelve).map(\.id)
            == [0, 1, 2, 10, 11, 3, 4].map { twelve[$0].id })
}

@Test func injurySubstitutionOnlyChangesItsOwnPeriod() throws {
    let input = players(6)
    let rotation = try SnakeRotationEngine().generate(players: input)
    // Period 1: positions 0-4 on court, position 5 on the bench.
    let substitution = InjurySubstitution(period: 1, injuredID: input[2].id, replacementID: input[5].id)
    let lineup = rotation.lineup(for: 1, applying: [substitution])
    #expect(lineup.map(\.id) == [input[0], input[1], input[5], input[3], input[4]].map(\.id))
    #expect(rotation.lineup(for: 2, applying: [substitution]) == rotation.periods[1].players)
    // Period 2 = positions 0,1,2,3,5: player 2 returns, player 4 leaves; player 5 already on court.
    let change = rotation.change(into: 2, applying: [substitution])
    #expect(change.incoming.map(\.id) == [input[2].id])
    #expect(change.outgoing.map(\.id) == [input[4].id])
    // The injured player sits on the bench now but must not be offered as a replacement.
    #expect(rotation.replacementCandidates(in: 1, applying: [substitution], order: input).isEmpty)
    #expect(rotation.replacementCandidates(in: 2, applying: [substitution], order: input).map(\.id) == [input[4].id])
}

@Test func invalidInjurySubstitutionsAreIgnored() throws {
    let input = players(6)
    let rotation = try SnakeRotationEngine().generate(players: input)
    let benchInjured = InjurySubstitution(period: 1, injuredID: input[5].id, replacementID: input[0].id)
    let unknown = InjurySubstitution(period: 1, injuredID: input[0].id, replacementID: UUID())
    #expect(rotation.lineup(for: 1, applying: [benchInjured, unknown]) == rotation.periods[0].players)
    #expect(rotation.lineup(for: 0, applying: []).isEmpty)
}
