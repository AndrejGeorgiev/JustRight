import UIKit
import UserNotifications

/// Receives the taps on notification buttons.
///
/// When I tap "+1" or "No" on a check-in, iOS starts the app in the background
/// (without opening it) and calls `didReceive`. The app then logs the drink and
/// refreshes the Live Activity before iOS puts it to sleep again.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    /// Show notifications as banners even while the app is open.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let model = AppModel.shared
        switch response.actionIdentifier {
        case NotificationScheduler.addAction:
            await model.checkInAddedDrink()
        case NotificationScheduler.noAction:
            await model.checkInAnsweredNo()
        default:
            // Tapping a drink reminder opens Add drink. Others just open the app.
            let info = response.notification.request.content.userInfo
            if info[NotificationScheduler.openAddKey] as? Bool == true {
                model.openAddDrinkFromReminder()
            } else if let photo = info[NotificationScheduler.photoKey] as? String {
                model.showPhoto(named: photo)
            }
        }
    }
}
