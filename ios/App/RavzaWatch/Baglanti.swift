import Foundation
import WatchConnectivity
import WidgetKit

@MainActor
final class Baglanti: NSObject, ObservableObject, WCSessionDelegate {
    @Published var jeton: String = UserDefaults.standard.string(forKey: SaatApi.keyJeton) ?? ""
    @Published var dilKodu: String = Dil.kodNormalize()
    @Published var lat: Double? = UserDefaults.standard.object(forKey: SaatApi.keyLat) != nil ? UserDefaults.standard.double(forKey: SaatApi.keyLat) : nil
    @Published var lon: Double? = UserDefaults.standard.object(forKey: SaatApi.keyLon) != nil ? UserDefaults.standard.double(forKey: SaatApi.keyLon) : nil

    var jetonVar: Bool { !jeton.isEmpty }

    override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
            contextIsle(session.receivedApplicationContext)
        }
    }

    private func contextIsle(_ ctx: [String: Any]) {
        guard !ctx.isEmpty else { return }
        let defaults = UserDefaults.standard
        if let j = ctx["jeton"] as? String, !j.isEmpty {
            defaults.set(j, forKey: SaatApi.keyJeton)
            jeton = j
        }
        if let d = ctx["dil"] as? String, !d.isEmpty {
            defaults.set(d, forKey: SaatApi.keyDil)
            dilKodu = Dil.kodNormalize(d)
        }
        if let yLat = (ctx["lat"] as? NSNumber)?.doubleValue,
           let yLon = (ctx["lon"] as? NSNumber)?.doubleValue {
            defaults.set(yLat, forKey: SaatApi.keyLat)
            defaults.set(yLon, forKey: SaatApi.keyLon)
            lat = yLat
            lon = yLon
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        let ctx = session.receivedApplicationContext
        Task { @MainActor in
            self.contextIsle(ctx)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        Task { @MainActor in
            self.contextIsle(applicationContext)
        }
    }
}
