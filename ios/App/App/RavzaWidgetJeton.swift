// iOS ana ekran widget jetonu köprüsü (3 Kas 2026).
// Web (Ravza) girişliyken /api/user/widget-jeton'dan aldığı jetonu buraya verir; jeton ORTAK anahtar zincirine
// (TeamID.com.ibrahimaktas.ravza.paylasim) yazılır, RavzaWidgets eklentisi aynı gruptan okur. App Group gerekmez.
import Foundation
import Capacitor
import Security
import WidgetKit
import UserNotifications
#if canImport(ActivityKit)
import ActivityKit
#endif

enum RzAnahtar {
    static let grup = "ZU23KJAUGH.com.ibrahimaktas.ravza.paylasim"
    static let hesap = "ravza.widget.jeton"
    static func yaz(_ deger: String?) { yazHesap(hesap, deger) }
    static func yazHesap(_ hesap: String, _ deger: String?) {
        let temel: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: hesap, kSecAttrAccessGroup as String: grup]
        SecItemDelete(temel as CFDictionary)
        guard let d = deger, !d.isEmpty else { return }
        var ekle = temel
        ekle[kSecValueData as String] = Data(d.utf8)
        ekle[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(ekle as CFDictionary, nil)
    }
    static func okuHesap(_ hesap: String) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: hesap,
                                kSecAttrAccessGroup as String: grup, kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
}

@objc(RavzaWidgetJeton)
public class RavzaWidgetJeton: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "RavzaWidgetJeton"
    public let jsName = "RavzaWidgetJeton"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "ayarla", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "sil", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "yenile", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "ayarlar", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "rozet", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "yuzukYaz", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "aktiviteGuncelle", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "aktiviteBitir", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "ezanAktivite", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "ezanAktiviteBitir", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "vakitAyar", returnType: CAPPluginReturnPromise),
    ]
    @objc func ayarla(_ call: CAPPluginCall) {
        RzAnahtar.yaz(call.getString("jeton"))
        WidgetCenter.shared.reloadAllTimelines()
        call.resolve(["ok": true])
    }
    @objc func sil(_ call: CAPPluginCall) {
        RzAnahtar.yaz(nil)
        WidgetCenter.shared.reloadAllTimelines()
        call.resolve(["ok": true])
    }
    /// 30 Kas 1.0.11 (İbrahim: "iOS'ta yüzük widget takılı kalıyor, anlık saymıyor"): uygulama yüzük sayısını widget'a
    /// İNTERNETSİZ doğrudan yazar (ortak anahtar zinciri, jetonla aynı grup). Widget sunucu cevabını beklemeden bu değeri
    /// gösterir; aynı gün için sunucu/yerel büyüğü alınır. En fazla 3 sn'de bir yeniden çizdirir (iOS bütçesi).
    @objc func yuzukYaz(_ call: CAPPluginCall) {
        let veri: [String: Any] = ["bugun": call.getInt("bugun") ?? 0, "gun": call.getString("gun") ?? "",
                                   "ad": call.getString("ad") ?? "", "pil": call.getInt("pil") ?? -1, "t": Date().timeIntervalSince1970]
        if let d = try? JSONSerialization.data(withJSONObject: veri) { RzAnahtar.yazHesap("ravza.widget.yuzuk", String(data: d, encoding: .utf8)) }
        let simdi = Date().timeIntervalSince1970
        if simdi - RavzaWidgetJeton.sonCizim > 3 { RavzaWidgetJeton.sonCizim = simdi; WidgetCenter.shared.reloadTimelines(ofKind: "RavzaYuzuk") }
        call.resolve(["ok": true])
    }
    static var sonCizim: Double = 0

    /// 1.0.12 Live Activity: yoksa başlatır, varsa ANINDA günceller (kilit ekranı + Dynamic Island). Kullanıcı Canlı Etkinlik'i
    /// kapattıysa sessizce geçer. Bütçe: yerel update sınırsızdır (push değil); yine de aynı değeri tekrar yazmaz.
    @objc func aktiviteGuncelle(_ call: CAPPluginCall) {
        #if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { call.resolve(["ok": false, "neden": "kapali"]); return }
            let st = RavzaYuzukAttributes.ContentState(bugun: call.getInt("bugun") ?? 0, hedef: max(1, call.getInt("hedef") ?? 2000),
                                                       kampanya: call.getString("kampanya") ?? "", bagli: call.getBool("bagli") ?? true, pil: call.getInt("pil") ?? -1)
            Task {
                if let a = Activity<RavzaYuzukAttributes>.activities.first {
                    if a.content.state != st { await a.update(ActivityContent(state: st, staleDate: Date().addingTimeInterval(3600))) }
                } else {
                    _ = try? Activity.request(attributes: RavzaYuzukAttributes(cihazAd: call.getString("ad") ?? "Zikr Ring"),
                                              content: ActivityContent(state: st, staleDate: Date().addingTimeInterval(3600)), pushType: nil)
                }
                call.resolve(["ok": true])
            }
            return
        }
        #endif
        call.resolve(["ok": false, "neden": "ios_eski"])
    }
    @objc func aktiviteBitir(_ call: CAPPluginCall) {
        #if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            Task {
                for a in Activity<RavzaYuzukAttributes>.activities { await a.end(nil, dismissalPolicy: .after(Date().addingTimeInterval(900))) }
                call.resolve(["ok": true])
            }
            return
        }
        #endif
        call.resolve(["ok": false])
    }
    /// 2 Ara (#9236): ezan Canlı Etkinliği. {vakit_ad, saat, hedef_ms, yer}. Aynı hedef varsa dokunmaz; geçmiş/eskileri bitirir.
    @objc func ezanAktivite(_ call: CAPPluginCall) {
        #if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { call.resolve(["ok": false, "neden": "kapali"]); return }
            let ms = call.getDouble("hedef_ms") ?? 0
            guard ms > Date().timeIntervalSince1970 * 1000 else { call.resolve(["ok": false, "neden": "gecmis"]); return }
            let hedef = Date(timeIntervalSince1970: ms / 1000)
            let st = RavzaEzanAttributes.ContentState(vakitAd: call.getString("vakit_ad") ?? "", saat: call.getString("saat") ?? "",
                                                      hedef: hedef, yer: call.getString("yer") ?? "")
            Task {
                var ayniVar = false
                for a in Activity<RavzaEzanAttributes>.activities {
                    if a.content.state.hedef == hedef && !ayniVar { ayniVar = true; if a.content.state != st { await a.update(ActivityContent(state: st, staleDate: hedef.addingTimeInterval(300))) } }
                    else { await a.end(nil, dismissalPolicy: .immediate) }
                }
                if !ayniVar {
                    _ = try? Activity.request(attributes: RavzaEzanAttributes(), content: ActivityContent(state: st, staleDate: hedef.addingTimeInterval(300)), pushType: nil)
                }
                call.resolve(["ok": true])
            }
            return
        }
        #endif
        call.resolve(["ok": false, "neden": "ios_eski"])
    }
    @objc func ezanAktiviteBitir(_ call: CAPPluginCall) {
        #if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            Task { for a in Activity<RavzaEzanAttributes>.activities { await a.end(nil, dismissalPolicy: .immediate) }; call.resolve(["ok": true]) }
            return
        }
        #endif
        call.resolve(["ok": false])
    }
    @objc func vakitAyar(_ call: CAPPluginCall) {
        if let ham = call.getInt("once_dk") {
            let n = [0, 5, 10, 15, 20, 30, 45].contains(ham) ? ham : 0
            RzAnahtar.yazHesap("ravza.ezan.once", String(n))
            WidgetCenter.shared.reloadAllTimelines()
        }
        let once = Int(RzAnahtar.okuHesap("ravza.ezan.once") ?? "") ?? 0
        WidgetCenter.shared.getCurrentConfigurations { sonuc in
            let varMi = (try? sonuc.get())?.isEmpty == false
            call.resolve(["once_dk": once, "sessiz_dk": 0, "sessiz_destek": false, "widget_var": varMi])
        }
    }
    @objc func yenile(_ call: CAPPluginCall) {
        WidgetCenter.shared.reloadAllTimelines()
        call.resolve(["ok": true])
    }
    /// 26 Kas (İbrahim: "ayarlardan izin vermeye götürsün"): Ravza'nın iOS Ayarlar sayfası (kamera, konum, hareket, bildirim izinleri).
    @objc func ayarlar(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
            call.resolve(["ok": true])
        }
    }
    /// 26 Kas: uygulama simgesi rozeti = okunmamış bildirim sayısı (site zil sayısıyla aynı). 0 = rozeti kaldır.
    @objc func rozet(_ call: CAPPluginCall) {
        let n = max(0, call.getInt("n") ?? 0)
        DispatchQueue.main.async {
            if #available(iOS 16.0, *) { UNUserNotificationCenter.current().setBadgeCount(n) }
            else { UIApplication.shared.applicationIconBadgeNumber = n }
            if n == 0 { UNUserNotificationCenter.current().removeAllDeliveredNotifications() }
            call.resolve(["ok": true])
        }
    }
}

/// Capacitor 6: yerel eklentiyi köprüye kaydeder (storyboard bu sınıfı kullanır).
class RavzaKopruVC: CAPBridgeViewController {
    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(RavzaWidgetJeton())
        bridge?.registerPluginInstance(RavzaAuthPlugin())
    }
}
