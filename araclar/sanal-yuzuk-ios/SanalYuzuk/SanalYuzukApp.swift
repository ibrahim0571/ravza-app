import SwiftUI

/// Sanal Yüzük uygulamasının giriş noktası.
@main
@MainActor
struct SanalYuzukApp: App {
    /// BLE çevre birimi yöneticisi uygulama ömrü boyunca tek örnek.
    @StateObject private var yuzuk = SanalYuzuk()

    var body: some Scene {
        WindowGroup {
            AnaEkran(yuzuk: yuzuk)
        }
    }
}
