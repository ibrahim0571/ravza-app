import Foundation

struct DilMetin {
    let tesbih: String
    let sonrakiVakit: String
    let kible: String
    let sifirla: String
    let gonderiliyor: String
    let girisYap: String
    let imsak: String
    let gunes: String
    let ogle: String
    let ikindi: String
    let aksam: String
    let yatsi: String
    let rtl: Bool

    init(
        _ tesbih: String,
        _ sonrakiVakit: String,
        _ kible: String,
        _ sifirla: String,
        _ gonderiliyor: String,
        _ girisYap: String,
        _ imsak: String,
        _ gunes: String,
        _ ogle: String,
        _ ikindi: String,
        _ aksam: String,
        _ yatsi: String,
        rtl: Bool = false
    ) {
        self.tesbih = tesbih
        self.sonrakiVakit = sonrakiVakit
        self.kible = kible
        self.sifirla = sifirla
        self.gonderiliyor = gonderiliyor
        self.girisYap = girisYap
        self.imsak = imsak
        self.gunes = gunes
        self.ogle = ogle
        self.ikindi = ikindi
        self.aksam = aksam
        self.yatsi = yatsi
        self.rtl = rtl
    }
}

enum Dil {
    private static let sozluk: [String: DilMetin] = [
        "tr": DilMetin("Tesbih", "Sonraki vakit", "Kıble", "Sıfırla", "Gönderiliyor", "Giriş yap: telefonda Ravza'yı aç", "İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı"),
        "en": DilMetin("Tasbih", "Next prayer", "Qibla", "Reset", "Sending", "Sign in: open Ravza on phone", "Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "ar": DilMetin("تسبيح", "الصلاة القادمة", "القبلة", "إعادة ضبط", "جارٍ الإرسال", "سجّل الدخول: افتح روضة على الهاتف", "الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء", rtl: true),
        "de": DilMetin("Tasbih", "Nächstes Gebet", "Qibla", "Zurücksetzen", "Wird gesendet", "Anmelden: Ravza am Handy öffnen", "Fadschr", "Sonnenaufgang", "Dhuhr", "Asr", "Maghrib", "Ischa"),
        "fr": DilMetin("Tasbih", "Prochaine prière", "Qibla", "Réinitialiser", "Envoi", "Connexion : ouvrir Ravza sur mobile", "Fajr", "Lever", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "it": DilMetin("Tasbih", "Prossima preghiera", "Qibla", "Azzera", "Invio", "Accedi: apri Ravza sul telefono", "Fajr", "Alba", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "nl": DilMetin("Tasbih", "Volgend gebed", "Qibla", "Reset", "Verzenden", "Log in: open Ravza op telefoon", "Fajr", "Zonsopgang", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "ru": DilMetin("Тасбих", "След. намаз", "Кибла", "Сброс", "Отправка", "Войдите: откройте Ravza на телефоне", "Фаджр", "Восход", "Зухр", "Аср", "Магриб", "Иша"),
        "ku": DilMetin("Tesbîh", "Nimêja bê", "Qible", "Sifir bike", "Tê şandin", "Têkeve: Ravza li ser telefonê veke", "Sibê", "Rojhilat", "Nîvro", "Esr", "Êvar", "Eşa"),
        "ja": DilMetin("タスビーフ", "次の礼拝", "キブラ", "リセット", "送信中", "ログイン：スマホでRavzaを開く", "ファジュル", "日の出", "ズフル", "アスル", "マグリブ", "イシャー"),
        "zh": DilMetin("赞念", "下次礼拜", "朝向", "重置", "发送中", "登录：在手机上打开 Ravza", "晨礼", "日出", "晌礼", "晡礼", "昏礼", "宵礼"),
        "id": DilMetin("Tasbih", "Salat berikut", "Kiblat", "Reset", "Mengirim", "Masuk: buka Ravza di ponsel", "Subuh", "Terbit", "Zuhur", "Asar", "Magrib", "Isya"),
        "ur": DilMetin("تسبیح", "اگلی نماز", "قبلہ", "ری سیٹ", "بھیجا جا رہا ہے", "لاگ ان: فون پر روضہ کھولیں", "فجر", "طلوع", "ظہر", "عصر", "مغرب", "عشاء", rtl: true),
        "bn": DilMetin("তাসবিহ", "পরবর্তী ওয়াক্ত", "কিবলা", "রিসেট", "পাঠানো হচ্ছে", "লগইন: ফোনে Ravza খুলুন", "ফজর", "সূর্যোদয়", "যোহর", "আসর", "মাগরিব", "এশা"),
        "ms": DilMetin("Tasbih", "Solat seterusnya", "Kiblat", "Set semula", "Menghantar", "Log masuk: buka Ravza di telefon", "Subuh", "Syuruk", "Zohor", "Asar", "Maghrib", "Isyak"),
        "fa": DilMetin("تسبیح", "نماز بعدی", "قبله", "بازنشانی", "در حال ارسال", "ورود: روضه را در گوشی باز کنید", "صبح", "طلوع", "ظهر", "عصر", "مغرب", "عشا", rtl: true),
        "sw": DilMetin("Tasbihi", "Swala ijayo", "Kibla", "Weka upya", "Inatuma", "Ingia: fungua Ravza kwenye simu", "Alfajiri", "Jua kuchomoza", "Adhuhuri", "Alasiri", "Magharibi", "Isha"),
        "ha": DilMetin("Tasbihi", "Sallah ta gaba", "Alkibla", "Sake saiti", "Ana aikawa", "Shiga: bude Ravza a waya", "Asuba", "Fitowar rana", "Azahar", "La'asar", "Magariba", "Isha"),
        "ps": DilMetin("تسبیح", "راتلونکی لمونځ", "قبله", "بیا تنظیم", "لېږل کیږي", "ننوځئ: په موبایل کې روضه پرانیزئ", "سهار", "لمر ختل", "ماسپښین", "مازیګر", "ماښام", "ماخوستن", rtl: true),
        "so": DilMetin("Tasbiix", "Salaadda xigta", "Qibla", "Dib u deji", "Diraya", "Gal: ka fur Ravza taleefanka", "Fajri", "Qorrax soo bax", "Duhur", "Casar", "Maqrib", "Cisha"),
        "uz": DilMetin("Tasbeh", "Keyingi namoz", "Qibla", "Qayta o‘rnat", "Yuborilmoqda", "Kiring: telefonda Ravza'ni oching", "Bomdod", "Quyosh", "Peshin", "Asr", "Shom", "Xufton"),
        "sq": DilMetin("Tesbih", "Namazi tjetër", "Kibla", "Rivendos", "Duke dërguar", "Hyni: hapni Ravza në telefon", "Sabahu", "Lindja", "Dreka", "Ikindia", "Akshami", "Jacia"),
        "bs": DilMetin("Tesbih", "Sljedeći namaz", "Kibla", "Poništi", "Slanje", "Prijava: otvori Ravza na telefonu", "Zora", "Izlazak", "Podne", "Ikindija", "Akšam", "Jacija"),
        "az": DilMetin("Təsbeh", "Növbəti namaz", "Qiblə", "Sıfırla", "Göndərilir", "Daxil ol: telefonda Ravza aç", "Sübh", "Günəş", "Zöhr", "Əsr", "Məğrib", "İşa"),
        "es": DilMetin("Tasbih", "Próxima oración", "Alquibla", "Reiniciar", "Enviando", "Inicia sesión: abre Ravza en el móvil", "Fajr", "Amanecer", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "fi": DilMetin("Tasbih", "Seuraava rukous", "Qibla", "Nollaa", "Lähetetään", "Kirjaudu: avaa Ravza puhelimessa", "Fajr", "Auringonnousu", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "pt": DilMetin("Tasbih", "Próxima oração", "Qibla", "Zerar", "Enviando", "Entre: abra Ravza no celular", "Fajr", "Nascer do sol", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "hi": DilMetin("तस्बीह", "अगली नमाज़", "क़िबला", "रीसेट", "भेजा जा रहा है", "साइन इन: फ़ोन पर Ravza खोलें", "फ़ज्र", "सूर्योदय", "ज़ुहर", "अस्र", "मग़रिब", "इशा"),
        "kk": DilMetin("Тәсбих", "Келесі намаз", "Құбыла", "Қалпына келтіру", "Жіберілуде", "Кіріңіз: телефонда Ravza ашыңыз", "Таң", "Күн", "Бесін", "Екінті", "Ақшам", "Құптан"),
        "tg": DilMetin("Тасбеҳ", "Намози навбатӣ", "Қибла", "Сифр кардан", "Фиристода мешавад", "Ворид шавед: Ravza-ро дар телефон кушоед", "Бомдод", "Офтоб", "Пешин", "Аср", "Шом", "Хуфтан"),
        "ta": DilMetin("தஸ்பீஹ்", "அடுத்த தொழுகை", "கிப்லா", "மீட்டமை", "அனுப்புகிறது", "உள்நுழை: தொலைபேசியில் Ravza திறக்கவும்", "பஜ்ர்", "சூரிய உதயம்", "லுஹர்", "அஸ்ர்", "மஃக்ரிப்", "இஷா"),
        "yo": DilMetin("Tasbih", "Àdúrà tókàn", "Kíbílà", "Tún tò", "Ń fi ránṣẹ́", "Wọlé: ṣí Ravza lórí fóònù", "Àfẹ̀mọ́jú", "Ìlà-oòrùn", "Dùhúrì", "Àsírì", "Mágíríbì", "Ìṣà")
    ]

    static func kodNormalize(_ kod: String? = nil) -> String {
        let kayitli = kod ?? UserDefaults.standard.string(forKey: "ravza.saat.dil")
        let varsayilan = Locale.current.language.languageCode?.identifier ?? "en"
        let ham = (kayitli?.isEmpty == false ? kayitli! : varsayilan).lowercased()
        let kisa = ham.split(separator: "-").first.map(String.init) ?? ham
        let temiz = kisa.split(separator: "_").first.map(String.init) ?? kisa
        return sozluk[temiz] != nil ? temiz : "en"
    }

    static func getir(_ kod: String? = nil) -> DilMetin {
        let k = kodNormalize(kod)
        return sozluk[k] ?? sozluk["en"]!
    }
}
