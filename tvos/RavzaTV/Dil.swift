//
//  Dil.swift
//  RavzaTV
//
//  tvOS 17+, SwiftUI — çeviri tablosu (yukarıdan aşağıya).
//  Yalnız arayüz metinlerini taşır. Ayet, dua, hadis, meal metni BULUNMAZ.
//  Varsayılan dil: sistem yerel ayarına göre; tanınmazsa İngilizce (en).
//  Arapça / Urduca için layoutDirection = rightToLeft.
//

import Foundation
import SwiftUI

enum Dil {

    /// Desteklenen dil kodları.
    static let desteklenen: Set<String> = [
        "tr", "en", "ar", "de", "fr", "nl", "ru", "id", "ur", "ms", "bs", "az", "es"
    ]

    /// Tamamı çevrilmiş bir dilin tüm anahtarlarını taşır.
    /// Eksik anahtar, varsayılan (İngilizce) tablodan tamamlanır.
    private static let tablo: [String: [String: String]] = [

        // Türkçe — hedef arayüz dili
        "tr": [
            "sekme_pano":    "Vakit Panosu",
            "sekme_canli":   "Kâbe Canlı",
            "sekme_kuran":   "Kur'an",
            "siradaki":      "Sıradaki Vakit",
            "kalan":         "Kalan",
            "imsak":         "İmsak",
            "gunes":         "Güneş",
            "ogle":          "Öğle",
            "ikindi":        "İkindi",
            "aksam":         "Akşam",
            "yatsi":         "Yatsı",
            "resmi_yayin":   "Resmî yayın: Suudi Yayın Kurumu",
            "mekke":         "Mekke",
            "medine":        "Medine",
            "okuyucu":       "Okuyucu",
            "sehir_sec":     "Şehir Seç",
            "cevrimdisi":    "Çevrimdışı",
            "ayet_sayisi":   "%d âyet",
            "simdi_caliyor": "Şimdi Çalıyor"
        ],

        // İngilizce — varsayılan / yedek dil
        "en": [
            "sekme_pano":    "Prayer Times",
            "sekme_canli":   "Ka'aba Live",
            "sekme_kuran":   "Qur'an",
            "siradaki":      "Next Prayer",
            "kalan":         "Remaining",
            "imsak":         "Imsak",
            "gunes":         "Sunrise",
            "ogle":          "Dhuhr",
            "ikindi":        "Asr",
            "aksam":         "Maghrib",
            "yatsi":         "Isha",
            "resmi_yayin":   "Official Broadcast: Saudi Broadcasting Authority",
            "mekke":         "Mecca",
            "medine":        "Medina",
            "okuyucu":       "Reciter",
            "sehir_sec":     "Select City",
            "cevrimdisi":    "Offline",
            "ayet_sayisi":   "%d verses",
            "simdi_caliyor": "Now Playing"
        ],

        // Arapça
        "ar": [
            "sekme_pano":    "مواقيت الصلاة",
            "sekme_canli":   "الكعبة مباشرة",
            "sekme_kuran":   "القرآن",
            "siradaki":      "الصلاة القادمة",
            "kalan":         "المتبقي",
            "imsak":         "الإمساك",
            "gunes":         "الشروق",
            "ogle":          "الظهر",
            "ikindi":        "العصر",
            "aksam":         "المغرب",
            "yatsi":         "العشاء",
            "resmi_yayin":   "بث رسمي: هيئة الإذاعة السعودية",
            "mekke":         "مكة المكرمة",
            "medine":        "المدينة المنورة",
            "okuyucu":       "القارئ",
            "sehir_sec":     "اختر المدينة",
            "cevrimdisi":    "غير متصل",
            "ayet_sayisi":   "%d آيات",
            "simdi_caliyor": "يتم التشغيل الآن"
        ],

        // Almanca
        "de": [
            "sekme_pano":    "Gebetszeiten",
            "sekme_canli":   "Kaaba Live",
            "sekme_kuran":   "Koran",
            "siradaki":      "Nächstes Gebet",
            "kalan":         "Verbleibend",
            "imsak":         "Imsak",
            "gunes":         "Sonnenaufgang",
            "ogle":          "Mittag",
            "ikindi":        "Nachmittag",
            "aksam":         "Abend",
            "yatsi":         "Nacht",
            "resmi_yayin":   "Offizieller Sender: Saudi Broadcasting Authority",
            "mekke":         "Mekka",
            "medine":        "Medina",
            "okuyucu":       "Rezitiator",
            "sehir_sec":     "Stadt wählen",
            "cevrimdisi":    "Offline",
            "ayet_sayisi":   "%d Verse",
            "simdi_caliyor": "Wird abgespielt"
        ],

        // Fransızca
        "fr": [
            "sekme_pano":    "Horaires de prière",
            "sekme_canli":   "Kaaba en direct",
            "sekme_kuran":   "Coran",
            "siradaki":      "Prochaine prière",
            "kalan":         "Restant",
            "imsak":         "Imsak",
            "gunes":         "Lever du soleil",
            "ogle":          "Dhuhr",
            "ikindi":        "Asr",
            "aksam":         "Maghrib",
            "yatsi":         "Isha",
            "resmi_yayin":   "Diffusion officielle : Saudi Broadcasting Authority",
            "mekke":         "La Mecque",
            "medine":        "Médine",
            "okuyucu":       "Récitateur",
            "sehir_sec":     "Choisir la ville",
            "cevrimdisi":    "Hors ligne",
            "ayet_sayisi":   "%d versets",
            "simdi_caliyor": "Lecture en cours"
        ],

        // Hollandaca
        "nl": [
            "sekme_pano":    "Gebedstijden",
            "sekme_canli":   "Kaäba Live",
            "sekme_kuran":   "Koran",
            "siradaki":      "Volgend gebed",
            "kalan":         "Resterend",
            "imsak":         "Imsak",
            "gunes":         "Zonsopgang",
            "ogle":          "Dhuhr",
            "ikindi":        "Asr",
            "aksam":         "Maghrib",
            "yatsi":         "Isha",
            "resmi_yayin":   "Officiële uitzending: Saudi Broadcasting Authority",
            "mekke":         "Mekka",
            "medine":        "Medina",
            "okuyucu":       "Recitor",
            "sehir_sec":     "Stad kiezen",
            "cevrimdisi":    "Offline",
            "ayet_sayisi":   "%d verzen",
            "simdi_caliyor": "Nu afspelen"
        ],

        // Rusça
        "ru": [
            "sekme_pano":    "Время намаза",
            "sekme_canli":   "Кааба в эфире",
            "sekme_kuran":   "Коран",
            "siradaki":      "Следующий намаз",
            "kalan":         "Осталось",
            "imsak":         "Имсак",
            "gunes":         "Восход",
            "ogle":          "Зухр",
            "ikindi":        "Аср",
            "aksam":         "Магриб",
            "yatsi":         "Иша",
            "resmi_yayin":   "Официальная трансляция: Saudi Broadcasting Authority",
            "mekke":         "Мекка",
            "medine":        "Медина",
            "okuyucu":       "Чтец",
            "sehir_sec":     "Выбрать город",
            "cevrimdisi":    "Нет сети",
            "ayet_sayisi":   "аятов: %d",
            "simdi_caliyor": "Сейчас играет"
        ],

        // Endonezce
        "id": [
            "sekme_pano":    "Waktu Salat",
            "sekme_canli":   "Ka'bah Live",
            "sekme_kuran":   "Al-Qur'an",
            "siradaki":      "Salat Berikutnya",
            "kalan":         "Sisa Waktu",
            "imsak":         "Imsak",
            "gunes":         "Terbit",
            "ogle":          "Dzuhur",
            "ikindi":        "Ashar",
            "aksam":         "Magrib",
            "yatsi":         "Isya",
            "resmi_yayin":   "Siaran resmi: Saudi Broadcasting Authority",
            "mekke":         "Mekah",
            "medine":        "Madinah",
            "okuyucu":       "Qari",
            "sehir_sec":     "Pilih Kota",
            "cevrimdisi":    "Luring",
            "ayet_sayisi":   "%d ayat",
            "simdi_caliyor": "Sedang Diputar"
        ],

        // Urduca
        "ur": [
            "sekme_pano":    "نماز کے اوقات",
            "sekme_canli":   "کعبہ لائیو",
            "sekme_kuran":   "قرآن مجید",
            "siradaki":      "اگلی نماز",
            "kalan":         "باقی وقت",
            "imsak":         "امساک",
            "gunes":         "طلوعِ آفتاب",
            "ogle":          "ظہر",
            "ikindi":        "عصر",
            "aksam":         "مغرب",
            "yatsi":         "عشاء",
            "resmi_yayin":   "سرکاری نشریات: سعودی براڈکاسٹنگ اتھارٹی",
            "mekke":         "مکہ مکرمہ",
            "medine":        "مدینہ منورہ",
            "okuyucu":       "قاری",
            "sehir_sec":     "شہر منتخب کریں",
            "cevrimdisi":    "آف لائن",
            "ayet_sayisi":   "%d آیات",
            "simdi_caliyor": "ابھی چل رہا ہے"
        ],

        // Malayca
        "ms": [
            "sekme_pano":    "Waktu Solat",
            "sekme_canli":   "Kaabah Langsung",
            "sekme_kuran":   "Al-Quran",
            "siradaki":      "Solat Seterusnya",
            "kalan":         "Baki Masa",
            "imsak":         "Imsak",
            "gunes":         "Syuruk",
            "ogle":          "Zohor",
            "ikindi":        "Asar",
            "aksam":         "Maghrib",
            "yatsi":         "Isyak",
            "resmi_yayin":   "Siaran rasmi: Otoriti Penyiaran Arab Saudi",
            "mekke":         "Makkah",
            "medine":        "Madinah",
            "okuyucu":       "Qari",
            "sehir_sec":     "Pilih Bandar",
            "cevrimdisi":    "Luar Talian",
            "ayet_sayisi":   "%d ayat",
            "simdi_caliyor": "Sedang Bermain"
        ],

        // Boşnakça
        "bs": [
            "sekme_pano":    "Vremena molitve",
            "sekme_canli":   "Kaba uživo",
            "sekme_kuran":   "Kur'an",
            "siradaki":      "Sljedeća molitva",
            "kalan":         "Preostalo",
            "imsak":         "Imsak",
            "gunes":         "Izlazak sunca",
            "ogle":          "Podne",
            "ikindi":        "Ikindija",
            "aksam":         "Akšam",
            "yatsi":         "Jatsija",
            "resmi_yayin":   "Zvanični program: Saudi Broadcasting Authority",
            "mekke":         "Meka",
            "medine":        "Medina",
            "okuyucu":       "Kari",
            "sehir_sec":     "Odaberite grad",
            "cevrimdisi":    "Nije povezano",
            "ayet_sayisi":   "%d ajeta",
            "simdi_caliyor": "Sada se reprodukuje"
        ],

        // Azerbaycan Türkçesi
        "az": [
            "sekme_pano":    "Namaz vaxtları",
            "sekme_canli":   "Kəbə canlı",
            "sekme_kuran":   "Qur'an",
            "siradaki":      "Növbəti namaz",
            "kalan":         "Qalıq",
            "imsak":         "İmsak",
            "gunes":         "Gün doğumu",
            "ogle":          "Zöhr",
            "ikindi":        "Əsər",
            "aksam":         "Məğrib",
            "yatsi":         "İşa",
            "resmi_yayin":   "Rəsmi yayım: Saudi Broadcasting Authority",
            "mekke":         "Məkkə",
            "medine":        "Mədinə",
            "okuyucu":       "Qari",
            "sehir_sec":     "Şəhər seç",
            "cevrimdisi":    "Onlaynsız",
            "ayet_sayisi":   "%d ayə",
            "simdi_caliyor": "Hazırda səsləndirilir"
        ],

        // İspanyolca
        "es": [
            "sekme_pano":    "Horarios de oración",
            "sekme_canli":   "Kaaba en directo",
            "sekme_kuran":   "Corán",
            "siradaki":      "Próxima oración",
            "kalan":         "Restante",
            "imsak":         "Imsak",
            "gunes":         "Amanecer",
            "ogle":          "Duhr",
            "ikindi":        "Asr",
            "aksam":         "Magrib",
            "yatsi":         "Isha",
            "resmi_yayin":   "Emisión oficial: Autoridad de Radiodifusión Saudí",
            "mekke":         "La Meca",
            "medine":        "Medina",
            "okuyucu":       "Recitador",
            "sehir_sec":     "Elegir ciudad",
            "cevrimdisi":    "Sin conexión",
            "ayet_sayisi":   "%d versículos",
            "simdi_caliyor": "Sonando ahora"
        ]
    ]

    /// Sistem yerel ayarına göre seçilen aktif dil kodu.
    /// tvOS'ta desteklenen yerel ayarların birinci kodu tercih edilir.
    static var kod: String {
        // 1) Kullanıcının desteklenen tercih listesine göre.
        if let tercih = Locale.current.language.preferredLanguages.first(where: { dilVar($0) }) {
            return dilKisalt(tercih)
        }
        // 2) Yerel ayarın kendi dil kodu.
        if let kod = Locale.current.language.languageCode?.identifier, dilVar(kod) {
            return kod
        }
        // 3) Desteklenmiyorsa İngilizce (yedek).
        return "en"
    }

    /// Arapça / Urduca sağdan sola akış için doğru.
    static var rtl: Bool {
        kod == "ar" || kod == "ur"
    }

    /// Anahtarı aktif dilde döndürür; eksikse İngilizce yedeğe düşer.
    /// "%d" içeren metinlerde biçimlendirme burada yapılır.
    static func t(_ anahtar: String) -> String {
        let aktif = tablo[kod] ?? [:]
        return aktif[anahtar] ?? tablo["en"]![anahtar] ?? anahtar
    }

    // MARK: - Yardımcılar

    /// Tam yerel ayar kodu destekleniyor mu (örn. "tr-TR").
    private static func dilVar(_ kod: String) -> Bool {
        desteklenen.contains(dilKisalt(kod))
    }

    /// Dil kodunu iki karakterlik kökene indirger (tr-TR → tr).
    private static func dilKisalt(_ kod: String) -> String {
        String(kod.prefix(2)).lowercased()
    }

    /// Arayüz yazısının akış yönü (Arapça/Urduca → .rightToLeft).
    static var yon: LayoutDirection {
        rtl ? .rightToLeft : .leftToRight
    }
}
