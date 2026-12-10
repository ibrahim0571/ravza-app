import SwiftUI
import AVKit
import MediaPlayer

// MARK: - Oynatıcı
final class KuranOynatici: ObservableObject {
    @Published var calan: SureBilgi?
    @Published var okuyucu: Okuyucu = .alafasy
    @Published var caliyor = false
    let oyuncu = AVPlayer()
    private var liste: [SureBilgi] = []

    init() {
        // Ses bitince sonraki sureye geç
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: nil,
            queue: .main
        ) { [weak self] _ in self?.sonrakiSure() }

        let rc = MPRemoteCommandCenter.shared()
        rc.playCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            self.oyuncu.play(); self.calıyor = true; return .success
        }
        rc.pauseCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            self.oyuncu.pause(); self.calıyor = false; return .success
        }
        rc.nextTrackCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            self.sonrakiSure(); return .success
        }
    }

    // Bir sureyi çal
    func cal(_ s: SureBilgi, liste: [SureBilgi]) {
        self.liste = liste
        guard let url = okuyucu.sesURL(sure: s) else { return }
        calan = s
        oyuncu.replaceCurrentItem(with: AVPlayerItem(url: url))
        oyuncu.play(); caliyor = true
        _ = try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        nowPlaying()
    }

    // Çal / duraklat
    func durdurDevam() {
        guard calan != nil else { return }
        if caliyor { oyuncu.pause(); caliyor = false }
        else { oyuncu.play(); caliyor = true }
        nowPlaying()
    }

    private func sonrakiSure() {
        guard let c = calan, let i = liste.firstIndex(where: { $0.id == c.id }) else { return }
        if i + 1 < liste.count { cal(liste[i + 1], liste: liste) }
    }

    // Şimdi Çalıyor bilgisi
    private func nowPlaying() {
        guard let c = calan else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: c.isim,
            MPMediaItemPropertyArtist: okuyucu.gorunenAd
        ]
        if let d = oyuncu.currentItem?.duration, d.isNumeric {
            info[MPMediaItemPropertyPlaybackDuration] = CMTimeGetSeconds(d)
            info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = CMTimeGetSeconds(oyuncu.currentTime())
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}

// MARK: - Kur'an görünümü
struct KuranView: View {
    @EnvironmentObject var veri: VeriServisi
    @StateObject var oynatici = KuranOynatici()
    @State private var secili: Int?

    var sureler: [SureBilgi] { veri.sureler }

    var body: some View {
        ZStack {
            RavzaZemin()
            if sureler.isEmpty {
                Text(Lang.t("yukleniyor"))
                    .font(.title2).foregroundColor(.white)
            } else {
                HStack(alignment: .top, spacing: 44) {
                    sureListe.frame(maxWidth: 660)
                    playCard.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(56)
            }
        }
    }

    // Sol: sure listesi
    private var sureListe: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(sureler) { s in
                    Button(action: { oynatici.cal(s, liste: sureler) }) {
                        HStack(spacing: 18) {
                            Text("\(s.sureNo)")
                                .font(.system(size: 26, design: .serif))
                                .foregroundColor(.ravzaAltin)
                                .monospacedDigit().frame(width: 40)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(s.isim).font(.system(size: 30)).foregroundColor(.white)
                                Text("\(s.ayetSayisi) \(Lang.t("ayet"))").font(.subheadline).foregroundColor(.white.opacity(0.6))
                            }
                            Spacer()
                            Text(s.isimArapca).font(.system(size: 36)).foregroundColor(.ravzaAltin)
                        }
                        .padding(20)
                        .background(kartArka(s.id == secili || oynatici.calan?.id == s.id))
                        .overlay(kartKenar(s.id == secili || oynatici.calan?.id == s.id))
                    }
                    .buttonStyle(RavzaOdakButtonStyle())
                    .onAppear { if secili == nil { secili = s.id } }
                }
            }.padding(.trailing, 8)
        }
    }

    // Sağ: çalıyor kartı
    private var playCard: some View {
        VStack(spacing: 28) {
            Text(Lang.t("simdi_cal")).font(.headline).foregroundColor(.ravzaCam)
            Text(oynatici.calan?.isim ?? "—").font(.system(size: 74, design: .serif)).foregroundColor(.white)
            Text(oynatici.calan?.isimArapca ?? "").font(.system(size: 48)).foregroundColor(.ravzaAltin)
            oynatButton
            Text(Lang.t("okuyucu")).font(.subheadline).foregroundColor(.white.opacity(0.7))
            HStack(spacing: 16) {
                ForEach(Okuyucu.allCases) { o in
                    readerBtn(o)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(44)
        .background(kartArka(false))
        .overlay(kartKenar(false))
    }

    private var oynatButton: some View {
        Button(action: oynatici.durdurDevam) {
            HStack(spacing: 14) {
                Image(systemName: oynatici.calıyor ? "pause.fill" : "play.fill").font(.system(size: 30))
                Text(oynatici.calıyor ? Lang.t("duraklat") : Lang.t("devam"))
                    .font(.system(size: 30)).monospacedDigit()
            }
            .foregroundColor(.black)
            .padding(.horizontal, 38).padding(.vertical, 18)
            .background(Capsule().fill(Color.ravzaAltin))
        }
        .buttonStyle(RavzaOdakButtonStyle())
        .disabled(oynatici.calan == nil)
    }

    private func readerBtn(_ o: Okuyucu) -> some View {
        Button(o.gorunenAd) { oynatici.okuyucu = o }
            .font(.system(size: 22))
            .foregroundColor(oynatici.okuyucu == o ? .black : .ravzaAltin)
            .padding(.horizontal, 22).padding(.vertical, 12)
            .background(Capsule().fill(oynatici.okuyucu == o ? Color.ravzaAltin : Color.white.opacity(0.06)))
            .overlay(Capsule().stroke(Color.ravzaAltin.opacity(0.4), lineWidth: 1))
            .buttonStyle(RavzaOdakButtonStyle())
    }

    private func kartArka(_ sel: Bool) -> some View {
        RoundedRectangle(cornerRadius: 28).fill(sel ? Color.ravzaAltin.opacity(0.14) : Color.white.opacity(0.06))
    }
    private func kartKenar(_ sel: Bool) -> some View {
        RoundedRectangle(cornerRadius: 28).stroke(Color.ravzaAltin.opacity(sel ? 0.65 : 0.25), lineWidth: sel ? 2 : 1)
    }
}
