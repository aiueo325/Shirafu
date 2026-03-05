import Foundation
import SwiftData

@Model
final class RecordCard {
    var title: String
    var amount: Int
    var participantCount: Int
    var memo: String
    var photoData: Data?
    var photoDataList: [Data]
    var audioData: Data?
    var isSplitEvenly: Bool
    var customShareAmount: Int
    var isMorningReviewed: Bool
    var settlementDirectionRawValue: String
    var settlementAmount: Int
    var counterpartyName: String
    var isSettled: Bool
    var isPaidOff: Bool

    var session: DrinkingSession?

    init(
        title: String = "",
        amount: Int,
        participantCount: Int,
        memo: String = "",
        photoData: Data? = nil,
        photoDataList: [Data] = [],
        audioData: Data? = nil,
        isSplitEvenly: Bool = true,
        customShareAmount: Int = 0,
        isMorningReviewed: Bool = false,
        settlementDirectionRawValue: String = "",
        settlementAmount: Int = 0,
        counterpartyName: String = "",
        isSettled: Bool = false,
        isPaidOff: Bool = false,
        session: DrinkingSession? = nil
    ) {
        self.title = title
        self.amount = amount
        self.participantCount = participantCount
        self.memo = memo
        self.photoData = photoData
        self.photoDataList = photoDataList
        self.audioData = audioData
        self.isSplitEvenly = isSplitEvenly
        self.customShareAmount = customShareAmount
        self.isMorningReviewed = isMorningReviewed
        self.settlementDirectionRawValue = settlementDirectionRawValue
        self.settlementAmount = settlementAmount
        self.counterpartyName = counterpartyName
        self.isSettled = isSettled
        self.isPaidOff = isPaidOff
        self.session = session
    }
}
