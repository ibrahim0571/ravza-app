package com.ibrahimaktas.ravza.wear

import java.util.Locale

data class DilMetin(
    val tesbih: String,
    val sonrakiVakit: String,
    val kible: String,
    val sifirla: String,
    val gonderiliyor: String,
    val girisYap: String,
    val imsak: String,
    val gunes: String,
    val ogle: String,
    val ikindi: String,
    val aksam: String,
    val yatsi: String,
    val rtl: Boolean = false
)

object Dil {
    private val sozluk: Map<String, DilMetin> = mapOf(
        "tr" to DilMetin("Tesbih", "Sonraki vakit", "Kıble", "Sıfırla", "Gönderiliyor", "Giriş yap: telefonda Ravza'yı aç", "İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı"),
        "en" to DilMetin("Tasbih", "Next prayer", "Qibla", "Reset", "Sending", "Sign in: open Ravza on phone", "Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "ar" to DilMetin("تسبيح", "الصلاة القادمة", "القبلة", "إعادة ضبط", "جارٍ الإرسال", "سجّل الدخول: افتح روضة على الهاتف", "الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء", rtl = true),
        "de" to DilMetin("Tasbih", "Nächstes Gebet", "Qibla", "Zurücksetzen", "Wird gesendet", "Anmelden: Ravza am Handy öffnen", "Fadschr", "Sonnenaufgang", "Dhuhr", "Asr", "Maghrib", "Ischa"),
        "fr" to DilMetin("Tasbih", "Prochaine prière", "Qibla", "Réinitialiser", "Envoi", "Connexion : ouvrir Ravza sur mobile", "Fajr", "Lever", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "it" to DilMetin("Tasbih", "Prossima preghiera", "Qibla", "Azzera", "Invio", "Accedi: apri Ravza sul telefono", "Fajr", "Alba", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "nl" to DilMetin("Tasbih", "Volgend gebed", "Qibla", "Reset", "Verzenden", "Log in: open Ravza op telefoon", "Fajr", "Zonsopgang", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "ru" to DilMetin("Тасбих", "След. намаз", "Кибла", "Сброс", "Отправка", "Войдите: откройте Ravza на телефоне", "Фаджр", "Восход", "Зухр", "Аср", "Магриб", "Иша"),
        "ku" to DilMetin("Tesbîh", "Nimêja bê", "Qible", "Sifir bike", "Tê şandin", "Têkeve: Ravza li ser telefonê veke", "Sibê", "Rojhilat", "Nîvro", "Esr", "Êvar", "Eşa"),
        "ja" to DilMetin("タスビーフ", "次の礼拝", "キブラ", "リセット", "送信中", "ログイン：スマホでRavzaを開く", "ファジュル", "日の出", "ズフル", "アスル", "マグリブ", "イシャー"),
        "zh" to DilMetin("赞念", "下次礼拜", "朝向", "重置", "发送中", "登录：在手机上打开 Ravza", "晨礼", "日出", "晌礼", "晡礼", "昏礼", "宵礼"),
        "id" to DilMetin("Tasbih", "Salat berikut", "Kiblat", "Reset", "Mengirim", "Masuk: buka Ravza di ponsel", "Subuh", "Terbit", "Zuhur", "Asar", "Magrib", "Isya"),
        "ur" to DilMetin("تسبیح", "اگلی نماز", "قبلہ", "ری سیٹ", "بھیجا جا رہا ہے", "لاگ ان: فون پر روضہ کھولیں", "فجر", "طلوع", "ظہر", "عصر", "مغرب", "عشاء", rtl = true),
        "bn" to DilMetin("তাসবিহ", "পরবর্তী ওয়াক্ত", "কিবলা", "রিসেট", "পাঠানো হচ্ছে", "লগইন: ফোনে Ravza খুলুন", "ফজর", "সূর্যোদয়", "যোহর", "আসর", "মাগরিব", "এশা"),
        "ms" to DilMetin("Tasbih", "Solat seterusnya", "Kiblat", "Set semula", "Menghantar", "Log masuk: buka Ravza di telefon", "Subuh", "Syuruk", "Zohor", "Asar", "Maghrib", "Isyak"),
        "fa" to DilMetin("تسبیح", "نماز بعدی", "قبله", "بازنشانی", "در حال ارسال", "ورود: روضه را در گوشی باز کنید", "صبح", "طلوع", "ظهر", "عصر", "مغرب", "عشا", rtl = true),
        "sw" to DilMetin("Tasbihi", "Swala ijayo", "Kibla", "Weka upya", "Inatuma", "Ingia: fungua Ravza kwenye simu", "Alfajiri", "Jua kuchomoza", "Adhuhuri", "Alasiri", "Magharibi", "Isha"),
        "ha" to DilMetin("Tasbihi", "Sallah ta gaba", "Alkibla", "Sake saiti", "Ana aikawa", "Shiga: bude Ravza a waya", "Asuba", "Fitowar rana", "Azahar", "La'asar", "Magariba", "Isha"),
        "ps" to DilMetin("تسبیح", "راتلونکی لمونځ", "قبله", "بیا تنظیم", "لېږل کیږي", "ننوځئ: په موبایل کې روضه پرانیزئ", "سهار", "لمر ختل", "ماسپښین", "مازیګر", "ماښام", "ماخوستن", rtl = true),
        "so" to DilMetin("Tasbiix", "Salaadda xigta", "Qibla", "Dib u deji", "Diraya", "Gal: ka fur Ravza taleefanka", "Fajri", "Qorrax soo bax", "Duhur", "Casar", "Maqrib", "Cisha"),
        "uz" to DilMetin("Tasbeh", "Keyingi namoz", "Qibla", "Qayta o‘rnat", "Yuborilmoqda", "Kiring: telefonda Ravza'ni oching", "Bomdod", "Quyosh", "Peshin", "Asr", "Shom", "Xufton"),
        "sq" to DilMetin("Tesbih", "Namazi tjetër", "Kibla", "Rivendos", "Duke dërguar", "Hyni: hapni Ravza në telefon", "Sabahu", "Lindja", "Dreka", "Ikindia", "Akshami", "Jacia"),
        "bs" to DilMetin("Tesbih", "Sljedeći namaz", "Kibla", "Poništi", "Slanje", "Prijava: otvori Ravza na telefonu", "Zora", "Izlazak", "Podne", "Ikindija", "Akšam", "Jacija"),
        "az" to DilMetin("Təsbeh", "Növbəti namaz", "Qiblə", "Sıfırla", "Göndərilir", "Daxil ol: telefonda Ravza aç", "Sübh", "Günəş", "Zöhr", "Əsr", "Məğrib", "İşa"),
        "es" to DilMetin("Tasbih", "Próxima oración", "Alquibla", "Reiniciar", "Enviando", "Inicia sesión: abre Ravza en el móvil", "Fajr", "Amanecer", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "fi" to DilMetin("Tasbih", "Seuraava rukous", "Qibla", "Nollaa", "Lähetetään", "Kirjaudu: avaa Ravza puhelimessa", "Fajr", "Auringonnousu", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "pt" to DilMetin("Tasbih", "Próxima oração", "Qibla", "Zerar", "Enviando", "Entre: abra Ravza no celular", "Fajr", "Nascer do sol", "Dhuhr", "Asr", "Maghrib", "Isha"),
        "hi" to DilMetin("तस्बीह", "अगली नमाज़", "क़िबला", "रीसेट", "भेजा जा रहा है", "साइन इन: फ़ोन पर Ravza खोलें", "फ़ज्र", "सूर्योदय", "ज़ुहर", "अस्र", "मग़रिब", "इशा"),
        "kk" to DilMetin("Тәсбих", "Келесі намаз", "Құбыла", "Қалпына келтіру", "Жіберілуде", "Кіріңіз: телефонда Ravza ашыңыз", "Таң", "Күн", "Бесін", "Екінті", "Ақшам", "Құптан"),
        "tg" to DilMetin("Тасбеҳ", "Намози навбатӣ", "Қибла", "Сифр кардан", "Фиристода мешавад", "Ворид шавед: Ravza-ро дар телефон кушоед", "Бомдод", "Офтоб", "Пешин", "Аср", "Шом", "Хуфтан"),
        "ta" to DilMetin("தஸ்பீஹ்", "அடுத்த தொழுகை", "கிப்லா", "மீட்டமை", "அனுப்புகிறது", "உள்நுழை: தொலைபேசியில் Ravza திறக்கவும்", "பஜ்ர்", "சூரிய உதயம்", "லுஹர்", "அஸ்ர்", "மஃக்ரிப்", "இஷா"),
        "yo" to DilMetin("Tasbih", "Àdúrà tókàn", "Kíbílà", "Tún tò", "Ń fi ránṣẹ́", "Wọlé: ṣí Ravza lórí fóònù", "Àfẹ̀mọ́jú", "Ìlà-oòrùn", "Dùhúrì", "Àsírì", "Mágíríbì", "Ìṣà")
    )

    fun kodNormalize(kod: String?): String {
        val ham = (kod ?: Locale.getDefault().language).lowercase(Locale.ROOT).trim()
        val kisa = ham.substringBefore('-').substringBefore('_')
        return if (sozluk.containsKey(kisa)) kisa else "en"
    }

    fun getir(kod: String? = null): DilMetin {
        return sozluk[kodNormalize(kod)] ?: sozluk.getValue("en")
    }
}
