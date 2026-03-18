import Foundation
import SwiftData

@Model
final class DrinkingSession {
    var notificationKey: String
    var startedAt: Date
    var lastRecordAt: Date
    var isEnded: Bool
    var isSettlementCompleted: Bool
    var organizedCompletedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \RecordCard.session)
    var cards: [RecordCard]

    init(
        notificationKey: String = UUID().uuidString,
        startedAt: Date = .now,
        lastRecordAt: Date = .now,
        isEnded: Bool = false,
        isSettlementCompleted: Bool = false,
        organizedCompletedAt: Date? = nil,
        cards: [RecordCard] = []
    ) {
        self.notificationKey = notificationKey
        self.startedAt = startedAt
        self.lastRecordAt = lastRecordAt
        self.isEnded = isEnded
        self.isSettlementCompleted = isSettlementCompleted
        self.organizedCompletedAt = organizedCompletedAt
        self.cards = cards
    }
}
