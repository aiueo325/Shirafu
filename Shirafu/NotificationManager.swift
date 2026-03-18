import Foundation
import SwiftData
@preconcurrency import UserNotifications

@MainActor
final class AppNotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = AppNotificationManager()

    private override init() {
        super.init()
    }

    func requestAuthorization() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    func refreshNotifications(using modelContext: ModelContext) {
        let center = UNUserNotificationCenter.current()
        let sessions = (try? modelContext.fetch(FetchDescriptor<DrinkingSession>())) ?? []
        let now = Date()

        center.removeAllPendingNotificationRequests()
        scheduleWeekendPrompt(center: center)

        for session in sessions {
            scheduleNotifications(for: session, now: now, center: center)
        }
    }

    private func scheduleNotifications(for session: DrinkingSession, now: Date, center: UNUserNotificationCenter) {
        if !session.isEnded {
            scheduleMoveReminder(for: session, now: now, center: center)
            scheduleEndReminder(for: session, now: now, center: center)
            return
        }

        if session.cards.contains(where: { !$0.isMorningReviewed }) {
            scheduleMorningReminder(for: session, now: now, center: center)
            return
        }

        if session.cards.contains(where: { $0.isMorningReviewed && !$0.isSettled }) {
            scheduleUnsettledReminder(for: session, now: now, center: center)
        }
    }

    private func scheduleMoveReminder(for session: DrinkingSession, now: Date, center: UNUserNotificationCenter) {
        let fireDate = Calendar.current.date(byAdding: .hour, value: 2, to: session.lastRecordAt) ?? session.lastRecordAt.addingTimeInterval(7200)
        scheduleOneShot(
            id: identifier(for: session, suffix: "move"),
            title: "次のお店に移動しましたか？",
            body: "今のうちに記録しておくと、明日が楽ですよ！",
            fireDate: max(fireDate, now.addingTimeInterval(60)),
            center: center
        )
    }

    private func scheduleEndReminder(for session: DrinkingSession, now: Date, center: UNUserNotificationCenter) {
        guard let fireDate = nextSixAM(after: now) else { return }
        scheduleOneShot(
            id: identifier(for: session, suffix: "end"),
            title: "まだ飲んでますか…？",
            body: "もし解散していたら、スライドして飲み会を終了しましょう。",
            fireDate: fireDate,
            center: center
        )
    }

    private func scheduleMorningReminder(for session: DrinkingSession, now: Date, center: UNUserNotificationCenter) {
        guard let fireDate = nextSevenAM(after: now) else { return }
        scheduleOneShot(
            id: identifier(for: session, suffix: "morning"),
            title: "おはようございます。",
            body: "昨日の楽しさを、忘れる前にスッキリ整理しませんか？",
            fireDate: fireDate,
            center: center
        )
    }

    private func scheduleUnsettledReminder(for session: DrinkingSession, now: Date, center: UNUserNotificationCenter) {
        let baseDate = session.organizedCompletedAt ?? now
        let fireDate = Calendar.current.date(byAdding: .hour, value: 24, to: baseDate) ?? baseDate.addingTimeInterval(86_400)
        scheduleOneShot(
            id: identifier(for: session, suffix: "unsettled"),
            title: "まだ未精算の支払い・回収が残っています。",
            body: "内容を確認して、精算を完了させましょう。",
            fireDate: max(fireDate, now.addingTimeInterval(60)),
            center: center
        )
    }

    private func scheduleWeekendPrompt(center: UNUserNotificationCenter) {
        let saturday = UNMutableNotificationContent()
        saturday.title = "今夜は飲み会ですか？"
        saturday.body = "『Shirafu』を立ち上げて、安心してお酒を楽しみましょう。"
        saturday.sound = .default

        var saturdayDate = DateComponents()
        saturdayDate.weekday = 7
        saturdayDate.hour = 19
        saturdayDate.minute = 0

        let saturdayRequest = UNNotificationRequest(
            identifier: managedIdentifier("weekend-sat"),
            content: saturday,
            trigger: UNCalendarNotificationTrigger(dateMatching: saturdayDate, repeats: true)
        )
        center.add(saturdayRequest)

        let sunday = UNMutableNotificationContent()
        sunday.title = "今夜は飲み会ですか？"
        sunday.body = "『Shirafu』を立ち上げて、安心してお酒を楽しみましょう。"
        sunday.sound = .default

        var sundayDate = DateComponents()
        sundayDate.weekday = 1
        sundayDate.hour = 19
        sundayDate.minute = 0

        let sundayRequest = UNNotificationRequest(
            identifier: managedIdentifier("weekend-sun"),
            content: sunday,
            trigger: UNCalendarNotificationTrigger(dateMatching: sundayDate, repeats: true)
        )
        center.add(sundayRequest)
    }

    private func scheduleOneShot(id: String, title: String, body: String, fireDate: Date, center: UNUserNotificationCenter) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let interval = max(fireDate.timeIntervalSinceNow, 60)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request)
    }

    private func nextSixAM(after date: Date) -> Date? {
        nextTime(hour: 6, minute: 0, after: date)
    }

    private func nextSevenAM(after date: Date) -> Date? {
        nextTime(hour: 7, minute: 0, after: date)
    }

    private func nextTime(hour: Int, minute: Int, after date: Date) -> Date? {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        components.hour = hour
        components.minute = minute
        components.second = 0

        if let sameDay = Calendar.current.date(from: components), sameDay > date {
            return sameDay
        }

        return Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.date(from: components) ?? date)
    }

    private func identifier(for session: DrinkingSession, suffix: String) -> String {
        managedIdentifier("\(session.notificationKey)-\(suffix)")
    }

    private func managedIdentifier(_ raw: String) -> String {
        "shirafu.\(raw)"
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
