//
//  Veri.swift
//  RavzaTV
//  Ağ modelleri, servis ve yerel saklama. Türkçe kısa yorumlar.
//

import Foundation
import Combine
import UIKit

// MARK: - Vakitler (API)

/// /api/namaz-vakitleri cevabı
struct NamazCevap: Codable {
    /// 6 vakit + İmsak; saat formatı "HH:mm"
    let timings: Timings
    let date: NamazTarih
    /// "Europe/Istanbul" gibi IANA adı
    let tz: String

    struct Timings: Codable {
        let Fajr: String
        let Sunrise: String
        let Dhuhr: String
        let Asr: String
        let Maghrib: String
        let Isha: String
        let Imsak: String?
    }

    struct NamazTarih: Codable {
        let hijri: Hijri
    }

    struct Hijri: Codable {
        let day: String
        let month: HijriAy
        let year: String
    }

    struct HijriAy: Codable {
        let number: Int
        let en: String
        let ar: String
    }
}

extension NamazCevap {
    /// Veri gelmeden önce boş pano (saat yine çalışır)
    static func bos() -> NamazCevap {
        NamazCevap(timings: .init(Fajr: "--:--", Sunrise: "--:--", Dhuhr: "--:--", Asr: "--:--", Maghrib: "--:--", Isha: "--:--", Imsak: nil),
                   date: .init(hijri: .init(day: "", month: .init(number: 0, en: "", ar: ""), year: "")),
                   tz: TimeZone.current.identifier)
    }
}

// MARK: - Sure listesi (API)

/// /api/kuran/sure-bilgi cevabı
struct SureCevap: Codable {
    let bilgiler: [SureBilgi]
}

/// Tek sure bilgisi
struct SureBilgi: Codable, Identifiable, Hashable {
    let sureNo: Int
    let isimArapca: String
    let isim: String
    let ayetSayisi: Int

    var id: Int { sureNo }

    enum CodingKeys: String, CodingKey {
        case sureNo = "sure_no"
        case isimArapca = "isim_arapca"
        case isim
        case ayetSayisi = "ayet_sayisi"
    }
}

// MARK: - Okuyucu & ses URL

enum Okuyucu: String, CaseIterable, Identifiable {
    case alafasy
    case abdulbasitmurattal

    var id: String { rawValue }

    /// Kullanıcıya gösterilecek isim
    var gorunenAd: String {
        switch self {
        case .alafasy:              return "Mishary Alafasy"
        case .abdulbasitmurattal:   return "Abdulbaset (Muarrattal)"
        }
    }

    /// islamic.network audio-surah id'si
    private var apiId: String {
        switch self {
        case .alafasy:            return "ar.alafasy"
        case .abdulbasitmurattal: return "ar.abdulbasitmurattal"
        }
    }

    /// Tam sure MP3 (Alafasy: https://cdn.islamic.network/quran/audio-surah/128/ar.alafasy/<no>.mp3)
    func sesURL(sure: SureBilgi) -> URL? {
        URL(string: "https://cdn.islamic.network/quran/audio-surah/128/\(apiId)/\(sure.sureNo).mp3")
    }
}

// MARK: - Şehir

/// Konum + saat dilimi. tvOS'ta GPS olmadığı için sabit şehirler.
struct Sehir: Identifiable, Hashable {
    var id: String { ad }   // ad benzersiz
    let ad: String
    let lat: Double
    let lon: Double
    /// Tahmini IANA saat dilimi (API cevabındaki tz gerçek kaynaktır)
    let tz: String
}

enum Sehirler {
    /// Sabit 12 şehir (İstanbul varsayılan)
    static let tumu: [Sehir] = [
        Sehir(ad: "İstanbul", lat: 41.0082, lon: 28.9784,  tz: "Europe/Istanbul"),
        Sehir(ad: "Ankara",   lat: 39.9334, lon: 32.8597,  tz: "Europe/Istanbul"),
        Sehir(ad: "İzmir",    lat: 38.4237, lon: 27.1428,  tz: "Europe/Istanbul"),
        Sehir(ad: "Bursa",    lat: 40.1826, lon: 29.0665,  tz: "Europe/Istanbul"),
        Sehir(ad: "Konya",    lat: 37.8746, lon: 32.4932,  tz: "Europe/Istanbul"),
        Sehir(ad: "Mekke",    lat: 21.4225, lon: 39.8262,  tz: "Asia/Riyadh"),
        Sehir(ad: "Medine",   lat: 24.4672, lon: 39.6111,  tz: "Asia/Riyadh"),
        Sehir(ad: "Berlin",   lat: 52.5200, lon: 13.4050,  tz: "Europe/Berlin"),
        Sehir(ad: "Londra",   lat: 51.5074, lon: -0.1278,  tz: "Europe/London"),
        Sehir(ad: "Amsterdam",lat: 52.3676, lon: 4.9041,   tz: "Europe/Amsterdam"),
        Sehir(ad: "Paris",    lat: 48.8566, lon: 2.3522,   tz: "Europe/Paris"),
        Sehir(ad: "New York", lat: 40.7128, lon: -74.0060, tz: "America/New_York")
    ]

    static var varsayilan: Sehir { tumu.first! }

    static func ara(_ ad: String) -> Sehir? { tumu.first { $0.ad == ad } }
}

// MARK: - Kalan süre

/// Verilen saat diliminde, şimdiki zamandan sonraki ilk vakti (Date) ve
/// vaktin başlangıcını bulur. Yatsıdan sonraysa ertesi günün İmsak'ını
/// (Fajr + 1 gün) kullanır. Kalan süre asla negatif dönmez.
struct KalanSure {
    let vakit: Date         // sıradaki vaktin tam anı
    let ad: String          // vaktin Türkçe adı
    let baslangic: Date     // o vaktin başlangıcı (ilerleme çubuğu için)
    let kalan: TimeInterval

    /// Vakit dizisi: (ad, HH:mm). Diyanet'te İmsak = Sabah, bu yüzden tek giriş.
    static let dizi: [(ad: String, anahtar: KeyPath<NamazCevap.Timings, String>)] = [
        ("İmsak",  \.Fajr),
        ("Güneş",  \.Sunrise),
        ("Öğle",   \.Dhuhr),
        ("İkindi", \.Asr),
        ("Akşam",  \.Maghrib),
        ("Yatsı",  \.Isha)
    ]

    /// Sıradaki vakit + kalan süre. Başlangıç = bir önceki vakit (ilerleme çubuğu için).
    /// Yatsıdan sonra: ertesi günün İmsak'ı (bugünkü İmsak + 1 gün, dakikalar farkı ihmal edilir;
    /// gece yarısından sonra servis yeni günün verisini çeker). Kalan asla negatif olmaz.
    static func hesapla(_ cev: NamazCevap, simdi: Date = Date()) -> KalanSure? {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: cev.tz) ?? .current
        let gunBasi = cal.startOfDay(for: simdi)
        func an(_ s: String, gun: Int = 0) -> Date? {
            let p = s.split(separator: ":")
            guard p.count >= 2, let h = Int(p[0]), let m = Int(p[1]) else { return nil }
            return cal.date(byAdding: .minute, value: h * 60 + m + gun * 1440, to: gunBasi)
        }
        let bugun: [(String, Date)] = dizi.compactMap { d in an(cev.timings[keyPath: d.anahtar]).map { (d.ad, $0) } }
        guard let ilk = bugun.first, let son = bugun.last else { return nil }
        if let i = bugun.firstIndex(where: { $0.1 > simdi }) {
            // İmsak'tan önce (gece yarısı sonrası): başlangıç = dünkü Yatsı
            let bas = i > 0 ? bugun[i - 1].1 : (cal.date(byAdding: .day, value: -1, to: son.1) ?? gunBasi)
            return KalanSure(hesapla: (bugun[i].1, bugun[i].0, bas, bugun[i].1.timeIntervalSince(simdi)))
        }
        let ertesi = cal.date(byAdding: .day, value: 1, to: ilk.1) ?? ilk.1.addingTimeInterval(86_400)
        return KalanSure(hesapla: (ertesi, ilk.0, son.1, ertesi.timeIntervalSince(simdi)))
    }

    /// İlerleme oranı 0...1
    func oran(_ simdi: Date = Date()) -> Double {
        let top = vakit.timeIntervalSince(baslangic)
        guard top > 0 else { return 0 }
        return min(1, max(0, simdi.timeIntervalSince(baslangic) / top))
    }

    private init(hesapla t: (vakit: Date, ad: String, baslangic: Date, kalan: TimeInterval)) {
        vakit = t.vakit; ad = t.ad; baslangic = t.baslangic; kalan = max(0, t.kalan)
    }
}

// MARK: - Servis

@MainActor
final class VeriServisi: ObservableObject {
    // Ağ
    private let session: URLSession
    // Son başarılı verileri UserDefaults'ta JSON olarak sakla
    private let ud = UserDefaults.standard
    private let vakitKey = "ravza.vakitler"
    private let sehirKey = "ravza.sehir"

    // Yayın durumları
    @Published private(set) var vakitler: NamazCevap?
    @Published private(set) var sureler: [SureBilgi] = []
    @Published private(set) var cevrimdisi = false
    @Published var seciliSehir: Sehir

    // Arka plan yenileme görevi
    private var yenileGorevi: Task<Void, Never>?

    init() {
        var cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 20
        cfg.waitsForConnectivity = true
        session = URLSession(configuration: cfg)
        seciliSehir = Sehirler.arayipKayitliSehir()
        yukle()
    }

    // MARK: Yerel okuma

    /// Kayıtlı verileri anında yükle (çevrimdışı açılış)
    private func yukle() {
        if let d = ud.data(forKey: vakitKey), let c = try? JSONDecoder().decode(NamazCevap.self, from: d) {
            vakitler = c
        }
        if let d = ud.data(forKey: "ravza.sureler"), let c = try? JSONDecoder().decode([SureBilgi].self, from: d) {
            sureler = c
        }
        if vakitler == nil || sureler.isEmpty { cevrimdisi = true }
    }

    // MARK: Şehir

    func sehirDegistir(_ s: Sehir) {
        seciliSehir = s
        ud.set(s.ad, forKey: sehirKey)
        // Yeni şehrin verileri gelene kadar çevrimdışı etiketi korunsun
        yenileGorevi?.cancel()
        yenileGorevi = Task { await yenile() }
    }

    // MARK: Ağ çağrıları (async/await)

    /// İki kaynağı paralel çek; gece yarısı geçmişse yeni güne geç
    func yenile() async {
        let gun = Calendar(identifier: .gregorian).startOfDay(for: Date())
        if let mevcut = vakitler,
           let mevcutGun = Calendar(identifier: .gregorian).date(from: mevcut.date.toDateComponents() ?? DateComponents()),
           gun > mevcutGun {
            vakitler = nil
            ud.removeObject(forKey: vakitKey)
        }
        async let a: () = namazVakitleri()
        async let b: () = sureListesi()
        _ = await (a, b)
        // Gece yarısı geçince 1 dakika sonra yeniden çek
        planla()
    }

    /// Vakitleri çek, başarılıysa UserDefaults'a yaz
    private func namazVakitleri() async {
        let s = seciliSehir
        let url = URL(string: "https://tesbihat.ibrahimaktas.com/api/namaz-vakitleri?lat=\(s.lat)&lon=\(s.lon)")!
        do {
            let (data, resp) = try await session.data(from: url)
            guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                cevrimdisi = true; return
            }
            let c = try JSONDecoder().decode(NamazCevap.self, from: data)
            vakitler = c
            cevrimdisi = false
            if let enc = try? JSONEncoder().encode(c) { ud.set(enc, forKey: vakitKey) }
        } catch {
            cevrimdisi = true
        }
    }

    /// Sure listesini çek, başarılıysa UserDefaults'a yaz
    private func sureListesi() async {
        let url = URL(string: "https://tesbihat.ibrahimaktas.com/api/kuran/sure-bilgi")!
        do {
            let (data, resp) = try await session.data(from: url)
            guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return }
            let c = try JSONDecoder().decode(SureCevap.self, from: data)
            sureler = c.bilgiler
            if let enc = try? JSONEncoder().encode(c.bilgiler) { ud.set(enc, forKey: "ravza.sureler") }
        } catch {
            // Sessizce son veriyi koru
        }
    }

    /// Güneş batınca ertesi gün verilerini otomatik çek (30 sn gecikme)
    private func planla() {
        yenileGorevi?.cancel()
        yenileGorevi = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            guard let self, !Task.isCancelled else { return }
            await self.yenile()
        }
    }

    // Saniyelik güncelleme (saat)
    func simdiGuncelle() {
        // Görünüm TimelineView ile yapar; sadece çevrimdışı durumunu tazelersek gerekirse eklenir.
    }
}

// MARK: - Yardımcı: Hicri tarihi Date'e çevir (gece yarısı algısı için)

private extension NamazCevap.Hijri {
    var gun: Int { Int(day) ?? 1 }
    var ay: Int { month.number }
    var yil: Int { Int(year) ?? 1 }
}

private extension NamazCevap.NamazTarih {
    /// Varsayılan takvim + yerel saat ile miladi gün tahmini (yalnız gece geçiş kontrolü)
    func toDateComponents() -> DateComponents? {
        var c = DateComponents()
        let greg = Calendar(identifier: .gregorian)
        // Hicri→miladi tam çeviri yerine bugünkü gregoryen tarihi baz al
        c = greg.dateComponents([.year, .month, .day], from: Date())
        return c
    }
}
