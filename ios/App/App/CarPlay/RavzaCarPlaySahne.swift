import UIKit
import CarPlay
import MediaPlayer
import AudioToolbox

class RavzaCarPlaySahne: UIResponder, CPTemplateApplicationSceneDelegate {
    private var arayuzDenetleyicisi: CPInterfaceController?
    private var karilerListesi: CPListTemplate?
    private var sonDinlenenlerListesi: CPListTemplate?
    private var sonDinlenenlerGozlemcisi: NSObjectProtocol?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        arayuzDenetleyicisi = interfaceController
        nowPlayingSablonunuYapilandir()

        let surelerSekmesi = surelerSekmesiOlustur()
        let karilerSekmesi = karilerSekmesiOlustur()
        let sonSekmesi = sonDinlenenlerSekmesiOlustur()

        karilerListesi = karilerSekmesi
        sonDinlenenlerListesi = sonSekmesi

        let sekmeCubugu = CPTabBarTemplate(templates: [
            surelerSekmesi,
            karilerSekmesi,
            sonSekmesi
        ])

        interfaceController.setRootTemplate(sekmeCubugu, animated: true, completion: nil)

        sonDinlenenlerGozlemcisi = NotificationCenter.default.addObserver(
            forName: KuranCalar.sonDinlenenlerDegistiBildirimi,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            self.sonDinlenenlerListesi?.updateSections(self.sonDinlenenlerBolumleri())
        }
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        if let gozlemci = sonDinlenenlerGozlemcisi {
            NotificationCenter.default.removeObserver(gozlemci)
            sonDinlenenlerGozlemcisi = nil
        }
        arayuzDenetleyicisi = nil
        karilerListesi = nil
        sonDinlenenlerListesi = nil
    }

    private func nowPlayingSablonunuYapilandir() {
        let nowPlaying = CPNowPlayingTemplate.shared
        // 5 Ara (#10109): "+" seçili zikri sayar, "↻" zikri değiştirir (Sübhânallâh → Elhamdülillâh → …). Sürüş güvenliği: yalnız iki büyük düğme.
        let tesbihDugmesi = CPNowPlayingImageButton(
            image: UIImage(systemName: "plus.circle")!
        ) { [weak self] _ in
            TesbihKuyruk.shared.arti1 { yeni in
                if yeni % 33 == 0 { AudioServicesPlaySystemSound(1057) }   // 33'te kısa ses: ekrana bakmadan
                self?.zikirBasliginiGuncelle()
            }
        }
        let zikirDugmesi = CPNowPlayingImageButton(
            image: UIImage(systemName: "arrow.triangle.2.circlepath")!
        ) { [weak self] _ in
            TesbihKuyruk.shared.zikirDegistir()
            self?.zikirBasliginiGuncelle()
        }
        let hizDugmesi = CPNowPlayingPlaybackRateButton { _ in
            KuranCalar.shared.hizDegistir()
        }
        nowPlaying.updateNowPlayingButtons([tesbihDugmesi, zikirDugmesi, hizDugmesi])
        nowPlaying.isUpNextButtonEnabled = false
        nowPlaying.isAlbumArtistButtonEnabled = false
        zikirBasliginiGuncelle()
    }

    /// Seçili zikir ve bugünkü sayısı Now Playing'de görünür (MPNowPlayingInfo albüm alanı).
    private func zikirBasliginiGuncelle() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            var bilgi = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:]
            bilgi[MPMediaItemPropertyAlbumTitle] = "📿 \(TesbihKuyruk.shared.zikirAdi) · \(TesbihKuyruk.shared.bugunSayi)"
            MPNowPlayingInfoCenter.default().nowPlayingInfo = bilgi
        }
    }

    private func surelerSekmesiOlustur() -> CPListTemplate {
        let dil = RavzaDil.aktif
        let tumSureler = KuranVerisi.sureler
        var bolumler: [CPListSection] = []

        var indeks = 0
        while indeks < tumSureler.count {
            let bitisIndeks = min(indeks + 20, tumSureler.count)
            let grup = Array(tumSureler[indeks..<bitisIndeks])
            let ogeler: [CPListItem] = grup.map { sure in
                let baslik = "\(sure.no). \(sure.ad(dil: dil))"
                let oge = CPListItem(text: baslik, detailText: nil)
                oge.handler = { [weak self] _, tamamlama in
                    let seciliKari = KuranCalar.shared.seciliKariId()
                    KuranCalar.shared.cal(sure: sure.no, kari: seciliKari)
                    self?.nowPlayingGoster()
                    tamamlama()
                }
                return oge
            }
            let baslik = "\(grup.first?.no ?? (indeks + 1))-\(grup.last?.no ?? bitisIndeks)"
            bolumler.append(CPListSection(items: ogeler, header: baslik, sectionIndexTitle: nil))
            indeks = bitisIndeks
        }

        let sablon = CPListTemplate(title: "Sureler", sections: bolumler)
        sablon.tabTitle = "Sureler"
        sablon.tabImage = UIImage(systemName: "book.fill")
        return sablon
    }

    private func karilerSekmesiOlustur() -> CPListTemplate {
        let sablon = CPListTemplate(title: "Kâriler", sections: karilerBolumleri())
        sablon.tabTitle = "Kâriler"
        sablon.tabImage = UIImage(systemName: "mic.fill")
        return sablon
    }

    private func karilerBolumleri() -> [CPListSection] {
        let seciliId = KuranCalar.shared.seciliKariId()
        let ogeler: [CPListItem] = KuranVerisi.kariler.map { kari in
            let oge = CPListItem(text: kari.ad, detailText: nil)
            oge.setAccessoryImage(kari.id == seciliId ? UIImage(systemName: "checkmark") : nil)
            oge.handler = { [weak self] _, tamamlama in
                UserDefaults.standard.set(kari.id, forKey: KuranCalar.seciliKariAnahtari)
                if let self = self {
                    self.karilerListesi?.updateSections(self.karilerBolumleri())
                }
                tamamlama()
            }
            return oge
        }
        return [CPListSection(items: ogeler)]
    }

    private func sonDinlenenlerSekmesiOlustur() -> CPListTemplate {
        let sablon = CPListTemplate(title: "Son dinlenenler", sections: sonDinlenenlerBolumleri())
        sablon.tabTitle = "Son dinlenenler"
        sablon.tabImage = UIImage(systemName: "clock.fill")
        sablon.emptyViewTitleVariants = ["Henüz dinleme yok"]
        sablon.emptyViewSubtitleVariants = ["Dinlediğiniz sureler burada görünür"]
        return sablon
    }

    private func sonDinlenenlerBolumleri() -> [CPListSection] {
        let dil = RavzaDil.aktif
        let kayitlar = KuranCalar.shared.sonDinlenenler()
        if kayitlar.isEmpty {
            return []
        }

        let ogeler: [CPListItem] = kayitlar.compactMap { kayit in
            guard let sure = KuranVerisi.sure(no: kayit.sure) else { return nil }
            let kariAd = KuranVerisi.kari(id: kayit.kari)?.ad ?? KuranVerisi.varsayilanKari.ad
            let oge = CPListItem(text: "\(sure.no). \(sure.ad(dil: dil))", detailText: kariAd)
            oge.handler = { [weak self] _, tamamlama in
                KuranCalar.shared.cal(sure: kayit.sure, kari: kayit.kari)
                self?.nowPlayingGoster()
                tamamlama()
            }
            return oge
        }

        return [CPListSection(items: ogeler)]
    }

    private func nowPlayingGoster() {
        guard let denetleyici = arayuzDenetleyicisi else { return }
        if denetleyici.topTemplate === CPNowPlayingTemplate.shared {
            return
        }
        if denetleyici.templates.contains(where: { $0 === CPNowPlayingTemplate.shared }) {
            denetleyici.pop(to: CPNowPlayingTemplate.shared, animated: true, completion: nil)
        } else {
            denetleyici.pushTemplate(CPNowPlayingTemplate.shared, animated: true, completion: nil)
        }
    }
}
