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

// ═══ 2 Ara 2026 (#9236, rakip Pillars/Muslim Pro "ezan sayacı kilit ekranı + Dynamic Island"): EZAN CANLI ETKİNLİĞİ ═══
// Uygulama açılınca sıradaki vakit için başlatılır; sayaç Text(timerInterval:) ile sistemde akar (güncelleme gerekmez).
// Vakit gelince etkinlik kendiliğinden "bayat" olur, uygulama sonraki açılışta yenisini başlatır / eskisini bitirir.
@available(iOS 16.1, *)
public struct RavzaEzanAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var vakitAd: String     // "Akşam"
        public var saat: String        // "17:51"
        public var hedef: Date         // vakit anı
        public var yer: String         // "Çankaya, Ankara"
        public init(vakitAd: String, saat: String, hedef: Date, yer: String) { self.vakitAd = vakitAd; self.saat = saat; self.hedef = hedef; self.yer = yer }
    }
    public init() {}
}
