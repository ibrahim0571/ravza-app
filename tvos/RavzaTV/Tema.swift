//
//  Tema.swift
//  RavzaTV
//  Ortak Ravza tasarım dili (Vakit Panosu ile aynı): renkler, zemin, odak düğme stili, canlı kanallar.
//

import SwiftUI

extension Color {
    /// Altın vurgu #e9cf8f
    static let ravzaAltin = Color(red: 0xE9 / 255, green: 0xCF / 255, blue: 0x8F / 255)
    /// Koyu altın #d6b25e
    static let ravzaAltinKoyu = Color(red: 0xD6 / 255, green: 0xB2 / 255, blue: 0x5E / 255)
    /// En koyu zümrüt #061a13 (altın zemin üstü yazı)
    static let ravzaKoyu = Color(red: 0x06 / 255, green: 0x1A / 255, blue: 0x13 / 255)
    /// Kart dolgusu: beyaz %6
    static let ravzaCam = Color.white.opacity(0.06)
}

/// Zümrüt radyal arka plan #1d4a3a → #0c2a20 → #061a13
struct RavzaZemin: View {
    var body: some View {
        RadialGradient(
            colors: [Color(red: 0x1D / 255, green: 0x4A / 255, blue: 0x3A / 255),
                     Color(red: 0x0C / 255, green: 0x2A / 255, blue: 0x20 / 255),
                     .ravzaKoyu],
            center: UnitPoint(x: 0.35, y: 0.35), startRadius: 40, endRadius: 1300)
        .ignoresSafeArea()
    }
}

/// Kumanda odağında hafif büyüyen, gölgeli düğme stili
struct RavzaOdakButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        RavzaOdakEtiket(configuration: configuration)
    }
}

private struct RavzaOdakEtiket: View {
    let configuration: ButtonStyle.Configuration
    @Environment(\.isFocused) private var odakta
    var body: some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : (odakta ? 1.06 : 1))
            .shadow(color: odakta ? Color.ravzaAltin.opacity(0.35) : .clear, radius: 18)
            .animation(.easeOut(duration: 0.15), value: odakta)
    }
}

/// Hicri ay adları (Türkçe takvim adları; diğer dillerde API'nin Latin adı)
enum HicriAy {
    private static let tr = ["Muharrem", "Safer", "Rebiülevvel", "Rebiülahir", "Cemaziyelevvel", "Cemaziyelahir",
                             "Recep", "Şaban", "Ramazan", "Şevval", "Zilkade", "Zilhicce"]
    static func ad(_ no: Int, yedek: String) -> String {
        guard Dil.kod == "tr", (1...12).contains(no) else { return yedek }
        return tr[no - 1]
    }
}

/// Resmî canlı yayın kanalları (Suudi Yayın Kurumu, HLS)
enum Kanal: String, CaseIterable, Identifiable, Hashable {
    case mekke, medine
    var id: String { rawValue }
    var url: URL {
        switch self {
        case .mekke: return URL(string: "https://cdn-globecast.akamaized.net/live/eds/saudi_quran/hls_roku/index.m3u8")!
        case .medine: return URL(string: "https://cdn-globecast.akamaized.net/live/eds/saudi_sunnah/hls_roku/index.m3u8")!
        }
    }
    /// Dil.t anahtarı
    var dilAnahtari: String { rawValue }
}
