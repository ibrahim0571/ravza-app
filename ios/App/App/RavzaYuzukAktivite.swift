// 30 Kas 2026 iOS 1.0.12 (İbrahim: "iOS'ta yüzük widget'ı Android gibi canlı ve anlık olmalı").
// Akıllı yüzük CANLI ETKİNLİĞİ (Live Activity): kilit ekranı + Dynamic Island. Widget'ın günlük yenileme bütçesine (40-70)
// takılmaz; uygulama (BLE arka planda bağlıyken) her sayımda activity.update ile ANINDA günceller.
// Bu dosya HEM ana uygulama (başlat/güncelle/bitir) HEM RavzaWidgets (görünüm) hedefinde derlenir.
import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

@available(iOS 16.1, *)
public struct RavzaYuzukAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var bugun: Int          // yüzükten bugün
        public var hedef: Int          // günlük hedef
        public var kampanya: String    // sayımın gittiği hedef (kampanya adı)
        public var bagli: Bool
        public var pil: Int            // -1 = bilinmiyor
        public init(bugun: Int, hedef: Int, kampanya: String, bagli: Bool, pil: Int) {
            self.bugun = bugun; self.hedef = hedef; self.kampanya = kampanya; self.bagli = bagli; self.pil = pil
        }
    }
    public var cihazAd: String
    public init(cihazAd: String) { self.cihazAd = cihazAd }
}
