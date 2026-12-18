import Foundation
import UIKit
import Capacitor
import AuthenticationServices

@objc(RavzaAuthPlugin)
public class RavzaAuthPlugin: CAPPlugin, CAPBridgedPlugin, ASWebAuthenticationPresentationContextProviding {
    public let identifier = "RavzaAuthPlugin"
    public let jsName = "RavzaAuth"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "ac", returnType: CAPPluginReturnPromise)
    ]

    private var aktifOturum: ASWebAuthenticationSession?
    private var aktifOturumKimlik: UUID?

    @objc func ac(_ call: CAPPluginCall) {
        guard let urlStr = call.getString("url"),
              !urlStr.isEmpty,
              let authURL = URL(string: urlStr) else {
            call.reject("Gecersiz URL")
            return
        }

        let oturumKimlik = UUID()

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            self.aktifOturum?.cancel()
            self.aktifOturum = nil
            self.aktifOturumKimlik = oturumKimlik

            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: "ravza"
            ) { [weak self] callbackURL, error in
                DispatchQueue.main.async {
                    if let self = self, self.aktifOturumKimlik == oturumKimlik {
                        self.aktifOturum = nil
                        self.aktifOturumKimlik = nil
                    }

                    if let error = error {
                        let nsError = error as NSError
                        if nsError.domain == ASWebAuthenticationSessionError.errorDomain,
                           nsError.code == ASWebAuthenticationSessionError.Code.canceledLogin.rawValue {
                            call.resolve(["iptal": true])
                        } else {
                            call.reject(error.localizedDescription)
                        }
                        return
                    }

                    if let callbackURL = callbackURL {
                        call.resolve(["url": callbackURL.absoluteString])
                    } else {
                        call.resolve(["iptal": true])
                    }
                }
            }

            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            self.aktifOturum = session

            if !session.start() {
                if self.aktifOturumKimlik == oturumKimlik {
                    self.aktifOturum = nil
                    self.aktifOturumKimlik = nil
                }
                call.reject("Giris penceresi baslatilamadi")
            }
        }
    }

    public func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        if let window = bridge?.viewController?.view.window {
            return window
        }
        if let windowScene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
           let keyWindow = windowScene.windows.first(where: { $0.isKeyWindow }) ?? windowScene.windows.first {
            return keyWindow
        }
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            return window
        }
        return ASPresentationAnchor()
    }
}
