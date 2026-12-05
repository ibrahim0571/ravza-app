import Foundation
import Security
import Network

final class TesbihKuyruk {
    static let shared = TesbihKuyruk()

    private struct BekleyenPaket: Codable {
        let adet: Int
        let requestId: String

        enum CodingKeys: String, CodingKey {
            case adet
            case requestId = "request_id"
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

    func arti1() {
        islemKuyrugu.async { [weak self] in
            guard let self = self else { return }

            let bugunTarih = Self.tarihBicimlendirici.string(from: Date())
            let kayitliTarih = self.defaults.string(forKey: self.tarihAnahtari)
            if kayitliTarih != bugunTarih {
                self.defaults.set(bugunTarih, forKey: self.tarihAnahtari)
                self.defaults.set(1, forKey: self.bugunAnahtari)
            } else {
                let mevcutBugun = self.defaults.integer(forKey: self.bugunAnahtari)
                self.defaults.set(mevcutBugun + 1, forKey: self.bugunAnahtari)
            }

            let mevcutKuyruk = self.defaults.integer(forKey: self.kuyrukAnahtari)
            self.defaults.set(mevcutKuyruk + 1, forKey: self.kuyrukAnahtari)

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

        let kuyruk = defaults.integer(forKey: kuyrukAnahtari)
        var paket = bekleyenPaketiOku()

        if paket == nil {
            guard kuyruk > 0 else { return }
            let yeniPaket = BekleyenPaket(adet: min(kuyruk, 100), requestId: UUID().uuidString)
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

        let govde = SaatTesbihIstek(
            adet: gonderilecek.adet,
            requestId: gonderilecek.requestId,
            cihaz: "watchos",
            zikirId: "genel",
            zikirAd: "Zikir"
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

                let guncelKuyruk = self.defaults.integer(forKey: self.kuyrukAnahtari)
                let kalan = max(0, guncelKuyruk - gonderilecek.adet)
                self.defaults.set(kalan, forKey: self.kuyrukAnahtari)
                self.bekleyenPaketiKaydet(nil)

                if kalan > 0 {
                    self.kuyrukIcindeGonder()
                }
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
