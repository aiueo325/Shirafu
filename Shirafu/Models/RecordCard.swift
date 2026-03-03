import Foundation
import SwiftData

@Model
final class RecordCard {
    var title: String
    var amount: Int
    var participantCount: Int
    var memo: String
    var photoData: Data?
    var audioData: Data?
    var isSplitEvenly: Bool
    var customShareAmount: Int
    var isMorningReviewed: Bool
    var settlementDirectionRawValue: String
    var settlementAmount: Int
    var counterpartyName: String

    var session: DrinkingSession?

    init(
        title: String = "",
        amount: Int,
        participantCount: Int,
        memo: String = "",
        photoData: Data? = nil,
        audioData: Data? = nil,
        isSplitEvenly: Bool = true,
        customShareAmount: Int = 0,
        isMorningReviewed: Bool = false,
        settlementDirectionRawValue: String = "",
        settlementAmount: Int = 0,
        counterpartyName: String = "",
        session: DrinkingSession? = nil
    ) {
        self.title = title
        self.amount = amount
        self.participantCount = participantCount
        self.memo = memo
        self.photoData = photoData
        self.audioData = audioData
        self.isSplitEvenly = isSplitEvenly
        self.customShareAmount = customShareAmount
        self.isMorningReviewed = isMorningReviewed
        self.settlementDirectionRawValue = settlementDirectionRawValue
        self.settlementAmount = settlementAmount
        self.counterpartyName = counterpartyName
        self.session = session
    }
}
