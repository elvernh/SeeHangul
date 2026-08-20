//
//  EveningNudge.swift
//  SeeHangul
//
//  One local reminder at 20:00 when the daily goal is still short. Opted into
//  in onboarding 3; the permission is only ever requested when it is on.
//

import Foundation
import UserNotifications

enum EveningNudge {
    static let identifier = "eveningNudge"
    static let hour = 20

    /// Requests authorization and schedules the reminder. A refusal simply
    /// leaves nothing scheduled.
    @discardableResult
    static func enable(center: UNUserNotificationCenter = .current()) async -> Bool {
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return false }

        var when = DateComponents()
        when.hour = hour
        when.minute = 0

        let content = UNMutableNotificationContent()
        content.title = "Ssiat is waiting"
        content.body = "Scan one object before bed and today still counts."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true))

        try? await center.add(request)
        return true
    }

    static func disable(center: UNUserNotificationCenter = .current()) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
