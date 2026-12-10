import UIKit
import Capacitor

// 10 Ara 2026: iOS 27 SDK ile derlenen uygulamalar UIScene yaşam döngüsünü benimsemezse
// açılışta UIKit tarafından durduruluyor (_UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption,
// App Review 1.0.17 reddi, iPad Air M3 iPadOS 27.0.1). Capacitor 6'da SceneDelegateProxy yok:
// sahne Info.plist'teki Main storyboard'u (CAPBridgeViewController) yükler, pencere AppDelegate'e de
// yansıtılır (eklentiler bridge'e oradan ulaşır), URL ve evrensel bağlantılar ApplicationDelegateProxy'ye iletilir.
class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard scene is UIWindowScene else { return }
        // Storyboard sahne yapılandırmasından geldiği için pencere UIKit tarafından kurulur.
        if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
            appDelegate.window = window
        }
        // Soğuk açılışta gelen bağlantı / evrensel bağlantı
        if let urlContext = connectionOptions.urlContexts.first {
            iletURL(urlContext)
        }
        if let activity = connectionOptions.userActivities.first {
            _ = ApplicationDelegateProxy.shared.application(UIApplication.shared, continue: activity, restorationHandler: { _ in })
        }
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        for ctx in URLContexts { iletURL(ctx) }
    }

    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        _ = ApplicationDelegateProxy.shared.application(UIApplication.shared, continue: userActivity, restorationHandler: { _ in })
    }

    private func iletURL(_ ctx: UIOpenURLContext) {
        var secenek: [UIApplication.OpenURLOptionsKey: Any] = [:]
        if let kaynak = ctx.options.sourceApplication { secenek[.sourceApplication] = kaynak }
        if let not = ctx.options.annotation { secenek[.annotation] = not }
        secenek[.openInPlace] = ctx.options.openInPlace
        _ = ApplicationDelegateProxy.shared.application(UIApplication.shared, open: ctx.url, options: secenek)
    }
}
