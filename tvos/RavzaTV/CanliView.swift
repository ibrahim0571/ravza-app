//
//  CanliView.swift
//  RavzaTV
//
//  Kâbe / Ravza canlı yayın ekranı (Mekke · Kur'an TV & Medine · Sünnet TV).
//  Yalnız SwiftUI + AVKit (VideoPlayer / AVPlayer) kullanılır.
//

import SwiftUI
import AVKit

struct CanliView: View {
    @State private var kanal: Kanal = .mekke
    @State private var oynatici = AVPlayer(url: Kanal.mekke.url)

    // Seçili kanal: altın dolgu.
    private var seciliRenk: Color { .ravzaAltin }

    var body: some View {
        VStack(spacing: 24) {
            // Kanal geçiş düğmeleri (kumanda ile odaklanabilir).
            HStack(spacing: 20) {
                kanalDugmesi(.mekke)
                kanalDugmesi(.medine)
            }

            // Canlı akış: 16:9, köşe 28.
            VideoPlayer(player: oynatici)
                .aspectRatio(16 / 9, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(Color.ravzaAltin.opacity(0.25), lineWidth: 1)
                )
                .id(kanal)                       // Kanal değişince yeniden bağlan.
                .onAppear { oynatici.play() }    // Oynatıcı bu görünümle yeniden kurulur.
                .onDisappear { oynatici.pause() }

            // Alt yazı (resmî kaynak bilgisi).
            Text(Dil.t("resmi_yayin"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 40)
        .padding(.vertical, 28)
        .background(RavzaZemin())
        .onDisappear { oynatici.pause() }
    }

    /// Bir kanal için odaklanabilir geçiş düğmesi.
    private func kanalDugmesi(_ hedef: Kanal) -> some View {
        let secili = (hedef == kanal)
        return Button {
            kanalDegistir(hedef)
        } label: {
            Text(Dil.t(hedef.dilAnahtari))
                .font(.system(size: 20, weight: .semibold, design: .serif))
                .foregroundStyle(secili ? Color.ravzaKoyu : .white)
                .padding(.horizontal, 32)
                .padding(.vertical, 12)
                .background {
                    if secili {
                        Capsule().fill(Color.ravzaAltin)
                    } else {
                        Capsule().fill(Color.ravzaCam).strokeBorder(Color.ravzaAltin.opacity(0.25), lineWidth: 1)
                    }
                }
                .padding(8)                      // Odak halkası için taşma payı.
        }
        .buttonStyle(RavzaOdakButtonStyle())
        .accessibilityLabel(Dil.t(hedef.dilAnahtari))
    }

    /// Kanal değiştir: oynatıcıya yeni HLS akışını bağla ve yeniden başlat.
    private func kanalDegistir(_ yeni: Kanal) {
        guard yeni != kanal else { return }
        kanal = yeni
        oynatici.replaceCurrentItem(with: AVPlayerItem(url: yeni.url))
        oynatici.play()
    }
}

#Preview {
    CanliView()
}
