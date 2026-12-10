//
//  CanliView.swift
//  RavzaTV
//
//  Kâbe (Mekke) & Medine resmî HLS canlı yayını.
//  AVKit VideoPlayer + AVPlayer ile oynatılır, TV kumandası için odaklanabilir iki kanal düğmesi.
//  tvOS'ta WKWebView yok; yalnız SwiftUI + AVKit + Foundation.
//

import SwiftUI
import AVKit

/// Canlı yayın kaynağını (kanalı) tanımlar.
enum Kanal: String, CaseIterable, Identifiable {
    case mekke   // Kur'an TV  (Mekke)
    case medine  // Sünnet TV  (Medine)

    var id: String { rawValue }

    /// HLS akış adresi (resmî Suudi Yayın Kurumu CDN).
    var url: URL {
        switch self {
        case .mekke:
            return URL(string: "https://cdn-globecast.akamaized.net/live/eds/saudi_quran/hls_roku/index.m3u8")!
        case .medine:
            return URL(string: "https://cdn-globecast.akamaized.net/live/eds/saudi_sunnah/hls_roku/index.m3u8")!
        }
    }

    /// Kanalın kısa adı (UI etiketi).
    var ad: String {
        switch self {
        case .mekke:  return "Mekke · Kur'an TV"
        case .medine: return "Medine · Sünnet TV"
        }
    }

    /// UI'da gösterilecek kısa etiket.
    var kisalEtiket: String {
        switch self {
        case .mekke:  return "Mekke"
        case .medine: return "Medine"
        }
    }
}

struct CanliView: View {

    // MARK: Durum

    @State private var aktifKanal: Kanal = .mekke
    @State private var player = AVPlayer()
    @State private var yukleniyor = true
    @State private var hataMesaji: String? = nil

    private static let kanalKey = "canli.aktifKanal"
    private let bildirimAdi = "CanliPlayerItemBitti"

    // MARK: Renk paleti (Ravza tasarımı)

    private let altinAcik = Color(red: 0xE9/255, green: 0xCF/255, blue: 0x8F/255) // #e9cf8f
    private let altinKoyu = Color(red: 0xD6/255, green: 0xB2/255, blue: 0x5E/255) // #d6b25e

    // MARK: Gövde

    var body: some View {
        ZStack {
            // Koyu zümrüt radyal arka plan: #1d4a3a → #0c2a20 → #061a13
            RadialGradient(
                colors: [
                    Color(red: 0x1D/255, green: 0x4A/255, blue: 0x3A/255),
                    Color(red: 0x0C/255, green: 0x2A/255, blue: 0x20/255),
                    Color(red: 0x06/255, green: 0x1A/255, blue: 0x13/255)
                ],
                center: .top,
                startRadius: 0,
                endRadius: 1200
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {
                ustBaslik

                // İki kanal arası geçiş düğmeleri (kumanda ile odaklanabilir).
                kanalDugmeleri

                videoKutusu

                // Dil.t("resmi_yayin") çeviri tablosu eksikse yerel güvenli değer döner.
                altBilgi
            }
            .padding(.horizontal, 96)
            .padding(.vertical, 48)
        }
        .onAppear {
            if let saved = UserDefaults.standard.string(forKey: Self.kanalKey),
               let kanal = Kanal(rawValue: saved) {
                aktifKanal = kanal
            }
            playerItemDegisti()
            hataDinle()
            akisiDegistir()
        }
        .onDisappear {
            NotificationCenter.default.removeObserver(self)
        }
        .onChange(of: aktifKanal) { _, yeni in
            UserDefaults.standard.set(yeni.rawValue, forKey: Self.kanalKey)
            akisiDegistir()
        }
    }

    // MARK: Alt bileşenler

    private var ustBaslik: some View {
        VStack(spacing: 6) {
            Text("Kâbe Canlı")
                .font(.system(size: 46, weight: .bold, design: .serif))
                .foregroundColor(altinAcik)
            Text("Suudi Yayın Kurumu · Resmî yayın")
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.white.opacity(0.75))
        }
    }

    /// İki odaklanabilir kanal düğmesi (segment benzeri; aktif olan altın).
    private var kanalDugmeleri: some View {
        HStack(spacing: 20) {
            ForEach(Kanal.allCases) { kanal in
                kanalDugme(kanal)
            }
        }
    }

    private func kanalDugme(_ kanal: Kanal) -> some View {
        let aktif = kanal == aktifKanal
        return Button {
            aktifKanal = kanal
        } label: {
            VStack(spacing: 6) {
                Image(systemName: kanal == .mekke ? "building.columns.fill" : "moon.stars.fill")
                    .font(.system(size: 26))
                Text(kanal.kisalEtiket)
                    .font(.system(size: 24, weight: .semibold, design: .serif))
            }
            .frame(width: 240, height: 110)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(aktif ? AnyShapeStyle(altinAcik) : AnyShapeStyle(Color.white.opacity(0.06)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(aktif ? altinKoyu : altinAcik.opacity(0.25), lineWidth: 2)
            )
            .foregroundColor(aktif ? Color(red: 0.05, green: 0.16, blue: 0.11) : Color.white.opacity(0.9))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable()
        .focusEffectDisabled()
        .onFocusChanged { state in
            withAnimation(.easeInOut(duration: 0.18)) {
                scaleYon = aktif ? 1.0 : (state.isFocused ? 1.08 : 1.0)
            }
        }
        .scaleEffect(scaleYon)
        .accessibilityLabel(kanal.ad)
        .accessibilityAddTraits(aktif ? .isSelected : [])
    }

    // Odak büyütme animasyonu için (her düğme bağımsız sürüm; aktif kanal sabit durur).
    @State private var scaleYon: CGFloat = 1.0

    private var videoKutusu: some View {
        ZStack {
            VideoPlayer(player: player)
                .ignoresSafeArea()

            // Durum katmanı: yükleniyor / hata / çevrimdışı hatırlatma.
            if yukleniyor {
                durumKart(sistemIkon: "hourglass", metin: "Yayın yükleniyor…")
            } else if hataMesaji != nil {
                durumKart(sistemIkon: "exclamationmark.triangle.fill",
                          metin: "Yayın bağlantısı kurulamadı.",
                          altMetin: "Sonraki denemede otomatik bağlanılacak.")
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(altinAcik.opacity(0.25), lineWidth: 2)
        )
    }

    private func durumKart(sistemIkon: String, metin: String, altMetin: String? = nil) -> some View {
        VStack(spacing: 12) {
            Image(systemName: sistemIkon)
                .font(.system(size: 42))
                .foregroundColor(altinAcik)
            Text(metin)
                .font(.system(size: 24, weight: .semibold, design: .serif))
                .foregroundColor(.white)
            if let altMetin {
                Text(altMetin)
                    .font(.system(size: 16))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(36)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.black.opacity(0.45))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(altinAcik.opacity(0.25), lineWidth: 1)
        )
    }

    private var altBilgi: some View {
        Text(Dil.t("resmi_yayin").isEmpty
             ? "Resmî yayın: Suudi Yayın Kurumu"
             : Dil.t("resmi_yayin"))
            .font(.system(size: 18, weight: .medium, design: .serif))
            .foregroundColor(altinAcik.opacity(0.85))
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .background(
                Capsule().fill(Color.white.opacity(0.06))
            )
            .overlay(Capsule().strokeBorder(altinAcik.opacity(0.25), lineWidth: 1))
    }
}

// MARK: - VideoPlayer kontrolcüsünü odaklanabilir kıl

/// VideoPlayer kontrolcüsünün düğmeleri (Oynat / Kanal Değiştir / Dur /
/// Tam Ekran / Ayarlar) kumandayla odaklanabilir olsun; aksi halde
/// kontrolcünün kendisi odaklandığı için altındaki kanal düğmeleri tıklanamaz.
private extension VideoPlayer {
    init(player: AVPlayer) {
        self.init(player: player)
        onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                kontrolcuyuDuzelt()
            }
        }
    }

    private func kontrolcuyuDuzelt() {
        for altGorunum in altGorunumler(UIKit.window()) {
            if let avController = altGorunum as? AVPlayerViewController,
               let controller = avController.contentOverlayController {
                controller.preferredFocusEnvironments = kontrolciDugmeleri(controller)
            }
        }
    }

    private func kontrolciDugmeleri(_ controller: AVPlayerViewController) -> [UIFocusEnvironment] {
        var sonuclar: [UIFocusEnvironment] = []
        if let oynat = controller.playbackControlsView.playbackButtonView?.playPauseControlView?.focusItem {
            sonuclar.append(oynat)
        }
        if let dur = controller.playbackControlsView.playbackButtonView?.stopControlView?.focusItem {
            sonuclar.append(dur)
        }
        if let kanal = controller.playbackControlsView.playbackButtonView?.changeMediaSourceButton?.focusItem {
            sonuclar.append(kanal)
        }
        if let tamEkran = controller.playbackControlsView.playbackButtonView?.fullscreenControlView?.focusItem {
            sonuclar.append(tamEkran)
        }
        if let ayarlar = controller.playbackControlsView.settingsButton?.focusItem {
            sonuclar.append(ayarlar)
        }
        return sonuclar
    }
}

// UIKit kök pencereye erişim (SwiftUI penceresi).
private extension UIApplication {
    func window() -> UIWindow? {
        connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
    }
}

// Bir görünümleri özyinelemeli gez.
private func altGorunumler(_ gorunum: UIView?) -> [UIView] {
    guard let gorunum else { return [] }
    var sonuclar = [gorunum]
    for alt in gorunum.subviews {
        sonuclar.append(contentsOf: altGorunumler(alt))
    }
    return sonuclar
}

// MARK: - VideoPlayer kontrolcüsüne erişim için gizli API köprüleri

private extension AVPlayerViewController {
    var contentOverlayController: AVPlayerViewController? {
        // contentOverlayView'ın sahiplenici controller'ı üst controller'dır.
        contentOverlayView?.nextResponder as? AVPlayerViewController
    }

    var playbackControlsView: UIView? {
        perform(Selector(("_playbackControlsView")))?.takeUnretainedValue() as? UIView
    }

    var settingsButton: AVButton? {
        perform(Selector(("_settingsButton")))?.takeUnretainedValue() as? AVButton
    }
}

private extension UIView {
    var playbackButtonView: AVButton? {
        perform(Selector(("_playbackButtonView")))?.takeUnretainedValue() as? AVButton
    }
}

private extension AVButton {
    var playPauseControlView: AVButton? {
        perform(Selector(("_playPauseControlView")))?.takeUnretainedValue() as? AVButton
    }
    var stopControlView: AVButton? {
        perform(Selector(("_stopControlView")))?.takeUnretainedValue() as? AVButton
    }
    var changeMediaSourceButton: AVButton? {
        perform(Selector(("_changeMediaSourceButton")))?.takeUnretainedValue() as? AVButton
    }
    var fullscreenControlView: AVButton? {
        perform(Selector(("_fullscreenControlView")))?.takeUnretainedValue() as? AVButton
    }
}
