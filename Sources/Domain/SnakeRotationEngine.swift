import Foundation

/// Rules from the NBB "Wisseltechniek U8-U10-U12": eight periods of four minutes,
/// grouped in four quarters and two halves, five players on court per period.
enum GameFormat {
    static let periodCount = 8
    static let playersOnCourt = 5
    static let minutesPerPeriod = 4
    static let supportedPlayerCounts = 6...12
}

struct RotationPlayer: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let jerseyNumber: String?
    /// Premium: skill level 1-5 at the time the game was made. Optional, so older snapshots decode.
    var skill: Int? = nil
}

struct GamePeriod: Codable, Equatable, Sendable {
    let number: Int
    let players: [RotationPlayer]

    /// Quarter (Kw. 1-4) as printed on the NBB form: periods 1-2 are quarter 1.
    var quarter: Int { (number + 1) / 2 }
    /// Half (1ste/2de helft): periods 1-4 and 5-8.
    var half: Int { number <= 4 ? 1 : 2 }
}

struct PlayerParticipation: Codable, Equatable, Sendable {
    let player: RotationPlayer
    let periodsPlayed: Int
    var minutesPlayed: Int { periodsPlayed * GameFormat.minutesPerPeriod }
}

/// Who comes on and who goes off at the start of a period.
struct PeriodChange: Equatable, Sendable {
    let incoming: [RotationPlayer]
    let outgoing: [RotationPlayer]
}

struct Rotation: Codable, Equatable, Sendable {
    let periods: [GamePeriod]
    let playerStatistics: [PlayerParticipation]

    /// Substitutions before `period` (1-based). Period 1 has no previous line-up.
    func change(into period: Int) -> PeriodChange {
        guard (2...periods.count).contains(period) else { return PeriodChange(incoming: [], outgoing: []) }
        let previous = periods[period - 2].players
        let current = periods[period - 1].players
        let previousIDs = Set(previous.map(\.id))
        let currentIDs = Set(current.map(\.id))
        return PeriodChange(incoming: current.filter { !previousIDs.contains($0.id) },
                            outgoing: previous.filter { !currentIDs.contains($0.id) })
    }
}

struct SnakePattern: Sendable {
    let playerCount: Int
    /// Period numbers (1...8) for each player position in the NBB form.
    let periodsByPosition: [[Int]]

    var periodAssignments: [[Int]] {
        (1...GameFormat.periodCount).map { period in
            periodsByPosition.enumerated().compactMap { position, periods in
                periods.contains(period) ? position : nil
            }
        }
    }
}

enum RotationError: LocalizedError, Equatable {
    case unsupportedPlayerCount(Int)
    case invalidPeriodCount(Int)
    case duplicatePlayer
    case invalidOfficialPattern(Int)

    var errorDescription: String? {
        switch self {
        case .unsupportedPlayerCount(let count):
            return String(format: NSLocalizedString("error.unsupportedPlayerCount", comment: ""), count)
        case .invalidPeriodCount:
            return NSLocalizedString("error.invalidPeriodCount", comment: "")
        case .duplicatePlayer:
            return NSLocalizedString("error.duplicatePlayer", comment: "")
        case .invalidOfficialPattern:
            return NSLocalizedString("error.invalidOfficialPattern", comment: "")
        }
    }
}

protocol SnakeRotationGenerating {
    func generate(players: [RotationPlayer], periods: Int) throws -> Rotation
}

struct SnakeRotationEngine: SnakeRotationGenerating {
    func generate(players: [RotationPlayer], periods: Int = GameFormat.periodCount) throws -> Rotation {
        guard periods == GameFormat.periodCount else { throw RotationError.invalidPeriodCount(periods) }
        guard let pattern = SnakePatterns.byPlayerCount[players.count] else {
            throw RotationError.unsupportedPlayerCount(players.count)
        }
        guard Set(players.map(\.id)).count == players.count else { throw RotationError.duplicatePlayer }
        let assignments = pattern.periodAssignments
        guard pattern.periodsByPosition.count == players.count,
              assignments.count == GameFormat.periodCount,
              assignments.allSatisfy({ $0.count == GameFormat.playersOnCourt && Set($0).count == GameFormat.playersOnCourt }),
              assignments.flatMap({ $0 }).count == GameFormat.periodCount * GameFormat.playersOnCourt else {
            throw RotationError.invalidOfficialPattern(players.count)
        }
        let gamePeriods = assignments.enumerated().map { index, positions in
            GamePeriod(number: index + 1, players: positions.map { players[$0] })
        }
        let statistics = players.enumerated().map { index, player in
            PlayerParticipation(player: player, periodsPlayed: pattern.periodsByPosition[index].count)
        }
        return Rotation(periods: gamePeriods, playerStatistics: statistics)
    }
}
