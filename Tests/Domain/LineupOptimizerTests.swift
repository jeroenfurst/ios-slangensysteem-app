import Foundation
import Testing
@testable import SlangenwisselDomain

private func team(_ skills: [Int?]) -> [RotationPlayer] {
    skills.enumerated().map { index, skill in
        RotationPlayer(id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index + 1))!,
                       name: "Speler \(index + 1)", jerseyNumber: nil, skill: skill)
    }
}

/// Total skill per period, computed through the real NBB engine (independent of the optimizer).
private func periodSums(_ order: [RotationPlayer]) throws -> [Int] {
    try SnakeRotationEngine().generate(players: order).periods.map { period in
        period.players.reduce(0) { $0 + SkillLevel.value($1.skill) }
    }
}

private func score(_ order: [RotationPlayer], _ strategy: LineupStrategy) throws -> [Int] {
    let value = LineupOptimizer.score(periodSums: try periodSums(order), strategy: strategy)
    return [value.focus, value.spread]
}

/// Every permutation (Heap's algorithm). Only used for up to 8 players (40 320 orders).
private func permutations<T>(_ items: [T]) -> [[T]] {
    var items = items
    var result: [[T]] = [items]
    var counters = [Int](repeating: 0, count: items.count)
    var index = 0
    while index < items.count {
        if counters[index] < index {
            items.swapAt(index % 2 == 0 ? 0 : counters[index], index)
            result.append(items)
            counters[index] += 1
            index = 0
        } else {
            counters[index] = 0
            index += 1
        }
    }
    return result
}

/// Best score over every order. Uses the NBB rows directly so 40 320 orders stay fast.
private func bruteForceBest(_ players: [RotationPlayer], _ strategy: LineupStrategy) -> [Int] {
    let rows = SnakePatterns.byPlayerCount[players.count]!.periodsByPosition
    let skills = players.map { SkillLevel.value($0.skill) }
    return permutations(Array(skills.indices)).map { order in
        var sums = [Int](repeating: 0, count: 8)
        for (row, periods) in rows.enumerated() { for period in periods { sums[period - 1] += skills[order[row]] } }
        let value = LineupOptimizer.score(periodSums: sums, strategy: strategy)
        return [value.focus, value.spread]
    }.min { $0.lexicographicallyPrecedes($1) }!
}

@Test(arguments: [LineupStrategy.balanced, .strongStart, .strongFinish])
func optimizerFindsTheExactOptimumForSixToEightPlayers(strategy: LineupStrategy) throws {
    let teams: [[Int?]] = [
        [5, 4, 3, 2, 1, 1],
        [5, 5, 1, 1, 3, nil, 2],
        [4, 2, 5, 1, 3, 3, 2, 5],
    ]
    for skills in teams {
        let players = team(skills)
        let ordered = LineupOptimizer().order(players, strategy: strategy)
        #expect(Set(ordered.map(\.id)) == Set(players.map(\.id)))
        #expect(ordered.count == players.count)
        #expect(try score(ordered, strategy) == bruteForceBest(players, strategy), "\(strategy) \(skills)")
    }
}

@Test func strongFinishPutsTheBestFourOnTheRowsThatPlayBothLastEighths() throws {
    // 6-player NBB form: rows 0-3 play periods 7 and 8, row 4 only 7, row 5 only 8.
    let players = team([1, 2, 5, 1, 4, 3])
    let ordered = LineupOptimizer().order(players, strategy: .strongFinish)
    #expect(Set(ordered.prefix(4).map { SkillLevel.value($0.skill) }) == [5, 4, 3, 2])
    let sums = try periodSums(ordered)
    #expect(sums[6] + sums[7] == 2 * (5 + 4 + 3 + 2) + 1 + 1)
}

@Test func strongStartMirrorsStrongFinish() throws {
    // 6-player NBB form: rows 0-3 play periods 1 and 2 as well.
    let players = team([1, 2, 5, 1, 4, 3])
    let ordered = LineupOptimizer().order(players, strategy: .strongStart)
    let sums = try periodSums(ordered)
    #expect(sums[0] + sums[1] == 2 * (5 + 4 + 3 + 2) + 1 + 1)
}

@Test func customOrderAndEqualSkillsKeepTheCoachOrder() {
    let players = team([3, 1, 5, 2, 4, 3, 2])
    #expect(LineupOptimizer().order(players, strategy: .custom) == players)
    let equal = team([nil, 3, 3, nil, 3, 3, 3, 3])
    for strategy in LineupStrategy.allCases {
        #expect(LineupOptimizer().order(equal, strategy: strategy) == equal)
    }
}

@Test func unsupportedCountsAreReturnedUnchanged() {
    let five = team([5, 4, 3, 2, 1])
    #expect(LineupOptimizer().order(five, strategy: .balanced) == five)
}

@Test func optimizerIsDeterministicAndImprovesTwelvePlayers() throws {
    let players = team([5, 5, 4, 4, 4, 3, 3, 3, 2, 2, 1, 1])
    let first = LineupOptimizer().order(players, strategy: .balanced)
    #expect(first == LineupOptimizer().order(players, strategy: .balanced))
    // Strongest-first order is far from balanced; the optimum is never worse than any other order.
    #expect(try score(first, .balanced).lexicographicallyPrecedes(score(players, .balanced)))
    let sums = try periodSums(first)
    // Exact optimum for this team (cross-checked by exhaustive search outside Swift): the 12-player
    // rows that play four times all include eighths 1 and 8, so those stay lighter.
    #expect(sums == [11, 17, 14, 17, 16, 14, 17, 11])
}

@Test func skillLevelsAreClampedAndUnknownCountsAsAverage() {
    #expect(SkillLevel.value(nil) == 3)
    #expect(SkillLevel.value(0) == 1)
    #expect(SkillLevel.value(9) == 5)
}

@Test func freeVersionAllowsThreeGamesAndOnlyTheCustomOrder() {
    #expect(PremiumRules.canCreateGame(storedGames: 2, isPremium: false))
    #expect(!PremiumRules.canCreateGame(storedGames: 3, isPremium: false))
    #expect(!PremiumRules.canCreateGame(storedGames: 7, isPremium: false))
    #expect(PremiumRules.canCreateGame(storedGames: 50, isPremium: true))
    #expect(PremiumRules.canUse(.custom, isPremium: false))
    #expect(!PremiumRules.canUse(.balanced, isPremium: false))
    #expect(LineupStrategy.allCases.allSatisfy { PremiumRules.canUse($0, isPremium: true) })
}

@Test func oldSnapshotsWithoutSkillStillDecode() throws {
    let json = #"{"id":"00000000-0000-0000-0000-000000000001","name":"Speler 1","jerseyNumber":null}"#
    let player = try JSONDecoder().decode(RotationPlayer.self, from: Data(json.utf8))
    #expect(player.skill == nil)
}
