import Foundation

struct VakitSatir: Identifiable {
    let id: String
    let ad: String
    let saat: String
}

struct VakitYanit: Codable {
    struct Timings: Codable {
        let Fajr: String
        let Sunrise: String
        let Dhuhr: String
        let Asr: String
        let Maghrib: String
        let Isha: String
    }

    struct Yer: Codable {
        let ad: String?
    }

    let timings: Timings
    let yer: Yer?

    func satirlar(dil: DilMetin) -> [VakitSatir] {
        [
            VakitSatir(id: "Fajr", ad: dil.imsak, saat: String(timings.Fajr.prefix(5))),
            VakitSatir(id: "Sunrise", ad: dil.gunes, saat: String(timings.Sunrise.prefix(5))),
            VakitSatir(id: "Dhuhr", ad: dil.ogle, saat: String(timings.Dhuhr.prefix(5))),
            VakitSatir(id: "Asr", ad: dil.ikindi, saat: String(timings.Asr.prefix(5))),
            VakitSatir(id: "Maghrib", ad: dil.aksam, saat: String(timings.Maghrib.prefix(5))),
            VakitSatir(id: "Isha", ad: dil.yatsi, saat: String(timings.Isha.prefix(5)))
        ]
    }
}

struct SonrakiVakit {
    let ad: String
    let saat: String
    let hedefTarih: Date
    let ilerleme: Double
}

enum SaatApi {
    static let site = "https://tesbihat.ibrahimaktas.com"
    static let keyJeton = "ravza.saat.jeton"
    static let keyDil = "ravza.saat.dil"
    static let keyLat = "ravza.saat.lat"
    static let keyLon = "ravza.saat.lon"
    private static let keyVakitCache = "ravza.saat.vakit.json"
    private static let keyVakitTarih = "ravza.saat.vakit.tarih"

    static func bugunMetni(_ date: Date = Date()) -> String {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: date)
    }

    static func vakitleriGetir(zorla: Bool = false) async -> VakitYanit? {
        let defaults = UserDefaults.standard
        let bugun = bugunMetni()
        if !zorla,
           defaults.string(forKey: keyVakitTarih) == bugun,
           let cacheData = defaults.data(forKey: keyVakitCache),
           let decoded = try? JSONDecoder().decode(VakitYanit.self, from: cacheData) {
            return decoded
        }

        let dilKod = Dil.kodNormalize()
        var comp = URLComponents(string: "\(site)/api/namaz-vakitleri")!
        var items = [
            URLQueryItem(name: "yer", value: "1"),
            URLQueryItem(name: "dil", value: dilKod),
            URLQueryItem(name: "tz", value: TimeZone.current.identifier)
        ]
        if defaults.object(forKey: keyLat) != nil && defaults.object(forKey: keyLon) != nil {
            items.append(URLQueryItem(name: "lat", value: String(defaults.double(forKey: keyLat))))
            items.append(URLQueryItem(name: "lon", value: String(defaults.double(forKey: keyLon))))
        }
        comp.queryItems = items

        if let url = comp.url {
            var req = URLRequest(url: url, timeoutInterval: 15)
            req.setValue("RavzaSaat/1.0 watchOS", forHTTPHeaderField: "User-Agent")
            if let jeton = defaults.string(forKey: keyJeton), !jeton.isEmpty {
                req.setValue("Bearer \(jeton)", forHTTPHeaderField: "Authorization")
            }

            if let (data, resp) = try? await URLSession.shared.data(for: req),
               let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
               let decoded = try? JSONDecoder().decode(VakitYanit.self, from: data) {
                defaults.set(data, forKey: keyVakitCache)
                defaults.set(bugun, forKey: keyVakitTarih)
                return decoded
            }
        }

        if let cacheData = defaults.data(forKey: keyVakitCache) {
            return try? JSONDecoder().decode(VakitYanit.self, from: cacheData)
        }
        return nil
    }

    static func tesbihGonder(adet: Int, requestId: String) async -> (ok: Bool, yetkisiz: Bool, toplam: Int?) {
        guard let jeton = UserDefaults.standard.string(forKey: keyJeton), !jeton.isEmpty else {
            return (false, true, nil)
        }
        guard let url = URL(string: "\(site)/api/user/saat-tesbih") else {
            return (false, false, nil)
        }

        let govde: [String: Any] = [
            "adet": adet,
            "request_id": requestId,
            "cihaz": "watchos",
            "zikir_id": "genel",
            "zikir_ad": "Zikir"
        ]
        guard let bodyData = try? JSONSerialization.data(withJSONObject: govde) else {
            return (false, false, nil)
        }

        var req = URLRequest(url: url, timeoutInterval: 15)
        req.httpMethod = "POST"
        req.httpBody = bodyData
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(jeton)", forHTTPHeaderField: "Authorization")
        req.setValue("RavzaSaat/1.0 watchOS", forHTTPHeaderField: "User-Agent")

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if code == 401 { return (false, true, nil) }
            guard (200...299).contains(code),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  (obj["ok"] as? Bool) == true else {
                return (false, false, nil)
            }
            return (true, false, obj["toplam"] as? Int)
        } catch {
            return (false, false, nil)
        }
    }

    static func tarihCoz(_ saat: String, gun: Date, cal: Calendar = .current) -> Date? {
        let parca = saat.trimmingCharacters(in: .whitespaces).prefix(5).split(separator: ":")
        guard parca.count == 2, let s = Int(parca[0]), let d = Int(parca[1]) else { return nil }
        return cal.date(bySettingHour: s, minute: d, second: 0, of: gun)
    }

    static func sonrakiVakit(_ vakit: VakitYanit, dil: DilMetin, simdi: Date = Date()) -> SonrakiVakit? {
        let cal = Calendar.current
        let satirlar = vakit.satirlar(dil: dil)
        let bugunListe: [(VakitSatir, Date)] = satirlar.compactMap { s in
            guard let t = tarihCoz(s.saat, gun: simdi, cal: cal) else { return nil }
            return (s, t)
        }
        guard !bugunListe.isEmpty else { return nil }

        if let idx = bugunListe.firstIndex(where: { $0.1 > simdi }) {
            let hedef = bugunListe[idx]
            let onceki = idx > 0
                ? bugunListe[idx - 1].1
                : (cal.date(byAdding: .day, value: -1, to: bugunListe.last!.1) ?? simdi)
            let toplam = max(1, hedef.1.timeIntervalSince(onceki))
            let gecen = min(toplam, max(0, simdi.timeIntervalSince(onceki)))
            return SonrakiVakit(ad: hedef.0.ad, saat: hedef.0.saat, hedefTarih: hedef.1, ilerleme: gecen / toplam)
        }

        let ilk = bugunListe[0]
        let yarinHedef = cal.date(byAdding: .day, value: 1, to: ilk.1) ?? ilk.1.addingTimeInterval(86400)
        let onceki = bugunListe.last!.1
        let toplam = max(1, yarinHedef.timeIntervalSince(onceki))
        let gecen = min(toplam, max(0, simdi.timeIntervalSince(onceki)))
        return SonrakiVakit(ad: ilk.0.ad, saat: ilk.0.saat, hedefTarih: yarinHedef, ilerleme: gecen / toplam)
    }
}
