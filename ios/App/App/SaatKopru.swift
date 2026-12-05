import Foundation
import Capacitor
import WatchConnectivity

@objc(SaatKopruPlugin)
public class SaatKopruPlugin: CAPPlugin, CAPBridgedPlugin, WCSessionDelegate {
    public let identifier = "SaatKopruPlugin"
    public let jsName = "SaatKopru"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "jetonGonder", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "durum", returnType: CAPPluginReturnPromise)
    ]

    public override func load() {
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }

    @objc func jetonGonder(_ call: CAPPluginCall) {
        guard WCSession.isSupported() else {
            call.resolve(["ok": false, "supported": false])
            return
        }
        guard let jeton = call.getString("jeton"), !jeton.trimmingCharacters(in: .whitespaces).isEmpty else {
            call.reject("jeton gerekli")
            return
        }

        let session = WCSession.default
        if session.delegate == nil {
            session.delegate = self
        }
        if session.activationState != .activated {
            session.activate()
        }

        let dil = call.getString("dil") ?? "tr"
        var context: [String: Any] = [
            "jeton": jeton,
            "dil": dil
        ]
        if let lat = call.getDouble("lat"), let lon = call.getDouble("lon") {
            context["lat"] = lat
            context["lon"] = lon
        }

        do {
            try session.updateApplicationContext(context)
            call.resolve(["ok": true])
        } catch {
            call.reject("Watch applicationContext gonderilemedi", nil, error)
        }
    }

    @objc func durum(_ call: CAPPluginCall) {
        guard WCSession.isSupported() else {
            call.resolve([
                "isSupported": false,
                "isPaired": false,
                "isWatchAppInstalled": false
            ])
            return
        }

        let session = WCSession.default
        call.resolve([
            "isSupported": true,
            "isPaired": session.isPaired,
            "isWatchAppInstalled": session.isWatchAppInstalled
        ])
    }

    public func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {}

    public func sessionDidBecomeInactive(_ session: WCSession) {}

    public func sessionDidDeactivate(_ session: WCSession) {
        WCSession.default.activate()
    }
}
