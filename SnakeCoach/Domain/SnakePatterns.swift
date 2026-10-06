import Foundation

enum SnakePatterns {
    // Source: Nederlandse Basketball Bond, "NBB Wisseltechniek U8-U10-U12".
    // PDF published June 2025; linked from the NBB 2026-2027 documents page.
    // https://basketball.nl/app/uploads/2025/06/NBBwisselschemaminiU8U10U12-1.pdf
    // Rows retain the official player-position order. Numbers are periods with an X.
    static let byPlayerCount: [Int: SnakePattern] = [
        6: SnakePattern(playerCount: 6, periodsByPosition: [
            [1,2,3,4,5,7,8], [1,2,3,4,6,7,8], [1,2,3,5,6,7,8],
            [1,2,4,5,6,7,8], [1,3,4,5,6,7], [2,3,4,5,6,8]
        ]),
        7: SnakePattern(playerCount: 7, periodsByPosition: [
            [1,2,3,5,6,8], [1,2,4,5,6,8], [1,2,4,5,7,8],
            [1,3,4,5,7,8], [1,3,4,6,7,8], [2,3,4,6,7], [2,3,5,6,7]
        ]),
        8: SnakePattern(playerCount: 8, periodsByPosition: [
            [1,2,4,5,7], [1,2,4,6,7], [1,3,4,6,7], [1,3,4,6,8],
            [1,3,5,6,8], [2,3,5,6,8], [2,3,5,7,8], [2,4,5,7,8]
        ]),
        9: SnakePattern(playerCount: 9, periodsByPosition: [
            [1,2,4,6,8], [1,3,4,6,8], [1,3,5,6,8], [1,3,5,7,8],
            [1,3,5,7], [2,3,5,7], [2,4,5,7], [2,4,6,7], [2,4,6,8]
        ]),
        10: SnakePattern(playerCount: 10, periodsByPosition: [
            [1,4,6,8], [1,3,6,8], [1,3,5,8], [1,3,5,7], [1,3,5,7],
            [2,3,5,7], [2,4,5,7], [2,4,6,7], [2,4,6,8], [2,4,6,8]
        ]),
        11: SnakePattern(playerCount: 11, periodsByPosition: [
            [1,3,5,7], [1,3,5,7], [1,3,5,8], [1,3,6,8], [1,4,6,8],
            [2,4,6,8], [2,4,6,8], [2,4,6], [2,4,7], [2,5,7], [3,5,7]
        ]),
        12: SnakePattern(playerCount: 12, periodsByPosition: [
            [1,3,5,8], [1,3,6,8], [1,3,6,8], [1,4,6,8], [1,4,6],
            [2,4,6], [2,4,7], [2,4,7], [2,5,7], [2,5,7], [3,5,7], [3,5,8]
        ])
    ]
}
