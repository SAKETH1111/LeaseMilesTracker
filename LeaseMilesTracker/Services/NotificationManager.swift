import Foundation
import UserNotifications

@MainActor
class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    
    private init() {}
    
    func requestPermission() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .badge, .sound]
            )
            return granted
        } catch {
            print("Error requesting notification permission: \(error)")
            return false
        }
    }
    
    func scheduleMonthlyReminder(dayOfMonth: Int) async {
        await cancelAllNotifications()
        
        let content = UNMutableNotificationContent()
        content.title = "Lease Miles Reminder"
        content.body = "Don't forget to update your odometer reading!"
        content.sound = .default
        
        var dateComponents = DateComponents()
        dateComponents.day = dayOfMonth
        dateComponents.hour = 9
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(
            identifier: "monthly-reminder",
            content: content,
            trigger: trigger
        )
        
        do {
            try await UNUserNotificationCenter.current().add(request)
            print("Monthly reminder scheduled for day \(dayOfMonth)")
        } catch {
            print("Error scheduling monthly reminder: \(error)")
        }
    }
    
    func scheduleThresholdAlert() async {
        let content = UNMutableNotificationContent()
        content.title = "Lease Miles Alert"
        content.body = "You're approaching your lease mileage limit! Tap to update your odometer."
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "threshold-alert",
            content: content,
            trigger: trigger
        )
        
        do {
            try await UNUserNotificationCenter.current().add(request)
            print("Threshold alert scheduled")
        } catch {
            print("Error scheduling threshold alert: \(error)")
        }
    }
    
    func cancelAllNotifications() async {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        print("All notifications cancelled")
    }
    
    func getNotificationSettings() async -> UNNotificationSettings {
        return await UNUserNotificationCenter.current().notificationSettings()
    }
}
