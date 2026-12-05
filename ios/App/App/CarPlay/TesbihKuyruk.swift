import Foundation
import Security
import Network

final class TesbihKuyruk {
    static let shared = TesbihKuyruk()

    private struct BekleyenPaket: Codable {
        let adet: Int
        let requestId: String
        var zikirId: String? = nil   // 5 Ara: zikir seçimi (eski kayıtlarda yok → "genel")

        enum CodingKeys: String, CodingKey {
            case adet
            case requestId = "request_id"
            case zikirId = "zikir_id"
        }
    }

    private struct SaatTesbihIstek: Codable {
        let adet: Int
        let requestId: String
        let cihaz: String
        let zikirId: String
        let zikirAd: String

        enum CodingKeys: String, CodingKey {
            case adet
            case requestId = "request_id"
            case cihaz
            case zikirId = "zikir_id"
            case zikirAd = "zikir_ad"
        }
    }

    private let bugunAnahtari = "ravza.carplay.tesbih.bugun"
    private let tarihAnahtari = "ravza.carplay.tesbih.tarih"
    private let kuyrukAnahtari = "ravza.carplay.tesbih.kuyruk"
    private let bekleyenAnahtari = "ravza.carplay.tesbih.bekleyen"
    private let zikirAnahtari = "ravza.carplay.zikir"

    /// 5 Ara (#10109, İbrahim: "arabada hangi düğmeye basacak, ne zikri çekecek"): sitedeki sayaçlarla aynı kimlikler, sitedeki yazım.
    static let zikirler: [(id: String, tr: String, en: String)] = [
        ("subhanallah", "Sübhânallâh", "Subhanallah"),
        ("elhamdulillah", "Elhamdülillâh", "Alhamdulillah"),
        ("allahu-ekber", "Allâhu Ekber", "Allahu Akbar"),
        ("tehlil", "Lâ ilâhe illâllah", "La ilaha illallah"),
        ("istigfar", "Estağfirullah", "Astaghfirullah"),
        ("salavat-kadiri", "Salavat", "Salawat"),
        ("besmele", "Besmele", "Bismillah"),
    ]
    var zikirSira: Int {
        let i = defaults.integer(forKey: zikirAnahtari)
        return (0..<Self.zikirler.count).contains(i) ? i : 0
    }
    var zikirAdi: String {
        let z = Self.zikirler[zikirSira]
        return (Locale.preferredLanguages.first ?? "tr").hasPrefix("tr") ? z.tr : z.en
    }
    /// Bugün seçili zikirden kaç tane çekildi (Now Playing düğmesinin göstereceği sayı)
    var bugunSayi: Int { defaults.integer(forKey: bugunAnahtari + "." + Self.zikirler[zikirSira].id) }
    func zikirDegistir() {
        islemKuyrugu.sync { [weak self] in
            guard let self = self else { return }
            // Seçili zikrin kuyruğu önce gönderilir (paket zikir kimliğini taşır, karışmaz)
            self.defaults.set((self.zikirSira + 1) % Self.zikirler.count, forKey: self.zikirAnahtari)
        }
    }

    private let erisimGrubu = "ZU23KJAUGH.com.ibrahimaktas.ravza.paylasim"
    private let anahtarHesap = "ravza.widget.jeton"
    private let ucNokta = URL(string: "https://tesbihat.ibrahimaktas.com/api/user/saat-tesbih")!

    private let defaults = UserDefaults.standard
    private let islemKuyrugu = DispatchQueue(label: "com.ibrahimaktas.ravza.carplay.tesbih.kuyruk")
    private let agIzleyici = NWPathMonitor()

    private var gonderiliyor = false
    private var agHazir = false

    private static let tarihBicimlendirici: DateFormatter = {
        let bicim = DateFormatter()
        bicim.calendar = Calendar(identifier: .gregorian)
        bicim.locale = Locale(identifier: "en_US_POSIX")
        bicim.dateFormat = "yyyy-MM-dd"
        return bicim
    }()

    private init() {
        agIzleyici.pathUpdateHandler = { [weak self] yol in
            guard let self = self else { return }
            let yeniDurum = (yol.status == .satisfied)
            let baglantiGeldi = yeniDurum && !self.agHazir
            self.agHazir = yeniDurum
            if baglantiGeldi || yeniDurum {
                self.kuyrukIcindeGonder()
            }
        }
        agIzleyici.start(queue: islemKuyrugu)
    }

    deinit {
        agIzleyici.cancel()
    }

    func arti1(_ tamam: ((Int) -> Void)? = nil) {
        islemKuyrugu.async { [weak self] in
            guard let self = self else { return }

            let bugunTarih = Self.tarihBicimlendirici.string(from: Date())
            let kayitliTarih = self.defaults.string(forKey: self.tarihAnahtari)
            let zikirBugun = self.bugunAnahtari + "." + Self.zikirler[self.zikirSira].id
            if kayitliTarih != bugunTarih {
                self.defaults.set(bugunTarih, forKey: self.tarihAnahtari)
                for z in Self.zikirler { self.defaults.removeObject(forKey: self.bugunAnahtari + "." + z.id) }
                self.defaults.set(1, forKey: self.bugunAnahtari)
                self.defaults.set(1, forKey: zikirBugun)
            } else {
                let mevcutBugun = self.defaults.integer(forKey: self.bugunAnahtari)
                self.defaults.set(mevcutBugun + 1, forKey: self.bugunAnahtari)
                self.defaults.set(self.defaults.integer(forKey: zikirBugun) + 1, forKey: zikirBugun)
            }

            let zikirKuyruk = self.kuyrukAnahtari + "." + Self.zikirler[self.zikirSira].id
            self.defaults.set(self.defaults.integer(forKey: zikirKuyruk) + 1, forKey: zikirKuyruk)
            let yeniSayi = self.defaults.integer(forKey: zikirBugun)
            if let tamam = tamam { DispatchQueue.main.async { tamam(yeniSayi) } }

            self.kuyrukIcindeGonder()
        }
    }

    func gonder() {
        islemKuyrugu.async { [weak self] in
            self?.kuyrukIcindeGonder()
        }
    }

    private func kuyrukIcindeGonder() {
        guard !gonderiliyor else { return }

        var paket = bekleyenPaketiOku()

        if paket == nil {
            // Kuyruğu dolu ilk zikri seç (eski tek kuyruk "genel" de boşaltılır)
            var secilen: (anahtar: String, id: String)? = nil
            if defaults.integer(forKey: kuyrukAnahtari) > 0 { secilen = (kuyrukAnahtari, "genel") }
            else {
                for z in Self.zikirler where defaults.integer(forKey: kuyrukAnahtari + "." + z.id) > 0 {
                    secilen = (kuyrukAnahtari + "." + z.id, z.id); break
                }
            }
            guard let s = secilen else { return }
            let kuyruk = defaults.integer(forKey: s.anahtar)
            let yeniPaket = BekleyenPaket(adet: min(kuyruk, 100), requestId: UUID().uuidString, zikirId: s.id)
            defaults.set(kuyruk - yeniPaket.adet, forKey: s.anahtar)
            bekleyenPaketiKaydet(yeniPaket)
            paket = yeniPaket
        }

        guard let gonderilecek = paket, gonderilecek.adet > 0 else {
            bekleyenPaketiKaydet(nil)
            return
        }

        guard let jeton = anahtarZincirindenJetonAl() else {
            return
        }

        let pz = gonderilecek.zikirId ?? "genel"
        let govde = SaatTesbihIstek(
            adet: gonderilecek.adet,
            requestId: gonderilecek.requestId,
            cihaz: "watchos",
            zikirId: pz,
            zikirAd: Self.zikirler.first(where: { $0.id == pz })?.tr ?? "Zikir"
        )

        guard let govdeVerisi = try? JSONEncoder().encode(govde) else {
            return
        }

        var istek = URLRequest(url: ucNokta)
        istek.httpMethod = "POST"
        istek.setValue("application/json", forHTTPHeaderField: "Content-Type")
        istek.setValue("Bearer \(jeton)", forHTTPHeaderField: "Authorization")
        istek.httpBody = govdeVerisi

        gonderiliyor = true

        URLSession.shared.dataTask(with: istek) { [weak self] _, yanit, hata in
            guard let self = self else { return }
            self.islemKuyrugu.async {
                self.gonderiliyor = false

                guard hata == nil,
                      let httpYanit = yanit as? HTTPURLResponse,
                      (200...299).contains(httpYanit.statusCode) else {
                    return
                }

                // Kuyruktan düşüm paket oluşturulurken yapıldı (zikir başına kuyruk); burada yalnız bekleyen paket temizlenir.
                self.bekleyenPaketiKaydet(nil)
                // Başka zikir kuyruğunda bekleyen varsa devam
                self.kuyrukIcindeGonder()
            }
        }.resume()
    }

    private func bekleyenPaketiOku() -> BekleyenPaket? {
        guard let veri = defaults.data(forKey: bekleyenAnahtari) else {
            return nil
        }
        return try? JSONDecoder().decode(BekleyenPaket.self, from: veri)
    }

    private func bekleyenPaketiKaydet(_ paket: BekleyenPaket?) {
        if let paket = paket, let veri = try? JSONEncoder().encode(paket) {
            defaults.set(veri, forKey: bekleyenAnahtari)
        } else {
            defaults.removeObject(forKey: bekleyenAnahtari)
        }
    }

    private func anahtarZincirindenJetonAl() -> String? {
        let sorgu: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccessGroup as String: erisimGrubu,
            kSecAttrAccount as String: anahtarHesap,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var sonuc: AnyObject?
        let durum = SecItemCopyMatching(sorgu as CFDictionary, &sonuc)
        guard durum == errSecSuccess,
              let veri = sonuc as? Data,
              let jeton = String(data: veri, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
              !jeton.isEmpty else {
            return nil
        }
        return jeton
    }
}
