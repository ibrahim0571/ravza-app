import Foundation
import Combine
@preconcurrency import CoreBluetooth

/// iPhone'u "Zikr Ring Sanal" adlı BLE çevre birimine çeviren yönetici.
///
/// Android'deki `SanalYuzukServisi.java` dosyasının CoreBluetooth
/// karşılığıdır. Servis `0000d000`, notify `d002`, write `d004`
/// karakteristiklerini kullanır. CCCD (`00002902`) notify/indicate
/// özelliği için CoreBluetooth tarafından otomatik yönetilir.
@MainActor
final class SanalYuzuk: NSObject, ObservableObject {

    // MARK: - Protokol sabitleri

    private let uuidServis = CBUUID(string: "0000d000-0000-1000-8000-00805f9b34fb")
    private let uuidD002 = CBUUID(string: "0000d002-0000-1000-8000-00805f9b34fb")
    private let uuidD004 = CBUUID(string: "0000d004-0000-1000-8000-00805f9b34fb")

    /// Günlük listesinde tutulacak en fazla satır.
    private static let gunlukSiniri = 30
    /// `kop()` sonrası yeniden yayına geçmeden önce beklenecek süre (10 sn).
    private static let yenidenYayinGecikmesi: UInt64 = 10_000_000_000

    // MARK: - Arayüze yayınlanan durum

    @Published private(set) var sayac = 0
    @Published private(set) var bugun = 0
    @Published private(set) var gorev = 0
    @Published private(set) var pil = 4
    @Published private(set) var sonKomut = ""
    @Published private(set) var reklamAktif = false
    @Published private(set) var bagliMerkezSayisi = 0
    @Published private(set) var servisHazir = false
    @Published private(set) var bluetoothDurumu = "bilinmiyor"
    @Published private(set) var gunluk: [String] = []

    // MARK: - İç durum

    private var durum = Durum()
    private var peripheral: CBPeripheralManager?
    private var d002: CBMutableCharacteristic?
    private var d004: CBMutableCharacteristic?
    private var servis: CBMutableService?
    private var sonBildirim = Data()
    private var kuyruk: [Data] = []
    /// Bildirim aboneliği açık merkezler (notify hedefi).
    private var aboneMerkezler = Set<UUID>()
    /// Bağlı/yazan merkezler (durum satırı için).
    private var bagliMerkezler = Set<UUID>()
    private var yenidenYayinGorevi: Task<Void, Never>?

    /// UserDefaults anahtarları.
    private enum Anahtar {
        static let sayac = "sanalYuzuk.sayac"
        static let bugun = "sanalYuzuk.bugun"
        static let gorev = "sanalYuzuk.gorev"
        static let pil = "sanalYuzuk.pil"
        static let ad = "sanalYuzuk.ad"
        static let sonTick = "sanalYuzuk.sonTick"
    }

    // MARK: - Yaşam döngüsü

    /// Varsayılan cihaz adıyla yöneticiyi kurar.
    ///
    /// Not: `NSObject.init()` üzerine yazmak yerine parametreli yeni bir
    /// başlatıcı tanımlanır; bu, Swift 6 aktör yalıtımı kurallarında
    /// `@MainActor` sınıflar için daha güvenlidir.
    init(cihazAdi: String = "Zikr Ring Sanal") {
        super.init()
        durum.ad = cihazAdi
        yukle()
        durumYansit()
        logEkle("uygulama_basladi")

        let secenekler: [String: Any] = [
            CBPeripheralManagerOptionShowPowerAlertKey: true
        ]
        peripheral = CBPeripheralManager(delegate: self, queue: nil, options: secenekler)
    }

    // MARK: - Kullanıcı komutları

    /// `n` kez dokunuş simüle eder; her dokunuşta `Q07` notify edilir.
    ///
    /// Android'deki `dokun(int n, int ms)` ile aynı davranış: sayaç,
    /// bugün ve görev sayacı artar, iki dokunuş arasında `araMs` beklenir.
    func dokun(n: Int = 1, araMs: Int = 300) {
        let adet = max(1, n)
        let ara = max(0, araMs)
        Task { @MainActor in
            for i in 0..<adet {
                let tick = Protokol.zaman()
                let cevap = Protokol.dokun(&self.durum, tick: tick)
                self.sonKomut = "P07"
                self.durumYansit()
                self.kaydet()
                self.yayinla(cevap)
                if ara > 0, i < adet - 1 {
                    try? await Task.sleep(nanoseconds: UInt64(ara) * 1_000_000)
                }
            }
            self.logEkle("dokun: \(adet) kez")
        }
    }

    /// Bağlantıyı koparır: reklamı durdurur, servisi kaldırır ve 10 sn
    /// sonra servisi yeniden ekleyip yayına başlar.
    ///
    /// iOS'ta merkezi zorla düşürme API'si yoktur; servisi kaldırmak
    /// gerçek yüzüğün kapanmasını taklit etmek için yeterlidir.
    func kop() {
        guard let p = peripheral else { return }
        yenidenYayinGorevi?.cancel()
        logEkle("kop")
        reklamAktif = false
        p.stopAdvertising()
        p.removeAllServices()
        servisHazir = false
        aboneMerkezler.removeAll()
        bagliMerkezler.removeAll()
        bagliMerkezSayisi = 0
        kuyruk.removeAll()

        yenidenYayinGorevi = Task { @MainActor in
            try? await Task.sleep(nanoseconds: Self.yenidenYayinGecikmesi)
            guard !Task.isCancelled else { return }
            self.hazirla()
            self.logEkle("yeniden_yayin")
        }
    }

    /// Sayaçları sıfırlar.
    func sifirla() {
        durum.sayac = 0
        durum.bugun = 0
        durum.gorev = 0
        durumYansit()
        kaydet()
        logEkle("sifirla")
    }

    /// Pil kademesini 0-4 aralığına ayarlar.
    func pilAyarla(_ deger: Int) {
        durum.pil = Protokol.pilKademe(deger)
        durumYansit()
        kaydet()
        logEkle("pil: \(durum.pil)")
    }

    /// Yayınlanan cihaz adını değiştirir ve reklamı yeniler.
    func adAyarla(_ yeni: String) {
        let temiz = yeni.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !temiz.isEmpty else { return }
        durum.ad = temiz
        kaydet()
        if reklamAktif {
            peripheral?.stopAdvertising()
            reklamAktif = false
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 300_000_000)
                self.reklamBaslat()
            }
        }
        logEkle("ad: \(temiz)")
    }

    // MARK: - BLE kurulumu

    private func hazirla() {
        guard let p = peripheral else { return }
        guard p.state == .poweredOn else {
            logEkle("bluetooth_hazir_degil")
            return
        }
        if servisHazir {
            if !reklamAktif { reklamBaslat() }
            return
        }
        let yeniServis = servisOlustur()
        p.removeAllServices()
        p.add(yeniServis)
    }

    @discardableResult
    private func servisOlustur() -> CBMutableService {
        // d002: okunabilir + NOTIFY. CCCD CoreBluetooth tarafından eklenir.
        let bildirim = CBMutableCharacteristic(
            type: uuidD002,
            properties: [.read, .notify],
            value: nil,
            permissions: [.readable]
        )
        // d004: yazma (response'lu ve response'suz).
        let komut = CBMutableCharacteristic(
            type: uuidD004,
            properties: [.write, .writeWithoutResponse],
            value: nil,
            permissions: [.writeable]
        )
        let yeniServis = CBMutableService(type: uuidServis, primary: true)
        let karakteristikler: [CBCharacteristic] = [bildirim, komut]
        yeniServis.characteristics = karakteristikler
        d002 = bildirim
        d004 = komut
        servis = yeniServis
        return yeniServis
    }

    private func reklamBaslat() {
        guard let p = peripheral, p.state == .poweredOn, !reklamAktif else { return }
        guard let servis = servis else { return }
        let veri: [String: Any] = [
            CBAdvertisementDataLocalNameKey: durum.ad,
            CBAdvertisementDataServiceUUIDsKey: [servis.uuid]
        ]
        p.startAdvertising(veri)
    }

    // MARK: - Bildirim

    private func yayinla(_ cevap: String) {
        guard !cevap.isEmpty else { return }
        guard let d002 = d002, let p = peripheral else { return }
        // Android'de bağlı cihaz yoksa notify edilmez; aynı davranış.
        guard !aboneMerkezler.isEmpty else { return }

        let veri = Data(cevap.utf8)
        sonBildirim = veri
        if p.updateValue(veri, for: d002, onSubscribedCentrals: nil) {
            logEkle("bildirim: \(cevap)")
        } else {
            // Gönderim kuyruğu dolu: peripheralManagerIsReady ile boşaltılır.
            kuyruk.append(veri)
            logEkle("kuyruk: \(cevap)")
        }
    }

    private func kuyrukBosalt() {
        guard let d002 = d002, let p = peripheral else { return }
        while let veri = kuyruk.first {
            if p.updateValue(veri, for: d002, onSubscribedCentrals: nil) {
                kuyruk.removeFirst()
                logEkle("kuyruk_bosaltildi")
            } else {
                break
            }
        }
    }

    // MARK: - Gelen komut

    private func komutIsle(_ komut: String) {
        let temiz = komut.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !temiz.isEmpty else { return }
        sonKomut = temiz
        let cevap = Protokol.cevap(temiz, &durum)
        durumYansit()
        kaydet()
        logEkle("yazma: \(temiz) -> \(cevap)")
        yayinla(cevap)
    }

    // MARK: - Kalıcılık

    private func yukle() {
        let u = UserDefaults.standard
        durum.sayac = u.integer(forKey: Anahtar.sayac)
        durum.bugun = u.integer(forKey: Anahtar.bugun)
        durum.gorev = u.integer(forKey: Anahtar.gorev)
        if u.object(forKey: Anahtar.pil) != nil {
            durum.pil = Protokol.pilKademe(u.integer(forKey: Anahtar.pil))
        }
        if let ad = u.string(forKey: Anahtar.ad), !ad.isEmpty {
            durum.ad = ad
        }
        if let tick = u.string(forKey: Anahtar.sonTick), !tick.isEmpty {
            durum.sonTick = tick
        }
    }

    private func kaydet() {
        let u = UserDefaults.standard
        u.set(durum.sayac, forKey: Anahtar.sayac)
        u.set(durum.bugun, forKey: Anahtar.bugun)
        u.set(durum.gorev, forKey: Anahtar.gorev)
        u.set(durum.pil, forKey: Anahtar.pil)
        u.set(durum.ad, forKey: Anahtar.ad)
        u.set(durum.sonTick, forKey: Anahtar.sonTick)
    }

    private func durumYansit() {
        sayac = durum.sayac
        bugun = durum.bugun
        gorev = durum.gorev
        pil = durum.pil
    }

    // MARK: - Günlük

    private func logEkle(_ satir: String) {
        let bicim = DateFormatter()
        bicim.dateFormat = "HH:mm:ss"
        let damga = bicim.string(from: Date())
        gunluk.append("\(damga) \(satir)")
        if gunluk.count > Self.gunlukSiniri {
            gunluk.removeFirst(gunluk.count - Self.gunlukSiniri)
        }
    }

    private static func durumMetni(_ durum: CBManagerState) -> String {
        switch durum {
        case .poweredOn: return "açık"
        case .poweredOff: return "kapalı"
        case .unauthorized: return "izinsiz"
        case .unsupported: return "desteklenmiyor"
        case .resetting: return "sıfırlanıyor"
        case .unknown: return "bilinmiyor"
        @unknown default: return "bilinmiyor"
        }
    }
}

// MARK: - CBPeripheralManagerDelegate

extension SanalYuzuk: CBPeripheralManagerDelegate {

    /// Delegate metotları `nonisolated`; geri çağrılar ana kuyrukta
    /// geldiği için `MainActor.assumeIsolated` ile ana aktöre geçilir.
    nonisolated func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        let yeniDurum = peripheral.state
        MainActor.assumeIsolated {
            if self.peripheral == nil {
                self.peripheral = peripheral
            }
            self.bluetoothDurumu = Self.durumMetni(yeniDurum)
            switch yeniDurum {
            case .poweredOn:
                self.logEkle("bluetooth_hazir")
                self.hazirla()
            case .poweredOff:
                self.reklamAktif = false
                self.servisHazir = false
                self.bagliMerkezSayisi = 0
                self.aboneMerkezler.removeAll()
                self.bagliMerkezler.removeAll()
                self.logEkle("bluetooth_kapali")
            case .unauthorized:
                self.logEkle("bluetooth_izinsiz")
            case .unsupported:
                self.logEkle("bluetooth_desteklenmiyor")
            case .resetting:
                self.logEkle("bluetooth_sifirlaniyor")
            case .unknown:
                self.logEkle("bluetooth_bilinmiyor")
            @unknown default:
                self.logEkle("bluetooth_bilinmiyor")
            }
        }
    }

    nonisolated func peripheralManager(_ peripheral: CBPeripheralManager,
                                       didAdd service: CBService,
                                       error: Error?) {
        MainActor.assumeIsolated {
            if let hata = error {
                self.logEkle("servis_hata: \(hata.localizedDescription)")
                return
            }
            self.servisHazir = true
            self.logEkle("servis_eklendi")
            self.reklamBaslat()
        }
    }

    nonisolated func peripheralManagerDidStartAdvertising(_ peripheral: CBPeripheralManager,
                                                          error: Error?) {
        MainActor.assumeIsolated {
            if let hata = error {
                self.reklamAktif = false
                self.logEkle("reklam_hata: \(hata.localizedDescription)")
            } else {
                self.reklamAktif = true
                self.logEkle("reklam_basladi")
            }
        }
    }

    nonisolated func peripheralManager(_ peripheral: CBPeripheralManager,
                                       central: CBCentral,
                                       didSubscribeTo characteristic: CBCharacteristic) {
        MainActor.assumeIsolated {
            self.aboneMerkezler.insert(central.identifier)
            self.bagliMerkezler.insert(central.identifier)
            self.bagliMerkezSayisi = self.bagliMerkezler.count
            self.logEkle("bildirim_acik")
        }
    }

    nonisolated func peripheralManager(_ peripheral: CBPeripheralManager,
                                       central: CBCentral,
                                       didUnsubscribeFrom characteristic: CBCharacteristic) {
        MainActor.assumeIsolated {
            self.aboneMerkezler.remove(central.identifier)
            self.bagliMerkezler.remove(central.identifier)
            self.bagliMerkezSayisi = self.bagliMerkezler.count
            if self.aboneMerkezler.isEmpty {
                self.kuyruk.removeAll()
            }
            self.logEkle("bildirim_kapali")
        }
    }

    nonisolated func peripheralManager(_ peripheral: CBPeripheralManager,
                                       didReceiveWrite requests: [CBATTRequest]) {
        MainActor.assumeIsolated {
            for istek in requests {
                if istek.characteristic.uuid == self.uuidD004, let veri = istek.value {
                    self.bagliMerkezler.insert(istek.central.identifier)
                    self.bagliMerkezSayisi = self.bagliMerkezler.count
                    let komut = String(decoding: veri, as: UTF8.self)
                    self.komutIsle(komut)
                }
                peripheral.respond(to: istek, withResult: .success)
            }
        }
    }

    nonisolated func peripheralManager(_ peripheral: CBPeripheralManager,
                                       didReceiveRead request: CBATTRequest) {
        MainActor.assumeIsolated {
            if request.characteristic.uuid == self.uuidD002 {
                let veri = self.sonBildirim
                if request.offset > veri.count {
                    peripheral.respond(to: request, withResult: .invalidOffset)
                } else {
                    request.value = veri.subdata(in: request.offset..<veri.count)
                    peripheral.respond(to: request, withResult: .success)
                }
            } else {
                request.value = Data()
                peripheral.respond(to: request, withResult: .success)
            }
        }
    }

    nonisolated func peripheralManagerIsReady(toUpdateSubscribers peripheral: CBPeripheralManager) {
        MainActor.assumeIsolated {
            self.kuyrukBosalt()
        }
    }
}
