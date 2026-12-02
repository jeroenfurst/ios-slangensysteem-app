import Foundation

/// A player injured during a period is replaced for the rest of that period only.
/// The official NBB schedule for later periods is never rewritten; the coach applies
/// the current NBB injury rule and can choose another replacement than the suggestion.
struct InjurySubstitution: Codable, Equatable, Sendable {
    let period: Int
    let injuredID: UUID
    let replacementID: UUID
}

extension Rotation {
    /// Players on court in `period` after applying that period's injury substitutions in order.
    /// Substitutions that no longer fit (injured not on court, replacement already on court) are ignored.
    func lineup(for period: Int, applying substitutions: [InjurySubstitution]) -> [RotationPlayer] {
        guard (1...periods.count).contains(period) else { return [] }
        var lineup = periods[period - 1].players
        let everyone = Dictionary(playerStatistics.map { ($0.player.id, $0.player) }, uniquingKeysWith: { first, _ in first })
        for substitution in substitutions where substitution.period == period {
            guard let index = lineup.firstIndex(where: { $0.id == substitution.injuredID }),
                  !lineup.contains(where: { $0.id == substitution.replacementID }),
                  let replacement = everyone[substitution.replacementID] else { continue }
            lineup[index] = replacement
        }
        return lineup
    }

    /// Substitutions before `period`, comparing the actual line-ups including injury changes.
    func change(into period: Int, applying substitutions: [InjurySubstitution]) -> PeriodChange {
        guard (2...periods.count).contains(period) else { return PeriodChange(incoming: [], outgoing: []) }
        let previous = lineup(for: period - 1, applying: substitutions)
        let current = lineup(for: period, applying: substitutions)
        let previousIDs = Set(previous.map(\.id))
        let currentIDs = Set(current.map(\.id))
        return PeriodChange(incoming: current.filter { !previousIDs.contains($0.id) },
                            outgoing: previous.filter { !currentIDs.contains($0.id) })
    }

    /// Bench players for `period`, the first being "de eerstvolgende": the player whose next
    /// scheduled period comes soonest. Ties and players without a later period follow game order.
    func replacementCandidates(in period: Int, applying substitutions: [InjurySubstitution],
                               order: [RotationPlayer]) -> [RotationPlayer] {
        let onCourt = Set(lineup(for: period, applying: substitutions).map(\.id))
        guard !onCourt.isEmpty else { return [] }
        // A player injured earlier in this period is on the bench but cannot come back in.
        let injured = Set(substitutions.filter { $0.period == period }.map(\.injuredID))
        let unavailable = onCourt.union(injured)
        func nextScheduled(_ player: RotationPlayer) -> Int {
            periods.first { $0.number > period && $0.players.contains { $0.id == player.id } }?.number ?? Int.max
        }
        return order.enumerated()
            .filter { !unavailable.contains($0.element.id) }
            .sorted { (nextScheduled($0.element), $0.offset) < (nextScheduled($1.element), $1.offset) }
            .map(\.element)
    }
}
