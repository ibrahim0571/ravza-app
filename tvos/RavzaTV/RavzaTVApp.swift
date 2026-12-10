import SwiftUI
import AVFoundation

// MARK: - Uygulama Giriş Noktası (tvOS 17+)

@main
struct RavzaTVApp: App {
    // Merkezi veri servisi: vakitler, canlı yayın kanalları, sure listesi ve durum takibi burada tutulur.
    @StateObject private var veri = VeriServisi()

    init() {
        configureSes()
    }

    var body: some Scene {
        WindowGroup {
            AnaEkran()
                .environmentObject(veri)
                // Dil RTL ise (Arapça / Urduca) sağdan sola dizilim uygula.
                .environment(\.layoutDirection, Dil.rtl ? .rightToLeft : .leftToRight)
                .preferredColorScheme(.dark)
        }
    }

    /// AVAudioSession'ı yalnızca oynatma modunda yapılandırır (arka planda arka plan sesi kilitli).
    private func configureSes() {
        do {
            let ses = AVAudioSession.sharedInstance()
            try ses.setCategory(.playback, mode: .moviePlayback)
            try ses.setActive(true)
        } catch {
            // Sessizce yut: hata ekranı kullanıcıya anlamlı değil.
        }
    }
}

// MARK: - Ana Sekmeli Görünüm (3 Sekme)

private struct AnaEkran: View {
    @EnvironmentObject private var veri: VeriServisi
    @Environment(\.layoutDirection) private var yön

    /// Açılış sekmesi (CI ekran görüntüsü için: -baslangicSekme 2)
    @State private var sekme: Int = {
        let v = UserDefaults.standard.integer(forKey: "baslangicSekme")
        return (1...3).contains(v) ? v : Tab.pano
    }()

    var body: some View {
        // tvOS'ta üst menü: Vakit Panosu · Kâbe Canlı · Kur'an (RTL'de yön tersine döner).
        TabView(selection: $sekme) {
            PanoView()
                .tabItem {
                    Label(Dil.t("sekme_pano"), systemImage: "clock")
                }
                .tag(Tab.pano)

            CanliView()
                .tabItem {
                    Label(Dil.t("sekme_canli"), systemImage: "play.tv")
                }
                .tag(Tab.canli)

            KuranView()
                .tabItem {
                    Label(Dil.t("sekme_kuran"), systemImage: "book.pages")
                }
                .tag(Tab.kuran)
        }
        .preferredColorScheme(.dark)
    }
}

private enum Tab {
    static let pano = 1
    static let canli = 2
    static let kuran = 3
}
