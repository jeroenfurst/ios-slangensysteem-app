import Foundation

/// How the players are assigned to the rows of the official NBB schedule.
/// The schedule itself never changes; only which player takes which row.
enum LineupStrategy: String, Codable, CaseIterable, Sendable {
    /// The coach's own order (free).
    case custom
    /// Total skill on court as equal as possible in every eighth.
    case balanced
    /// Strongest possible five in eighths 1 and 2, the rest as balanced as possible.
    case strongStart
    /// Strongest possible five in eighths 7 and 8, the rest as balanced as possible.
    case strongFinish

    /// 0-based periods whose total skill is maximized first.
    var focusPeriods: [Int] {
        switch self {
        case .custom, .balanced: return []
        case .strongStart: return [0, 1]
        case .strongFinish: return [6, 7]
        }
    }
}

/// Skill levels for balancing: 1...5 stars, unknown players count as average.
enum SkillLevel {
    static let range = 1...5
    static let unknown = 3

    static func value(_ skill: Int?) -> Int {
        guard let skill else { return unknown }
        return min(max(skill, range.lowerBound), range.upperBound)
    }
}

/// Finds the exact best assignment of skill levels to NBB rows by enumerating every
/// distinct arrangement of the skill multiset (at most ~1.7 million for 12 players with
/// five levels). Players with the same level keep the coach's order, so the result is
/// deterministic and as close to the coach's own order as the strategy allows.
struct LineupOptimizer: Sendable {
    func order(_ players: [RotationPlayer], strategy: LineupStrategy) -> [RotationPlayer] {
        guard strategy != .custom, let pattern = SnakePatterns.byPlayerCount[players.count] else { return players }
        let skills = players.map { SkillLevel.value($0.skill) }
        let levels = Array(Set(skills)).sorted(by: >)
        var search = Search(rows: pattern.periodsByPosition.map { $0.map { $0 - 1 } },
                            levels: levels,
                            counts: levels.map { level in skills.filter { $0 == level }.count },
                            focus: strategy.focusPeriods)
        search.place(row: 0)
        // Map the best skill per row back to players, taking equal levels in the coach's order.
        var used = Set<Int>()
        return search.best.map { level in
            let index = players.indices.first { !used.contains($0) && skills[$0] == level }!
            used.insert(index)
            return players[index]
        }
    }

    /// Lower is better: first minus the focus periods' total, then the sum of squared
    /// period totals (the total is fixed, so this is minimal exactly when spread is minimal).
    static func score(periodSums: [Int], strategy: LineupStrategy) -> (focus: Int, spread: Int) {
        (-strategy.focusPeriods.reduce(0) { $0 + periodSums[$1] }, periodSums.reduce(0) { $0 + $1 * $1 })
    }

    private struct Search {
        let rows: [[Int]]
        let levels: [Int]
        var counts: [Int]
        let focus: [Int]
        var sums = [Int](repeating: 0, count: GameFormat.periodCount)
        var current: [Int] = []
        var best: [Int] = []
        var bestScore = (focus: Int.max, spread: Int.max)

        init(rows: [[Int]], levels: [Int], counts: [Int], focus: [Int]) {
            self.rows = rows
            self.levels = levels
            self.counts = counts
            self.focus = focus
            current.reserveCapacity(rows.count)
        }

        mutating func place(row: Int) {
            if row == rows.count {
                let score = (-focus.reduce(0) { $0 + sums[$1] }, sums.reduce(0) { $0 + $1 * $1 })
                if score < bestScore {
                    bestScore = score
                    best = current
                }
                return
            }
            for index in levels.indices where counts[index] > 0 {
                let level = levels[index]
                counts[index] -= 1
                for period in rows[row] { sums[period] += level }
                current.append(level)
                place(row: row + 1)
                current.removeLast()
                for period in rows[row] { sums[period] -= level }
                counts[index] += 1
            }
        }
    }
}

/// Free version limits. Premium is a one-time, non-consumable in-app purchase.
enum PremiumRules {
    static let freeGameLimit = 3

    static func canCreateGame(storedGames: Int, isPremium: Bool) -> Bool {
        isPremium || storedGames < freeGameLimit
    }

    static func canUse(_ strategy: LineupStrategy, isPremium: Bool) -> Bool {
        isPremium || strategy == .custom
    }
}
