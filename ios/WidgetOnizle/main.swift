// Widget önizleme: RavzaWidgets.swift görünümlerini macOS'ta değil, iOS simülatöründe değil,
// doğrudan macOS SwiftUI ImageRenderer ile PNG'ye çizer (CI kontrolü, mağaza dışı).
import SwiftUI
import WidgetKit
import AppKit

@MainActor func ciz<V: View>(_ v: V, _ w: CGFloat, _ h: CGFloat, _ ad: String) {
    let kap = v.frame(width: w - 32, height: h - 32).padding(16).background(ZStack { rzZeminGrad; Girih() }).frame(width: w, height: h).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(12).background(Color(white: 0.12))
    let r = ImageRenderer(content: kap); r.scale = 2
    guard let ns = r.nsImage, let t = ns.tiffRepresentation, let b = NSBitmapImageRep(data: t), let png = b.representation(using: .png, properties: [:]) else { print("HATA", ad); return }
    try! png.write(to: URL(fileURLWithPath: "cikti/\(ad).png")); print("OK", ad)
}
@MainActor func calis() {
    let p = RzProvider()
    var oz = p.ornekOzet(); oz.giris = true; oz.kilinan = ["Fajr", "Dhuhr"]; oz.seri = 12; oz.zikirBugun = 640; oz.zikirHedef = 1000; oz.sabah = true
    oz.hatimAd = "Ramazan Hatmi"; oz.hatimToplam = 30; oz.hatimBiten = 17
    // 1 Ara: vakit widget'ı sağ boşlukta sıradaki dinî gün de görünsün (Diyanet 2026-27 örnek)
    do { let df0 = DateFormatter(); df0.dateFormat = "yyyy-MM-dd"; df0.timeZone = TimeZone(identifier: "Europe/Istanbul")
         oz.diniGunler = [("regaib", DIL == "tr" ? "Regaib Kandili" : "Raghaib Night", "2026-12-10", true), ("mirac", DIL == "tr" ? "Miraç Kandili" : "Isra & Mi'raj", "2027-01-04", true),
                          ("berat", DIL == "tr" ? "Berat Kandili" : "Night of Bara'ah", "2027-01-22", true), ("ramazan-baslangic", DIL == "tr" ? "Ramazan Başlangıcı" : "Start of Ramadan", "2027-02-08", false)]
            .map { k, a, t, g in let d = df0.date(from: t)!; return DiniGun(kod: k, ad: a, gun: d, hedef: g ? d.addingTimeInterval(18 * 3600) : d, gece: g) } }
    let e = RzEntry(date: Date(), v: p.ornekVakit(), o: oz)
    ciz(VakitPanelView(aile: .systemSmall, e: e), 158, 158, "1_vakit_kucuk")
    ciz(VakitPanelView(aile: .systemMedium, e: e), 338, 158, "2_vakit_orta")
    ciz(VakitPanoView(aile: .systemLarge, e: e), 338, 354, "2c_vakit_pano_buyuk")
    ciz(VakitPanoView(aile: .systemExtraLarge, e: e), 715, 354, "2d_vakit_pano_cokbuyuk")
    // 1 Ara: kerahat anı önizlemesi. ImageRenderer Text(.timer)'ı GERÇEK saate göre çizer → akşamı şimdi+20 dk'ya kaydır (kerahat · 20:00 görünür)
    var vk = p.ornekVakit(); let fark = Date().addingTimeInterval(20 * 60).timeIntervalSince(vk.saat[4]); vk.saat = vk.saat.map { $0.addingTimeInterval(fark) }
    let ek = RzEntry(date: Date(), v: vk, o: oz)
    ciz(VakitPanelView(aile: .systemMedium, e: ek), 338, 158, "2b_vakit_orta_kerahat")
    ciz(VakitPanelView(aile: .systemSmall, e: ek), 158, 158, "1b_vakit_kucuk_kerahat")
    // 1 Ara: Dinî Günler widget'ı (Diyanet 2026-27 listesinden örnek: Regaib 10 Ara akşamı, Miraç 4 Oca, Berat 22 Oca, Ramazan 8 Şub)
    var od = oz; let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"; df.timeZone = TimeZone(identifier: "Europe/Istanbul")
    od.diniGunler = [("regaib", DIL == "tr" ? "Regaib Kandili" : "Raghaib Night", "2026-12-10", true), ("mirac", DIL == "tr" ? "Miraç Kandili" : "Isra & Mi'raj", "2027-01-04", true),
                     ("berat", DIL == "tr" ? "Berat Kandili" : "Night of Bara'ah", "2027-01-22", true), ("ramazan-baslangic", DIL == "tr" ? "Ramazan Başlangıcı" : "Start of Ramadan", "2027-02-08", false)]
        .map { k, a, t, g in let d = df.date(from: t)!; return DiniGun(kod: k, ad: a, gun: d, hedef: g ? d.addingTimeInterval(18 * 3600) : d, gece: g) }
    let ed = RzEntry(date: Date(), v: p.ornekVakit(), o: od)
    ciz(DiniGunView(aile: .systemMedium, e: ed), 338, 158, "2c_dini_gunler_orta")
    ciz(DiniGunView(aile: .systemSmall, e: ed), 158, 158, "1c_dini_gunler_kucuk")
    ciz(HalkaView(aile: .systemSmall, e: e), 158, 158, "3_halka")
    // 24 Ara (#12847): Buyuk Geri Sayim (widgetFamily ortam degeri salt okunur: her boy varsayilan yerlesimle cizilir)
    ciz(BuyukSayacView(e: e), 158, 158, "3d_buyuk_kucuk")
    ciz(BuyukSayacView(e: e), 338, 158, "3e_buyuk_orta")
    ciz(BuyukSayacView(e: e), 338, 354, "3f_buyuk_buyuk")
    // 2 Ara (#9207): kilit ekranı (iPhone 15/16 ölçüsü: dikdörtgen 172x76 pt, yuvarlak 76 pt), widget çerçevesi siyah kilit ekranı gibi
    ciz(TumVakitView(e: e).foregroundColor(.white), 196, 100, "3b_kilit_tum_vakitler")
    ciz(KibleKisayolView(e: e).foregroundColor(.white), 100, 100, "3c_kilit_kible")
    ciz(AyetView(aile: .systemMedium, e: e), 338, 158, "4_ayet_orta")
    ciz(AyetView(aile: .systemLarge, e: e), 338, 354, "5_ayet_buyuk")
    ciz(EsmaView(e: e), 158, 158, "6_esma")
    ciz(HicriView(e: e), 158, 158, "7_hicri")
    ciz(CumaView(e: e), 158, 158, "8_cuma")
    ciz(KampanyaView(e: e), 338, 158, "9_kampanya")
    ciz(OrucView(e: e), 338, 158, "10_oruc")
    ciz(NamazTakipView(e: e), 338, 158, "11_namaz")
    ciz(HedeflerView(e: e), 338, 158, "12_hedefler")
    ciz(HatimView(e: e), 158, 158, "13_hatim")
    // 6 Kas: Akıllı Yüzük (bağlı · kopuk · eşleşmemiş)
    ciz(YuzukView(e: e), 158, 158, "14_yuzuk_aktif")
    var o2 = oz; o2.yuzukSon = Date().addingTimeInterval(-7200); o2.yuzukPil = 3
    ciz(YuzukView(e: RzEntry(date: Date(), v: p.ornekVakit(), o: o2)), 158, 158, "15_yuzuk_eski")
    var o3 = oz; o3.yuzukVar = false
    ciz(YuzukView(e: RzEntry(date: Date(), v: p.ornekVakit(), o: o3)), 158, 158, "16_yuzuk_yok")
    // 16 Ara #11914: Android'de olup iOS'ta olmayan 5 widget (Şerit, Adım, Kâbe Canlı, Ezan, Ezkâr)
    ciz(SeritView(aile: .systemMedium, e: e), 338, 158, "17_serit")
    var oa = oz; oa.adim = 6420; oa.adimHedef = 10000
    ciz(AdimView(e: RzEntry(date: Date(), v: p.ornekVakit(), o: oa)), 158, 158, "18_adim")
    ciz(KabeCanliView(aile: .systemSmall, e: e), 158, 158, "19_kabe_kucuk")
    ciz(KabeCanliView(aile: .systemMedium, e: e), 338, 158, "20_kabe_orta")
    ciz(EzanView(e: e), 338, 158, "21_ezan")
    ciz(EzkarView(e: e), 338, 158, "22_ezkar")
    // 16 Ara #11920: kıble bulucu (Misakça örneği: 40.31, 27.67)
    var vkb = e.v; vkb.lat = 40.31; vkb.lon = 27.67
    ciz(KibleBulucuView(aile: .systemSmall, e: RzEntry(date: Date(), v: vkb, o: e.o)), 158, 158, "23_kible_kucuk")
    ciz(KibleBulucuView(aile: .systemMedium, e: RzEntry(date: Date(), v: vkb, o: e.o)), 338, 158, "24_kible_orta")
}
try? FileManager.default.createDirectory(atPath: "cikti", withIntermediateDirectories: true)
MainActor.assumeIsolated { calis() }
