import Foundation

/// Sanal yüzüğün durumu.
///
/// Alanlar Android'deki `Protokol.java` içindeki `Durum` sınıfıyla
/// birebir eşleşir. Değerler MUTLAKTIR, delta değildir.
struct Durum: Equatable {
    /// Toplam dokunuş sayacı (mutlak).
    var sayac: Int = 0
    /// Bugünkü toplam dokunuş (mutlak).
    var bugun: Int = 0
    /// Görev sayacı: her dokunuşta artar, 33'te 0'a döner.
    var gorev: Int = 0
    /// Pil kademesi 0-4.
    var pil: Int = 4
    /// Reklamda yayınlanan cihaz adı.
    var ad: String = "Zikr Ring Sanal"
    /// En son kullanılan tick değeri.
    var sonTick: String = "0"
}

/// iQibla / Umeox yüzük protokolünün cevap üreticisi.
///
/// Gelen her `Pxx` komutunun karşılığı olan `Qxx` metnini döndürür.
/// Alan sırası Android'deki `Protokol.java` ile aynıdır.
enum Protokol {

    /// Protokolde bildirilen yazılım sürümü.
    static let yazilim = "V1.0.0"
    /// Protokolde bildirilen tarih.
    static let tarih = "20260101"
    /// Protokolde bildirilen gerilim (mV).
    static let gerilim = "3900"
    /// Protokolde bildirilen kısa cihaz adı.
    static let kisaAd = "Sanal"

    /// Saniye cinsinden Unix zaman damgası.
    ///
    /// Android karşılığı: `System.currentTimeMillis() / 1000`.
    static func zaman(_ an: Date = Date()) -> String {
        String(Int(an.timeIntervalSince1970))
    }

    /// Pil kademesini 0-4 aralığına sabitler.
    static func pilKademe(_ pil: Int) -> Int {
        min(4, max(0, pil))
    }

    /// Gelen ASCII komutuna karşılık gelen ASCII cevabı üretir.
    ///
    /// - Parameters:
    ///   - komut: Yüzüğe yazılan ham metin (ör. `"P07,<ts>,<tick>"`).
    ///   - d: Güncel sanal yüzük durumu. `P07` işlendiğinde `sonTick` güncellenir.
    /// - Returns: `d002`'den notify edilecek cevap; boşsa cevap yok.
    static func cevap(_ komut: String?, _ d: inout Durum) -> String {
        let ham = (komut ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard ham.count >= 3 else { return "" }

        let harfler = Array(ham)
        let kod = String(harfler[0...2])
        let alan = ham.components(separatedBy: ",")

        switch kod {
        case "P01":
            // Saat eşitleme onayı.
            return "Q01,1"

        case "P02":
            // Pil durumu: durum, kademe, yazılım, tarih, gerilim, ad.
            return "Q02,0,\(pilKademe(d.pil)),\(yazilim),\(tarih),\(gerilim),\(kisaAd)"

        case "P13":
            // Cihaz ayarları onayı.
            return "Q13,0"

        case "P12":
            // Saklı sayılar: indeks, sayac, gorev, bugunToplam, kanal.
            return "Q12,0,\(d.sayac),\(d.gorev),\(d.bugun),0"

        case "P07":
            // Gerçek zamanlı sayım: gelen tick'i yankıla, yoksa son tick.
            var tick = alan.count > 2
                ? alan[2].trimmingCharacters(in: .whitespacesAndNewlines)
                : ""
            if tick.isEmpty {
                let son = d.sonTick.trimmingCharacters(in: .whitespacesAndNewlines)
                tick = son.isEmpty ? "0" : son
            }
            d.sonTick = tick
            // sayac, tick, gorevDurumu=1, gorev, 0, 0, bugunToplam, kanal=0
            return "Q07,\(d.sayac),\(tick),1,\(d.gorev),0,0,\(d.bugun),0"

        case "P37":
            // Cihaz bilgisi: 0, 0, kademe, 0, 0, yazılım, ad.
            return "Q37,0,0,\(pilKademe(d.pil)),0,0,\(yazilim),\(kisaAd)"

        default:
            // Bilinmeyen Pxx -> "Qxx,0" (yalnız geçerli iki haneli kod için).
            if harfler[0] == "P",
               ("0"..."9").contains(harfler[1]),
               ("0"..."9").contains(harfler[2]) {
                return "Q\(String(harfler[1...2])),0"
            }
            return ""
        }
    }

    /// Bir dokunuşu işler: sayaçları artırır ve `Q07` cevabını üretir.
    ///
    /// Android'deki `dokun()` döngüsünün sayaç kısmının saf karşılığıdır;
    /// böylece sayaç artışı ve 33'te sıfırlanma ayrıca test edilebilir.
    static func dokun(_ d: inout Durum, tick: String) -> String {
        d.sayac += 1
        d.bugun += 1
        d.gorev = (d.gorev + 1) % 33
        return cevap("P07,0,\(tick)", &d)
    }
}
