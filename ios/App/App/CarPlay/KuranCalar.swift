import Foundation
import AVFoundation
import MediaPlayer

enum RavzaDil: String {
    case tr
    case en
    case ar

    static var aktif: RavzaDil {
        let tercih = (Locale.preferredLanguages.first ?? "en").lowercased()
        if tercih.hasPrefix("tr") {
            return .tr
        }
        if tercih.hasPrefix("ar") {
            return .ar
        }
        return .en
    }
}

struct SureBilgi {
    let no: Int
    let tr: String
    let en: String
    let ar: String

    func ad(dil: RavzaDil = .aktif) -> String {
        switch dil {
        case .tr: return tr
        case .en: return en
        case .ar: return ar
        }
    }
}

struct KariBilgi {
    let id: Int
    let ad: String
}

struct SonDinlenenKayit: Codable, Equatable {
    let sure: Int
    let kari: Int
    let tarih: TimeInterval
}

enum KuranVerisi {
    static let varsayilanKari = KariBilgi(id: 7, ad: "Mishari Rashid al-Afasy")

    static let kariler: [KariBilgi] = [
        KariBilgi(id: 7, ad: "Mishari Rashid al-Afasy"),
        KariBilgi(id: 2, ad: "AbdulBaset Murattal"),
        KariBilgi(id: 1, ad: "AbdulBaset Mujawwad"),
        KariBilgi(id: 3, ad: "Abdur-Rahman as-Sudais"),
        KariBilgi(id: 4, ad: "Abu Bakr al-Shatri"),
        KariBilgi(id: 5, ad: "Hani ar-Rifai"),
        KariBilgi(id: 6, ad: "Mahmoud Khalil Al-Husary"),
        KariBilgi(id: 9, ad: "Minshawi Murattal"),
        KariBilgi(id: 10, ad: "Sa'ud ash-Shuraym"),
        KariBilgi(id: 12, ad: "Husary Muallim")
    ]

    static let sureler: [SureBilgi] = [
        SureBilgi(no: 1, tr: "Fâtiha", en: "Al-Fatihah", ar: "الفاتحة"),
        SureBilgi(no: 2, tr: "Bakara", en: "Al-Baqarah", ar: "البقرة"),
        SureBilgi(no: 3, tr: "Âl-i İmrân", en: "Ali 'Imran", ar: "آل عمران"),
        SureBilgi(no: 4, tr: "Nisâ", en: "An-Nisa", ar: "النساء"),
        SureBilgi(no: 5, tr: "Mâide", en: "Al-Ma'idah", ar: "المائدة"),
        SureBilgi(no: 6, tr: "En'âm", en: "Al-An'am", ar: "الأنعام"),
        SureBilgi(no: 7, tr: "A'râf", en: "Al-A'raf", ar: "الأعراف"),
        SureBilgi(no: 8, tr: "Enfâl", en: "Al-Anfal", ar: "الأنفال"),
        SureBilgi(no: 9, tr: "Tevbe", en: "At-Tawbah", ar: "التوبة"),
        SureBilgi(no: 10, tr: "Yûnus", en: "Yunus", ar: "يونس"),
        SureBilgi(no: 11, tr: "Hûd", en: "Hud", ar: "هود"),
        SureBilgi(no: 12, tr: "Yûsuf", en: "Yusuf", ar: "يوسف"),
        SureBilgi(no: 13, tr: "Ra'd", en: "Ar-Ra'd", ar: "الرعد"),
        SureBilgi(no: 14, tr: "İbrâhim", en: "Ibrahim", ar: "إبراهيم"),
        SureBilgi(no: 15, tr: "Hicr", en: "Al-Hijr", ar: "الحجر"),
        SureBilgi(no: 16, tr: "Nahl", en: "An-Nahl", ar: "النحل"),
        SureBilgi(no: 17, tr: "İsrâ", en: "Al-Isra", ar: "الإسراء"),
        SureBilgi(no: 18, tr: "Kehf", en: "Al-Kahf", ar: "الكهف"),
        SureBilgi(no: 19, tr: "Meryem", en: "Maryam", ar: "مريم"),
        SureBilgi(no: 20, tr: "Tâhâ", en: "Taha", ar: "طه"),
        SureBilgi(no: 21, tr: "Enbiyâ", en: "Al-Anbya", ar: "الأنبياء"),
        SureBilgi(no: 22, tr: "Hac", en: "Al-Hajj", ar: "الحج"),
        SureBilgi(no: 23, tr: "Mü'minûn", en: "Al-Mu'minun", ar: "المؤمنون"),
        SureBilgi(no: 24, tr: "Nûr", en: "An-Nur", ar: "النور"),
        SureBilgi(no: 25, tr: "Furkân", en: "Al-Furqan", ar: "الفرقان"),
        SureBilgi(no: 26, tr: "Şuarâ", en: "Ash-Shu'ara", ar: "الشعراء"),
        SureBilgi(no: 27, tr: "Neml", en: "An-Naml", ar: "النمل"),
        SureBilgi(no: 28, tr: "Kasas", en: "Al-Qasas", ar: "القصص"),
        SureBilgi(no: 29, tr: "Ankebût", en: "Al-'Ankabut", ar: "العنكبوت"),
        SureBilgi(no: 30, tr: "Rûm", en: "Ar-Rum", ar: "الروم"),
        SureBilgi(no: 31, tr: "Lokmân", en: "Luqman", ar: "لقمان"),
        SureBilgi(no: 32, tr: "Secde", en: "As-Sajdah", ar: "السجدة"),
        SureBilgi(no: 33, tr: "Ahzâb", en: "Al-Ahzab", ar: "الأحزاب"),
        SureBilgi(no: 34, tr: "Sebe'", en: "Saba", ar: "سبأ"),
        SureBilgi(no: 35, tr: "Fâtır", en: "Fatir", ar: "فاطر"),
        SureBilgi(no: 36, tr: "Yâsîn", en: "Ya-Sin", ar: "يس"),
        SureBilgi(no: 37, tr: "Sâffât", en: "As-Saffat", ar: "الصافات"),
        SureBilgi(no: 38, tr: "Sâd", en: "Sad", ar: "ص"),
        SureBilgi(no: 39, tr: "Zümer", en: "Az-Zumar", ar: "الزمر"),
        SureBilgi(no: 40, tr: "Mü'min", en: "Ghafir", ar: "غافر"),
        SureBilgi(no: 41, tr: "Fussilet", en: "Fussilat", ar: "فصلت"),
        SureBilgi(no: 42, tr: "Şûrâ", en: "Ash-Shuraa", ar: "الشورى"),
        SureBilgi(no: 43, tr: "Zuhruf", en: "Az-Zukhruf", ar: "الزخرف"),
        SureBilgi(no: 44, tr: "Duhân", en: "Ad-Dukhan", ar: "الدخان"),
        SureBilgi(no: 45, tr: "Câsiye", en: "Al-Jathiyah", ar: "الجاثية"),
        SureBilgi(no: 46, tr: "Ahkâf", en: "Al-Ahqaf", ar: "الأحقاف"),
        SureBilgi(no: 47, tr: "Muhammed", en: "Muhammad", ar: "محمد"),
        SureBilgi(no: 48, tr: "Fetih", en: "Al-Fath", ar: "الفتح"),
        SureBilgi(no: 49, tr: "Hucurât", en: "Al-Hujurat", ar: "الحجرات"),
        SureBilgi(no: 50, tr: "Kâf", en: "Qaf", ar: "ق"),
        SureBilgi(no: 51, tr: "Zâriyât", en: "Adh-Dhariyat", ar: "الذاريات"),
        SureBilgi(no: 52, tr: "Tûr", en: "At-Tur", ar: "الطور"),
        SureBilgi(no: 53, tr: "Necm", en: "An-Najm", ar: "النجم"),
        SureBilgi(no: 54, tr: "Kamer", en: "Al-Qamar", ar: "القمر"),
        SureBilgi(no: 55, tr: "Rahmân", en: "Ar-Rahman", ar: "الرحمن"),
        SureBilgi(no: 56, tr: "Vâkıa", en: "Al-Waqi'ah", ar: "الواقعة"),
        SureBilgi(no: 57, tr: "Hadîd", en: "Al-Hadid", ar: "الحديد"),
        SureBilgi(no: 58, tr: "Mücâdele", en: "Al-Mujadila", ar: "المجادلة"),
        SureBilgi(no: 59, tr: "Haşr", en: "Al-Hashr", ar: "الحشر"),
        SureBilgi(no: 60, tr: "Mümtehine", en: "Al-Mumtahanah", ar: "الممتحنة"),
        SureBilgi(no: 61, tr: "Saf", en: "As-Saf", ar: "الصف"),
        SureBilgi(no: 62, tr: "Cum'a", en: "Al-Jumu'ah", ar: "الجمعة"),
        SureBilgi(no: 63, tr: "Münâfikûn", en: "Al-Munafiqun", ar: "المنافقون"),
        SureBilgi(no: 64, tr: "Tegâbün", en: "At-Taghabun", ar: "التغابن"),
        SureBilgi(no: 65, tr: "Talâk", en: "At-Talaq", ar: "الطلاق"),
        SureBilgi(no: 66, tr: "Tahrîm", en: "At-Tahrim", ar: "التحريم"),
        SureBilgi(no: 67, tr: "Mülk", en: "Al-Mulk", ar: "الملك"),
        SureBilgi(no: 68, tr: "Kalem", en: "Al-Qalam", ar: "القلم"),
        SureBilgi(no: 69, tr: "Hâkka", en: "Al-Haqqah", ar: "الحاقة"),
        SureBilgi(no: 70, tr: "Meâric", en: "Al-Ma'arij", ar: "المعارج"),
        SureBilgi(no: 71, tr: "Nûh", en: "Nuh", ar: "نوح"),
        SureBilgi(no: 72, tr: "Cin", en: "Al-Jinn", ar: "الجن"),
        SureBilgi(no: 73, tr: "Müzzemmil", en: "Al-Muzzammil", ar: "المزمل"),
        SureBilgi(no: 74, tr: "Müddessir", en: "Al-Muddaththir", ar: "المدثر"),
        SureBilgi(no: 75, tr: "Kıyâmet", en: "Al-Qiyamah", ar: "القيامة"),
        SureBilgi(no: 76, tr: "İnsân", en: "Al-Insan", ar: "الإنسان"),
        SureBilgi(no: 77, tr: "Mürselât", en: "Al-Mursalat", ar: "المرسلات"),
        SureBilgi(no: 78, tr: "Nebe'", en: "An-Naba", ar: "النبأ"),
        SureBilgi(no: 79, tr: "Nâziât", en: "An-Nazi'at", ar: "النازعات"),
        SureBilgi(no: 80, tr: "Abese", en: "'Abasa", ar: "عبس"),
        SureBilgi(no: 81, tr: "Tekvîr", en: "At-Takwir", ar: "التكوير"),
        SureBilgi(no: 82, tr: "İnfitâr", en: "Al-Infitar", ar: "الانفطار"),
        SureBilgi(no: 83, tr: "Mutaffifîn", en: "Al-Mutaffifin", ar: "المطففين"),
        SureBilgi(no: 84, tr: "İnşikâk", en: "Al-Inshiqaq", ar: "الانشقاق"),
        SureBilgi(no: 85, tr: "Burûc", en: "Al-Buruj", ar: "البروج"),
        SureBilgi(no: 86, tr: "Târık", en: "At-Tariq", ar: "الطارق"),
        SureBilgi(no: 87, tr: "A'lâ", en: "Al-A'la", ar: "الأعلى"),
        SureBilgi(no: 88, tr: "Gâşiye", en: "Al-Ghashiyah", ar: "الغاشية"),
        SureBilgi(no: 89, tr: "Fecr", en: "Al-Fajr", ar: "الفجر"),
        SureBilgi(no: 90, tr: "Beled", en: "Al-Balad", ar: "البلد"),
        SureBilgi(no: 91, tr: "Şems", en: "Ash-Shams", ar: "الشمس"),
        SureBilgi(no: 92, tr: "Leyl", en: "Al-Layl", ar: "الليل"),
        SureBilgi(no: 93, tr: "Duhâ", en: "Ad-Duhaa", ar: "الضحى"),
        SureBilgi(no: 94, tr: "İnşirâh", en: "Ash-Sharh", ar: "الشرح"),
        SureBilgi(no: 95, tr: "Tîn", en: "At-Tin", ar: "التين"),
        SureBilgi(no: 96, tr: "Alak", en: "Al-'Alaq", ar: "العلق"),
        SureBilgi(no: 97, tr: "Kadir", en: "Al-Qadr", ar: "القدر"),
        SureBilgi(no: 98, tr: "Beyyine", en: "Al-Bayyinah", ar: "البينة"),
        SureBilgi(no: 99, tr: "Zilzâl", en: "Az-Zalzalah", ar: "الزلزلة"),
        SureBilgi(no: 100, tr: "Âdiyât", en: "Al-'Adiyat", ar: "العاديات"),
        SureBilgi(no: 101, tr: "Kâria", en: "Al-Qari'ah", ar: "القارعة"),
        SureBilgi(no: 102, tr: "Tekâsür", en: "At-Takathur", ar: "التكاثر"),
        SureBilgi(no: 103, tr: "Asr", en: "Al-'Asr", ar: "العصر"),
        SureBilgi(no: 104, tr: "Hümeze", en: "Al-Humazah", ar: "الهمزة"),
        SureBilgi(no: 105, tr: "Fîl", en: "Al-Fil", ar: "الفيل"),
        SureBilgi(no: 106, tr: "Kureyş", en: "Quraysh", ar: "قريش"),
        SureBilgi(no: 107, tr: "Mâûn", en: "Al-Ma'un", ar: "الماعون"),
        SureBilgi(no: 108, tr: "Kevser", en: "Al-Kawthar", ar: "الكوثر"),
        SureBilgi(no: 109, tr: "Kâfirûn", en: "Al-Kafirun", ar: "الكافرون"),
        SureBilgi(no: 110, tr: "Nasr", en: "An-Nasr", ar: "النصر"),
        SureBilgi(no: 111, tr: "Tebbet", en: "Al-Masad", ar: "المسد"),
        SureBilgi(no: 112, tr: "İhlâs", en: "Al-Ikhlas", ar: "الإخلاص"),
        SureBilgi(no: 113, tr: "Felak", en: "Al-Falaq", ar: "الفلق"),
        SureBilgi(no: 114, tr: "Nâs", en: "An-Nas", ar: "الناس")
    ]

    static func sure(no: Int) -> SureBilgi? {
        guard (1...114).contains(no) else { return nil }
        return sureler[no - 1]
    }

    static func kari(id: Int) -> KariBilgi? {
        kariler.first { $0.id == id }
    }
}

final class KuranCalar {
    static let shared = KuranCalar()

    static let seciliKariAnahtari = "ravza.carplay.kari"
    static let sonDinlenenlerAnahtari = "ravza.carplay.son"
    static let sonDinlenenlerDegistiBildirimi = Notification.Name("ravza.carplay.sonDinlenenlerDegisti")

    private struct QuranComYanit: Decodable {
        struct SesDosyasi: Decodable {
            let audioUrl: String?

            enum CodingKeys: String, CodingKey {
                case audioUrl = "audio_url"
            }
        }

        let audioFile: SesDosyasi?

        enum CodingKeys: String, CodingKey {
            case audioFile = "audio_file"
        }
    }

    private let oynatici = AVPlayer()
    private let hizSecenekleri: [Float] = [1.0, 1.25, 1.5, 2.0, 0.75]
    private var aktifHiz: Float = 1.0
    private var aktifSure: Int = 1
    private var aktifKari: Int = KuranVerisi.varsayilanKari.id
    private var istekBelirteci: Int = 0
    private var yedekKullanildi: Bool = false
    private var aktifVeriGorevi: URLSessionDataTask?
    private var zamanGozlemcisi: Any?
    private var durumGozlemcisi: NSKeyValueObservation?
    private var ogeDurumGozlemcisi: NSKeyValueObservation?
    private var bitisGozlemcisi: NSObjectProtocol?
    private var kesintiGozlemcisi: NSObjectProtocol?

    private init() {
        aktifKari = seciliKariId()
        sesOturumunuHazirla()
        uzaktanKomutlariKur()
        oynaticiGozlemcileriniKur()
    }

    deinit {
        if let gozlemci = zamanGozlemcisi {
            oynatici.removeTimeObserver(gozlemci)
        }
        if let bitis = bitisGozlemcisi {
            NotificationCenter.default.removeObserver(bitis)
        }
        if let kesinti = kesintiGozlemcisi {
            NotificationCenter.default.removeObserver(kesinti)
        }
    }

    func seciliKariId() -> Int {
        let kayitli = UserDefaults.standard.integer(forKey: Self.seciliKariAnahtari)
        if kayitli > 0, KuranVerisi.kari(id: kayitli) != nil {
            return kayitli
        }
        return KuranVerisi.varsayilanKari.id
    }

    func sonDinlenenler() -> [SonDinlenenKayit] {
        guard let veri = UserDefaults.standard.data(forKey: Self.sonDinlenenlerAnahtari),
              let kayitlar = try? JSONDecoder().decode([SonDinlenenKayit].self, from: veri) else {
            return []
        }
        return Array(kayitlar.prefix(10))
    }

    func cal(sure: Int, kari: Int) {
        guard (1...114).contains(sure) else { return }

        sesOturumunuHazirla()
        aktifSure = sure
        aktifKari = KuranVerisi.kari(id: kari) != nil ? kari : KuranVerisi.varsayilanKari.id
        yedekKullanildi = false
        istekBelirteci += 1
        let gecerliBelirtec = istekBelirteci

        aktifVeriGorevi?.cancel()
        sonDinlenenlereEkle(sure: aktifSure, kari: aktifKari)
        nowPlayingGuncelle()

        guard let apiUrl = URL(string: "https://api.quran.com/api/v4/chapter_recitations/\(aktifKari)/\(aktifSure)") else {
            yedekUrlIleCal(sure: aktifSure, belirtec: gecerliBelirtec)
            return
        }

        let gorev = URLSession.shared.dataTask(with: apiUrl) { [weak self] veri, yanit, hata in
            guard let self = self else { return }

            let durumKodu = (yanit as? HTTPURLResponse)?.statusCode ?? 0
            if hata == nil,
               (200...299).contains(durumKodu),
               let veri = veri,
               let cozulmus = try? JSONDecoder().decode(QuranComYanit.self, from: veri),
               let hamUrl = cozulmus.audioFile?.audioUrl?.trimmingCharacters(in: .whitespacesAndNewlines),
               let sesUrl = self.tamSesUrl(hamUrl) {
                DispatchQueue.main.async {
                    guard self.istekBelirteci == gecerliBelirtec else { return }
                    self.urlIleBaslat(sesUrl, belirtec: gecerliBelirtec)
                }
                return
            }

            DispatchQueue.main.async {
                guard self.istekBelirteci == gecerliBelirtec else { return }
                self.yedekUrlIleCal(sure: self.aktifSure, belirtec: gecerliBelirtec)
            }
        }
        aktifVeriGorevi = gorev
        gorev.resume()
    }

    func oynat() {
        sesOturumunuHazirla()
        if #available(iOS 16.0, *) {
            oynatici.defaultRate = aktifHiz
        }
        oynatici.play()
        oynatici.rate = aktifHiz
        nowPlayingGuncelle()
    }

    func duraklat() {
        oynatici.pause()
        nowPlayingGuncelle()
    }

    func sonrakiSure() {
        let sonraki = aktifSure < 114 ? aktifSure + 1 : 1
        cal(sure: sonraki, kari: aktifKari)
    }

    func oncekiSure() {
        let onceki = aktifSure > 1 ? aktifSure - 1 : 114
        cal(sure: onceki, kari: aktifKari)
    }

    func hizDegistir() {
        if let indeks = hizSecenekleri.firstIndex(of: aktifHiz) {
            aktifHiz = hizSecenekleri[(indeks + 1) % hizSecenekleri.count]
        } else {
            aktifHiz = 1.0
        }
        if #available(iOS 16.0, *) {
            oynatici.defaultRate = aktifHiz
        }
        if oynatici.timeControlStatus == .playing || oynatici.rate > 0 {
            oynatici.rate = aktifHiz
        }
        nowPlayingGuncelle()
    }

    private func tamSesUrl(_ ham: String) -> URL? {
        if ham.hasPrefix("http://") || ham.hasPrefix("https://") {
            return URL(string: ham)
        }
        if ham.hasPrefix("//") {
            return URL(string: "https:\(ham)")
        }
        let temiz = ham.hasPrefix("/") ? String(ham.dropFirst()) : ham
        return URL(string: "https://verses.quran.com/\(temiz)")
    }

    private func yedekUrlIleCal(sure: Int, belirtec: Int) {
        guard !yedekKullanildi else { return }
        yedekKullanildi = true
        guard let yedekUrl = URL(string: "https://download.quranicaudio.com/qdc/mishari_al_afasy/murattal/\(sure).mp3") else {
            return
        }
        urlIleBaslat(yedekUrl, belirtec: belirtec)
    }

    private func urlIleBaslat(_ url: URL, belirtec: Int) {
        guard istekBelirteci == belirtec else { return }

        if let oncekiBitis = bitisGozlemcisi {
            NotificationCenter.default.removeObserver(oncekiBitis)
            bitisGozlemcisi = nil
        }
        ogeDurumGozlemcisi?.invalidate()
        ogeDurumGozlemcisi = nil

        let oge = AVPlayerItem(url: url)

        ogeDurumGozlemcisi = oge.observe(\.status, options: [.new]) { [weak self] izlenenOge, _ in
            DispatchQueue.main.async {
                guard let self = self, self.istekBelirteci == belirtec else { return }
                switch izlenenOge.status {
                case .readyToPlay:
                    self.nowPlayingGuncelle()
                case .failed:
                    if !self.yedekKullanildi {
                        self.yedekUrlIleCal(sure: self.aktifSure, belirtec: belirtec)
                    }
                default:
                    break
                }
            }
        }

        bitisGozlemcisi = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: oge,
            queue: .main
        ) { [weak self] _ in
            guard let self = self, self.istekBelirteci == belirtec else { return }
            self.sonrakiSure()
        }

        oynatici.replaceCurrentItem(with: oge)
        oynat()
    }

    private func sesOturumunuHazirla() {
        do {
            let oturum = AVAudioSession.sharedInstance()
            try oturum.setCategory(.playback, mode: .default)
            try oturum.setActive(true)
        } catch {
            return
        }
    }

    private func uzaktanKomutlariKur() {
        let merkez = MPRemoteCommandCenter.shared()

        merkez.playCommand.isEnabled = true
        merkez.playCommand.addTarget { [weak self] _ in
            guard let self = self, self.oynatici.currentItem != nil else {
                return .noActionableNowPlayingItem
            }
            self.oynat()
            return .success
        }

        merkez.pauseCommand.isEnabled = true
        merkez.pauseCommand.addTarget { [weak self] _ in
            guard let self = self, self.oynatici.currentItem != nil else {
                return .noActionableNowPlayingItem
            }
            self.duraklat()
            return .success
        }

        merkez.togglePlayPauseCommand.isEnabled = true
        merkez.togglePlayPauseCommand.addTarget { [weak self] _ in
            guard let self = self, self.oynatici.currentItem != nil else {
                return .noActionableNowPlayingItem
            }
            if self.oynatici.timeControlStatus == .playing || self.oynatici.rate > 0 {
                self.duraklat()
            } else {
                self.oynat()
            }
            return .success
        }

        merkez.nextTrackCommand.isEnabled = true
        merkez.nextTrackCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            self.sonrakiSure()
            return .success
        }

        merkez.previousTrackCommand.isEnabled = true
        merkez.previousTrackCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            self.oncekiSure()
            return .success
        }

        merkez.changePlaybackPositionCommand.isEnabled = true
        merkez.changePlaybackPositionCommand.addTarget { [weak self] olay in
            guard let self = self,
                  let konumOlayi = olay as? MPChangePlaybackPositionCommandEvent,
                  self.oynatici.currentItem != nil else {
                return .commandFailed
            }
            let hedef = CMTime(seconds: konumOlayi.positionTime, preferredTimescale: 1000)
            self.oynatici.seek(to: hedef) { [weak self] _ in
                self?.nowPlayingGuncelle()
            }
            return .success
        }
    }

    private func oynaticiGozlemcileriniKur() {
        let aralik = CMTime(seconds: 1.0, preferredTimescale: 1)
        zamanGozlemcisi = oynatici.addPeriodicTimeObserver(forInterval: aralik, queue: .main) { [weak self] _ in
            self?.nowPlayingGuncelle()
        }

        durumGozlemcisi = oynatici.observe(\.timeControlStatus, options: [.new]) { [weak self] _, _ in
            DispatchQueue.main.async {
                self?.nowPlayingGuncelle()
            }
        }

        kesintiGozlemcisi = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] bildirim in
            guard let self = self,
                  let kullaniciBilgisi = bildirim.userInfo,
                  let tipHam = kullaniciBilgisi[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let tip = AVAudioSession.InterruptionType(rawValue: tipHam) else {
                return
            }

            switch tip {
            case .began:
                self.nowPlayingGuncelle()
            case .ended:
                if let secenekHam = kullaniciBilgisi[AVAudioSessionInterruptionOptionKey] as? UInt {
                    let secenekler = AVAudioSession.InterruptionOptions(rawValue: secenekHam)
                    if secenekler.contains(.shouldResume) {
                        self.oynat()
                    }
                }
            @unknown default:
                break
            }
        }
    }

    private func nowPlayingGuncelle() {
        guard let sure = KuranVerisi.sure(no: aktifSure) else { return }
        let kariAd = KuranVerisi.kari(id: aktifKari)?.ad ?? KuranVerisi.varsayilanKari.ad

        var bilgi: [String: Any] = [
            MPMediaItemPropertyTitle: "\(sure.no). \(sure.ad())",
            MPMediaItemPropertyArtist: kariAd,
            MPNowPlayingInfoPropertyDefaultPlaybackRate: NSNumber(value: aktifHiz),
            MPNowPlayingInfoPropertyMediaType: NSNumber(value: MPNowPlayingInfoMediaType.audio.rawValue)
        ]

        if let oge = oynatici.currentItem {
            let toplamSure = CMTimeGetSeconds(oge.duration)
            if toplamSure.isFinite && toplamSure > 0 {
                bilgi[MPMediaItemPropertyPlaybackDuration] = NSNumber(value: toplamSure)
            }
            let konum = CMTimeGetSeconds(oynatici.currentTime())
            if konum.isFinite && konum >= 0 {
                bilgi[MPNowPlayingInfoPropertyElapsedPlaybackTime] = NSNumber(value: konum)
            }
        }

        let caliyorMu = oynatici.timeControlStatus == .playing || oynatici.rate > 0
        bilgi[MPNowPlayingInfoPropertyPlaybackRate] = NSNumber(value: caliyorMu ? oynatici.rate : 0.0)

        let merkez = MPNowPlayingInfoCenter.default()
        merkez.nowPlayingInfo = bilgi
        merkez.playbackState = caliyorMu ? .playing : .paused
    }

    private func sonDinlenenlereEkle(sure: Int, kari: Int) {
        var liste = sonDinlenenler()
        liste.removeAll { $0.sure == sure }
        let yeni = SonDinlenenKayit(sure: sure, kari: kari, tarih: Date().timeIntervalSince1970)
        liste.insert(yeni, at: 0)
        if liste.count > 10 {
            liste = Array(liste.prefix(10))
        }
        if let veri = try? JSONEncoder().encode(liste) {
            UserDefaults.standard.set(veri, forKey: Self.sonDinlenenlerAnahtari)
            NotificationCenter.default.post(name: Self.sonDinlenenlerDegistiBildirimi, object: nil)
        }
    }
}
