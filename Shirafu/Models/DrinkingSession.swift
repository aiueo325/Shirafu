import Foundation
import SwiftData

@Model
final class DrinkingSession {
    var startedAt: Date
    var isEnded: Bool
    var isSettlementCompleted: Bool

    @Relationship(deleteRule: .cascade, inverse: \RecordCard.session)
    var cards: [RecordCard]

    init(
        startedAt: Date = .now,
        isEnded: Bool = false,
        isSettlementCompleted: Bool = false,
        cards: [RecordCard] = []
    ) {
        self.startedAt = startedAt
        self.isEnded = isEnded
        self.isSettlementCompleted = isSettlementCompleted
        self.cards = cards
    }
}
