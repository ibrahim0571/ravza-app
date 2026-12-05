import SwiftUI

struct VakitView: View {
    @EnvironmentObject private var baglanti: Baglanti
    @State private var vakit: VakitYanit?

    private let koyuYesil = Color(red: 0x0E / 255.0, green: 0x6B / 255.0, blue: 0x58 / 255.0)
    private let altin = Color(red: 0xE9 / 255.0, green: 0xC4 / 255.0, blue: 0x6A / 255.0)
    private let kartZemin = Color(red: 0x0D / 255.0, green: 0x2E / 255.0, blue: 0x26 / 255.0)

    var body: some View {
        let dil = Dil.getir(baglanti.dilKodu)
        let sonraki = vakit.flatMap { SaatApi.sonrakiVakit($0, dil: dil) }
        let satirlar = vakit?.satirlar(dil: dil) ?? []

        List {
            Section {
                VStack(alignment: .center, spacing: 2) {
                    Text(dil.sonrakiVakit)
                        .font(.caption2)
                        .foregroundColor(altin)
                    if let s = sonraki {
                        Text("\(s.ad) \(s.saat)")
                            .font(.headline)
                            .foregroundColor(.white)
                        Text(s.hedefTarih, style: .timer)
                            .font(.caption)
                            .foregroundColor(altin)
                    } else {
                        Text("--:--")
                            .font(.headline)
                            .foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            ForEach(satirlar) { satir in
                let aktif = sonraki?.ad == satir.ad
                HStack {
                    Text(satir.ad)
                        .foregroundColor(aktif ? altin : .white)
                        .font(.footnote)
                    Spacer()
                    Text(satir.saat)
                        .foregroundColor(.white)
                        .font(.footnote.weight(.semibold))
                }
                .listRowBackground(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(aktif ? koyuYesil : kartZemin)
                )
            }
        }
        .task(id: "\(baglanti.dilKodu)-\(baglanti.jeton)") {
            vakit = await SaatApi.vakitleriGetir()
        }
    }
}

struct AnaSayfaView: View {
    @EnvironmentObject private var baglanti: Baglanti

    var body: some View {
        let dil = Dil.getir(baglanti.dilKodu)
        TabView {
            TesbihView()
            VakitView()
            KibleView()
        }
        .tabViewStyle(.verticalPage)
        .environment(\.layoutDirection, dil.rtl ? .rightToLeft : .leftToRight)
    }
}

@main
struct RavzaWatchApp: App {
    @StateObject private var baglanti = Baglanti()

    var body: some Scene {
        WindowGroup {
            AnaSayfaView()
                .environmentObject(baglanti)
        }
    }
}
