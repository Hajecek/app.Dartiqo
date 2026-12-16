import Foundation
import UIKit
import UserNotifications
import FirebaseCore
import FirebaseMessaging

extension Notification.Name {
    static let dartiqoPushToken = Notification.Name("dartiqo.push.token")
    static let dartiqoPushReceived = Notification.Name("dartiqo.push.received")
    static let dartiqoPushOpened = Notification.Name("dartiqo.push.opened")
}

/// Stejný postup jako Privofit: FirebaseMessaging až po skutečném APNS tokenu, pak FCM token na server.
final class PushRegistrar: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate, MessagingDelegate {
    static weak var shared: PushRegistrar?
    private var firebaseReady = false
    private var hasRealAPNSToken = false

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        Self.shared = self
        firebaseReady = configureFirebaseIfPossible()
        if firebaseReady {
            Messaging.messaging().delegate = self
            print("[FCM] Firebase připraven")
        } else {
            print("[FCM] Chybí GoogleService-Info.plist – FCM token až po přidání Firebase projektu Dartiqo")
        }
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func registerForPushes() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined:
            let allowed = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])) ?? false
            if allowed { UIApplication.shared.registerForRemoteNotifications() }
        case .authorized, .provisional, .ephemeral:
            UIApplication.shared.registerForRemoteNotifications()
        default:
            break
        }
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        print("[FCM] APNS token přijat (\(deviceToken.count) B), předávám FCM…")
        hasRealAPNSToken = true
        guard firebaseReady else { return }
        Messaging.messaging().apnsToken = deviceToken
        Messaging.messaging().token { token, error in
            DispatchQueue.main.async {
                if let error {
                    print("[FCM] Chyba při načtení tokenu: \(error.localizedDescription)")
                    return
                }
                guard let token, !token.isEmpty else {
                    print("[FCM] FCM token je prázdný")
                    return
                }
                self.publish(token)
            }
        }
    }

    private func publish(_ token: String) {
        print("[FCM] FCM token: \(token)")
        NotificationCenter.default.post(name: .dartiqoPushToken, object: token)
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        hasRealAPNSToken = false
        print("[FCM] APNS registrace selhala: \(error.localizedDescription)")
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        let route = Self.route(notification.request.content.userInfo)
        return await MainActor.run {
            NotificationCenter.default.post(name: .dartiqoPushReceived, object: nil, userInfo: route.userInfo)
            // Zpráva do chatu, který je právě otevřený: banner ani zvuk, chat ji ukáže sám.
            return Self.isVisibleChat(route) ? [] : [.banner, .list, .sound]
        }
    }

    /// Push o zprávě patří do právě otevřeného chatu (podle id konverzace, případně podle pisatele).
    @MainActor static func isVisibleChat(_ route: PushRoute) -> Bool {
        guard route.isMessage else { return false }
        if let id = route.conversationId, id == SocialChatModel.visibleConversationId { return true }
        if let sender = route.senderPublicId, sender == SocialChatModel.visibleOtherPublicId { return true }
        return false
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let route = Self.route(response.notification.request.content.userInfo)
        Task { @MainActor in
            Self.pendingRoute = route
            NotificationCenter.default.post(name: .dartiqoPushOpened, object: nil, userInfo: route.userInfo)
        }
        completionHandler()
    }

    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        NotificationCenter.default.post(name: .dartiqoPushReceived, object: nil, userInfo: Self.route(userInfo).userInfo)
        completionHandler(.newData)
    }

    /// Klepnutí na notifikaci ještě před tím, než SwiftUI stihne poslouchat (studený start).
    /// Nese celý cíl, u zprávy i `conversationId`.
    @MainActor static var pendingRoute: PushRoute?

    nonisolated func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let fcmToken, !fcmToken.isEmpty, messaging.apnsToken != nil else { return }
        Task { @MainActor in
            guard self.hasRealAPNSToken else { return }
            self.publish(fcmToken)
        }
    }

    func currentToken() -> String? {
        guard firebaseReady, hasRealAPNSToken, Messaging.messaging().apnsToken != nil,
              let token = Messaging.messaging().fcmToken, !token.isEmpty else { return nil }
        return token
    }

    private func configureFirebaseIfPossible() -> Bool {
        for name in ["GoogleService-Info", "GoogleService-Info-dartiqo"] {
            guard let path = Bundle.main.path(forResource: name, ofType: "plist"),
                  let options = FirebaseOptions(contentsOfFile: path),
                  options.googleAppID.contains(":ios:") else { continue }
            if FirebaseApp.app() == nil {
                FirebaseApp.configure(options: options)
            }
            return FirebaseApp.app() != nil
        }
        return false
    }

    /// Hodnoty z pushe: nahoře v `userInfo` (APNS) nebo v `data` (FCM). Server posílá jen řetězce.
    nonisolated static func route(_ userInfo: [AnyHashable: Any]) -> PushRoute {
        let data = userInfo["data"] as? [AnyHashable: Any]
        func value(_ key: String) -> String? {
            for source in [userInfo, data ?? [:]] {
                if let text = source[key] as? String, !text.isEmpty { return text }
            }
            return nil
        }
        return PushRoute(
            type: value("type"),
            conversationId: value("conversationId"),
            // Server ho dnes neposílá; kdyby přibyl, potlačí push i v nové konverzaci bez id.
            senderPublicId: value("publicId") ?? value("senderPublicId"),
            tournamentId: value("tournamentId")
        )
    }
}

/// Cíl pushe: typ a u zprávy konverzace (případně pisatel).
nonisolated struct PushRoute: Sendable, Equatable {
    var type: String?
    var conversationId: String?
    var senderPublicId: String?
    /// Turnaj z Tournament Hubu (`tournament.*`).
    var tournamentId: String?

    /// `social.message` i `social.message_request`.
    var isMessage: Bool { type?.hasPrefix("social.message") == true }

    var userInfo: [String: Any] {
        var info: [String: Any] = [:]
        if let type { info["type"] = type }
        if let conversationId { info["conversationId"] = conversationId }
        if let senderPublicId { info["senderPublicId"] = senderPublicId }
        if let tournamentId { info["tournamentId"] = tournamentId }
        return info
    }

    init(type: String?, conversationId: String? = nil, senderPublicId: String? = nil, tournamentId: String? = nil) {
        self.type = type
        self.conversationId = conversationId
        self.senderPublicId = senderPublicId
        self.tournamentId = tournamentId
    }

    init(userInfo: [AnyHashable: Any]?) {
        self.init(
            type: userInfo?["type"] as? String,
            conversationId: userInfo?["conversationId"] as? String,
            senderPublicId: userInfo?["senderPublicId"] as? String,
            tournamentId: userInfo?["tournamentId"] as? String
        )
    }
}
