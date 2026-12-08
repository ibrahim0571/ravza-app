# Sanal Yüzük · iOS

iPhone'u **"Zikr Ring Sanal"** adlı BLE çevre birimine çeviren deneme
uygulaması. Android'deki `SanalYuzukServisi.java` + `Protokol.java`
davranışının CoreBluetooth karşılığıdır. Yalnız Apple çatıları kullanılır;
CocoaPods/SPM bağımlılığı, ağ isteği, reklam ve izleme yoktur.

## Gereksinimler

- macOS + Xcode 16 veya daha yeni (Swift 6)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`
- iOS 17+ **gerçek cihaz** (Simulator BLE çevre birimini desteklemez)

## Derleme

```bash
cd ios
xcodegen generate
open SanalYuzuk.xcodeproj
```

Xcode'da **SanalYuzuk** hedefi → *Signing & Capabilities* → takımınızı seçin
(`project.yml` içinde `DEVELOPMENT_TEAM` bilerek boş bırakılmıştır).

Komut satırından derleme:

```bash
cd ios
xcodegen generate

# İmzasız derleme denetimi (Simulator; BLE çalışmaz):
xcodebuild -project SanalYuzuk.xcodeproj \
  -scheme SanalYuzuk \
  -destination 'generic/platform=iOS Simulator' \
  build

# Gerçek cihaz (önce Xcode'da takım seçin):
xcodebuild -project SanalYuzuk.xcodeproj \
  -scheme SanalYuzuk \
  -destination 'generic/platform=iOS' \
  build
```

## Testler

`ProtokolTests.swift` 10 test içerir (P01/P02/P07/P12/P13/P37,
bilinmeyen komut, sayaç artışı, 33'te sıfırlanma, zaman biçimi).

```bash
cd ios
xcodegen generate
xcodebuild test -project SanalYuzuk.xcodeproj \
  -scheme SanalYuzuk \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

Simulator'da yalnızca `ProtokolTests` mantık testleri çalışır; BLE
reklamı için gerçek iPhone gerekir.

## Kullanım

1. Uygulamayı açın; Bluetooth iznini verin.
2. Durum satırında **Reklam: açık** yazınca Ravza uygulamasından
   *Cihaz Merkezi → Connect device → "Zikr Ring Sanal"* seçin.
3. **Dokun** tek dokunuş, **33 dokun** 33 dokunuş gönderir.
4. **Kop** reklamı durdurur, servisi kaldırır ve 10 sn sonra yeniden yayına
   başlar. **Sıfırla** sayaçları temizler.

Sayaçlar `UserDefaults` içinde kalıcıdır; uygulama kapanıp açılsa da korunur.

## TestFlight notu

TestFlight ile denemek için App Store Connect'te uygulama kaydı
(`com.ibrahimaktas.sanalyuzuk`), geçerli takım imzası ve provisioning
gerekir. Xcode → *Product → Archive* → *Distribute App → App Store Connect →
TestFlight*. TestFlight derlemeleri 90 gün geçerlidir. Arka planda BLE
yayını için `UIBackgroundModes = bluetooth-peripheral` Info.plist içinde
hazırdır; yine de ilk denemede uygulamayı ön planda tutun.

## Android ile farklar

| Konu | Android | iOS |
| --- | --- | --- |
| Çevre birimi | `BluetoothGattServer` + ön plan servisi | `CBPeripheralManager` + `bluetooth-peripheral` arka plan modu |
| CCCD | `00002902` descriptor elle eklenir | Notify/indicate için CoreBluetooth otomatik yönetir |
| Kop | `cancelConnection` + GATT sunucusunu kapat/aç | Merkezi zorla düşürme yok; `removeAllServices()` + 10 sn sonra yeniden ekleme |
| Cihaz adı | `BluetoothAdapter.setName` | `CBAdvertisementDataLocalNameKey` (sistem adı öncelikli olabilir) |
| Bağlı merkez | GATT bağlantı olayı | Doğrudan bağlantı olayı yok; abone/yazan merkezlerden türetilir |
| Kalıcılık | Süreç belleği | `UserDefaults` |
| Günlük | Logcat (`SANAL_YUZUK`) | Ekrandaki son 30 satır |
| Simulator | Yok | BLE çevre birimi desteklenmez |

## Protokol özeti

| Gelen | Cevap |
| --- | --- |
| `P01` | `Q01,1` |
| `P02` | `Q02,0,<pil 0-4>,V1.0.0,20260101,3900,Sanal` |
| `P12` | `Q12,0,<sayac>,<gorev>,<bugun>,0` |
| `P13` | `Q13,0` |
| `P07,<ts>,<tick>` | `Q07,<sayac>,<tick>,1,<gorev>,0,0,<bugun>,0` |
| `P37` | `Q37,0,0,<pil 0-4>,0,0,V1.0.0,Sanal` |
| Diğer `Pxx` | `Qxx,0` |

Servis `0000d000-0000-1000-8000-00805f9b34fb`; notify `d002`, yazma `d004`.
