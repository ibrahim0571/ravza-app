# DEGISIKLIK_RAVZAAUTH.md (Görev #12039-B)

Ravza uygulaması içinde sistem güvenli giriş penceresi (`RavzaAuth` yerel Capacitor 6 eklentisi) eklendi. Yeni npm bağımlılığı eklenmedi; imza/sertifika, sürüm numaraları, widget dosyaları, BLE ve push koduna dokunulmadı.

## Değişen ve Eklenen Dosyalar

### iOS
- `ios/App/App/RavzaAuthPlugin.swift` (yeni, `.gitignore` altında; jcode `git add -f` ile ekleyecek):
  - `CAPPlugin`, `CAPBridgedPlugin`, `ASWebAuthenticationPresentationContextProviding` uyumlu `RavzaAuthPlugin` eklentisi (`identifier = "RavzaAuthPlugin"`, `jsName = "RavzaAuth"`, `ac` Promise metodu).
  - `ASWebAuthenticationSession(url:, callbackURLScheme: "ravza")` ile açılış, `prefersEphemeralWebBrowserSession = false`, `presentationContextProvider = self` (`bridge?.viewController?.view.window` + aktif sahne penceresi yedeği).
  - Dönüşte `{ url: "<tam dönüş adresi>" }`, kullanıcı iptalinde (`ASWebAuthenticationSessionError.Code.canceledLogin`) `{ iptal: true }` ile resolve eder.
- `ios/App/App/MainViewController.swift` (yeni, `.gitignore` altında; jcode `git add -f` ile ekleyecek):
  - `CAPBridgeViewController` alt sınıfı; `capacitorDidLoad()` içinde `bridge?.registerPluginInstance(RavzaAuthPlugin())` kaydını yapar.
  - Not: `Main.storyboard` daha önce `RavzaWidgetJeton.swift` içindeki `RavzaKopruVC` sınıfına bağlıydı. Mevcut `RavzaWidgetJeton` eklentisinin (`ios.yml` içindeki `widget_ekle.rb` ile App hedefine eklenen) bozulmaması ve hedefe eklenmediği derlemelerde derleme bağımlılığı oluşmaması için `MainViewController.capacitorDidLoad()` içinde `NSClassFromString("RavzaWidgetJeton")` ile dinamik kayıt koruması eklendi.
- `ios/App/App/Base.lproj/Main.storyboard` (düzenlendi, satır 14):
  - Yalnızca görünüm denetleyicisinin `customClass` değeri `MainViewController` yapıldı (`customModule="App"` korundu).
- `ios/App/App/Info.plist` (düzenlendi, satır 37-49):
  - Mevcut anahtarlara dokunulmadan `CFBundleURLTypes` altına `ravza` URL şeması (`CFBundleURLName = com.ibrahimaktas.ravza`, `CFBundleURLSchemes = ["ravza"]`) eklendi.
- `ios/App/App.xcodeproj/project.pbxproj` (düzenlendi):
  - `RavzaAuthPlugin.swift` (`A1B2C3D42F4A5B6C007D8E01` / `A1B2C3D42F4A5B6C007D8E02`) ve `MainViewController.swift` (`A1B2C3D42F4A5B6C007D8E03` / `A1B2C3D42F4A5B6C007D8E04`) `PBXFileReference`, `PBXBuildFile`, `PBXGroup (App)` ve `PBXSourcesBuildPhase (Sources)` bölümlerine eklendi.

### Android
- `android-ek/RavzaAuthPlugin.java` (yeni):
  - Paket `com.ibrahimaktas.ravza`, `@CapacitorPlugin(name = "RavzaAuth")`.
  - `ac(PluginCall call)`: çağrıyı `bridge.saveCall(call)` ile saklar ve `CustomTabsIntent` ile URL'yi açar.
  - `handleOnNewIntent(Intent)`: `ravza://auth-callback` gelince `{ url }` ile resolve eder ve çağrıyı serbest bırakır (`bridge.releaseCall`).
  - `handleOnResume()`: kullanıcı geri dönüp sonuç gelmezse 1 saniye sonra `{ iptal: true }` ile resolve eder ve çağrıyı serbest bırakır.
- `android-ek/MainActivity.java` (yeni):
  - `BridgeActivity` alt sınıfı; `onCreate` içinde önce `registerPlugin(RavzaAuthPlugin.class)`, ardından `super.onCreate(savedInstanceState)` çağırır.

### CI (`.github/workflows/build.yml`)
- `Android izinleri + versionCode (BLE/bildirim/biyometrik)` adımının mevcut satırlarına dokunulmadan sonuna şunlar eklendi (satır 65-75):
  1. `android-ek/*.java` dosyaları `android/app/src/main/java/com/ibrahimaktas/ravza/` dizinine kopyalanır.
  2. `android/app/build.gradle` `dependencies` bloğunda yoksa `implementation "androidx.browser:browser:1.8.0"` satırı perl ile eklenir.
  3. `android/app/src/main/AndroidManifest.xml` içinde `android:scheme="ravza"` yoksa `.MainActivity` etkinliğine (`launchMode="singleTask"` korunarak) `ACTION_VIEW`, `CATEGORY_DEFAULT`, `CATEGORY_BROWSABLE` ve `<data android:scheme="ravza" android:host="auth-callback" />` içeren `intent-filter` perl ile eklenir.

## Statik Doğrulama
- `Info.plist`: `plistlib` ile doğrulandı, `CFBundleURLSchemes` içinde `ravza` mevcut.
- `Main.storyboard`: XML ayrıştırması geçti, `customClass="MainViewController"` ve `customModule="App"` doğrulandı.
- `project.pbxproj`: parantez/süslü parantez dengesi ve 4 yeni 24 haneli hex kimliğin referansları doğrulandı.
- `.github/workflows/build.yml`: YAML ayrıştırması geçti; `AndroidManifest.xml` ve `build.gradle` için eklenen perl dönüşümleri bellekte örnek içeriklerle test edilip doğrulandı.
- Derleme ve `git push` yapılmadı.
