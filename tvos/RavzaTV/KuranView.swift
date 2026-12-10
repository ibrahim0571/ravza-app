//
//  KuranView.swift
//  RavzaTV
//  Sure listesi, okuyucu seçimi, AVPlayer ile çalma, MPNowPlayingInfoCenter.
//  tvOS 17 / SwiftUI. Koyu zümrüt tema + altın vurgu.
//

import SwiftUI
import AVKit
import AVFoundation
import MediaPlayer
import Combine

// MARK: - Tema (Ravza Pano ile aynı dil)

private enum Ravza {
    // Koyu zümrüt radyal arka plan
    static let bg1 = Color(red: 0x1d / 255, green: 0x4a / 255, blue: 0x3a / 255)   // #1d4a3a
    static let bg2 = Color(red: 0x0c / 255, green: 0x2a / 255, blue: 0x20 / 255)   // #0c2a20
    static let bg3 = Color(red: 0x06 / 255, green: 0x1a / 255, blue: 0x13 / 255)   // #061a13
    // Altın vurgular
    static let gold = Color(red: 0xe9 / 255, green: 0xcf / 255, blue: 0x8f / 255)  // #e9cf8f
    static let gold2 = Color(red: 0xd6 / 255, green: 0xb2 / 255, blue: 0x5e / 255) // #d6b25e
    // Metin
    static let text = Color(red: 0xf3 / 255, green: 0xf7 / 255, blue: 0xf1 / 255)

    /// Koyu zümrüt radyal arka plan
    static func arkaPlan() -> some View {
        ZStack {
            Color.black
            RadialGradient(colors: [bg1, bg2, bg3], center: .top, startRadius: 60, endRadius: 1150)
        }
        .ignoresSafeArea()
    }
}

private extension SureBilgi {
    var numaraString: String { String(format: "%03d", sureNo) }
}

// MARK: - Görünüm

struct KuranView: View {
    @EnvironmentObject private var veri: VeriServisi
    @Environment(\.layoutDirection) private var direction

    @State private var okuyucu: Okuyucu = .alafasy
    @State private var sureSira: [SureBilgi] = []
    @State private var seciliSureNo: Int?
    @State private var oynat = false

    @StateObject private var player = KuranOynatici()

    private var baslik: String { direction == .rightToLeft ? "القرآن الكريم" : "Kur'ân-ı Kerîm" }

    var body: some View {
        ZStack(alignment: .bottom) {
            Ravza.arkaPlan()

            VStack(alignment: .leading, spacing: 18) {
                // Üst başlık
                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(baslik)
                            .font(.system(size: 40, weight: .bold, design: .serif))
                            .foregroundStyle(Ravza.gold)
                        Text("\(sureSira.count) / 114")
                            .font(.system(size: 15, design: .monospacedDigit))
                            .foregroundStyle(Ravza.text.opacity(0.6))
                    }
                    Spacer()
                    // Okuyucu seçimi
                    okuyucuSecici
                }

                // İki sütun: sure listesi + oynatıcı
                HStack(spacing: 22) {
                    sureListesi
                        .frame(maxWidth: .infinity)
                        .frame(maxHeight: .infinity)
                    oynaticiPanel
                        .frame(width: 660)
                        .frame(maxHeight: .infinity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(50)

            // Şimdi çalıyor bilgi şeridi
            if oynat { oynatBilgi }
        }
        .onAppear(perform: hazir)
        .onDisappear { player.durdur() }
        // Çalan ses bitince → sonraki sure
        .onReceive(player.bitirdiPasaj) { sonraki() }
        .onReceive(player.mutluPasaj) { oynat = $0 }
    }

    // MARK: Okuyucu seçici

    private var okuyucuSecici: some View {
        VStack(alignment: .trailing, spacing: 8) {
            Text("Okuyucu")
                .font(.system(size: 14, weight: .medium, design: .serif))
                .foregroundStyle(Ravza.text.opacity(0.65))
            HStack(spacing: 10) {
                ForEach(Okuyucu.allCases) { o in
                    Button {
                        okuyucuDegistir(o)
                    } label: {
                        Text(o.gorunenAd)
                            .font(.system(size: 17, weight: .medium, design: .serif))
                            .foregroundStyle(okuyucu == o ? Color(red: 0.03, green: 0.14, blue: 0.10) : Ravza.text)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(okuyucu == o ? AnyShapeStyle(Ravza.gold) : AnyShapeStyle(Color.white.opacity(0.06)))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(Ravza.gold.opacity(okuyucu == o ? 1 : 0.25), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .focusEffectDisabled()
                }
            }
        }
    }

    // MARK: Sure listesi

    private var sureListesi: some View {
        Group {
            if sureSira.isEmpty {
                VStack(spacing: 14) {
                    ProgressView().tint(Ravza.gold).scaleEffect(1.6)
                    Text(veri.cevrimdisi ? "Sure listesi yüklenemedi (çevrimdışı)" : "Sureler yükleniyor…")
                        .font(.system(size: 18, design: .serif))
                        .foregroundStyle(Ravza.text.opacity(0.7))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(sureSira) { s in
                        sureSatir(s)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .environment(\.defaultMinListRowHeight, 62)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Ravza.gold.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func sureSatir(_ s: SureBilgi) -> some View {
        let secili = seciliSureNo == s.sureNo
        return Button {
            seciliSureNo = s.sureNo
            player.calmakIcinDur()
            if let url = okuyucu.sesURL(sure: s) {
                player.calmak = s.sureNo; player.oku = okuyucu; oynat = true; player.play(url)
            }
        } label: {
            HStack(spacing: 16) {
                // Altın rozet: sure no
                Text(s.numaraString)
                    .font(.system(size: 15, weight: .semibold, design: .monospacedDigit))
                    .foregroundStyle(Ravza.gold2)
                    .frame(width: 34)
                // Sure adı
                Text(s.isim)
                    .font(.system(size: 22, design: .serif))
                    .foregroundStyle(.white)
                Spacer()
                // Arapça isim
                Text(s.isimArapca)
                    .font(.system(size: 26, design: .serif))
                    .foregroundStyle(Ravza.gold.opacity(0.95))
                // Ayet sayısı
                Text("\(s.ayetSayisi) âyet")
                    .font(.system(size: 13, design: .serif))
                    .foregroundStyle(Ravza.text.opacity(0.5))
                    .frame(width: 76, alignment: .trailing)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(secili ? Color(red: 0.05, green: 0.17, blue: 0.12).opacity(0.85) : Color.white.opacity(0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(secili ? Ravza.gold : Ravza.gold.opacity(0.2), lineWidth: secili ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
    }

    // MARK: Oynatıcı paneli

    private var oynaticiPanel: some View {
        let s = sureSira.first { $0.sureNo == seciliSureNo }
        return VStack(spacing: 0) {
            // Kapak: büyük numara + arapça isim
            ZStack {
                RadialGradient(colors: [Ravza.gold.opacity(0.12), .clear], center: .center, startRadius: 2, endRadius: 190)
                Circle().strokeBorder(Ravza.gold.opacity(0.35), lineWidth: 1).frame(width: 268, height: 268)
                VStack(spacing: 4) {
                    Text(s?.numaraString ?? "—")
                        .font(.system(size: 92, weight: .bold, design: .serif))
                        .monospacedDigit()
                        .foregroundStyle(Ravza.gold)
                    Text(s?.isimArapca ?? "")
                        .font(.system(size: 42, design: .serif))
                        .foregroundStyle(Ravza.text.opacity(0.9))
                }
            }
            .frame(height: 300)

            // Başlık
            Text(s?.isim ?? "Sure seçin")
                .font(.system(size: 34, weight: .semibold, design: .serif))
                .foregroundStyle(.white)

            Text(s.map { "\($0.ayetSayisi) âyet · \(okuyucu.gorunenAd)" } ?? "Okuyucu: \(okuyucu.gorunenAd)")
                .font(.system(size: 16, design: .serif))
                .foregroundStyle(Ravza.text.opacity(0.6))

            // İlerleme + süre
            VStack(spacing: 12) {
                ProgressView(value: player.ilerleme)
                    .progressViewStyle(.linear)
                    .tint(Ravza.gold)
                    .frame(height: 8)
                    .background(Color.white.opacity(0.12), in: Capsule())
                HStack {
                    Text(player.kalanSaniye >= 0 ? "−\(fmt(max(0, player.kalanSaniye)))" : "00:00")
                        .font(.system(size: 15, design: .monospacedDigit))
                    Spacer()
                    Text(player.toplamSaniye > 0 ? fmt(player.toplamSaniye) : "—")
                        .font(.system(size: 15, design: .monospacedDigit))
                }
                .foregroundStyle(Ravza.text.opacity(0.65))
            }
            .padding(.horizontal, 30)

            // Kontroller: önceki / oyna-dur / sonraki
            HStack(spacing: 46) {
                kontrol("backward.fill") { oncekiler() }
                kontrol(player.kalip ? "pause.fill" : "play.fill", boy: 30) {
                    if player.kalip { player.durdur() }
                    else if oynat { player.devam() }
                    else if let sure = seciliSureNo,
                            let s = sureSira.first(where: { $0.sureNo == sure }),
                            let url = okuyucu.sesURL(sure: s) {
                        oynat = true; player.calmak = sure; player.oku = okuyucu; player.play(url)
                    }
                }
                kontrol("forward.fill") { sonraki() }
            }
            .padding(.top, 6)

            Spacer(minLength: 8)
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Ravza.gold.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func kontrol(_ isim: String, boy: CGFloat = 24, _ aksiyon: @escaping () -> Void) -> some View {
        Button(action: aksiyon) {
            Image(systemName: isim)
                .font(.system(size: boy, weight: .bold))
                .foregroundStyle(Ravza.gold)
                .frame(width: 78, height: 78)
                .background(Circle().fill(Ravza.gold.opacity(0.14)))
                .overlay(Circle().strokeBorder(Ravza.gold.opacity(0.55), lineWidth: 1))
                .scaleEffect(1.06)
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
    }

    // MARK: Alt bilgi şeridi (Şimdi Çalıyor)

    private var oynatBilgi: some View {
        let s = sureSira.first { $0.sureNo == seciliSureNo }
        return HStack(spacing: 12) {
            Circle().fill(Ravza.gold).frame(width: 10, height: 10)
            Text("Şimdi Çalıyor")
                .font(.system(size: 15, weight: .semibold, design: .serif))
                .foregroundStyle(Ravza.text.opacity(0.7))
            Text(s.map { "\($0.isim) · \($0.isimArapca)" } ?? "")
                .font(.system(size: 16, design: .serif))
                .foregroundStyle(.white)
            Spacer()
            Text(okuyucu.gorunenAd)
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(Ravza.text.opacity(0.6))
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Ravza.gold.opacity(0.3), lineWidth: 1))
        .padding(28)
    }

    // MARK: Eylemler / yardımcılar

    private func hazir() {
        veri.seciliSehir = veri.seciliSehir // (gerek yok) — sureleri yükle
        Task { if veri.sureler.isEmpty { await veri.yenile() } }
        // İlk seçili sure
        if seciliSureNo == nil, let ilk = veri.sureler.first { seciliSureNo = ilk.sureNo }
        if sureSira.isEmpty { sureSira = veri.sureler.sorted { $0.sureNo < $1.sureNo } }
    }

    private func okuyucuDegistir(_ o: Okuyucu) {
        okuyucu = o
        // Şu an çalıyorsa yeni okuyucuya taşı
        guard oynat, let sure = seciliSureNo,
              let s = sureSira.first(where: { $0.sureNo == sure }),
              let url = o.sesURL(sure: s) else { return }
        player.calmak = sure; player.oku = o; player.play(url)
    }

    private func sonraki() {
        guard !sureSira.isEmpty else { return }
        let idx = sureSira.firstIndex { $0.sureNo == seciliSureNo } ?? -1
        let n = sureSira[(idx + 1) % sureSira.count]
        seciliSureNo = n.sureNo
        if oynat, let url = okuyucu.sesURL(sure: n) {
            player.calmak = n.sureNo; player.oku = okuyucu; player.play(url)
        }
    }

    private func oncekiler() {
        guard !sureSira.isEmpty else { return }
        let idx = sureSira.firstIndex { $0.sureNo == seciliSureNo } ?? 0
        let p = sureSira[(idx - 1 + sureSira.count) % sureSira.count]
        seciliSureNo = p.sureNo
        if oynat, let url = okuyucu.sesURL(sure: p) {
            player.calmak = p.sureNo; player.oku = okuyucu; player.play(url)
        }
    }

    private func fmt(_ t: TimeInterval) -> String {
        let s = Int(max(0, t)); return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: - Oynatıcı motoru + Şimdi Çalıyor

@MainActor
final class KuranOynatici: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var kalip = false
    @Published var ilerleme = 0.0
    @Published var kalanSaniye = -1.0
    @Published var toplamSaniye = 0.0

    let bitirdiPasaj = PassthroughSubject<Void, Never>()
    let mutluPasaj = PassthroughSubject<Bool, Never>()

    // Şu an çalan
    private(set) var oku: Okuyucu?
    private(set) var demekSureNo: Int?

    private var player: AVAudioPlayer?
    private var ticker: Timer?
    private var urun: URL?
    private var bitmeGereken = false

    /// Kalınlık için (değişim uyarısı — UI'yi tazeler)
    var oynamasiIcinde = false

    func play(_ url: URL) {
        bitmeGereken = true
        urun = url
        do {
            let p = try AVAudioPlayer(contentsOf: url)
            p.delegate = self
            p.prepareToPlay()
            // Şimdi Çalıyor hazırla
            var art = [MPMediaItemPropertyTitle: "Sure", MPMediaItemPropertyArtist: oku?.gorunenAd ?? "",
                       MPMediaItemPropertyMediaType: NSNumber(value: AVAssetMediaType.audio.rawValue),
                       MPMoviePlayerPlaybackStateKey: NSNumber(value: 2)]
            let dur = p.duration
            if dur.isFinite, dur > 0 { art[MPNowPlayingInfoPropertyElapsedPlaybackTime] = 0.0; art[MPMediaItemPropertyPlaybackDuration] = dur }
            MPNowPlayingInfoCenter.default().nowPlayingInfo = art
            toplamSaniye = dur
            kalanSaniye = dur > 0 ? dur : 0
            p.play()
            player = p
            kalip = true
            mutluPasaj.send(true)
            oynatiCizelge()
        } catch {
            kalip = false
        }
    }

    func devam() {
        player?.play()
        kalip = true
        oynatiCizelge()
    }

    func durdur() {
        player?.pause()
        kalip = false
        ticker?.invalidate(); ticker = nil
        // Artık Şimdi Çalıyor göstermeye devam edebilir (duraklatılmış)
        MPNowPlayingInfoCenter.default().nowPlayingInfo?[MPNowPlayingInfoPropertyPlaybackRate] = 0.0
    }

    func calmakIcinDur() {
        player?.stop()
        kalip = false
        ticker?.invalidate(); ticker = nil
    }

    private func oynatiCizelge() {
        ticker?.invalidate()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
            guard let self, let p = self.player, p.isPlaying else { return }
            Task { @MainActor in
                let d = p.duration
                let e = p.currentTime
                self.ilerleme = (d.isFinite && d > 0) ? max(0, min(1, e / d)) : 0
                self.kalanSaniye = d > 0 ? d - e : 0
                self.toplamSaniye = d
                // Şimdi Çalıyor ilerleme
                var info = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [String: Any]()
                info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = e
                info[MPNowPlayingInfoPropertyPlaybackRate] = 1.0
                if d.isFinite, d > 0 { info[MPMediaItemPropertyPlaybackDuration] = d }
                MPNowPlayingInfoCenter.default().nowPlayingInfo = info
            }
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        ticker?.invalidate(); ticker = nil
        kalip = false
        oynatmaBitti()
    }

    private func oynatmaBitti() {
        if bitmeGereken {
            bitmeGereken = false
            bitirdiPasaj.send(())
        }
    }

    // "Oynat" durumu için eşlenik (değişim yayını) — dışarıdan okunur
    var demek: Int? { demekSureNo }
}
