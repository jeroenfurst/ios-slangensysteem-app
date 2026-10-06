import Foundation

struct RotationPlayer: Codable, Hashable, Identifiable {
    let id: UUID
    let name: String
    let jerseyNumber: String?
}

struct GamePeriod: Codable, Equatable {
    let number: Int
    let players: [RotationPlayer]
}

struct PlayerParticipation: Codable, Equatable {
    let player: RotationPlayer
    let periodsPlayed: Int
    var minutesPlayed: Int { periodsPlayed * 4 }
}

struct Rotation: Codable, Equatable {
    let periods: [GamePeriod]
    let playerStatistics: [PlayerParticipation]
}

struct SnakePattern {
    let playerCount: Int
    /// Period numbers (1...8) for each player position in the NBB form.
    let periodsByPosition: [[Int]]

    var periodAssignments: [[Int]] {
        (1...8).map { period in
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
            return "Voor \(count) spelers publiceert de NBB geen schema in het huidige wisselraster. Kies 6 t/m 12 aanwezige spelers."
        case .invalidPeriodCount:
            return "Het officiële schema bestaat uit precies 8 periodes."
        case .duplicatePlayer:
            return "Een speler staat dubbel in de wedstrijdvolgorde."
        case .invalidOfficialPattern:
            return "Het officiële wisselraster kon niet worden geladen."
        }
    }
}

protocol SnakeRotationGenerating {
    func generate(players: [RotationPlayer], periods: Int) throws -> Rotation
}

struct SnakeRotationEngine: SnakeRotationGenerating {
    func generate(players: [RotationPlayer], periods: Int = 8) throws -> Rotation {
        guard periods == 8 else { throw RotationError.invalidPeriodCount(periods) }
        guard let pattern = SnakePatterns.byPlayerCount[players.count] else {
            throw RotationError.unsupportedPlayerCount(players.count)
        }
        guard Set(players.map(\.id)).count == players.count else { throw RotationError.duplicatePlayer }
        let assignments = pattern.periodAssignments
        guard pattern.periodsByPosition.count == players.count,
              assignments.count == 8,
              assignments.allSatisfy({ $0.count == 5 && Set($0).count == 5 }),
              assignments.flatMap({ $0 }).count == 40 else {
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
