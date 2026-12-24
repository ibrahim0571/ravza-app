// Ravza iOS WidgetKit eklentisi (3 Kas 2026). Android 18 widget'ın iOS karşılığı, 1. aşama: girişsiz veri.
// Veri: /api/namaz-vakitleri (vakit + hicrî) ve /api/user/widget-ozet (âyet, esmâ, kandil, kampanya toplamı).
// Kişisel widget'lar (namaz takibi, hatim, ezkâr) App Group ile oturum paylaşımı gelince 2. aşamada.
// Tasarım: Android ile aynı marka (zümrüt #17463A/#0F3029/#0A1F1A, altın #E0C06A/#f3cf7a, krem #f4ecdc).
import WidgetKit
import ActivityKit
import SwiftUI
import Security
import AppIntents
import CoreLocation
import UserNotifications

// MARK: - Renk ve yardımcılar
extension Color {
    static let rzZ1 = Color(red: 0x17/255, green: 0x46/255, blue: 0x3A/255)
    static let rzZ2 = Color(red: 0x0F/255, green: 0x30/255, blue: 0x29/255)
    static let rzZ3 = Color(red: 0x0A/255, green: 0x1F/255, blue: 0x1A/255)
    static let rzAltin = Color(red: 0xE0/255, green: 0xC0/255, blue: 0x6A/255)
    static let rzAltinP = Color(red: 0xF3/255, green: 0xCF/255, blue: 0x7A/255)
    static let rzAltinK = Color(red: 0xB4/255, green: 0x8C/255, blue: 0x3A/255)
    static let rzKrem = Color(red: 0xF4/255, green: 0xEC/255, blue: 0xDC/255)
    static let rzPetrol = Color(red: 0x2C/255, green: 0xA4/255, blue: 0xAB/255)
}

let rzAltinGrad = LinearGradient(colors: [Color(red: 1, green: 0.95, blue: 0.77), .rzAltin, .rzAltinK], startPoint: .top, endPoint: .bottom)
let rzZeminGrad = LinearGradient(colors: [.rzZ1, .rzZ2, .rzZ3], startPoint: .topLeading, endPoint: .bottomTrailing)
let SITE = "https://tesbihat.ibrahimaktas.com"

/// Girih deseni (8 köşeli yıldız ızgarası), çok hafif altın.
struct Girih: View {
    var body: some View {
        Canvas { ctx, size in
            let a: CGFloat = 26
            var y: CGFloat = 0
            while y < size.height + a {
                var x: CGFloat = 0
                while x < size.width + a {
                    var p = Path()
                    for i in 0..<8 {
                        let t = Double(i) * .pi / 4
                        let r: CGFloat = i % 2 == 0 ? 8 : 3.4
                        let pt = CGPoint(x: x + r * CGFloat(cos(t)), y: y + r * CGFloat(sin(t)))
                        if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                    }
                    p.closeSubpath()
                    ctx.stroke(p, with: .color(Color.rzAltin.opacity(0.07)), lineWidth: 0.7)
                    x += a
                }
                y += a
            }
        }
    }
}

/// CI görsel önizlemesi (macOS ImageRenderer) için; telefonda her zaman false.
let RZ_ONIZLE = ProcessInfo.processInfo.environment["RZ_ONIZLE"] != nil
struct RzZemin: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if RZ_ONIZLE {
            content   // yalnız CI görsel önizlemesi: zemin ve kenar boşluğunu önizleyici verir
        } else if #available(iOSApplicationExtension 17.0, *) {
            content.containerBackground(for: .widget) { ZStack { rzZeminGrad; Girih() } }
        } else {
            content.padding(16).background(ZStack { rzZeminGrad; Girih() })
        }
    }
}
extension View { func rzZemin() -> some View { modifier(RzZemin()) } }

struct RzUst: View {
    let baslik: String
    var sag: String = ""
    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(rzAltinGrad).frame(width: 9, height: 9)
            Text(baslik).font(.system(size: 11, weight: .semibold)).foregroundColor(.rzAltin).lineLimit(1).layoutPriority(2)
            Spacer(minLength: 4)
            if !sag.isEmpty {
                Text(sag).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.6)).lineLimit(1).minimumScaleFactor(0.7)
            }
        }
    }
}

// MARK: - 11 dil
let DIL: String = {
    let d = String((Locale.preferredLanguages.first ?? "tr").prefix(2))
    return ["tr", "en", "ar", "de", "fr", "it", "nl", "ru", "ku", "ja", "zh"].contains(d) ? d : "en"
}()
let DILLER = ["tr", "en", "ar", "de", "fr", "it", "nl", "ru", "ku", "ja", "zh"]
let SOZ: [String: [String]] = [
    "imsak": ["İmsak", "Fajr", "الفجر", "Fadschr", "Fajr", "Fajr", "Fajr", "Фаджр", "Spêde", "ファジュル", "晨礼"],
    "gunes": ["Güneş", "Sunrise", "الشروق", "Sonnenaufgang", "Lever", "Alba", "Zonsopgang", "Восход", "Roj", "日の出", "日出"],
    "ogle": ["Öğle", "Dhuhr", "الظهر", "Dhuhr", "Dhuhr", "Dhuhr", "Dhuhr", "Зухр", "Nîvro", "ズフル", "晌礼"],
    "ikindi": ["İkindi", "Asr", "العصر", "Asr", "Asr", "Asr", "Asr", "Аср", "Êvar", "アスル", "晡礼"],
    "aksam": ["Akşam", "Maghrib", "المغرب", "Maghrib", "Maghrib", "Maghrib", "Maghrib", "Магриб", "Mexrib", "マグリブ", "昏礼"],
    "yatsi": ["Yatsı", "Isha", "العشاء", "Ischa", "Isha", "Isha", "Isha", "Иша", "Îşa", "イシャー", "宵礼"],
    "kaldi": ["kaldı", "left", "متبقٍ", "übrig", "restant", "mancano", "resterend", "осталось", "maye", "あと", "剩余"],
    // 1 Ara (İbrahim: "kerahat vakti görünsün"): widget kerahat rozeti. Ravza src/lib/kerahat.ts ile aynı kural (doğuş+45, öğle-10, akşam-45).
    "kilinabilir": ["Namaz kılınabilir", "Prayer can be performed", "يمكن أداء الصلاة", "Gebet möglich", "Prière possible", "Si può pregare", "Gebed mogelijk", "Можно совершать намаз", "Nimêj dikare were kirin", "礼拝できます", "可以礼拜"],
    "kerahat": ["Kerahat", "Makruh time", "وقت الكراهة", "Makruh-Zeit", "Temps makruh", "Tempo makruh", "Makruh-tijd", "Время макрух", "Kerahet", "マクルーフの時間", "Makruh 时间"],
    "dk": ["%d dk", "%d min", "%d د", "%d Min", "%d min", "%d min", "%d min", "%d мин", "%d deq", "%d分", "%d分钟"],
    "ayet": ["Günün Âyeti", "Verse of the Day", "آية اليوم", "Vers des Tages", "Verset du jour", "Versetto del giorno", "Vers van de dag", "Аят дня", "Ayeta rojê", "今日の一節", "今日经文"],
    "esma": ["Günün Esmâsı", "Divine Name", "اسم اليوم", "Gottesname", "Nom divin", "Nome divino", "Naam van Allah", "Имя Аллаха", "Navê Xwedê", "今日の御名", "今日尊名"],
    "hicri": ["Hicrî", "Hijri", "هجري", "Hidschri", "Hégire", "Egira", "Hidjri", "Хиджри", "Koçî", "ヒジュラ暦", "伊历"],
    "bugun": ["Bugün", "Today", "اليوم", "Heute", "Aujourd'hui", "Oggi", "Vandaag", "Сегодня", "Îro", "今日", "今天"],
    // 1 Ara: Dinî Günler widget'ı
    "dini_gunler": ["Dinî Günler", "Holy Days", "الأيام المباركة", "Heilige Tage", "Jours saints", "Giorni sacri", "Heilige dagen", "Священные дни", "Rojên pîroz", "聖なる日", "圣日"],
    "dini_gunler_ac": ["Kandil ve bayramlara kalan süre (Diyanet takvimi)", "Time left to holy nights and Eids", "الوقت المتبقي للليالي المباركة والأعياد", "Zeit bis zu heiligen Nächten und Festen", "Temps avant les nuits saintes et les Aïds", "Tempo alle notti sacre e alle feste", "Tijd tot heilige nachten en feesten", "Время до священных ночей и праздников", "Dem heta şevên pîroz û cejnan", "聖なる夜と祭日までの時間", "距圣夜与节日的时间"],
    "gun": ["gün", "days", "يوم", "Tage", "jours", "giorni", "dagen", "дн.", "roj", "日", "天"],
    "saat_kisa": ["sa", "h", "س", "Std", "h", "h", "u", "ч", "st", "時間", "小时"],
    "bu_gece": ["Bu gece", "Tonight", "الليلة", "Heute Nacht", "Ce soir", "Stanotte", "Vannacht", "Сегодня ночью", "Îșev", "今夜", "今夜"],
    "aksam_baslar": ["akşam başlar", "begins at sunset", "تبدأ مساءً", "beginnt am Abend", "commence au coucher", "inizia al tramonto", "begint bij zonsondergang", "начинается вечером", "êrî dest pê dike", "日没から", "日落开始"],
    "gun_kaldi": ["%d gün kaldı", "%d days left", "بعد %d يومًا", "noch %d Tage", "dans %d jours", "tra %d giorni", "nog %d dagen", "через %d дн.", "%d roj mane", "あと%d日", "还有%d天"],
    "cuma": ["Cuma", "Friday", "الجمعة", "Freitag", "Vendredi", "Venerdì", "Vrijdag", "Пятница", "În", "金曜日", "主麻日"],
    "cuma_namazina": ["Cuma namazına", "To Friday prayer", "حتى صلاة الجمعة", "Bis zum Freitagsgebet", "Jusqu'à la prière du vendredi", "Alla preghiera del venerdì", "Tot het vrijdaggebed", "До пятничного намаза", "Heta nimêja înê", "金曜礼拝まで", "距主麻礼拜"],
    "gun_n": ["%d gün", "%d days", "%d يوم", "%d Tage", "%d jours", "%d giorni", "%d dagen", "%d дн.", "%d roj", "%d日", "%d天"],
    "bugun_cuma": ["Bugün Cuma", "Today is Friday", "اليوم الجمعة", "Heute ist Freitag", "C'est vendredi", "Oggi è venerdì", "Vandaag is het vrijdag", "Сегодня пятница", "Îro în e", "今日は金曜日", "今天是主麻日"],
    "cuma_sunnet": ["Kehf · Salâvat · Gusül", "Al-Kahf · Salawat · Ghusl", "الكهف · الصلاة على النبي · الغسل", "Al-Kahf · Salawat · Ghusl", "Al-Kahf · Salawat · Ghusl", "Al-Kahf · Salawat · Ghusl", "Al-Kahf · Salawat · Ghusl", "Аль-Кахф · Салават · Гусль", "Kehf · Selawat · Xusl", "カフフ章・サラワート・グスル", "山洞章 · 赞圣 · 大净"],
    "kampanya": ["Kampanya", "Campaign", "الحملة", "Kampagne", "Campagne", "Campagna", "Campagne", "Кампания", "Kampanya", "キャンペーン", "活动"],
    "ummet": ["Ümmetin toplamı", "Ummah total", "مجموع الأمة", "Umma gesamt", "Total de l'Oumma", "Totale Umma", "Totaal oemma", "Всего у уммы", "Giştiya ummetê", "ウンマ合計", "全体总计"],
    "katil": ["Dokun, katıl", "Tap to join", "اضغط للمشاركة", "Tippen, mitmachen", "Touchez pour participer", "Tocca per partecipare", "Tik om mee te doen", "Нажмите, чтобы участвовать", "Bitikîne, beşdar bibe", "タップして参加", "点击参与"],
    "oruc": ["Oruç vakti", "Fasting times", "أوقات الصيام", "Fastenzeiten", "Horaires du jeûne", "Orari del digiuno", "Vastentijden", "Время поста", "Demên rojiyê", "断食時間", "斋戒时间"],
    "iftar": ["İftar", "Iftar", "الإفطار", "Iftar", "Iftar", "Iftar", "Iftar", "Ифтар", "Fitar", "イフタール", "开斋"],
    "iftara": ["İftara", "To iftar", "حتى الإفطار", "Bis Iftar", "Jusqu'à l'iftar", "All'iftar", "Tot iftar", "До ифтара", "Heta fitarê", "イフタールまで", "距开斋"],
    "imsaka": ["İmsaka", "To imsak", "حتى الإمساك", "Bis Imsak", "Jusqu'à l'imsak", "All'imsak", "Tot imsak", "До имсака", "Heta imsakê", "イムサークまで", "距封斋"],
    "vakit": ["Namaz Vakti", "Prayer Times", "مواقيت الصلاة", "Gebetszeiten", "Heures de prière", "Orari di preghiera", "Gebedstijden", "Время намаза", "Demên nimêjê", "礼拝時刻", "礼拜时间"],
    "pano": ["Vakit Panosu", "Prayer Board", "لوحة المواقيت", "Gebetstafel", "Tableau des prières", "Pannello preghiere", "Gebedsbord", "Табло намазов", "Panoya demên nimêjê", "礼拝ボード", "礼拜看板"],
    "pano_ac": ["Büyük ekran: saat, 6 vakit, geri sayım, hicri tarih ve sıradaki dinî gün", "Large board: clock, 6 prayers, countdown, Hijri date and next holy day", "لوحة كبيرة: الساعة والصلوات الست والعد التنازلي والتاريخ الهجري", "Große Tafel: Uhr, 6 Gebete, Countdown, Hidschri-Datum", "Grand tableau : heure, 6 prières, compte à rebours, date hégirienne", "Pannello grande: ora, 6 preghiere, conto alla rovescia, data egira", "Groot bord: klok, 6 gebeden, aftelling, Hijri-datum", "Большое табло: часы, 6 намазов, отсчёт, дата по хиджре", "Panoya mezin: saet, 6 nimêj, jimartin, dîroka hicrî", "大型ボード：時計、6つの礼拝、カウントダウン、ヒジュラ暦", "大看板：时钟、六次礼拜、倒计时、伊斯兰历"],
    "vakit_ac": ["Sıradaki vakit ve canlı geri sayım", "Next prayer with live countdown", "الصلاة التالية مع العد التنازلي", "Nächstes Gebet mit Countdown", "Prochaine prière avec compte à rebours", "Prossima preghiera con conto alla rovescia", "Volgend gebed met aftelling", "Следующий намаз с отсчётом", "Nimêja din pê û jimartin", "次の礼拝とカウントダウン", "下次礼拜与倒计时"],
    "ayet_ac": ["Her gün bir âyet ve meali", "A verse and its meaning every day", "آية ومعناها كل يوم", "Täglich ein Vers mit Bedeutung", "Un verset et son sens chaque jour", "Un versetto e il suo significato ogni giorno", "Elke dag een vers met betekenis", "Аят и смысл каждый день", "Her roj ayetek û wateya wê", "毎日の一節と意味", "每日一节经文及释义"],
    "esma_ac": ["Esmâ-ül Hüsnâ'dan bir isim", "A Beautiful Name of Allah", "اسم من الأسماء الحسنى", "Ein schöner Name Allahs", "Un beau nom d'Allah", "Un bel nome di Allah", "Een schone naam van Allah", "Прекрасное имя Аллаха", "Navekî xweş ê Xwedê", "アッラーの美名", "安拉的尊名"],
    "hicri_ac": ["Hicrî tarih ve yaklaşan kandil", "Hijri date and the next blessed night", "التاريخ الهجري والليلة المباركة", "Hidschri-Datum und gesegnete Nacht", "Date hégirienne et nuit bénie", "Data dell'Egira e notte benedetta", "Hidjri-datum en gezegende nacht", "Дата хиджры и благословенная ночь", "Dîroka koçî û şeva pîroz", "ヒジュラ暦と祝福の夜", "伊历日期与吉夜"],
    "cuma_ac": ["Cumaya kalan gün ve sünnetleri", "Days to Friday and its sunnahs", "الأيام حتى الجمعة وسننها", "Tage bis Freitag und Sunna", "Jours avant vendredi et sunnas", "Giorni al venerdì e sunna", "Dagen tot vrijdag en soenna's", "Дни до пятницы и сунны", "Rojên heta înê û sunnet", "金曜日までとスンナ", "距主麻日与圣行"],
    "zikirmatik": ["Zikirmatik", "Dhikr counter", "عداد الذكر", "Dhikr-Zähler", "Compteur de dhikr", "Contatore dhikr", "Dhikr-teller", "Счётчик зикра", "Zikirmatîk", "ズィクルカウンター", "赞念计数器"],
    "zikirmatik_ac": ["Dokundukça say, kampanyaya katıl", "Tap to count and join the campaign", "اضغط للعدّ والمشاركة في الحملة", "Tippen zum Zählen, zur Kampagne beitragen", "Touchez pour compter et participer", "Tocca per contare e partecipare", "Tik om te tellen en mee te doen", "Нажимайте, чтобы считать и участвовать", "Bitikîne, bijmêre û beşdar bibe", "タップで数えてキャンペーンに参加", "点击计数并参与活动"],
    "bugun_sen": ["Bugün sen", "You today", "أنت اليوم", "Du heute", "Vous aujourd'hui", "Tu oggi", "Jij vandaag", "Вы сегодня", "Îro tu", "今日のあなた", "你今天"],
    "gonderiliyor": ["gönderiliyor", "sending", "يُرسل", "wird gesendet", "envoi", "invio", "verzenden", "отправка", "tê şandin", "送信中", "发送中"],
    "kampanya_ac": ["Ümmetin zikir kampanyası", "The Ummah's dhikr campaign", "حملة الذكر للأمة", "Dhikr-Kampagne der Umma", "Campagne de dhikr de l'Oumma", "Campagna di dhikr dell'Umma", "Dhikr-campagne van de oemma", "Кампания зикра уммы", "Kampanyaya zikirê", "ウンマのズィクル", "全体赞念活动"],
    "oruc_ac": ["İmsaktan iftara güneş yayı", "Sun arc from imsak to iftar", "قوس الشمس من الإمساك إلى الإفطار", "Sonnenbogen bis Iftar", "Arc solaire jusqu'à l'iftar", "Arco solare fino all'iftar", "Zonneboog tot iftar", "Дуга солнца до ифтара", "Kevana rojê heta fitarê", "イフタールまでの太陽の弧", "从封斋到开斋的日弧"],
    "giris": ["Ravza'da giriş yapın, kişisel bilgileriniz burada görünsün", "Sign in to Ravza to see your personal data here", "سجّل الدخول في روضة لتظهر بياناتك هنا", "In Ravza anmelden, um deine Daten zu sehen", "Connectez-vous à Ravza pour voir vos données", "Accedi a Ravza per vedere i tuoi dati", "Log in bij Ravza om je gegevens te zien", "Войдите в Ravza, чтобы видеть свои данные", "Têkevin Ravza, da daneyên te xuya bibin", "Ravzaにログインすると表示されます", "登录 Ravza 以显示个人数据"],
    "namaz_takip": ["Namaz Takibi", "Prayer Tracker", "متابعة الصلاة", "Gebetstracker", "Suivi des prières", "Monitor preghiere", "Gebedstracker", "Учёт намазов", "Şopandina nimêjê", "礼拝トラッカー", "礼拜记录"],
    "namaz_takip_ac": ["Dokun, kıldığın namazı işaretle", "Tap to mark the prayers you prayed", "اضغط لتسجيل صلاتك", "Tippen, um Gebete abzuhaken", "Touchez pour cocher vos prières", "Tocca per segnare le preghiere", "Tik om gebeden af te vinken", "Нажмите, чтобы отметить", "Bitikîne, nîşan bike", "タップで礼拝を記録", "点击标记已礼拜"],
    "hedefler": ["Günlük Hedefler", "Daily Goals", "أهداف اليوم", "Tagesziele", "Objectifs du jour", "Obiettivi del giorno", "Dagdoelen", "Цели дня", "Armancên rojê", "今日の目標", "每日目标"],
    "hedefler_ac": ["Namaz, zikir ve ezkâr halkaları", "Prayer, dhikr and adhkar rings", "حلقات الصلاة والذكر والأذكار", "Ringe für Gebet, Dhikr, Adhkar", "Anneaux prière, dhikr, adhkar", "Anelli preghiera, dhikr, adhkar", "Ringen gebed, dhikr, adhkar", "Кольца намаза, зикра, азкаров", "Xelekên nimêj, zikir, ezkar", "礼拝・ズィクル・アズカール", "礼拜、赞念、记念进度"],
    "namaz": ["Namaz", "Prayer", "الصلاة", "Gebet", "Prière", "Preghiera", "Gebed", "Намаз", "Nimêj", "礼拝", "礼拜"],
    "zikir": ["Zikir", "Dhikr", "الذكر", "Dhikr", "Dhikr", "Dhikr", "Dhikr", "Зикр", "Zikir", "ズィクル", "赞念"],
    "ezkar": ["Ezkâr", "Adhkar", "الأذكار", "Adhkar", "Adhkar", "Adhkar", "Adhkar", "Азкары", "Ezkar", "アズカール", "记念"],
    "hatim": ["Hatim", "Khatm", "الختمة", "Khatm", "Khatm", "Khatm", "Khatm", "Хатм", "Xetm", "ハトム", "通读"],
    "yuzuk": ["Akıllı Yüzük", "Smart Ring", "الخاتم الذكي", "Smart Ring", "Bague connectée", "Anello smart", "Slimme ring", "Умное кольцо", "Gustîlka zîrek", "スマートリング", "智能戒指"],
    "yuzuk_ac": ["Yüzükten bugünkü zikir, pil ve son eşitleme", "Today's ring count, battery and last sync", "عدّ الخاتم اليوم والبطارية وآخر مزامنة", "Heutige Ring-Zählung, Akku und letzte Synchronisierung", "Compte de la bague, batterie et dernière synchro", "Conteggio dell'anello, batteria e ultima sincronizzazione", "Ringtelling van vandaag, batterij en laatste sync", "Счёт кольца за сегодня, батарея и последняя синхронизация", "Hejmara gustîlkê ya îro, pîl û hevdemkirina dawî", "今日のリングのカウント、電池、最終同期", "今日戒指计数、电量和最近同步"],
    "y_yok": ["Yüzük eşleştir", "Pair a ring", "اربط خاتمًا", "Ring koppeln", "Associer une bague", "Associa un anello", "Ring koppelen", "Подключить кольцо", "Gustîlkê girê bide", "リングをペアリング", "配对戒指"],
    "y_yok_ac": ["Dokun, cihaz merkezini aç", "Tap to open Device Center", "اضغط لفتح مركز الأجهزة", "Tippen: Gerätezentrum", "Touchez : centre des appareils", "Tocca: centro dispositivi", "Tik: apparaatcentrum", "Нажмите: центр устройств", "Bitikîne: navenda cîhazan", "タップしてデバイスセンター", "点击打开设备中心"],
    "y_bugun": ["Yüzükten bugün", "From ring today", "من الخاتم اليوم", "Heute vom Ring", "De la bague aujourd'hui", "Dall'anello oggi", "Vandaag via ring", "С кольца сегодня", "Îro ji gustîlkê", "今日のリング", "今日戒指计数"],
    "y_pil": ["Pil", "Battery", "البطارية", "Akku", "Batterie", "Batteria", "Batterij", "Батарея", "Pîl", "電池", "电量"],
    "y_esitle": ["Eşitle", "Sync", "مزامنة", "Sync", "Synchro", "Sincronizza", "Sync", "Синхр.", "Hevdem bike", "同期", "同步"],
    "y_aktif": ["Aktif", "Active", "نشط", "Aktiv", "Actif", "Attivo", "Actief", "Активно", "Çalak", "稼働中", "活跃"],
    "y_son": ["Son eşitleme", "Last sync", "آخر مزامنة", "Zuletzt synchronisiert", "Dernière synchro", "Ultima sincronizzazione", "Laatste sync", "Последняя синхр.", "Hevdemkirina dawî", "最終同期", "最近同步"],
    "hatim_ac": ["Hatim ilerlemen", "Your khatm progress", "تقدّم ختمتك", "Dein Khatm-Fortschritt", "Progression du khatm", "Progresso del khatm", "Je khatm-voortgang", "Прогресс хатма", "Pêşketina xetmê", "ハトムの進み具合", "通读进度"],
    "hatim_yok": ["Aktif hatmin yok. Ravza'da bir hatim başlat.", "No active khatm. Start one in Ravza.", "لا توجد ختمة نشطة، ابدأ واحدة في روضة.", "Kein aktives Khatm. Starte eines in Ravza.", "Aucun khatm actif. Commencez-en un dans Ravza.", "Nessun khatm attivo. Iniziane uno in Ravza.", "Geen actieve khatm. Start er een in Ravza.", "Нет активного хатма. Начните в Ravza.", "Xetma çalak tune. Di Ravza de dest pê bike.", "進行中のハトムはありません", "暂无进行中的通读"],
    "tum_vakit_ac": ["Kilit ekranında günün 5 vakti", "All 5 prayer times on the lock screen", "أوقات الصلوات الخمس على شاشة القفل", "Alle 5 Gebetszeiten auf dem Sperrbildschirm", "Les 5 prières sur l'écran verrouillé", "Le 5 preghiere sulla schermata di blocco", "Alle 5 gebedstijden op het vergrendelscherm", "Все 5 намазов на экране блокировки", "5 demên nimêjê li ser ekrana kilîtkirî", "ロック画面に1日5回の礼拝時刻", "锁屏显示五次礼拜时间"],
    "kible_kisa": ["Kıble", "Qibla", "القبلة", "Qibla", "Qibla", "Qibla", "Qibla", "Кибла", "Qible", "キブラ", "朝向"],
    "kible_kilit_ac": ["Kilit ekranından kıble pusulasını aç", "Open the Qibla compass from the lock screen", "افتح بوصلة القبلة من شاشة القفل", "Qibla-Kompass vom Sperrbildschirm öffnen", "Ouvrir la boussole Qibla depuis l'écran verrouillé", "Apri la bussola Qibla dalla schermata di blocco", "Open het Qibla-kompas vanaf het vergrendelscherm", "Открыть компас киблы с экрана блокировки", "Ji ekrana kilîtkirî pûsla qibleyê veke", "ロック画面からキブラコンパスを開く", "从锁屏打开朝向指南针"],
    "kilit": ["Kilit ekranı vakti", "Lock screen prayer", "وقت شاشة القفل", "Sperrbildschirm-Gebet", "Prière écran verrouillé", "Preghiera schermata blocco", "Gebed op vergrendelscherm", "Намаз на экране блокировки", "Nimêja ekrana kilîtkirî", "ロック画面の礼拝", "锁屏礼拜"],
    "serit": ["Vakit Şeridi", "Prayer Strip", "شريط الصلاة", "Gebetsleiste", "Bandeau prière", "Striscia preghiera", "Gebedsstrook", "Лента намаза", "Şerîta nimêjê", "礼拝ストリップ", "礼拜条"],
    "serit_ac": ["Sıradaki vakit, kalan süre ve sonraki vakit tek satırda", "Next prayer, time left and the one after in one line", "الصلاة التالية والوقت المتبقي في سطر واحد", "Nächstes Gebet und Restzeit in einer Zeile", "Prochaine prière et temps restant sur une ligne", "Prossima preghiera e tempo rimanente in una riga", "Volgend gebed en resterende tijd op één regel", "Следующий намаз и оставшееся время в одну строку", "Nimêja din û dema mayî di rêzekê de", "次の礼拝と残り時間を1行で", "下次礼拜和剩余时间一行显示"],
    "buyuk": ["Büyük Geri Sayım", "Large Countdown", "عد تنازلي كبير", "Großer Countdown", "Grand compte à rebours", "Conto alla Rovescia Grande", "Grote Aftelling", "Крупный обратный отсчёт", "Jimartina Mezin", "大きなカウントダウン", "大型倒计时"],
    "buyuk_ac": ["Sıradaki vakte kalan süre, uzaktan okunacak boyda", "Time left to the next prayer, large enough to read from afar", "الوقت المتبقي للصلاة التالية، بحجم كبير للقراءة من بعيد", "Verbleibende Zeit bis zum nächsten Gebet, aus der Ferne lesbar", "Temps restant avant la prière, lisible de loin", "Tempo fino alla prossima preghiera, leggibile da lontano", "Tijd tot volgende gebed, groot genoeg om van ver te lezen", "Время до следующего намаза, крупно, чтобы читать издалека", "Demê mayî ji nimêja din re, mezin ji bo xwendina ji dûrî", "次の礼拝までの残り時間を遠くから読める大きなサイズで表示", "距离下次礼拜的时间，字体大到可远距离阅读"],
    "sonra": ["Sonra", "Then", "ثم", "Danach", "Ensuite", "Poi", "Daarna", "Затем", "Paşê", "次", "然后"],
    "adim": ["Adım", "Steps", "الخطوات", "Schritte", "Pas", "Passi", "Stappen", "Шаги", "Gav", "歩数", "步数"],
    "adim_ac": ["Bugünkü adımın ve hedefin (Ravza adım sayarı)", "Today's steps and goal (Ravza step counter)", "خطواتك اليوم وهدفك", "Heutige Schritte und Ziel", "Vos pas du jour et l'objectif", "Passi di oggi e obiettivo", "Stappen van vandaag en doel", "Шаги за сегодня и цель", "Gavên îro û armanc", "今日の歩数と目標", "今日步数和目标"],
    "adim_bos": ["Bugün henüz adım yok", "No steps yet today", "لا خطوات بعد اليوم", "Heute noch keine Schritte", "Aucun pas aujourd'hui", "Nessun passo oggi", "Nog geen stappen vandaag", "Сегодня шагов пока нет", "Îro hîn gav tune", "今日はまだ歩数なし", "今天还没有步数"],
    "kabe_canli": ["Kâbe Canlı", "Kaaba Live", "الكعبة مباشر", "Kaaba live", "Kaaba en direct", "Kaaba in diretta", "Kaaba live", "Кааба онлайн", "Kabe zindî", "カアバ生中継", "克尔白直播"],
    "kabe_canli_ac": ["Mekke saati, dokununca Kâbe canlı yayını", "Makkah time, tap for the live Kaaba stream", "توقيت مكة، المس للبث المباشر", "Uhrzeit Mekka, tippen für den Livestream", "Heure de La Mecque, touchez pour le direct", "Ora della Mecca, tocca per la diretta", "Tijd in Mekka, tik voor de livestream", "Время в Мекке, нажмите для трансляции", "Dema Mekkeyê, ji bo weşana zindî bitikîne", "マッカの時刻、タップで生中継", "麦加时间，点击观看直播"],
    "mekke_saati": ["Mekke saati", "Makkah time", "توقيت مكة", "Uhrzeit Mekka", "Heure de La Mecque", "Ora della Mecca", "Tijd in Mekka", "Время в Мекке", "Dema Mekkeyê", "マッカの時刻", "麦加时间"],
    "izle": ["İzlemek için dokunun", "Tap to watch", "المس للمشاهدة", "Zum Ansehen tippen", "Touchez pour regarder", "Tocca per guardare", "Tik om te kijken", "Нажмите, чтобы смотреть", "Ji bo temaşe bitikîne", "タップして視聴", "点击观看"],
    "ezan": ["Ezan", "Adhan", "الأذان", "Adhan", "Adhan", "Adhan", "Adhan", "Азан", "Ezan", "アザーン", "宣礼"],
    "ezan_ac": ["Sıradaki ezan vakti, dokununca ezanı dinle", "Next adhan time, tap to listen", "موعد الأذان التالي، المس للاستماع", "Nächster Adhan, tippen zum Hören", "Prochain adhan, touchez pour écouter", "Prossimo adhan, tocca per ascoltare", "Volgende adhan, tik om te luisteren", "Следующий азан, нажмите, чтобы слушать", "Ezana din, ji bo guhdarî bitikîne", "次のアザーン、タップで再生", "下次宣礼，点击收听"],
    "dinle": ["Dokun, dinle", "Tap to listen", "اضغط للاستماع", "Tippen zum Hören", "Touchez pour écouter", "Tocca per ascoltare", "Tik om te luisteren", "Нажмите, чтобы слушать", "Bitikîne, guhdarî bike", "タップで再生", "点击收听"],
    "ezkar_tam": ["Sabah · Akşam Ezkârı", "Morning · Evening Adhkar", "أذكار الصباح والمساء", "Morgen- & Abend-Adhkar", "Adhkar du matin et du soir", "Adhkar mattina e sera", "Ochtend- & avond-adhkar", "Утренние и вечерние азкары", "Ezkarên sibê û êvarê", "朝夕のアズカール", "早晚记念"],
    "ezkar_ac": ["Sabah ve akşam ezkârın okundu mu", "Whether your morning and evening adhkar are done", "هل قرأت أذكار الصباح والمساء", "Ob Morgen- und Abend-Adhkar erledigt sind", "Vos adhkar du matin et du soir sont-ils faits", "Hai letto gli adhkar di mattina e sera", "Zijn je ochtend- en avond-adhkar gedaan", "Прочитаны ли утренние и вечерние азкары", "Ezkarên sibê û êvarê hatin xwendin?", "朝夕のアズカールは済んだか", "早晚记念是否完成"],
    "sabah_ez": ["Sabah", "Morning", "الصباح", "Morgen", "Matin", "Mattina", "Ochtend", "Утро", "Sibê", "朝", "早晨"],
    "aksam_ez": ["Akşam", "Evening", "المساء", "Abend", "Soir", "Sera", "Avond", "Вечер", "Êvar", "夕", "晚上"],
    "okundu": ["Okundu ✓", "Done ✓", "تمت ✓", "Erledigt ✓", "Fait ✓", "Fatto ✓", "Klaar ✓", "Готово ✓", "Hat xwendin ✓", "完了 ✓", "已完成 ✓"],
    "sirada": ["Sırada", "Pending", "في الانتظار", "Offen", "En attente", "In attesa", "Open", "Ожидает", "Li bendê", "未完了", "待完成"],
    "giris_yap": ["Ravza'da giriş yapın", "Sign in to Ravza", "سجّل الدخول إلى روضة", "In Ravza anmelden", "Connectez-vous à Ravza", "Accedi a Ravza", "Log in bij Ravza", "Войдите в Ravza", "Têkeve Ravza", "Ravzaにサインイン", "登录 Ravza"],
    "kible_bulucu": ["Kıble Bulucu", "Qibla Finder", "محدد القبلة", "Qibla-Finder", "Boussole Qibla", "Bussola Qibla", "Qibla-vinder", "Указатель киблы", "Dîtina Qibleyê", "キブラ方位", "朝向指南"],
    "kible_bulucu_ac": ["Bulunduğun yerden Kâbe yönü, açı ve uzaklık", "Kaaba direction, angle and distance from where you are", "اتجاه الكعبة والزاوية والمسافة من موقعك", "Richtung, Winkel und Entfernung zur Kaaba", "Direction, angle et distance de la Kaaba", "Direzione, angolo e distanza dalla Kaaba", "Richting, hoek en afstand tot de Kaaba", "Направление, угол и расстояние до Каабы", "Alî, goşe û dûrahiya Kabeyê", "カアバの方向・角度・距離", "克尔白的方向、角度和距离"],
    "kabe_yon": ["Kâbe", "Kaaba", "الكعبة", "Kaaba", "Kaaba", "Kaaba", "Kaaba", "Кааба", "Kabe", "カアバ", "克尔白"],
    "kuzey_harf": ["K", "N", "ش", "N", "N", "N", "N", "С", "B", "北", "北"],
    "konum_ac": ["Konum yok. Ravza'yı açıp konum izni ver.", "No location. Open Ravza and allow location.", "لا يوجد موقع. افتح روضة واسمح بالموقع.", "Kein Standort. Ravza öffnen und Standort erlauben.", "Pas de position. Ouvrez Ravza et autorisez la localisation.", "Nessuna posizione. Apri Ravza e consenti la posizione.", "Geen locatie. Open Ravza en sta locatie toe.", "Нет местоположения. Откройте Ravza и разрешите геолокацию.", "Cih tune. Ravza veke û destûra cihê bide.", "位置情報なし。Ravzaを開いて許可してください。", "无位置。请打开Ravza并允许定位。"],
    "kuzeye_gore": ["kuzeyden", "from north", "من الشمال", "von Nord", "depuis le nord", "da nord", "vanaf noord", "от севера", "ji bakur", "北から", "自北"],
    "once_metin": ["%d dakika kaldı", "%d minutes left", "بقي %d دقيقة", "noch %d Minuten", "encore %d minutes", "mancano %d minuti", "nog %d minuten", "осталось %d мин.", "%d deqîqe ma", "あと%d分", "还剩%d分钟"],
]
func L(_ k: String) -> String {
    guard let v = SOZ[k] else { return k }
    let i = DILLER.firstIndex(of: DIL) ?? 1
    return i < v.count ? v[i] : v[1]
}
func L(_ k: String, _ n: Int) -> String { String(format: L(k), n) }
let VAKIT_ANAHTAR = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
let VAKIT_AD = ["imsak", "gunes", "ogle", "ikindi", "aksam", "yatsi"]
let VAKIT_AR = ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"]
let HICRI_TR = ["Muharrem", "Safer", "Rebiülevvel", "Rebiülahir", "Cemaziyelevvel", "Cemaziyelahir", "Recep", "Şaban", "Ramazan", "Şevval", "Zilkade", "Zilhicce"]

func yuzde(_ o: Double) -> String {
    let f = NumberFormatter(); f.numberStyle = .percent; f.maximumFractionDigits = 1; f.minimumFractionDigits = 1
    f.locale = Locale(identifier: DIL == "ku" ? "tr" : DIL)
    return f.string(from: NSNumber(value: o)) ?? String(format: "%.1f%%", o * 100)
}
func sayi(_ n: Int) -> String {
    let f = NumberFormatter(); f.numberStyle = .decimal
    f.locale = Locale(identifier: ["tr", "de", "it", "nl"].contains(DIL) ? "tr_TR" : "en_US")
    return f.string(from: NSNumber(value: n)) ?? "\(n)"
}

/// 16 Ara #11920: Kâbe'ye büyük daire başlangıç açısı (kuzeyden saat yönü, derece) ve mesafe (km). Android RavzaWidgetlar.Kible.aciMesafe ile aynı formül.
func kibleAciMesafe(_ la: Double, _ lo: Double) -> (Double, Double) {
    let r = Double.pi / 180, la1 = la * r, lo1 = lo * r, la2 = 21.4225 * r, lo2 = 39.8262 * r, d = lo2 - lo1
    let b = (atan2(sin(d) * cos(la2), cos(la1) * sin(la2) - sin(la1) * cos(la2) * cos(d)) / r + 360).truncatingRemainder(dividingBy: 360)
    let km = 6371 * acos(max(-1, min(1, sin(la1) * sin(la2) + cos(la1) * cos(la2) * cos(d))))
    return (b, km)
}

// MARK: - Veri
struct Vakitler {
    var saat: [Date] = []      // 6 vakit, bugün
    var yarinImsak: Date? = nil
    var hicriGun = "", hicriAy = "", hicriAyAr = "", hicriYil = "", hicriAyNo = 0
    /// 10 Kas (İbrahim): widget'ta bulunulan yerin adı (mahalle/ilçe/il). Gelmezse son bilinen ad kalır.
    var yerAd = ""
    var lat: Double? = nil, lon: Double? = nil
    var bos: Bool { saat.count < 6 }
    /// 1 Ara: kerahat aralıkları (baş, bitiş): güneş doğuşu→+45 dk, öğleden 10 dk önce→öğle, akşamdan 45 dk önce→akşam (Ravza src/lib/kerahat.ts).
    var kerahatlar: [(Date, Date)] { bos ? [] : [(saat[1], saat[1].addingTimeInterval(45 * 60)), (saat[2].addingTimeInterval(-10 * 60), saat[2]), (saat[4].addingTimeInterval(-45 * 60), saat[4])] }
    /// Şu an kerahatteyse bitiş anı, değilse nil.
    func kerahatBitis(_ d: Date) -> Date? { kerahatlar.first { d >= $0.0 && d < $0.1 }?.1 }
    /// (sıradaki vakit indeksi, hedef zaman, önceki vakit zamanı)
    func siradaki(_ simdi: Date) -> (Int, Date, Date) {
        guard !bos else { return (0, simdi.addingTimeInterval(3600), simdi) }
        for i in 0..<6 where saat[i] > simdi {
            let onceki = i > 0 ? saat[i - 1] : saat[5].addingTimeInterval(-86400)
            return (i, saat[i], onceki)
        }
        let yi = yarinImsak ?? saat[0].addingTimeInterval(86400)
        return (0, yi, saat[5])
    }
}

struct DiniGun { var kod: String; var ad: String; var gun: Date; var hedef: Date; var gece: Bool }

struct Ozet {
    var ayetAr = "", ayetMeal = "", ayetKaynak = ""
    var hadis = "", hadisKaynak = ""
    var esmaAr = "", esmaAd = "", esmaAnlam = "", esmaAdet = 0
    var kandil = "", kandilGun = -1
    /// 1 Ara (İbrahim: "widget'ta dinî gün geri sayımları olsun"): sonraki 4 dinî gün, tarih Diyanet resmî listesi (sunucu widget-ozet dini_gunler)
    var diniGunler: [DiniGun] = []
    var kampId = "", kampBaslik = "", kampAr = "", kampToplam = 0, kampHedef = 0, kampBenim = 0
    // Kişisel (jeton varsa): namaz, hedef, ezkâr, hatim
    var giris = false
    var kilinan: Set<String> = [], seri = 0
    var zikirBugun = 0, zikirHedef = 1000
    var sabah = false, aksam = false
    var adim = 0, adimHedef = 10000
    var hatimAd = "", hatimToplam = 0, hatimBiten = 0
    // Akıllı yüzük (6 Kas): sunucudaki son kayıt. Canlı BLE durumu widget'tan okunamaz.
    var yuzukVar = false, yuzukAd = "", yuzukBugun = 0, yuzukPil = -1
    var yuzukSon: Date? = nil
}

/// Uygulamanın ortak anahtar zincirine bıraktığı widget jetonu (RavzaWidgetJeton.swift ile aynı grup).
enum RzJeton {
    static let grup = "ZU23KJAUGH.com.ibrahimaktas.ravza.paylasim"
    static func oku(_ hesap: String = "ravza.widget.jeton") -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: hesap,
                                kSecAttrAccessGroup as String: grup, kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
}

enum Veri {
    static let paylasim = UserDefaults.standard
    static func cek(_ yol: String, anahtar: String? = nil) async -> [String: Any]? {
        let ak = anahtar ?? yol
        guard let u = URL(string: SITE + yol) else { return nil }
        var r = URLRequest(url: u, timeoutInterval: 12)
        r.setValue("application/json", forHTTPHeaderField: "Accept")
        r.setValue("RavzaWidget/2.0 iOS", forHTTPHeaderField: "User-Agent")
        if let j = RzJeton.oku() { r.setValue("Bearer " + j, forHTTPHeaderField: "Authorization") }
        do {
            let (d, y) = try await URLSession.shared.data(for: r)
            guard (y as? HTTPURLResponse)?.statusCode == 200 else { return onbellek(ak) }
            let j = try JSONSerialization.jsonObject(with: d) as? [String: Any]
            if let j = j { paylasim.set(d, forKey: "onbellek_" + ak) }
            return j
        } catch {
            // Çevrimdışı: son başarılı cevap
            return onbellek(ak)
        }
    }
    static func onbellek(_ yol: String) -> [String: Any]? {
        guard let d = paylasim.data(forKey: "onbellek_" + yol) else { return nil }
        return try? JSONSerialization.jsonObject(with: d) as? [String: Any]
    }

    /// 10 Kas: telefonun son bilinen konumu (NSWidgetWantsLocation). İzin yoksa nil → sunucu üyenin son konumunu kullanır.
    /// ~1 km'ye yuvarlanır: aynı yerde durunca istek ve yer adı değişmez.
    static func konum() -> (Double, Double)? {
        let m = CLLocationManager()
        guard m.isAuthorizedForWidgetUpdates, let l = m.location else { return nil }
        let r = { (x: Double) -> Double in (x * 100).rounded() / 100 }
        return (r(l.coordinate.latitude), r(l.coordinate.longitude))
    }

    static func vakitler() async -> Vakitler {
        var v = Vakitler()
        var yol = "/api/namaz-vakitleri?yer=1&dil=" + DIL
        if let (la, lo) = konum() {
            yol += "&lat=\(la)&lon=\(lo)&tz=" + (TimeZone.current.identifier.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")
            v.lat = la; v.lon = lo; paylasim.set(la, forKey: "son_lat"); paylasim.set(lo, forKey: "son_lon")
        }
        if v.lat == nil, paylasim.object(forKey: "son_lat") != nil { v.lat = paylasim.double(forKey: "son_lat"); v.lon = paylasim.double(forKey: "son_lon") }
        guard let j = await cek(yol, anahtar: "/api/namaz-vakitleri"), let t = j["timings"] as? [String: Any] else { return v }
        if let y = j["yer"] as? [String: Any], let ad = y["ad"] as? String, !ad.isEmpty {
            v.yerAd = ad; paylasim.set(ad, forKey: "yer_ad")
        } else { v.yerAd = paylasim.string(forKey: "yer_ad") ?? "" }
        let tak = Calendar.current
        let bugun = tak.startOfDay(for: Date())
        for k in VAKIT_ANAHTAR {
            let s = String(((t[k] as? String) ?? "00:00").prefix(5))
            let p = s.split(separator: ":").compactMap { Int($0) }
            if p.count == 2, let d = tak.date(bySettingHour: p[0], minute: p[1], second: 0, of: bugun) { v.saat.append(d) }
        }
        if v.saat.count == 6 { v.yarinImsak = v.saat[0].addingTimeInterval(86400) }
        if let h = (j["date"] as? [String: Any])?["hijri"] as? [String: Any] {
            v.hicriGun = "\(h["day"] ?? "")"
            v.hicriYil = "\(h["year"] ?? "")"
            if let ay = h["month"] as? [String: Any] {
                v.hicriAyNo = (ay["number"] as? Int) ?? 0
                v.hicriAyAr = (ay["ar"] as? String) ?? ""
                v.hicriAy = DIL == "tr" && (1...12).contains(v.hicriAyNo) ? HICRI_TR[v.hicriAyNo - 1] : (DIL == "ar" ? v.hicriAyAr : (ay["en"] as? String) ?? "")
            }
        }
        return v
    }

    static func ozet() async -> Ozet {
        var o = Ozet()
        // 10 Ara: sunucu yoksa da jeton varsa girişli say + yerel yüzük sayısını göster (aşağıdaki yerel blok)
        let jOpt = await cek("/api/user/widget-ozet?dil=" + DIL)
        if jOpt == nil { o.giris = RzJeton.oku() != nil }
        let j = jOpt ?? [:]
        if let a = j["ayet"] as? [String: Any] { o.ayetAr = a["ar"] as? String ?? ""; o.ayetMeal = a["meal"] as? String ?? ""; o.ayetKaynak = a["kaynak"] as? String ?? "" }
        if let h = j["hadis"] as? [String: Any] { o.hadis = h["metin"] as? String ?? ""; o.hadisKaynak = h["kaynak"] as? String ?? "" }
        if let e = j["esma"] as? [String: Any] { o.esmaAr = e["ar"] as? String ?? ""; o.esmaAd = e["ad"] as? String ?? ""; o.esmaAnlam = e["anlam"] as? String ?? ""; o.esmaAdet = e["adet"] as? Int ?? 0 }
        if let m = j["mubarek"] as? [String: Any] { o.kandil = m["ad"] as? String ?? ""; o.kandilGun = m["kalan_gun"] as? Int ?? -1 }
        if let dg = j["dini_gunler"] as? [[String: Any]] {
            let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.timeZone = TimeZone(identifier: "Europe/Istanbul"); f.locale = Locale(identifier: "en_US_POSIX")
            o.diniGunler = dg.compactMap { x in
                guard let ad = x["ad"] as? String, let t = x["tarih"] as? String, let gun = f.date(from: t) else { return nil }
                // Kandil: gece başlar (listedeki günün akşamı ≈ 18:00); bayram/diğerleri: o gün 00:00
                var hedef = gun
                if let g = x["gece"] as? String, let gd = f.date(from: g) { hedef = gd.addingTimeInterval(18 * 3600) }
                return DiniGun(kod: x["kod"] as? String ?? "", ad: ad, gun: gun, hedef: hedef, gece: x["gece"] is String)
            }
        }
        if let k = j["kampanya"] as? [String: Any] {
            o.kampId = k["id"] as? String ?? ""; o.kampBaslik = k["baslik"] as? String ?? ""; o.kampAr = k["arapca"] as? String ?? ""
            o.kampToplam = (k["toplam"] as? NSNumber)?.intValue ?? 0; o.kampHedef = (k["hedef"] as? NSNumber)?.intValue ?? 0
            o.kampBenim = (k["benim_bugun"] as? NSNumber)?.intValue ?? 0
        }
        // 10 Ara (#10305/#10308/#10310, İbrahim: "yüzük widget'ı 'Ravza'da giriş yapın' diyor, uygulama girişli, takılı kalıyor"):
        // KÖK NEDEN: sunucu cevabı gelmezse (zaman aşımı, ağ) ve önbellek yoksa giris=false → üye girişliyken "giriş yapın".
        // ÇÖZÜM: sunucu açıkça giris=false demedikçe, anahtar zincirinde jeton VARSA üye girişli sayılır.
        if let g = j["giris"] as? Bool { o.giris = g } else { o.giris = RzJeton.oku() != nil }
        if let n = j["namaz"] as? [String: Any] { o.kilinan = Set((n["kilinan"] as? [String]) ?? []); o.seri = (n["seri"] as? NSNumber)?.intValue ?? 0 }
        if let h = j["hedef"] as? [String: Any] { o.zikirBugun = (h["zikir_bugun"] as? NSNumber)?.intValue ?? 0; o.zikirHedef = max(1, (h["zikir_hedef"] as? NSNumber)?.intValue ?? 1000) }
        if let e = j["ezkar"] as? [String: Any] { o.sabah = ((e["sabah"] as? [String: Any])?["tamam"] as? Bool) ?? false; o.aksam = ((e["aksam"] as? [String: Any])?["tamam"] as? Bool) ?? false }
        if let a = j["adim"] as? [String: Any] { o.adim = (a["adim"] as? NSNumber)?.intValue ?? 0; o.adimHedef = max(1, (a["hedef"] as? NSNumber)?.intValue ?? 10000) }
        if let h = j["hatim"] as? [String: Any] { o.hatimAd = h["ad"] as? String ?? ""; o.hatimToplam = (h["toplam"] as? NSNumber)?.intValue ?? 0; o.hatimBiten = (h["tamamlanan"] as? NSNumber)?.intValue ?? 0 }
        if let y = j["yuzuk"] as? [String: Any] {
            o.yuzukVar = (y["var"] as? Bool) ?? false
            o.yuzukAd = y["ad"] as? String ?? ""
            o.yuzukBugun = (y["bugun"] as? NSNumber)?.intValue ?? 0
            o.yuzukPil = (y["pil"] as? NSNumber)?.intValue ?? -1
            if let t = y["son_paket"] as? String { o.yuzukSon = tarihCoz(t) }
        }
        // 30 Kas 1.0.11: uygulamanın yerel yazdığı yüzük sayısı (internetsiz, anlık). Aynı gün ise sunucu/yerel büyüğü.
        if let ham = RzJeton.oku("ravza.widget.yuzuk"), let d = ham.data(using: .utf8),
           let y = try? JSONSerialization.jsonObject(with: d) as? [String: Any], (y["gun"] as? String) == gunAnahtar() {
            let yerel = (y["bugun"] as? NSNumber)?.intValue ?? 0
            if yerel >= o.yuzukBugun { o.yuzukBugun = yerel; if let t = y["t"] as? Double { o.yuzukSon = Date(timeIntervalSince1970: t) } }
            o.yuzukVar = true
            if o.yuzukAd.isEmpty, let a = y["ad"] as? String { o.yuzukAd = a }
            if let p = (y["pil"] as? NSNumber)?.intValue, p >= 0 { o.yuzukPil = p }
        }
        // Bu cihazdan bugün işaretlenenler (sunucu henüz dönmediyse de görünsün)
        let yerel = UserDefaults.standard.stringArray(forKey: "kildim_" + gunAnahtar()) ?? []
        o.kilinan.formUnion(yerel)
        return o
    }
}

// MARK: - Zaman çizelgesi (tüm widget'lar ortak)
struct RzEntry: TimelineEntry {
    let date: Date
    let v: Vakitler
    let o: Ozet
}

/// 26 Kas (#8389, İbrahim "ezan vaktinde iPhone'da titreşim/bildirim gelmedi"): sunucu push'u iOS'ta APNs jetonu olmadan
/// hiç ulaşmıyordu. Widget vakitleri zaten biliyor → önümüzdeki 5 vakte (güneş hariç) yerel bildirim kurar.
/// Ses = varsayılan (titreşim telefon ayarına göre), kilit ekranında görünür. Her yenilemede eskiler
/// silinip yeniden kurulur (vakit/konum değişse de doğru kalır). İzin ana uygulamada verilmiş olmalı; yoksa sessizce geçer.
enum EzanYerel {
    static func kur(_ v: Vakitler) {
        guard v.saat.count == 6 else { return }
        let once = Int(RzJeton.oku("ravza.ezan.once") ?? "") ?? 0
        let m = UNUserNotificationCenter.current()
        m.getNotificationSettings { a in
            guard a.authorizationStatus == .authorized || a.authorizationStatus == .provisional || a.authorizationStatus == .ephemeral else { return }
            let kimlikler = (0..<10).map { "ravza.ezan.\($0)" } + (0..<10).map { "ravza.once.\($0)" }
            m.removePendingNotificationRequests(withIdentifiers: kimlikler)
            let simdi = Date(); var sira = 0
            let ar = ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"]
            for gun in 0...1 {
                for i in [0, 2, 3, 4, 5] {
                    let t = v.saat[i].addingTimeInterval(Double(gun) * 86400)
                    guard t > simdi.addingTimeInterval(30), sira < 10 else { continue }
                    let c = UNMutableNotificationContent()
                    let f = DateFormatter(); f.dateFormat = "HH:mm"
                    c.title = "🕌 " + L(VAKIT_AD[i]) + " · " + f.string(from: t)
                    c.body = ar[i] + (v.yerAd.isEmpty ? "" : " · " + v.yerAd)
                    // 26 Kas: Ravza Klasik zili (uygulama paketindeki zil_klasik.caf; yoksa iOS varsayılan sesi çalar)
                    c.sound = UNNotificationSound(named: UNNotificationSoundName("zil_klasik.caf"))
                    c.userInfo = ["url": SITE + "/ezan-vakti"]
                    let bil = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: t)
                    m.add(UNNotificationRequest(identifier: "ravza.ezan.\(sira)", content: c, trigger: UNCalendarNotificationTrigger(dateMatching: bil, repeats: false)))
                    if once > 0 {
                        let ht = t.addingTimeInterval(-Double(once) * 60)
                        if ht > simdi {
                            let hc = UNMutableNotificationContent()
                            hc.title = "⏳ " + L(VAKIT_AD[i]) + " · " + f.string(from: t)
                            hc.body = L("once_metin", once)
                            hc.sound = UNNotificationSound(named: UNNotificationSoundName("zil_klasik.caf"))
                            hc.userInfo = ["url": SITE + "/ezan-vakti"]
                            let hbil = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: ht)
                            m.add(UNNotificationRequest(identifier: "ravza.once.\(sira)", content: hc, trigger: UNCalendarNotificationTrigger(dateMatching: hbil, repeats: false)))
                        }
                    }
                    sira += 1
                }
            }
        }
    }
}

struct RzProvider: TimelineProvider {
    func placeholder(in context: Context) -> RzEntry { RzEntry(date: Date(), v: ornekVakit(), o: ornekOzet()) }
    func getSnapshot(in context: Context, completion: @escaping (RzEntry) -> Void) {
        if context.isPreview { completion(placeholder(in: context)); return }
        Task { completion(RzEntry(date: Date(), v: await Veri.vakitler(), o: await Veri.ozet())) }
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<RzEntry>) -> Void) {
        Task {
            let v = await Veri.vakitler()
            let o = await Veri.ozet()
            EzanYerel.kur(v)   // 26 Kas (#8389): ezan vaktinde sesli + titreşimli yerel bildirim (sunucuya bağlı değil)
            let simdi = Date()
            // Her vakit girişinde yeni giriş: sıradaki vakit ve geri sayım hedefi değişir. Geri sayım Text(.timer) ile canlı.
            var girdiler = [RzEntry(date: simdi, v: v, o: o)]
            let gece = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: simdi))!.addingTimeInterval(90)
            let sonraki = min(gece, simdi.addingTimeInterval(v.bos ? 900 : 3 * 3600))
            var anlar = Set<Date>()
            var t = simdi.addingTimeInterval(600)
            while t < sonraki { anlar.insert(t); t = t.addingTimeInterval(600) }   // halka ve yay 10 dk'da bir ilerler
            for d in v.saat where d > simdi && d < sonraki { anlar.insert(d.addingTimeInterval(1)) }   // vakit girince sıradaki değişir
            for (a, b) in v.kerahatlar { for d in [a, b] where d > simdi && d < sonraki { anlar.insert(d.addingTimeInterval(1)) } }   // 1 Ara: kerahat rozeti tam vaktinde açılır/kapanır
            for d in anlar.sorted() { girdiler.append(RzEntry(date: d, v: v, o: o)) }
            completion(Timeline(entries: girdiler, policy: .after(sonraki)))
        }
    }
    func ornekVakit() -> Vakitler {
        var v = Vakitler(); let b = Calendar.current.startOfDay(for: Date())
        // 8 Ara: Xcode 27 derleyicisi bu diziyi "makul sürede tip denetleyemiyor" (ITMS-90725 geçişi); açık tip + ayrı adım
        let dakikalar: [Int] = [364, 450, 773, 939, 1086, 1167]   // 06:04 07:30 12:53 15:39 18:06 19:27
        v.saat = dakikalar.map { (dk: Int) -> Date in b.addingTimeInterval(Double(dk) * 60.0) }
        v.yarinImsak = v.saat[0].addingTimeInterval(86400)
        v.hicriGun = "22"; v.hicriAy = DIL == "tr" ? "Cemaziyelevvel" : "Jumada al-Ula"; v.hicriAyAr = "جُمادى الأولى"; v.hicriYil = "1448"; v.hicriAyNo = 5
        return v
    }
    func ornekOzet() -> Ozet {
        var o = Ozet()
        o.ayetAr = "أَلَا بِذِكْرِ اللّٰهِ تَطْمَئِنُّ الْقُلُوبُ"; o.ayetMeal = DIL == "tr" ? "Bilesiniz ki kalpler ancak Allah'ı anmakla huzur bulur." : "Surely in the remembrance of Allah do hearts find rest."; o.ayetKaynak = "13:28"
        o.esmaAr = "الْمُحْيِي"; o.esmaAd = "El-Muhyî"; o.esmaAnlam = DIL == "tr" ? "Hayat veren" : "The Giver of Life"; o.esmaAdet = 68
        o.kandil = DIL == "tr" ? "Regaib Kandili" : "Raghaib Night"; o.kandilGun = 37
        o.hadis = DIL == "tr" ? "Ameller ancak niyetlere göredir." : "Actions are only by intentions."; o.hadisKaynak = "Buhârî, 1"
        o.kampBaslik = "10 Milyon La ilahe illallah"; o.kampAr = "لَا إِلٰهَ إِلَّا اللّٰهُ"; o.kampToplam = 1_171_947; o.kampHedef = 10_000_000
        o.giris = true; o.yuzukVar = true; o.yuzukAd = "iQibla"; o.yuzukBugun = 232; o.yuzukPil = 64; o.yuzukSon = Date().addingTimeInterval(-300)
        return o
    }
}

// MARK: - 1 · Vakit paneli (küçük + orta)
struct VakitPanelView: View {
    @Environment(\.widgetFamily) var aile
    let e: RzEntry
    var body: some View {
        let (i, hedef, _) = e.v.siradaki(e.date)
        VStack(alignment: .leading, spacing: aile == .systemSmall ? 4 : 2) {
            RzUst(baslik: e.v.yerAd.isEmpty ? "Ravza" : e.v.yerAd, sag: aile == .systemSmall ? "" : "\(e.v.hicriGun) \(e.v.hicriAy) \(e.v.hicriYil)")
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(L(VAKIT_AD[i])).font(.system(size: aile == .systemSmall ? 14 : 16, weight: .bold, design: .serif)).foregroundColor(.rzAltin)
                if aile != .systemSmall { Text(VAKIT_AR[i]).font(.system(size: 14)).foregroundColor(.rzKrem.opacity(0.7)) }
            }
            // 1 Ara (İbrahim iPhone foto: "2:16:16 .......... kaldı"): Text(.timer) WidgetKit'te TÜM genişliği ister (Apple bilinen hata,
            // developer.apple.com/forums/thread/662642) → ayrı Text("kaldı") en sağa kaçıyordu. Çözüm: sayaç + "kaldı" TEK Text (birleşik),
            // sola hizalı (multilineTextAlignment) → sayaç ile kaldı bitişik durur.
            let sayac = (Text(hedef, style: .timer)
                .font(.system(size: aile == .systemSmall ? 28 : 30, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundColor(.rzAltinP)
             + Text("  " + L("kaldi")).font(.system(size: 11, weight: .medium)).foregroundColor(.rzKrem.opacity(0.7)))
                .multilineTextAlignment(.leading).lineLimit(1).minimumScaleFactor(0.6)
            // 1 Ara 18:44 (İbrahim: "Resim 1 içinde sağdaki boşlukta 'Regaib Kandili 10 Aralık Per akşamı başlar' ve geri gün sayar;
            // kandil, Ramazan, bayram"): orta boyda sayacın sağındaki boşluğa sıradaki dinî gün (Diyanet listesi). Text(.timer) tüm genişliği
            // istediği için sayaç sabit genişlikte (~%55), sağ sütun kalan alanda.
            if aile != .systemSmall, let dg = e.o.diniGunler.first(where: { $0.hedef.addingTimeInterval($0.gece ? 12 * 3600 : 86400) > e.date }) {
                let (gg, _) = gunSayYaz(dg.hedef, e.date)
                HStack(alignment: .center, spacing: 6) {
                    sayac.frame(width: 165, alignment: .leading)
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(dg.ad).font(.system(size: 12.5, weight: .bold, design: .serif)).foregroundColor(.rzAltin).lineLimit(1).minimumScaleFactor(0.7)
                        Text(diniTarihKisa(dg.gun) + (dg.gece ? " · " + L("aksam_baslar") : "")).font(.system(size: 9.5)).foregroundColor(.rzKrem.opacity(0.7)).lineLimit(1).minimumScaleFactor(0.7)
                        Text(dg.hedef <= e.date || gg == 0 ? L(dg.gece ? "bu_gece" : "bugun") : L("gun_kaldi", gg)).font(.system(size: 12, weight: .bold)).foregroundColor(.rzAltinP).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
            } else {
                sayac.frame(maxWidth: .infinity, alignment: .leading)
            }
            // 2 Ara (İbrahim 11:17 + "Tamam" 11:20, görsel onaylı): "Öğle · 13:04" satırı HEP görünür, aynı satırın sağında durum hapı:
            // normalde yeşil "✓ Namaz kılınabilir", kerahatte kırmızı "⚠ Kerahat · 12:54–13:04 · mm:ss" (bitince kendiliğinden yeşile döner).
            HStack(spacing: 6) {
                Text("\(L(VAKIT_AD[i])) · \(saatYaz(hedef))").font(.system(size: 10.5, weight: .medium)).foregroundColor(.rzKrem.opacity(0.75)).lineLimit(1)
                Spacer(minLength: 4)
                if aile != .systemSmall && !e.v.bos {
                    if let kb = e.v.kerahatBitis(e.date), let kbas = e.v.kerahatlar.first(where: { $0.1 == kb })?.0 {
                        (Text("⚠ " + L("kerahat") + " · \(saatYaz(kbas))–\(saatYaz(kb)) · ") + Text(kb, style: .timer))
                            .font(.system(size: 10.5, weight: .bold).monospacedDigit()).foregroundColor(Color(red: 1, green: 0.70, blue: 0.66))
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .padding(.horizontal, 8).padding(.vertical, 2)
                            .background(Capsule().fill(Color(red: 0.75, green: 0.29, blue: 0.18).opacity(0.35)))
                            .overlay(Capsule().stroke(Color(red: 0.94, green: 0.45, blue: 0.36).opacity(0.6), lineWidth: 0.8))
                    } else {
                        Text("✓ " + L("kilinabilir")).font(.system(size: 10.5, weight: .bold)).foregroundColor(Color(red: 0.56, green: 0.94, blue: 0.76))
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .padding(.horizontal, 8).padding(.vertical, 2)
                            .background(Capsule().fill(Color(red: 0.18, green: 0.63, blue: 0.43).opacity(0.22)))
                            .overlay(Capsule().stroke(Color(red: 0.56, green: 0.94, blue: 0.76).opacity(0.45), lineWidth: 0.8))
                    }
                } else if e.v.kerahatBitis(e.date) != nil {
                    Circle().fill(Color(red: 0.94, green: 0.45, blue: 0.36)).frame(width: 6, height: 6)
                }
            }
            if aile != .systemSmall && !e.v.bos {
                Spacer(minLength: 2)
                HStack(spacing: 2) {
                    ForEach(0..<6, id: \.self) { k in
                        VStack(spacing: 1) {
                            Text(L(VAKIT_AD[k])).font(.system(size: 8.5)).foregroundColor(k == i ? .rzAltinP : .rzKrem.opacity(0.6)).lineLimit(1).minimumScaleFactor(0.7)
                            Text(saatYaz(e.v.saat[k])).font(.system(size: 12, weight: .bold).monospacedDigit()).foregroundColor(k == i ? .rzAltinP : .rzKrem)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 8).fill(k == i ? Color.rzAltin.opacity(0.18) : .clear))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(k == i ? Color.rzAltin.opacity(0.5) : .clear, lineWidth: 0.8))
                    }
                }
            } else { Spacer(minLength: 0) }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/ezan-vakti"))
    }
}
func saatYaz(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d) }

struct VakitPanel: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaVakitPanel", provider: RzProvider()) { VakitPanelView(e: $0) }
            .configurationDisplayName(L("vakit")).description(L("vakit_ac"))
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 1b · Vakit Panosu (büyük + çok büyük; iPad ve StandBy/masa için tam boy) (10 Ara 2026, #10977)
// İbrahim: "Vakit panosunu iOS'ta tam boy widget yapabilir miyiz". iOS canlı duvar kâğıdına izin vermez; en yakın karşılık
// büyük widget (ana ekran, iPad) + StandBy (şarjda yatay: küçük widget'lar). Saat Text(.timer) ile canlı akar, pil yemez.
struct VakitPanoView: View {
    @Environment(\.widgetFamily) var aile
    let e: RzEntry
    var body: some View {
        let (i, hedef, _) = e.v.siradaki(e.date)
        let buyuk = aile == .systemExtraLarge
        VStack(spacing: buyuk ? 10 : 6) {
            RzUst(baslik: e.v.yerAd.isEmpty ? L("pano") : e.v.yerAd, sag: "\(e.v.hicriGun) \(e.v.hicriAy) \(e.v.hicriYil)")
            Text(e.date, style: .time)
                .font(.system(size: buyuk ? 64 : 46, weight: .bold, design: .serif).monospacedDigit())
                .foregroundStyle(rzAltinGrad).lineLimit(1).minimumScaleFactor(0.6)
            Text(e.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                .font(.system(size: buyuk ? 15 : 12)).foregroundColor(.rzKrem.opacity(0.75)).lineLimit(1)
            // Sıradaki vakit kartı
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(L(VAKIT_AD[i])).font(.system(size: buyuk ? 22 : 17, weight: .bold, design: .serif)).foregroundColor(.rzAltin)
                    Text(saatYaz(hedef)).font(.system(size: buyuk ? 13 : 11)).foregroundColor(.rzKrem.opacity(0.7))
                }
                Spacer(minLength: 6)
                (Text(hedef, style: .timer) + Text("  " + L("kaldi")).font(.system(size: 11, weight: .medium)))
                    .font(.system(size: buyuk ? 34 : 26, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundColor(.rzAltinP).multilineTextAlignment(.trailing).lineLimit(1).minimumScaleFactor(0.6)
                    .frame(maxWidth: buyuk ? 260 : 170, alignment: .trailing)
            }
            .padding(.horizontal, 12).padding(.vertical, buyuk ? 10 : 7)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.08)))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.rzAltin.opacity(0.35), lineWidth: 0.8))
            // 6 vakit: 2 sütun x 3 satır (çok büyükte 3 x 2)
            let sut = buyuk ? 3 : 2
            let satirlar = stride(from: 0, to: 6, by: sut).map { Array($0..<min($0 + sut, 6)) }
            VStack(spacing: buyuk ? 8 : 5) {
                ForEach(satirlar, id: \.self) { sat in
                    HStack(spacing: buyuk ? 8 : 5) {
                        ForEach(sat, id: \.self) { k in
                            let gecti = k != i && e.v.saat.count > k && e.v.saat[k] < e.date
                            HStack {
                                Text(L(VAKIT_AD[k])).font(.system(size: buyuk ? 15 : 12, weight: .medium))
                                    .foregroundColor(k == i ? .rzZ3 : .rzKrem).lineLimit(1).minimumScaleFactor(0.7)
                                Spacer(minLength: 2)
                                Text(e.v.saat.count > k ? saatYaz(e.v.saat[k]) : "--:--").font(.system(size: buyuk ? 18 : 14, weight: .bold, design: .serif).monospacedDigit())
                                    .foregroundColor(k == i ? .rzZ3 : .rzAltin)
                            }
                            .padding(.horizontal, 10).padding(.vertical, buyuk ? 9 : 6)
                            .background(RoundedRectangle(cornerRadius: 10).fill(k == i ? AnyShapeStyle(rzAltinGrad) : AnyShapeStyle(Color.white.opacity(0.06))))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.rzAltin.opacity(k == i ? 0 : 0.25), lineWidth: 0.7))
                            .opacity(gecti ? 0.5 : 1)
                        }
                    }
                }
            }
            if let dg = e.o.diniGunler.first(where: { $0.hedef.addingTimeInterval($0.gece ? 12 * 3600 : 86400) > e.date }) {
                let (gg, _) = gunSayYaz(dg.hedef, e.date)
                HStack(spacing: 6) {
                    Text(dg.ad).font(.system(size: buyuk ? 14 : 11.5, weight: .bold, design: .serif)).foregroundColor(.rzAltin).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 4)
                    // 10 Ara: kandil günü sabahı "0 gün kaldı" yerine "Bu gece" (gg == 0)
                    Text(dg.hedef <= e.date || gg == 0 ? L(dg.gece ? "bu_gece" : "bugun") : L("gun_kaldi", gg))
                        .font(.system(size: buyuk ? 13 : 11, weight: .bold)).foregroundColor(.rzAltinP).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/vakit-panosu"))
    }
}

struct VakitPano: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaVakitPano", provider: RzProvider()) { VakitPanoView(e: $0) }
            .configurationDisplayName(L("pano")).description(L("pano_ac"))
            .supportedFamilies([.systemLarge, .systemExtraLarge])
    }
}

// MARK: - 2 · Vakit halkası + kilit ekranı (dairesel, dikdörtgen, satır)
struct HalkaView: View {
    @Environment(\.widgetFamily) var aile
    let e: RzEntry
    var body: some View {
        let (i, hedef, onceki) = e.v.siradaki(e.date)
        switch aile {
        case .accessoryCircular:
            Gauge(value: max(0, min(1, e.date.timeIntervalSince(onceki) / max(1, hedef.timeIntervalSince(onceki))))) {
                Text(String(L(VAKIT_AD[i]).prefix(3)))
            } currentValueLabel: { Text(saatYaz(hedef)).font(.system(size: 11, weight: .semibold)) }
            .gaugeStyle(.accessoryCircular)
            .widgetURL(URL(string: SITE + "/ezan-vakti"))
        case .accessoryRectangular:
            // 1 Ara (İbrahim: "kilit ekranında diğer uygulamalardaki gibi"): kerahatteyse üst satır "⚠ Kerahat · mm:ss", alt satır sıradaki vakit
            if let kb = e.v.kerahatBitis(e.date) {
                VStack(alignment: .leading, spacing: 1) {
                    (Text("⚠ " + L("kerahat") + " ") + Text(kb, style: .timer)).font(.system(size: 14, weight: .bold).monospacedDigit())
                    Text("\(L(VAKIT_AD[i])) \(saatYaz(hedef))").font(.system(size: 13))
                    ProgressView(timerInterval: onceki...hedef, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                }
                .widgetURL(URL(string: SITE + "/ezan-vakti"))
            } else {
            VStack(alignment: .leading, spacing: 1) {
                Text("\(L(VAKIT_AD[i])) \(saatYaz(hedef))").font(.system(size: 15, weight: .bold))
                Text(hedef, style: .timer).font(.system(size: 13).monospacedDigit())
                ProgressView(timerInterval: onceki...hedef, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
            }
            .widgetURL(URL(string: SITE + "/ezan-vakti"))
            }
        case .accessoryInline:
            if e.v.kerahatBitis(e.date) != nil { Text("⚠ " + L("kerahat") + " · \(L(VAKIT_AD[i])) \(saatYaz(hedef))") }
            else { Text("\(L(VAKIT_AD[i])) \(saatYaz(hedef))") }
        default:
            ZStack {
                Halka(oran: max(0, min(1, e.date.timeIntervalSince(onceki) / max(1, hedef.timeIntervalSince(onceki)))))
                VStack(spacing: 1) {
                    Text(L(VAKIT_AD[i])).font(.system(size: 13, weight: .bold, design: .serif)).foregroundColor(.rzAltin)
                    Text(hedef, style: .timer).font(.system(size: 18, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad)
                        .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: 84)
                    Text(saatYaz(hedef)).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.65))
                }
            }
            .padding(4)
            .rzZemin()
            .widgetURL(URL(string: SITE + "/ezan-vakti"))
        }
    }
}
/// Petrol→altın gradyan halka (giriş anındaki oran, 10 dk'da bir yenilenir).
struct Halka: View {
    let oran: Double
    var body: some View {
        let f = oran
        ZStack {
            Circle().stroke(Color.rzKrem.opacity(0.12), lineWidth: 8)
            Circle().trim(from: 0, to: f)
                .stroke(AngularGradient(colors: [.rzPetrol, .rzAltinP], center: .center), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}
// MARK: - Büyük Geri Sayım (24 Ara 2026, #12847)
// Sıradaki vakte kalan süre, uzaktan okunacak boyda büyük sayaç (küçük/orta/büyük + kilit ekranı).
struct BuyukSayacView: View {
    @Environment(\.widgetFamily) var aile
    let e: RzEntry
    var body: some View {
        let (i, hedef, onceki) = e.v.siradaki(e.date)
        switch aile {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text("\(L(VAKIT_AD[i])) \(saatYaz(hedef))").font(.system(size: 12, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(hedef, style: .timer).font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.5)
            }
            .widgetURL(URL(string: SITE + "/ezan-vakti"))
        default:
            let ust: CGFloat = aile == .systemSmall ? 13 : (aile == .systemMedium ? 18 : 24)
            VStack(spacing: 4) {
                Text("\(L(VAKIT_AD[i])) · \(saatYaz(hedef))")
                    .font(.system(size: ust, weight: .bold, design: .serif))
                    .foregroundColor(.rzAltin).lineLimit(1).minimumScaleFactor(0.6)
                Text(hedef, style: .timer)
                    .font(.system(size: 120, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(rzAltinGrad)
                    .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.2)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if onceki < hedef {
                    ProgressView(timerInterval: onceki...hedef, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                        .tint(.rzAltinP)
                }
            }
            .rzZemin()
            .widgetURL(URL(string: SITE + "/ezan-vakti"))
        }
    }
}
struct BuyukSayac: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaBuyukSayac", provider: RzProvider()) { BuyukSayacView(e: $0) }
            .configurationDisplayName(L("buyuk")).description(L("buyuk_ac"))
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}

struct VakitHalka: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaVakitHalka", provider: RzProvider()) { HalkaView(e: $0) }
            .configurationDisplayName(L("vakit")).description(L("kilit"))
            .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - 2b · 2 Ara (#9207, İbrahim "kilit ekranında diğer uygulamalarda olan ezan vs yok mu"; rakip Muslim Pro "All Prayer Times",
// Pillars, Athan Pro): kilit ekranında GÜNÜN 5 VAKTİ (dikdörtgen: iki sütun, sıradaki kalın) + Kıble kısayolu (yuvarlak).
struct TumVakitView: View {
    let e: RzEntry
    var body: some View {
        let (si, _, _) = e.v.siradaki(e.date)
        let sira = [0, 2, 3, 4, 5]   // güneş kilit ekranında sığmaz, Diyanet'teki 5 namaz vakti
        if e.v.bos {
            Text(L("vakit")).font(.system(size: 13, weight: .semibold)).widgetURL(URL(string: SITE + "/ezan-vakti"))
        } else {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(sira.prefix(3), id: \.self) { i in satir(i, si) }
                }
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(sira.suffix(2), id: \.self) { i in satir(i, si) }
                    if let kb = e.v.kerahatBitis(e.date) { (Text("⚠ ") + Text(kb, style: .timer)).font(.system(size: 11, weight: .bold).monospacedDigit()) }
                }
            }
            .widgetURL(URL(string: SITE + "/ezan-vakti"))
        }
    }
    @ViewBuilder func satir(_ i: Int, _ si: Int) -> some View {
        HStack(spacing: 3) {
            Text(L(VAKIT_AD[i])).lineLimit(1).minimumScaleFactor(0.7)   // 2 Ara: prefix(5) "İkind" kesiyordu
            Text(saatYaz(e.v.saat[i])).monospacedDigit()
        }
        .font(.system(size: 12, weight: i == si ? .heavy : .regular))
        .opacity(i == si ? 1 : 0.8)
    }
}
struct TumVakitler: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaTumVakitler", provider: RzProvider()) { TumVakitView(e: $0) }
            .configurationDisplayName(L("vakit")).description(L("tum_vakit_ac"))
            .supportedFamilies([.accessoryRectangular])
    }
}
struct KibleKisayolView: View {
    let e: RzEntry
    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: "location.north.line.fill").font(.system(size: 18, weight: .semibold))
                Text(L("kible_kisa")).font(.system(size: 9, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6)
            }
        }
        .widgetURL(URL(string: SITE + "/kible"))
    }
}
struct KibleKisayol: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaKibleKilit", provider: RzProvider()) { KibleKisayolView(e: $0) }
            .configurationDisplayName(L("kible_kisa")).description(L("kible_kilit_ac"))
            .supportedFamilies([.accessoryCircular])
    }
}

// MARK: - 4 · Günün âyeti
struct AyetView: View {
    @Environment(\.widgetFamily) var aile
    let e: RzEntry
    var body: some View {
        let hadis = e.o.ayetMeal.isEmpty
        VStack(spacing: 6) {
            RzUst(baslik: L("ayet"), sag: tarihKisa(e.date))
            Spacer(minLength: 0)
            if !hadis {
                Text(e.o.ayetAr).font(.system(size: aile == .systemLarge ? 26 : 20)).foregroundStyle(rzAltinGrad)
                    .multilineTextAlignment(.center).lineLimit(aile == .systemLarge ? 4 : 2).minimumScaleFactor(0.7)
                Rectangle().fill(LinearGradient(colors: [.clear, .rzAltin, .clear], startPoint: .leading, endPoint: .trailing)).frame(width: 140, height: 0.8)
                Text("“\(e.o.ayetMeal)”").font(.system(size: 13, design: .serif).italic()).foregroundColor(.rzKrem)
                    .multilineTextAlignment(.center).lineLimit(aile == .systemLarge ? 8 : 3).minimumScaleFactor(0.75)
                Text(e.o.ayetKaynak.uppercased()).font(.system(size: 9.5, weight: .bold)).tracking(0.6).foregroundColor(.rzAltin)
                if aile == .systemLarge && !e.o.hadis.isEmpty {
                    Spacer(minLength: 6)
                    VStack(spacing: 4) {
                        Text("“\(e.o.hadis)”").font(.system(size: 12, design: .serif)).foregroundColor(.rzKrem.opacity(0.9)).multilineTextAlignment(.center).lineLimit(5).minimumScaleFactor(0.8)
                        Text(e.o.hadisKaynak).font(.system(size: 9, weight: .bold)).foregroundColor(.rzAltin.opacity(0.85))
                    }
                    .padding(10).frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.rzAltin.opacity(0.09)))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.rzAltin.opacity(0.25), lineWidth: 0.6))
                }
            } else {
                Text("“\(e.o.hadis)”").font(.system(size: 13, design: .serif)).foregroundColor(.rzKrem).multilineTextAlignment(.center).lineLimit(6)
                Text(e.o.hadisKaynak).font(.system(size: 9.5, weight: .bold)).foregroundColor(.rzAltin)
            }
            Spacer(minLength: 0)
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/kuran"))
    }
}
func tarihKisa(_ d: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: DIL); f.setLocalizedDateFormatFromTemplate("d MMMM"); return f.string(from: d) }
struct Ayet: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaAyet", provider: RzProvider()) { AyetView(e: $0) }
            .configurationDisplayName(L("ayet")).description(L("ayet_ac"))
            .supportedFamilies([.systemMedium, .systemLarge])
    }
}

// MARK: - 14 · Günün esmâsı
struct EsmaView: View {
    let e: RzEntry
    var body: some View {
        VStack(spacing: 3) {
            RzUst(baslik: L("esma"))
            Spacer(minLength: 0)
            Text(e.o.esmaAr).font(.system(size: 30)).foregroundStyle(rzAltinGrad).lineLimit(1).minimumScaleFactor(0.6)
            Text(e.o.esmaAd).font(.system(size: 14, weight: .semibold, design: .serif)).foregroundColor(.rzAltin)
            Text(e.o.esmaAnlam).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.7)).multilineTextAlignment(.center).lineLimit(2)
            if e.o.esmaAdet > 0 {
                Text(sayi(e.o.esmaAdet) + "×").font(.system(size: 10, weight: .bold)).foregroundColor(.rzAltinP)
                    .padding(.horizontal, 10).padding(.vertical, 2).background(Capsule().fill(Color.rzAltin.opacity(0.16)))
            }
            Spacer(minLength: 0)
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/esma"))
    }
}
struct Esma: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaEsma", provider: RzProvider()) { EsmaView(e: $0) }
            .configurationDisplayName(L("esma")).description(L("esma_ac")).supportedFamilies([.systemSmall])
    }
}

// MARK: - 5 · Hicrî takvim + kandil
struct HicriView: View {
    let e: RzEntry
    var body: some View {
        VStack(spacing: 2) {
            RzUst(baslik: L("hicri"), sag: e.v.hicriYil)
            Spacer(minLength: 0)
            Text(e.v.hicriGun.isEmpty ? "—" : e.v.hicriGun).font(.system(size: 44, weight: .bold, design: .serif)).foregroundStyle(rzAltinGrad)
            Text(e.v.hicriAyAr).font(.system(size: 14)).foregroundColor(.rzAltin)
            Text(e.v.hicriAy).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.7))
            Spacer(minLength: 0)
            if !e.o.kandil.isEmpty {
                VStack(spacing: 0) {
                    Text(e.o.kandil).font(.system(size: 9.5)).foregroundColor(.rzKrem).lineLimit(1).minimumScaleFactor(0.7)
                    Text(e.o.kandilGun == 0 ? L("bugun") : L("gun_kaldi", e.o.kandilGun)).font(.system(size: 11, weight: .bold)).foregroundColor(.rzAltinP)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.rzAltin.opacity(0.13)))
            }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/takvim"))
    }
}
struct Hicri: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaHicri", provider: RzProvider()) { HicriView(e: $0) }
            .configurationDisplayName(L("hicri")).description(L("hicri_ac")).supportedFamilies([.systemSmall])
    }
}

// MARK: - 11b · Dinî Günler geri sayımı (1 Ara 2026, İbrahim: "dinî günlere şu kadar kaldığını göreyim")
// Rakipler: Athan (Ramazan/bayram geri sayım kartı), Muslim Pro (holy days listesi), Muslim Athan Pro (Mi'rac/Berat hatırlatma).
// Bizde: büyük canlı geri sayım (gün + saat:dakika, kandilde gece başlangıcına) + sıradaki 3 gün. Tarih Diyanet resmî listesi.
func gunSayYaz(_ hedef: Date, _ simdi: Date) -> (Int, String) {
    let s = max(0, Int(hedef.timeIntervalSince(simdi))); let g = s / 86400; let sa = (s % 86400) / 3600; let dk = (s % 3600) / 60
    return (g, String(format: "%02d:%02d", sa, dk))
}
func diniTarihKisa(_ d: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: DIL == "ku" ? "tr" : DIL); f.timeZone = TimeZone(identifier: "Europe/Istanbul"); f.setLocalizedDateFormatFromTemplate("dMMMEEE"); return f.string(from: d) }
struct DiniGunView: View {
    @Environment(\.widgetFamily) var aile
    let e: RzEntry
    var body: some View {
        let liste = e.o.diniGunler.filter { $0.hedef.addingTimeInterval($0.gece ? 12 * 3600 : 86400) > e.date }
        let kilit: Bool = { switch aile { case .accessoryRectangular, .accessoryCircular, .accessoryInline: return true; default: return false } }()
        if kilit {
            DiniGunKilit(liste: liste, simdi: e.date, aile: aile, yedek: e.o.kandil, yedekGun: e.o.kandilGun)
                .widgetURL(URL(string: SITE + "/takvim"))
        } else {
        VStack(alignment: .leading, spacing: 3) {
            RzUst(baslik: L("dini_gunler"), sag: "\(e.v.hicriGun) \(e.v.hicriAy) \(e.v.hicriYil)")
            if let ilk = liste.first {
                let (g, hm) = gunSayYaz(ilk.hedef, e.date)
                let basladi = ilk.hedef <= e.date
                if aile != .systemSmall {
                    // 1 Ara 18:20 (İbrahim: "kandil vs yazılar sağdaki boşlukta olabilir"): solda büyük geri sayım, sağda ad + tarih
                    HStack(alignment: .center, spacing: 10) {
                        if basladi {
                            Text(L(ilk.gece ? "bu_gece" : "bugun")).font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(rzAltinGrad).fixedSize()
                        } else {
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text("\(g)").font(.system(size: 38, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad)
                                Text(L("gun")).font(.system(size: 13, weight: .semibold)).foregroundColor(.rzKrem.opacity(0.8))
                                Text(hm).font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit()).foregroundColor(.rzAltinP).padding(.leading, 2)
                                Text(L("saat_kisa")).font(.system(size: 11)).foregroundColor(.rzKrem.opacity(0.7))
                            }.fixedSize()
                        }
                        Spacer(minLength: 4)
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(ilk.ad).font(.system(size: 15, weight: .bold, design: .serif)).foregroundColor(.rzAltin).lineLimit(2).multilineTextAlignment(.trailing).minimumScaleFactor(0.7)
                            Text(diniTarihKisa(ilk.gun)).font(.system(size: 11, weight: .semibold)).foregroundColor(.rzKrem.opacity(0.85)).lineLimit(1)
                            if ilk.gece { Text(L("aksam_baslar")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.6)).lineLimit(1) }
                        }
                    }
                } else {
                Text(ilk.ad).font(.system(size: 16, weight: .bold, design: .serif)).foregroundColor(.rzAltin).lineLimit(1).minimumScaleFactor(0.7)
                if basladi {
                    Text(L(ilk.gece ? "bu_gece" : "bugun")).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(rzAltinGrad)
                } else {
                    // 1 Ara: küçükte gün ve sa:dk ayrı satır (yan yana sığmıyor, saat bölünüyordu)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(g)").font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad)
                        Text(L("gun")).font(.system(size: 13, weight: .semibold)).foregroundColor(.rzKrem.opacity(0.8))
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(hm).font(.system(size: 18, weight: .bold, design: .rounded).monospacedDigit()).foregroundColor(.rzAltinP).fixedSize()
                        Text(L("saat_kisa")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.7))
                    }
                }
                Text(diniTarihKisa(ilk.gun) + (ilk.gece ? " · " + L("aksam_baslar") : "")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.65)).lineLimit(1)
                }
                if aile != .systemSmall {
                    Spacer(minLength: 2)
                    HStack(spacing: 4) {
                        ForEach(Array(liste.dropFirst().prefix(3).enumerated()), id: \.offset) { _, d in
                            let (gg, _) = gunSayYaz(d.hedef, e.date)
                            VStack(spacing: 1) {
                                Text(d.ad).font(.system(size: 9)).foregroundColor(.rzKrem.opacity(0.75)).lineLimit(1).minimumScaleFactor(0.6)
                                Text("\(gg) " + L("gun")).font(.system(size: 12.5, weight: .bold).monospacedDigit()).foregroundColor(.rzKrem)
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 9).fill(Color.rzAltin.opacity(0.10)))
                        }
                    }
                } else { Spacer(minLength: 0) }
            } else {
                Spacer()
                Text(e.o.kandil.isEmpty ? "—" : e.o.kandil).font(.system(size: 14, weight: .bold)).foregroundColor(.rzAltin)
                if e.o.kandilGun >= 0 { Text(e.o.kandilGun == 0 ? L("bugun") : L("gun_kaldi", e.o.kandilGun)).font(.system(size: 20, weight: .bold)).foregroundStyle(rzAltinGrad) }
                Spacer()
            }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/takvim"))
        }
    }
}
/// 1 Ara (İbrahim: "kilit ekranı widget'ımız, diğer uygulamalarda olan yok mu"): kilit ekranı sürümü (sistem rengi, arka plansız).
struct DiniGunKilit: View {
    let liste: [DiniGun]; let simdi: Date; let aile: WidgetFamily; let yedek: String; let yedekGun: Int
    var body: some View {
        if let ilk = liste.first {
            let (g, hm) = gunSayYaz(ilk.hedef, simdi)
            let basladi = ilk.hedef <= simdi
            switch aile {
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Text(basladi ? "🌙" : "\(g)").font(.system(size: basladi ? 18 : 20, weight: .bold, design: .rounded).monospacedDigit())
                        Text(basladi ? L(ilk.gece ? "bu_gece" : "bugun") : L("gun")).font(.system(size: 9, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6)
                    }
                }
            case .accessoryInline:
                Text(basladi ? "🌙 \(ilk.ad) · " + L(ilk.gece ? "bu_gece" : "bugun") : "🌙 \(ilk.ad) · \(g) " + L("gun"))
            default:
                VStack(alignment: .leading, spacing: 1) {
                    Text("🌙 " + ilk.ad).font(.system(size: 15, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                    if basladi { Text(L(ilk.gece ? "bu_gece" : "bugun")).font(.system(size: 14, weight: .semibold)) }
                    else { Text("\(g) " + L("gun") + " \(hm) " + L("saat_kisa")).font(.system(size: 14, weight: .semibold).monospacedDigit()).lineLimit(1) }
                    Text(diniTarihKisa(ilk.gun) + (ilk.gece ? " · " + L("aksam_baslar") : "")).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                }
            }
        } else {
            Text(yedek.isEmpty ? "—" : (yedekGun >= 0 ? "🌙 \(yedek) · " + L("gun_kaldi", yedekGun) : yedek)).font(.system(size: 13, weight: .semibold))
        }
    }
}
struct DiniGunWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaDiniGun", provider: RzProvider()) { DiniGunView(e: $0) }
            .configurationDisplayName(L("dini_gunler")).description(L("dini_gunler_ac"))
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

// MARK: - 12 · Cuma
struct CumaView: View {
    let e: RzEntry
    var body: some View {
        let hg = Calendar.current.component(.weekday, from: e.date) // 6 = Cuma
        let kalan = (6 - hg + 7) % 7
        VStack(spacing: 3) {
            RzUst(baslik: L("cuma"))
            Spacer(minLength: 0)
            if kalan != 0 { Text(L("cuma_namazina")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.65)).lineLimit(1).minimumScaleFactor(0.8) }
            Text(kalan == 0 ? L("bugun_cuma") : L("gun_n", kalan)).font(.system(size: kalan == 0 ? 20 : 30, weight: .bold, design: .serif))
                .foregroundStyle(rzAltinGrad).lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 0)
            Text(L("cuma_sunnet")).font(.system(size: 9.5)).foregroundColor(.rzKrem).multilineTextAlignment(.center).lineLimit(2)
                .frame(maxWidth: .infinity).padding(6)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.rzAltin.opacity(0.12)))
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/takvim"))
    }
}
struct Cuma: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaCuma", provider: RzProvider()) { CumaView(e: $0) }
            .configurationDisplayName(L("cuma")).description(L("cuma_ac")).supportedFamilies([.systemSmall])
    }
}

// MARK: - 9 · Kampanya (ümmetin toplamı, dokununca kampanya sayfası)
struct KampanyaView: View {
    let e: RzEntry
    var body: some View {
        let oran = e.o.kampHedef > 0 ? min(1, Double(e.o.kampToplam) / Double(e.o.kampHedef)) : 0
        VStack(alignment: .leading, spacing: 3) {
            RzUst(baslik: L("kampanya"), sag: e.o.kampBaslik)
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(L("ummet")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.65))
                    Text(sayi(e.o.kampToplam)).font(.system(size: 24, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad)
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                Spacer()
                Text(e.o.kampAr).font(.system(size: 20)).foregroundStyle(rzAltinGrad).lineLimit(1).minimumScaleFactor(0.6)
            }
            Spacer(minLength: 4)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.rzKrem.opacity(0.12))
                    Capsule().fill(LinearGradient(colors: [.rzPetrol, .rzAltinP], startPoint: .leading, endPoint: .trailing)).frame(width: max(6, g.size.width * oran))
                }
            }.frame(height: 6)
            Spacer(minLength: 4)
            HStack {
                Text(yuzde(oran) + "  ·  " + sayi(e.o.kampHedef)).font(.system(size: 10, weight: .bold)).foregroundColor(.rzAltinP).lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
                Text(L("katil")).font(.system(size: 10, weight: .bold)).foregroundColor(Color(red: 0.1, green: 0.07, blue: 0.02))
                    .padding(.horizontal, 10).padding(.vertical, 3).background(Capsule().fill(rzAltinGrad))
            }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/kampanya"))
    }
}
struct Kampanya: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaKampanya", provider: RzProvider()) { KampanyaView(e: $0) }
            .configurationDisplayName(L("kampanya")).description(L("kampanya_ac")).supportedFamilies([.systemMedium])
    }
}

// MARK: - 7 · Oruç / iftar
struct OrucView: View {
    let e: RzEntry
    var body: some View {
        let v = e.v
        let imsak = v.bos ? e.date : v.saat[0], iftar = v.bos ? e.date : v.saat[4]
        let gunduz = e.date >= imsak && e.date < iftar
        let hedef = gunduz ? iftar : (e.date < imsak ? imsak : (v.yarinImsak ?? imsak))
        VStack(alignment: .leading, spacing: 4) {
            RzUst(baslik: v.hicriAyNo == 9 ? "Ramazan · \(v.hicriGun)" : L("oruc"))
            Spacer(minLength: 2)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(L("imsak")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.65))
                    Text(v.bos ? "--:--" : saatYaz(imsak)).font(.system(size: 18, weight: .bold).monospacedDigit()).foregroundColor(.rzKrem)
                }
                Spacer()
                VStack(spacing: 0) {
                    Text(gunduz ? L("iftara") : L("imsaka")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.65))
                    Text(hedef, style: .timer).font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad)
                        .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.6)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text(L("iftar")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.65))
                    Text(v.bos ? "--:--" : saatYaz(iftar)).font(.system(size: 18, weight: .bold).monospacedDigit()).foregroundColor(.rzKrem)
                }
            }
            if gunduz {
                let oran = max(0, min(1, e.date.timeIntervalSince(imsak) / max(1, iftar.timeIntervalSince(imsak))))
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.rzKrem.opacity(0.12))
                        Capsule().fill(LinearGradient(colors: [.rzPetrol, .rzAltinP], startPoint: .leading, endPoint: .trailing)).frame(width: max(6, g.size.width * oran))
                        Circle().fill(rzAltinGrad).frame(width: 10, height: 10).offset(x: max(0, g.size.width * oran - 5))
                    }
                }.frame(height: 10)
            } else {
                Capsule().fill(Color.rzKrem.opacity(0.12)).frame(height: 4)
            }
            Spacer(minLength: 2)
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/ramazan"))
    }
}
struct Oruc: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaOruc", provider: RzProvider()) { OrucView(e: $0) }
            .configurationDisplayName(L("oruc")).description(L("oruc_ac")).supportedFamilies([.systemMedium])
    }
}

// MARK: - Paket
// MARK: - Kişisel widget'lar (uygulamada giriş yapılınca jeton ile)
func gunAnahtar() -> String { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f.string(from: Date()) }
let NAMAZ5 = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]
let NAMAZ5_AD = ["imsak", "ogle", "ikindi", "aksam", "yatsi"]

/// iOS 17+: widget'tan "kıldım" (uygulama açılmadan, sunucuya yazar).
@available(iOSApplicationExtension 17.0, *)
struct KildimIntent: AppIntent {
    static var title: LocalizedStringResource = "Kıldım"
    @Parameter(title: "Vakit") var vakit: String
    init() {}
    init(vakit: String) { self.vakit = vakit }
    func perform() async throws -> some IntentResult {
        let k = "kildim_" + gunAnahtar()
        var a = UserDefaults.standard.stringArray(forKey: k) ?? []
        if !a.contains(vakit) { a.append(vakit); UserDefaults.standard.set(a, forKey: k) }
        if let u = URL(string: SITE + "/api/user/namaz-kildim"), let j = RzJeton.oku() {
            var r = URLRequest(url: u, timeoutInterval: 10); r.httpMethod = "POST"
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.setValue("Bearer " + j, forHTTPHeaderField: "Authorization")
            r.setValue("RavzaWidget/2.0 iOS", forHTTPHeaderField: "User-Agent")
            r.httpBody = try? JSONSerialization.data(withJSONObject: ["prayer": vakit])
            _ = try? await URLSession.shared.data(for: r)
        }
        return .result()
    }
}

struct GirisIste: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "person.crop.circle.badge.checkmark").font(.system(size: 26)).foregroundStyle(rzAltinGrad)
            Text(L("giris")).font(.system(size: 12, weight: .semibold)).foregroundColor(.rzKrem).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct NamazTakipView: View {
    let e: RzEntry
    var body: some View {
        let (sira, _, _) = e.v.siradaki(e.date)
        VStack(alignment: .leading, spacing: 6) {
            RzUst(baslik: L("namaz_takip"), sag: e.o.seri > 0 ? "🔥 \(e.o.seri)" : "\(e.o.kilinan.intersection(NAMAZ5).count)/5")
            if !e.o.giris { GirisIste() } else {
                Spacer(minLength: 0)
                HStack(spacing: 5) {
                    ForEach(0..<5, id: \.self) { i in
                        let kod = NAMAZ5[i]; let tamam = e.o.kilinan.contains(kod)
                        let vi = [0, 2, 3, 4, 5][i]
                        let gecti = !e.v.bos && e.v.saat[vi] <= e.date
                        hucre(kod: kod, ad: L(NAMAZ5_AD[i]), saat: e.v.bos ? "" : saatYaz(e.v.saat[vi]), tamam: tamam, aktif: gecti && !tamam, sirada: !gecti && vi == sira)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/namaz"))
    }
    @ViewBuilder func hucre(kod: String, ad: String, saat: String, tamam: Bool, aktif: Bool, sirada: Bool) -> some View {
        let ic = VStack(spacing: 3) {
            ZStack {
                Circle().fill(tamam ? AnyShapeStyle(rzAltinGrad) : AnyShapeStyle(Color.rzKrem.opacity(aktif ? 0.16 : 0.07)))
                    .overlay(Circle().stroke(sirada ? Color.rzPetrol : Color.rzAltin.opacity(aktif ? 0.7 : 0.25), lineWidth: sirada ? 1.6 : 1))
                Image(systemName: tamam ? "checkmark" : (aktif ? "hand.tap" : "moon.stars")).font(.system(size: 12, weight: .bold))
                    .foregroundColor(tamam ? Color(red: 0.1, green: 0.07, blue: 0.02) : .rzKrem.opacity(aktif ? 0.95 : 0.5))
            }.frame(width: 32, height: 32)
            Text(ad).font(.system(size: 9.5, weight: .semibold)).foregroundColor(tamam ? .rzAltinP : .rzKrem.opacity(0.8)).lineLimit(1).minimumScaleFactor(0.7)
            Text(saat).font(.system(size: 9).monospacedDigit()).foregroundColor(.rzKrem.opacity(0.55))
        }.frame(maxWidth: .infinity)
        if #available(iOSApplicationExtension 17.0, *), aktif {
            Button(intent: KildimIntent(vakit: kod)) { ic }.buttonStyle(.plain)
        } else { ic }
    }
}
struct NamazTakip: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaNamazTakip", provider: RzProvider()) { NamazTakipView(e: $0) }
            .configurationDisplayName(L("namaz_takip")).description(L("namaz_takip_ac")).supportedFamilies([.systemMedium])
    }
}

struct HedeflerView: View {
    let e: RzEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            RzUst(baslik: L("hedefler"))
            if !e.o.giris { GirisIste() } else {
                HStack(spacing: 10) {
                    halka(Double(e.o.kilinan.intersection(NAMAZ5).count) / 5, "\(e.o.kilinan.intersection(NAMAZ5).count)/5", L("namaz"))
                    halka(Double(e.o.zikirBugun) / Double(e.o.zikirHedef), sayi(e.o.zikirBugun), L("zikir"))
                    halka(Double((e.o.sabah ? 1 : 0) + (e.o.aksam ? 1 : 0)) / 2, "\((e.o.sabah ? 1 : 0) + (e.o.aksam ? 1 : 0))/2", L("ezkar"))
                }.frame(maxHeight: .infinity)
            }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/dashboard"))
    }
    func halka(_ o: Double, _ deger: String, _ ad: String) -> some View {
        VStack(spacing: 4) {
            ZStack {
                Circle().stroke(Color.rzKrem.opacity(0.12), lineWidth: 6)
                Circle().trim(from: 0, to: max(0.001, min(1, o)))
                    .stroke(AngularGradient(colors: [.rzPetrol, .rzAltinP], center: .center), style: StrokeStyle(lineWidth: 6, lineCap: .round)).rotationEffect(.degrees(-90))
                Text(deger).font(.system(size: 12, weight: .bold, design: .rounded).monospacedDigit()).foregroundColor(.rzKrem).lineLimit(1).minimumScaleFactor(0.6).padding(6)
            }.frame(width: 62, height: 62)
            Text(ad).font(.system(size: 10, weight: .semibold)).foregroundColor(.rzAltin)
        }.frame(maxWidth: .infinity)
    }
}
struct Hedefler: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaHedefler", provider: RzProvider()) { HedeflerView(e: $0) }
            .configurationDisplayName(L("hedefler")).description(L("hedefler_ac")).supportedFamilies([.systemMedium])
    }
}

// MARK: - 18 · Akıllı Yüzük (6 Kas, Android Yuzuk karşılığı)
func tarihCoz(_ t: String) -> Date? {
    let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let d = f.date(from: t) { return d }
    f.formatOptions = [.withInternetDateTime]
    if let d = f.date(from: t) { return d }
    // Postgres biçimi: "2026-11-06 10:34:57.571172+00"
    let g = DateFormatter(); g.locale = Locale(identifier: "en_US_POSIX")
    for b in ["yyyy-MM-dd HH:mm:ss.SSSSSSxxx", "yyyy-MM-dd HH:mm:ss.SSSSSSx", "yyyy-MM-dd HH:mm:ssx", "yyyy-MM-dd'T'HH:mm:ss.SSSSSSxxx"] {
        g.dateFormat = b
        if let d = g.date(from: t) { return d }
    }
    return nil
}
func gorece(_ d: Date, _ simdi: Date) -> String {
    let f = RelativeDateTimeFormatter(); f.unitsStyle = .short
    f.locale = Locale(identifier: DIL == "ku" ? "tr" : DIL)
    return f.localizedString(for: d, relativeTo: simdi)
}
/// 10 Kas (İbrahim: "widget hem kilit ekranında hem normal ekranda olsun"): kilit ekranı aileleri.
/// Widget Bluetooth'u okuyamaz; sunucudaki son değer + son eşitleme zamanı gösterilir (eskiyse göreli süre görünür).
struct YuzukKilitView: View {
    @Environment(\.widgetFamily) var aile
    let e: RzEntry
    var body: some View {
        let o = e.o
        switch aile {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: "circle.circle").font(.system(size: 10, weight: .semibold))
                    Text(kisaSayi(o.yuzukBugun)).font(.system(size: 15, weight: .bold).monospacedDigit()).minimumScaleFactor(0.6).lineLimit(1)
                }
            }
            .widgetURL(URL(string: SITE + "/cihaz-merkezi"))
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(L("y_bugun")).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                Text(sayi(o.yuzukBugun)).font(.system(size: 20, weight: .bold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.6)
                if let s = o.yuzukSon { Text(gorece(s, e.date)).font(.system(size: 11)).lineLimit(1).minimumScaleFactor(0.7) }
            }
            .widgetURL(URL(string: SITE + "/cihaz-merkezi"))
        case .accessoryInline:
            Text("\(L("yuzuk")) \(sayi(o.yuzukBugun))")
        default:
            YuzukView(e: e)
        }
    }
}
func kisaSayi(_ n: Int) -> String {
    if n >= 100_000 { return "\(n / 1000)B" }
    if n >= 10_000 { return String(format: "%.1fB", Double(n) / 1000).replacingOccurrences(of: ".0B", with: "B") }
    return sayi(n)
}

struct YuzukView: View {
    let e: RzEntry
    var body: some View {
        let o = e.o
        // Son 10 dk içinde paket geldiyse "Aktif" (yeşil), değilse son eşitleme zamanı. Widget canlı Bluetooth göremez.
        let aktif = o.yuzukSon.map { e.date.timeIntervalSince($0) < 600 } ?? false
        VStack(alignment: .leading, spacing: 4) {
            RzUst(baslik: L("yuzuk"))
            if !o.giris { GirisIste() } else if !o.yuzukVar {
                Spacer(minLength: 0)
                HStack { Spacer(); YuzukSimge(bagli: false).frame(width: 40, height: 40); Spacer() }
                Text(L("y_yok")).font(.system(size: 13, weight: .semibold, design: .serif)).foregroundColor(.rzAltin).frame(maxWidth: .infinity)
                Text(L("y_yok_ac")).font(.system(size: 9.5)).foregroundColor(.rzKrem.opacity(0.7)).multilineTextAlignment(.center).lineLimit(2).frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            } else {
                HStack(spacing: 8) {
                    YuzukSimge(bagli: aktif).frame(width: 36, height: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(o.yuzukAd.isEmpty ? "iQibla" : o.yuzukAd).font(.system(size: 12, weight: .bold)).foregroundColor(.rzKrem).lineLimit(1).minimumScaleFactor(0.8)
                        HStack(spacing: 4) {
                            Circle().fill(aktif ? Color(red: 0.31, green: 0.82, blue: 0.65) : Color.rzAltin).frame(width: 6, height: 6)
                            Text(aktif ? L("y_aktif") : (o.yuzukSon.map { gorece($0, e.date) } ?? "—"))
                                .font(.system(size: 9.5)).foregroundColor(.rzKrem.opacity(0.7)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                    }
                }
                Spacer(minLength: 0)
                Text(L("y_bugun")).font(.system(size: 9.5)).foregroundColor(.rzKrem.opacity(0.7)).lineLimit(1)
                Text(sayi(o.yuzukBugun)).font(.system(size: 26, weight: .bold)).foregroundStyle(rzAltinGrad).lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                HStack(alignment: .bottom, spacing: 6) {
                    if o.yuzukPil >= 0 {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(L("y_pil")) %\(o.yuzukPil)").font(.system(size: 9)).foregroundColor(.rzKrem.opacity(0.7)).lineLimit(1)
                            GeometryReader { g in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.rzKrem.opacity(0.15))
                                    Capsule().fill(o.yuzukPil <= 20 ? Color(red: 0.88, green: 0.54, blue: 0.42) : Color.rzPetrol)
                                        .frame(width: g.size.width * CGFloat(max(0.04, min(1.0, Double(o.yuzukPil) / 100.0))))
                                }
                            }.frame(height: 5)
                        }
                    }
                    Spacer(minLength: 0)
                    Text(L("y_esitle")).font(.system(size: 10, weight: .bold)).foregroundColor(Color(red: 0.10, green: 0.07, blue: 0.02))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(LinearGradient(colors: [.rzAltinP, .rzAltinK], startPoint: .top, endPoint: .bottom)))
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
            }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/cihaz-merkezi"))
    }
}
/// Altın halka + taş (bağlıysa petrol rengi parlak taş). Android YuzukSimgesi ile aynı.
struct YuzukSimge: View {
    let bagli: Bool
    var body: some View {
        GeometryReader { g in
            let r = min(g.size.width, g.size.height) / 2
            ZStack {
                Circle().stroke(LinearGradient(colors: [Color(red: 1, green: 0.95, blue: 0.77), .rzAltin, .rzAltinK], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: r * 0.32)
                    .frame(width: r * 1.7, height: r * 1.7)
                Circle().fill(RadialGradient(colors: bagli ? [Color(red: 0.5, green: 0.94, blue: 0.91), .rzPetrol] : [Color(red: 0.72, green: 0.78, blue: 0.76), Color(red: 0.33, green: 0.38, blue: 0.37)], center: .topLeading, startRadius: 0, endRadius: r * 0.5))
                    .frame(width: r * 0.62, height: r * 0.62)
                    .shadow(color: bagli ? Color.rzPetrol.opacity(0.8) : .clear, radius: bagli ? 4 : 0)
                    .offset(y: -r * 0.85)
            }.frame(width: g.size.width, height: g.size.height)
        }
    }
}
struct Yuzuk: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaYuzuk", provider: RzProvider()) { YuzukKilitView(e: $0) }
            .configurationDisplayName(L("yuzuk")).description(L("yuzuk_ac"))
            .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct HatimView: View {
    let e: RzEntry
    var body: some View {
        let o = e.o.hatimToplam > 0 ? Double(e.o.hatimBiten) / Double(e.o.hatimToplam) : 0
        VStack(spacing: 4) {
            RzUst(baslik: L("hatim"))
            if !e.o.giris { GirisIste() } else if e.o.hatimToplam == 0 {
                Spacer(minLength: 0)
                Text(L("hatim_yok")).font(.system(size: 11)).foregroundColor(.rzKrem.opacity(0.8)).multilineTextAlignment(.center)
                Spacer(minLength: 0)
            } else {
                Spacer(minLength: 0)
                ZStack {
                    Circle().stroke(Color.rzKrem.opacity(0.12), lineWidth: 8)
                    Circle().trim(from: 0, to: max(0.001, o)).stroke(AngularGradient(colors: [.rzPetrol, .rzAltinP], center: .center), style: StrokeStyle(lineWidth: 8, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(e.o.hatimBiten)").font(.system(size: 22, weight: .bold, design: .serif)).foregroundStyle(rzAltinGrad)
                        Text("/ \(e.o.hatimToplam)").font(.system(size: 9)).foregroundColor(.rzKrem.opacity(0.6))
                    }
                }.frame(width: 84, height: 84)
                Text(e.o.hatimAd).font(.system(size: 9.5)).foregroundColor(.rzKrem.opacity(0.75)).lineLimit(1)
                Spacer(minLength: 0)
            }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/hatimler"))
    }
}
struct Hatim: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaHatim", provider: RzProvider()) { HatimView(e: $0) }
            .configurationDisplayName(L("hatim")).description(L("hatim_ac")).supportedFamilies([.systemSmall])
    }
}

// MARK: - Zikirmatik (5 Kas 2026, İbrahim: "widget'ta kampanya, Lâ ilâhe illallah vs yok, basılınca zikir saymıyor")
// iOS 17+: kişi widget ayarlarından aktif kampanyalardan birini seçer (Lâ ilâhe illallah, Yâ Hayyu Yâ Kayyûm, Salavat…).
// Her dokunuş +1: önce cihazda sayılır (anında görünür), birikenler toplu olarak /api/campaigns'e gider (request_id ile idempotent,
// kota geçidi sunucuda). Ağ yoksa birikir, sonraki dokunuşta/yenilemede yollanır. Sayı uydurulmaz: gösterilen = sunucu + bekleyen.
@available(iOSApplicationExtension 17.0, *)
struct KampanyaSecim: AppEntity {
    let id: String; let ad: String; let ar: String
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Kampanya"
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(ad)") }
    static var defaultQuery = KampanyaSorgu()
}
@available(iOSApplicationExtension 17.0, *)
struct KampanyaSorgu: EntityQuery {
    func liste() async -> [KampanyaSecim] {
        guard let j = await Veri.cek("/api/user/widget-ozet?liste=1&dil=" + DIL), let a = j["kampanyalar"] as? [[String: Any]] else { return [] }
        return a.compactMap { k in (k["id"] as? String).map { KampanyaSecim(id: $0, ad: k["baslik"] as? String ?? "", ar: k["arapca"] as? String ?? "") } }
    }
    func entities(for identifiers: [String]) async throws -> [KampanyaSecim] { await liste().filter { identifiers.contains($0.id) } }
    func suggestedEntities() async throws -> [KampanyaSecim] { await liste() }
    func defaultResult() async -> KampanyaSecim? { await liste().first }
}
@available(iOSApplicationExtension 17.0, *)
struct ZikirmatikAyar: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Zikirmatik"
    @Parameter(title: "Kampanya") var kampanya: KampanyaSecim?
}
enum ZikirKuyruk {
    static func anahtar(_ k: String) -> String { "zm_bekleyen_" + k }
    static func bekleyen(_ k: String) -> Int { UserDefaults.standard.integer(forKey: anahtar(k)) }
    static func ekle(_ k: String, _ n: Int) { UserDefaults.standard.set(bekleyen(k) + n, forKey: anahtar(k)) }
    /// Bekleyenleri tek istekte gönderir. Başarılıysa sıfırlar, değilse bekletir (çift sayım yok: aynı request_id tekrar kullanılır).
    static func gonder(_ k: String) async {
        let n = bekleyen(k); guard n > 0, let j = RzJeton.oku(), let u = URL(string: SITE + "/api/campaigns") else { return }
        let ridK = "zm_rid_" + k
        let rid = UserDefaults.standard.string(forKey: ridK) ?? UUID().uuidString.lowercased()
        UserDefaults.standard.set(rid, forKey: ridK)
        var r = URLRequest(url: u, timeoutInterval: 10); r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue("Bearer " + j, forHTTPHeaderField: "Authorization")
        r.setValue("RavzaWidget/2.0 iOS", forHTTPHeaderField: "User-Agent")
        r.httpBody = try? JSONSerialization.data(withJSONObject: ["campaign_id": k, "delta": n, "request_id": rid, "dil": DIL])
        guard let (_, y) = try? await URLSession.shared.data(for: r), let kod = (y as? HTTPURLResponse)?.statusCode else { return }
        if kod == 200 || kod == 207 || kod == 429 {   // 429 = günlük kota: bekleyen silinir (sunucu kabul etmedi, şişirme yok)
            UserDefaults.standard.set(max(0, bekleyen(k) - n), forKey: anahtar(k))
            UserDefaults.standard.removeObject(forKey: ridK)
        }
    }
}
@available(iOSApplicationExtension 17.0, *)
struct ZikirSayIntent: AppIntent {
    static var title: LocalizedStringResource = "Zikir say"
    @Parameter(title: "Kampanya") var kampanya: String
    init() {}
    init(kampanya: String) { self.kampanya = kampanya }
    func perform() async throws -> some IntentResult {
        ZikirKuyruk.ekle(kampanya, 1)
        if ZikirKuyruk.bekleyen(kampanya) >= 10 { await ZikirKuyruk.gonder(kampanya) }   // 10'da bir toplu gönderim
        return .result()
    }
}
struct ZmEntry: TimelineEntry { let date: Date; let id: String; let ad: String; let ar: String; let benim: Int; let toplam: Int; let hedef: Int; let giris: Bool }

// MARK: - Siri / Kısayollar: "Ravza'da zikir ekle" (10 Ara 2026, K486 #10142)
// Kullanıcı sesle ya da Kısayollar'dan kampanya + adet söyler; adet cihaz kuyruğuna eklenir, hemen sunucuya gider
// (aynı ZikirKuyruk: request_id ile çift sayım yok, günlük kota sunucuda). Telefon kilitliyken de çalışır.
@available(iOSApplicationExtension 17.0, *)
struct SesliZikirEkle: AppIntent {
    static var title: LocalizedStringResource = "Zikir ekle"
    static var description = IntentDescription("Seçtiğiniz kampanyaya zikir sayısı ekler.")
    static var openAppWhenRun: Bool = false
    @Parameter(title: "Kampanya") var kampanya: KampanyaSecim?
    @Parameter(title: "Adet", default: 33, inclusiveRange: (1, 1000)) var adet: Int
    static var parameterSummary: some ParameterSummary { Summary("\(\.$kampanya) kampanyasına \(\.$adet) zikir ekle") }
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard RzJeton.oku() != nil else { return .result(dialog: "Önce Ravza uygulamasında giriş yapın.") }
        var k = kampanya
        if k == nil { k = await KampanyaSorgu().defaultResult() }
        guard let sec = k else { return .result(dialog: "Aktif kampanya bulunamadı.") }
        let n = max(1, min(1000, adet))
        ZikirKuyruk.ekle(sec.id, n)
        await ZikirKuyruk.gonder(sec.id)
        WidgetCenter.shared.reloadTimelines(ofKind: "RavzaZikirmatik")
        let kalan = ZikirKuyruk.bekleyen(sec.id)
        return .result(dialog: kalan == 0 ? "\(sec.ad): \(n) zikir eklendi. Allah kabul etsin." : "\(sec.ad): \(n) zikir kaydedildi, internet gelince gönderilecek.")
    }
}
@available(iOSApplicationExtension 17.0, *)
struct RavzaKisayollar: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: SesliZikirEkle(),
                    phrases: ["\(.applicationName) zikir ekle", "\(.applicationName)'da zikir ekle", "Add dhikr in \(.applicationName)", "\(.applicationName) tesbih ekle"],
                    shortTitle: "Zikir ekle", systemImageName: "circle.dotted")
    }
}
@available(iOSApplicationExtension 17.0, *)
struct ZmProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ZmEntry { ZmEntry(date: Date(), id: "", ad: "10 Milyon Lâ ilâhe illallah", ar: "لَا إِلٰهَ إِلَّا اللّٰهُ", benim: 33, toplam: 1_203_306, hedef: 10_000_000, giris: true) }
    func snapshot(for c: ZikirmatikAyar, in context: Context) async -> ZmEntry { context.isPreview ? placeholder(in: context) : await girdi(c) }
    func timeline(for c: ZikirmatikAyar, in context: Context) async -> Timeline<ZmEntry> {
        Timeline(entries: [await girdi(c)], policy: .after(Date().addingTimeInterval(1800)))
    }
    func girdi(_ c: ZikirmatikAyar) async -> ZmEntry {
        let secili = c.kampanya?.id ?? ""
        if !secili.isEmpty { await ZikirKuyruk.gonder(secili) }   // yenilemede bekleyenleri yolla
        let j = await Veri.cek("/api/user/widget-ozet?dil=" + DIL + (secili.isEmpty ? "" : "&kampanya=" + secili))
        let k = (j?["kampanya"] as? [String: Any]) ?? [:]
        let id = k["id"] as? String ?? secili
        return ZmEntry(date: Date(), id: id, ad: k["baslik"] as? String ?? (c.kampanya?.ad ?? ""), ar: k["arapca"] as? String ?? (c.kampanya?.ar ?? ""),
                       benim: (k["benim_bugun"] as? NSNumber)?.intValue ?? 0, toplam: (k["toplam"] as? NSNumber)?.intValue ?? 0,
                       hedef: (k["hedef"] as? NSNumber)?.intValue ?? 0, giris: (j?["giris"] as? Bool) ?? false)
    }
}
@available(iOSApplicationExtension 17.0, *)
struct ZikirmatikView: View {
    let e: ZmEntry
    var body: some View {
        let bek = e.id.isEmpty ? 0 : ZikirKuyruk.bekleyen(e.id)
        VStack(alignment: .leading, spacing: 4) {
            RzUst(baslik: L("zikirmatik"), sag: e.ad)
            if !e.giris { GirisIste() } else {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(e.ar).font(.system(size: 18)).foregroundStyle(rzAltinGrad).lineLimit(1).minimumScaleFactor(0.5)
                        Text(L("bugun_sen")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.65))
                        Text(sayi(e.benim + bek)).font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad)
                            .contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.6)
                        if bek > 0 { Text("+\(bek) " + L("gonderiliyor")).font(.system(size: 9)).foregroundColor(.rzKrem.opacity(0.55)) }
                    }
                    Spacer(minLength: 0)
                    Button(intent: ZikirSayIntent(kampanya: e.id)) {
                        ZStack {
                            Circle().fill(rzAltinGrad)
                            Image(systemName: "hand.tap.fill").font(.system(size: 26, weight: .bold)).foregroundColor(Color(red: 0.1, green: 0.07, blue: 0.02))
                        }.frame(width: 76, height: 76)
                    }.buttonStyle(.plain).disabled(e.id.isEmpty)
                }
                Text(L("ummet") + ": " + sayi(e.toplam) + (e.hedef > 0 ? " / " + sayi(e.hedef) : "")).font(.system(size: 9.5)).foregroundColor(.rzKrem.opacity(0.6)).lineLimit(1)
            }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/kampanya"))
    }
}
@available(iOSApplicationExtension 17.0, *)
struct Zikirmatik: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "RavzaZikirmatik", intent: ZikirmatikAyar.self, provider: ZmProvider()) { ZikirmatikView(e: $0) }
            .configurationDisplayName(L("zikirmatik")).description(L("zikirmatik_ac")).supportedFamilies([.systemMedium])
    }
}

// ═══ 1.0.12 AKILLI YÜZÜK CANLI ETKİNLİĞİ (Live Activity): kilit ekranı + Dynamic Island ═══
// Uygulama her sayımda günceller (RavzaWidgetJeton.aktiviteGuncelle); widget bütçesine takılmaz.
@available(iOSApplicationExtension 16.2, *)
struct YuzukCanli: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RavzaYuzukAttributes.self) { ctx in
            let s = ctx.state
            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(Color.rzKrem.opacity(0.15), lineWidth: 7)
                    Circle().trim(from: 0, to: min(1, max(0.001, Double(s.bugun) / Double(max(1, s.hedef)))))
                        .stroke(rzAltinGrad, style: StrokeStyle(lineWidth: 7, lineCap: .round)).rotationEffect(.degrees(-90))
                    Image(systemName: "circle.circle").font(.system(size: 16, weight: .semibold)).foregroundColor(.rzAltin)
                }.frame(width: 54, height: 54)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("y_bugun")).font(.system(size: 12, weight: .semibold)).foregroundColor(.rzKrem.opacity(0.8))
                    Text(sayi(s.bugun)).font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad)
                        .contentTransition(.numericText())
                    if !s.kampanya.isEmpty { Text(s.kampanya).font(.system(size: 11)).foregroundColor(.rzKrem.opacity(0.75)).lineLimit(1) }
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 4) {
                    Text(ctx.attributes.cihazAd).font(.system(size: 11, weight: .semibold)).foregroundColor(.rzKrem.opacity(0.85)).lineLimit(1)
                    HStack(spacing: 4) {
                        Circle().fill(s.bagli ? Color.green : Color.orange).frame(width: 7, height: 7)
                        if s.pil >= 0 { Text("%\(s.pil)").font(.system(size: 11).monospacedDigit()).foregroundColor(.rzKrem.opacity(0.8)) }
                    }
                }
            }
            .padding(16)
            .activityBackgroundTint(Color.rzZ2)
            .activitySystemActionForegroundColor(.rzAltin)
            .widgetURL(URL(string: SITE + "/cihaz-merkezi"))
        } dynamicIsland: { ctx in
            let s = ctx.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(L("yuzuk"), systemImage: "circle.circle").font(.system(size: 13, weight: .semibold)).foregroundColor(.rzAltin)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(sayi(s.bugun)).font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad)
                        .contentTransition(.numericText())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ProgressView(value: min(1, Double(s.bugun) / Double(max(1, s.hedef)))).tint(.rzAltin)
                    if !s.kampanya.isEmpty { Text(s.kampanya).font(.system(size: 11)).foregroundColor(.rzKrem.opacity(0.8)).lineLimit(1) }
                }
            } compactLeading: {
                Image(systemName: "circle.circle").foregroundColor(.rzAltin)
            } compactTrailing: {
                Text(kisaSayi(s.bugun)).font(.system(size: 14, weight: .bold).monospacedDigit()).foregroundColor(.rzAltin)
                    .contentTransition(.numericText())
            } minimal: {
                Text(kisaSayi(s.bugun)).font(.system(size: 12, weight: .bold).monospacedDigit()).foregroundColor(.rzAltin)
            }
            .widgetURL(URL(string: SITE + "/cihaz-merkezi"))
        }
    }
}

// ═══ 2 Ara (#9236): EZAN CANLI ETKİNLİĞİ — kilit ekranı + Dynamic Island, sayaç sistemde akar ═══
@available(iOSApplicationExtension 16.2, *)
struct EzanCanli: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RavzaEzanAttributes.self) { ctx in
            let s = ctx.state
            HStack(spacing: 14) {
                Image(systemName: "moon.stars.fill").font(.system(size: 26)).foregroundColor(.rzAltin).frame(width: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(s.vakitAd) · \(s.saat)").font(.system(size: 14, weight: .semibold)).foregroundColor(.rzKrem)
                    Text(timerInterval: Date()...max(Date(), s.hedef), countsDown: true)
                        .font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad)
                    if !s.yer.isEmpty { Text(s.yer).font(.system(size: 11)).foregroundColor(.rzKrem.opacity(0.75)).lineLimit(1) }
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .activityBackgroundTint(Color.rzZ2)
            .activitySystemActionForegroundColor(.rzAltin)
            .widgetURL(URL(string: SITE + "/ezan-vakti"))
        } dynamicIsland: { ctx in
            let s = ctx.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(s.vakitAd, systemImage: "moon.stars.fill").font(.system(size: 13, weight: .semibold)).foregroundColor(.rzAltin)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(s.saat).font(.system(size: 16, weight: .bold).monospacedDigit()).foregroundColor(.rzKrem)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(timerInterval: Date()...max(Date(), s.hedef), countsDown: true)
                        .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad)
                        .frame(maxWidth: .infinity)
                }
            } compactLeading: {
                Image(systemName: "moon.stars.fill").foregroundColor(.rzAltin)
            } compactTrailing: {
                Text(timerInterval: Date()...max(Date(), s.hedef), countsDown: true)
                    .font(.system(size: 13, weight: .bold).monospacedDigit()).foregroundColor(.rzAltin).frame(maxWidth: 56)
            } minimal: {
                Image(systemName: "moon.stars.fill").foregroundColor(.rzAltin)
            }
            .widgetURL(URL(string: SITE + "/ezan-vakti"))
        }
    }
}

// MARK: - 19 · Vakit Şeridi (tek satırda sıradaki vakit + kalan + sonraki)
struct SeritView: View {
    @Environment(\.widgetFamily) var aile
    let e: RzEntry
    var body: some View {
        let (i, hedef, _) = e.v.siradaki(e.date)
        let sonrakiI: Int = { if i == 5 { return 0 }; if i == 0 { return 2 }; return i + 1 }()
        Group {
            switch aile {
            case .accessoryRectangular:
                if e.v.bos {
                    Text("—").font(.system(size: 14, weight: .semibold))
                } else {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(L(VAKIT_AD[i])) \(saatYaz(hedef))").font(.system(size: 15, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                        (Text(hedef, style: .timer) + Text(" " + L("kaldi"))).font(.system(size: 13).monospacedDigit()).lineLimit(1)
                    }
                }
            default:
                Group {
                    if e.v.bos {
                        Text("—").font(.system(size: 22, weight: .bold, design: .serif)).foregroundColor(.rzAltin)
                    } else {
                        HStack(alignment: .center, spacing: 8) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(L(VAKIT_AD[i])).font(.system(size: 17, weight: .bold, design: .serif)).foregroundColor(.rzAltin).lineLimit(1).minimumScaleFactor(0.7)
                                Text(saatYaz(hedef)).font(.system(size: 13, weight: .semibold).monospacedDigit()).foregroundColor(.rzKrem.opacity(0.8))
                            }
                            Spacer(minLength: 4)
                            (Text(hedef, style: .timer) + Text(" " + L("kaldi")).font(.system(size: 11, weight: .medium)).foregroundColor(.rzKrem.opacity(0.7)))
                                .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundColor(.rzAltinP).lineLimit(1).minimumScaleFactor(0.6)
                                .frame(maxWidth: 150, alignment: .trailing)
                            Spacer(minLength: 4)
                            VStack(alignment: .trailing, spacing: 1) {
                                Text(L("sonra")).font(.system(size: 9.5)).foregroundColor(.rzKrem.opacity(0.6))
                                Text(L(VAKIT_AD[sonrakiI])).font(.system(size: 13, weight: .semibold, design: .serif)).foregroundColor(.rzAltinP).lineLimit(1).minimumScaleFactor(0.7)
                                Text(saatYaz(e.v.saat[sonrakiI])).font(.system(size: 11).monospacedDigit()).foregroundColor(.rzKrem.opacity(0.7))
                            }
                        }
                    }
                }
                .rzZemin()
            }
        }
        .widgetURL(URL(string: SITE + "/ezan-vakti"))
    }
}
struct Serit: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaSerit", provider: RzProvider()) { SeritView(e: $0) }
            .configurationDisplayName(L("serit")).description(L("serit_ac"))
            .supportedFamilies([.systemMedium, .accessoryRectangular])
    }
}

// MARK: - 20 · Adım sayarı (Ravza adım sayarı, hedefe göre halka)
struct AdimView: View {
    let e: RzEntry
    var body: some View {
        let oran = e.o.adimHedef > 0 ? min(1, Double(e.o.adim) / Double(e.o.adimHedef)) : 0
        VStack(alignment: .leading, spacing: 4) {
            RzUst(baslik: L("adim"))
            if !e.o.giris {
                GirisIste()
            } else {
                Spacer(minLength: 0)
                HStack {
                    Spacer()
                    ZStack {
                        Circle().stroke(Color.rzKrem.opacity(0.12), lineWidth: 7)
                        Circle().trim(from: 0, to: max(0.001, oran))
                            .stroke(rzAltinGrad, style: StrokeStyle(lineWidth: 7, lineCap: .round)).rotationEffect(.degrees(-90))
                        Text(yuzde(oran)).font(.system(size: 12, weight: .bold, design: .rounded).monospacedDigit()).foregroundColor(.rzKrem).lineLimit(1).minimumScaleFactor(0.6).padding(4)
                    }.frame(width: 68, height: 68)
                    Spacer()
                }
                Text(sayi(e.o.adim)).font(.system(size: 24, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad).lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: .infinity)
                Text(e.o.adim == 0 ? L("adim_bos") : sayi(e.o.adimHedef)).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.65)).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/adim-sayar"))
    }
}
struct Adim: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaAdim", provider: RzProvider()) { AdimView(e: $0) }
            .configurationDisplayName(L("adim")).description(L("adim_ac")).supportedFamilies([.systemSmall])
    }
}

// MARK: - 21 · Kâbe Canlı (Mekke saati; dakikada bir tazelenen kendi sağlayıcısı)
struct KabeProvider: TimelineProvider {
    func placeholder(in context: Context) -> RzEntry { RzEntry(date: Date(), v: Vakitler(), o: Ozet()) }
    func getSnapshot(in context: Context, completion: @escaping (RzEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<RzEntry>) -> Void) {
        let bas = Date(timeIntervalSince1970: (Date().timeIntervalSince1970 / 60).rounded(.down) * 60)
        var girdiler: [RzEntry] = []
        for dk in 0..<60 { girdiler.append(RzEntry(date: bas.addingTimeInterval(Double(dk) * 60), v: Vakitler(), o: Ozet())) }
        completion(Timeline(entries: girdiler, policy: .atEnd))
    }
}
struct KabeCanliView: View {
    @Environment(\.widgetFamily) var aile
    let e: RzEntry
    /// Mekke saati (ViewBuilder içinde atama yapılamaz: biçimlendirici ayrı özellikte)
    var mekke: String { let f = DateFormatter(); f.dateFormat = "HH:mm"; f.timeZone = TimeZone(identifier: "Asia/Riyadh"); return f.string(from: e.date) }
    var rozet: some View {
        HStack(spacing: 3) {
            Circle().fill(Color.white).frame(width: 5, height: 5)
            Text("LIVE").font(.system(size: 8, weight: .heavy)).foregroundColor(.white)
        }
        .padding(.horizontal, 6).padding(.vertical, 2)
        .background(Capsule().fill(Color.red.opacity(0.85)))
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // 16 Ara: küçük boyda rozet başlığı kesiyordu ("Kâbe Ca...") → rozet alt satırda
            if aile == .systemSmall {
                RzUst(baslik: L("kabe_canli"))
                rozet
            } else {
                HStack(spacing: 6) { RzUst(baslik: L("kabe_canli")); rozet }
            }
            Spacer(minLength: 0)
            Text(mekke).font(.system(size: 38, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(rzAltinGrad).lineLimit(1).minimumScaleFactor(0.6)
            Text(L("mekke_saati") + " · " + L("izle")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.7)).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/kabe-canli"))
    }
}
struct KabeCanli: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaKabeCanli", provider: KabeProvider()) { KabeCanliView(e: $0) }
            .configurationDisplayName(L("kabe_canli")).description(L("kabe_canli_ac"))
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 22 · Ezan (sıradaki ezan, dokununca ezan sayfası)
struct EzanView: View {
    let e: RzEntry
    var body: some View {
        let (i, hedef, _) = e.v.siradaki(e.date)
        let barlar: [CGFloat] = [6, 11, 15, 8, 18, 12, 20, 9, 16, 7, 17, 10, 19, 13, 8, 16, 11, 14, 7, 12]
        VStack(alignment: .leading, spacing: 5) {
            RzUst(baslik: L("ezan"), sag: e.v.yerAd)
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(rzAltinGrad)
                    Image(systemName: "play.fill").font(.system(size: 15, weight: .bold)).foregroundColor(Color(red: 0.1, green: 0.07, blue: 0.02))
                }.frame(width: 42, height: 42)
                Text(e.v.bos ? "—" : "\(L(VAKIT_AD[i])) · \(saatYaz(hedef))").font(.system(size: 16, weight: .bold, design: .serif)).foregroundStyle(rzAltinGrad).lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 4)
            }
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<barlar.count, id: \.self) { k in
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(LinearGradient(colors: [.rzPetrol, .rzAltinP], startPoint: .bottom, endPoint: .top))
                        .frame(height: barlar[k])
                }
            }.frame(maxWidth: .infinity, maxHeight: 20, alignment: .bottom)
            Text(L("dinle")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.65))
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/ezan-vakti"))
    }
}
struct Ezan: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaEzan", provider: RzProvider()) { EzanView(e: $0) }
            .configurationDisplayName(L("ezan")).description(L("ezan_ac")).supportedFamilies([.systemMedium])
    }
}

// MARK: - 23 · Sabah · Akşam Ezkârı (okundu mu)
struct EzkarView: View {
    let e: RzEntry
    var body: some View {
        let aksamMi = !e.v.bos && e.date >= e.v.saat[3]
        VStack(alignment: .leading, spacing: 5) {
            RzUst(baslik: L("ezkar_tam"), sag: aksamMi ? L("aksam_ez") : L("sabah_ez"))
            if !e.o.giris {
                GirisIste()
            } else {
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    kart(L("sabah_ez"), e.o.sabah, aktif: !e.v.bos && e.date < e.v.saat[3])
                    kart(L("aksam_ez"), e.o.aksam, aktif: aksamMi)
                }
                Spacer(minLength: 0)
            }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/sabah-aksam-ezkari"))
    }
    func kart(_ ad: String, _ tamam: Bool, aktif: Bool) -> some View {
        VStack(spacing: 4) {
            Text(ad).font(.system(size: 12, weight: .semibold, design: .serif)).foregroundColor(.rzAltin).lineLimit(1).minimumScaleFactor(0.7)
            Text(tamam ? L("okundu") : L("sirada")).font(.system(size: 13, weight: .bold)).foregroundColor(tamam ? .rzAltinP : .rzKrem).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.rzKrem.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(aktif ? Color.rzAltin.opacity(0.8) : Color.clear, lineWidth: 1))
    }
}
struct Ezkar: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaEzkar", provider: RzProvider()) { EzkarView(e: $0) }
            .configurationDisplayName(L("ezkar_tam")).description(L("ezkar_ac")).supportedFamilies([.systemMedium])
    }
}

// MARK: - 24 · Kıble bulucu (ana ekran, Android 10 · KIBLE BULUCU karşılığı)
private struct KibleIgne: Shape {
    func path(in rect: CGRect) -> Path {
        let midX = rect.midX, midY = rect.midY
        var p = Path()
        p.move(to: CGPoint(x: midX, y: rect.minY))
        p.addLine(to: CGPoint(x: midX + 6, y: midY))
        p.addLine(to: CGPoint(x: midX, y: midY - 4))
        p.addLine(to: CGPoint(x: midX - 6, y: midY))
        p.closeSubpath()
        return p
    }
}
struct KibleBulucuView: View {
    @Environment(\.widgetFamily) var aile
    let e: RzEntry
    var body: some View {
        let kucuk = aile == .systemSmall
        let s: CGFloat = kucuk ? 104 : 112
        VStack(alignment: .leading, spacing: 4) {
            RzUst(baslik: L("kible_bulucu"), sag: kucuk ? "" : e.v.yerAd)
            if let la = e.v.lat, let lo = e.v.lon {
                let (aci, km) = kibleAciMesafe(la, lo)
                if kucuk {
                    VStack(spacing: 4) {
                        Spacer(minLength: 0)
                        dial(s, aci)
                        Spacer(minLength: 0)
                        Text(L("kabe_yon") + " " + String(format: "%.1f°", aci) + " · " + sayi(Int(km.rounded())) + " km")
                            .font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.85)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    HStack(spacing: 16) {
                        dial(s, aci)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L("kabe_yon")).font(.system(size: 12, weight: .semibold, design: .serif)).foregroundColor(.rzAltin)
                            Text(String(format: "%.1f°", aci)).font(.system(size: 30, weight: .bold, design: .serif)).foregroundStyle(rzAltinGrad).monospacedDigit()
                            Text(L("kuzeye_gore")).font(.system(size: 10)).foregroundColor(.rzKrem.opacity(0.7))
                            Text(sayi(Int(km.rounded())) + " km").font(.system(size: 14, weight: .semibold)).foregroundColor(.rzKrem)
                        }
                        Spacer(minLength: 0)
                    }
                }
            } else {
                Spacer(minLength: 0)
                Text(L("konum_ac")).font(.system(size: 12)).foregroundColor(.rzKrem)
                    .multilineTextAlignment(.center).lineLimit(3)
                    .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            }
        }
        .rzZemin()
        .widgetURL(URL(string: SITE + "/kible"))
    }
    func dial(_ s: CGFloat, _ aci: Double) -> some View {
        ZStack {
            Circle().fill(Color.black.opacity(0.35))
            Circle().stroke(Color.rzAltin.opacity(0.45), lineWidth: 1.2)
            ForEach(0..<36, id: \.self) { k in
                Capsule()
                    .fill(Color.rzKrem.opacity(k % 9 == 0 ? 0.55 : 0.25))
                    .frame(width: k % 9 == 0 ? 1.5 : 0.9, height: k % 9 == 0 ? 8 : 5)
                    .offset(y: -s/2 + (k % 9 == 0 ? 6 : 4.5))
                    .rotationEffect(.degrees(Double(k) * 10))
            }
            Text(L("kuzey_harf")).font(.system(size: 9.5, weight: .bold)).foregroundColor(.rzKrem)
                .offset(y: -s/2 + 17)
            ZStack {
                Capsule().fill(Color.rzKrem.opacity(0.25)).frame(width: 6, height: s/2 - 14).offset(y: s/4 - 4)
                KibleIgne()
                    .fill(LinearGradient(colors: [Color(red: 1, green: 0.945, blue: 0.77), .rzAltin], startPoint: .top, endPoint: .center))
                    .frame(width: 12, height: s - 24)
                    .shadow(color: .rzAltin.opacity(0.5), radius: 4)
            }
            .rotationEffect(.degrees(aci))
            ZStack {
                RoundedRectangle(cornerRadius: 1.5).fill(Color(red: 0.043, green: 0.082, blue: 0.067))
                Rectangle().fill(Color.rzAltin).frame(height: 1.3).offset(y: -2)
                RoundedRectangle(cornerRadius: 1.5).stroke(Color.rzAltin, lineWidth: 1)
            }
            .frame(width: 11, height: 11)
            .rotationEffect(.degrees(-aci))
            .offset(y: -s/2 + 16)
            .rotationEffect(.degrees(aci))
            Circle().fill(Color.rzAltin).frame(width: 7.6, height: 7.6)
        }
        .frame(width: s, height: s)
    }
}
struct KibleBulucu: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RavzaKibleBulucu", provider: RzProvider()) { KibleBulucuView(e: $0) }
            .configurationDisplayName(L("kible_bulucu")).description(L("kible_bulucu_ac"))
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct RavzaWidgetPaketi: WidgetBundle {
    var body: some Widget {
        VakitPanel()
        VakitPano()
        BuyukSayac()
        VakitHalka()
        NamazTakip()
        Hedefler()
        Ayet()
        Esma()
        Hicri()
        DiniGunWidget()
        TumVakitler()
        KibleKisayol()
        KibleBulucu()
        Cuma()
        Kampanya()
        if #available(iOSApplicationExtension 17.0, *) { Zikirmatik() }
        Serit()
        Adim()
        KabeCanli()
        Ezan()
        Ezkar()
        Oruc()
        Hatim()
        Yuzuk()
        if #available(iOSApplicationExtension 16.2, *) { YuzukCanli() }
        if #available(iOSApplicationExtension 16.2, *) { EzanCanli() }
    }
}
