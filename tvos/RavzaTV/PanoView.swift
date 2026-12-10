//  PanoView.swift
//  RavzaTV
//  Vakit panosu: Ravza tasarımı (zümrüt/altın), saniyelik saat, sıradaki vakit + ilerleme, 6 vakit kartı, şehir seçimi.

import SwiftUI

struct PanoView: View {
    @EnvironmentObject private var veri: VeriServisi

    @State private var sehirSecimAcik = false

    // Ravza altın vurgusu
    private let altin = Color(red: 0xE9/255.0, green: 0xCF/255.0, blue: 0x8F/255.0)

    var body: some View {
        ZStack {
            // Koyu zümrüt radyal arka plan (#1d4a3a → #0c2a20 → #061a13)
            ZumeRadialArkaplan()
                .ignoresSafeArea()

            // İçerik: TimelineView(.periodic) ile saniyelik güncelleme
            TimelineView(.periodic(from: .now, by: 1)) { zaman in
                let simdi = zaman.date
                let kalan = KalanSure.hesapla(veri.vakitler ?? NamazCevap.bos(), simdi: simdi)
                let ilerleme = hesapIlerleme(kalan: kalan, simdi: simdi)

                VStack(spacing: 12) {
                    // Üst satır: konum + hicri + miladi tarih + şehir seç + çevrimdışı
                    ustBilgi()

                    Spacer(minLength: 0)

                    // Dev saat
                    saatGorunumu(simdi: simdi)

                    // Sıradaki vakit + kalan + ilerleme
                    if let k = kalan {
                        siradaki(kalan: k, ilerleme: ilerleme)
                    } else {
                        bosVakitUyarisi()
                    }

                    Spacer(minLength: 0)

                    // 6 vakit kartı (yatay)
                    vakitKartlari(siradakiAd: kalan?.ad)

                    Spacer(minLength: 4)
                }
                .padding(.horizontal, 76)
                .padding(.vertical, 38)
            }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            Task { await veri.yenile() }
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .sheet(isPresented: $sehirSecimAcik) {
            SehirSecimView(secili: veri.seciliSehir) { sehir in
                veri.sehirDegistir(sehir)
                sehirSecimAcik = false
            }
        }
    }

    // MARK: - Üst bilgi satırı

    private func ustBilgi() -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                // Konum
                Label(veri.seciliSehir.ad, systemImage: "mappin.and.ellipse")
                    .font(.system(size: 24, weight: .semibold, design: .serif))
                    .foregroundStyle(altin)

                // Hicri tarih (ör. "01 Receb 1448")
                if let cev = veri.vakitler {
                    Text(hicriMetin(cev))
                        .font(.system(size: 32, weight: .medium, design: .serif))
                        .foregroundStyle(.white.opacity(0.92))
                }

                // Miladi tarih
                Text(miladiMetin())
                    .font(.system(size: 20, weight: .regular, design: .serif))
                    .foregroundStyle(.white.opacity(0.62))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 10) {
                // Şehir seç düğmesi
                Button {
                    sehirSecimAcik = true
                } label: {
                    Label(Dil.t("sehir_sec"), systemImage: "mappin.circle.fill")
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                        .foregroundStyle(altin)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                                        .strokeBorder(altin.opacity(0.25), lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)
                .focusable(true)
                .focusEffectDisabled(false)

                // Çevrimdışı etiketi
                if veri.cevrimdisi {
                    Label(Dil.t("cevrimdisi"), systemImage: "wifi.slash")
                        .font(.system(size: 14, weight: .medium, design: .serif))
                        .foregroundStyle(.orange.opacity(0.9))
                }
            }
        }
    }

    // MARK: - Dev saat

    private func saatGorunumu(simdi: Date) -> some View {
        let fmt = DateComponentsFormatter()
        fmt.allowedUnits = [.hour, .minute]
        fmt.zeroFormattingBehavior = .pad
        let (saat, dk) = saatParcalari(simdi)

        return HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text("\(saat)")
                .font(.system(size: 188, weight: .medium, design: .serif))
                .monospacedDigit()
                .foregroundStyle(.white)
                .minimumScaleFactor(0.5)

            Text(":")
                .font(.system(size: 168, weight: .medium, design: .serif))
                .foregroundStyle(.white.opacity(0.5))
                .padding(.horizontal, 2)

            Text("\(dk)")
                .font(.system(size: 188, weight: .medium, design: .serif))
                .monospacedDigit()
                .foregroundStyle(.white)
                .minimumScaleFactor(0.5)

            // Küçük altın saniye
            Text(" \(saniye(simdi))")
                .font(.system(size: 58, weight: .medium, design: .serif))
                .monospacedDigit()
                .foregroundStyle(altin)
                .padding(.leading, 10)
        }
        .lineLimit(1)
        .fixedSize()
        // Saat her dilde soldan sağa (Arapça/Urduca'da ayna olmasın)
        .environment(\.layoutDirection, .leftToRight)
    }

    // MARK: - Sıradaki vakit

    private func siradaki(kalan: KalanSure, ilerleme: Double) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Text(Dil.t("siradaki"))
                    .font(.system(size: 24, weight: .regular, design: .serif))
                    .foregroundStyle(.white.opacity(0.62))
                Text(Dil.t(kalan.ad))
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .foregroundStyle(altin)
                Text("·")
                    .foregroundStyle(.white.opacity(0.35))
                Text(Dil.t("kalan"))
                    .font(.system(size: 24, weight: .regular, design: .serif))
                    .foregroundStyle(.white.opacity(0.62))
                Text(kalanSuresiMetni(kalan.kalan))
                    .font(.system(size: 26, weight: .bold, design: .serif))
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }

            // İlerleme çubuğu
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.08))

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [altin.opacity(0.6), altin],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(min(max(ilerleme, 0), 1)))
                        .animation(.linear(duration: 1), value: ilerleme)
                }
            }
            .frame(height: 10)
        }
        .frame(maxWidth: 1000)
    }

    // MARK: - 6 vakit kartı (yatay)

    private func vakitKartlari(siradakiAd: String?) -> some View {
        // 6 kart: Sabah, Güneş, Öğle, İkindi, Akşam, Yatsı (İmsak hariç)
        let diz = [
            ("imsak",  \NamazCevap.Timings.Fajr),
            ("gunes",  \NamazCevap.Timings.Sunrise),
            ("ogle",   \NamazCevap.Timings.Dhuhr),
            ("ikindi", \NamazCevap.Timings.Asr),
            ("aksam",  \NamazCevap.Timings.Maghrib),
            ("yatsi",  \NamazCevap.Timings.Isha)
        ]

        return HStack(spacing: 18) {
            ForEach(diz, id: \.0) { ad, kp in
                vakitKart(
                    ad: ad,
                    saat: veri.vakitler?.timings[keyPath: kp] ?? "--:--",
                    siradakiMi: siradakiAd == ad
                )
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func vakitKart(ad: String, saat: String, siradakiMi: Bool) -> some View {
        VStack(spacing: 8) {
            Text(Dil.t(ad))
                .font(.system(size: 20, weight: .semibold, design: .serif))
                .foregroundStyle(siradakiMi ? Color(hex: 0x0C2A20) : .white.opacity(0.82))

            Text(saat)
                .font(.system(size: 34, weight: .bold, design: .serif))
                .monospacedDigit()
                .foregroundStyle(siradakiMi ? Color(hex: 0x0C2A20) : altin)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(siradakiMi
                      ? AnyShapeStyle(LinearGradient(colors: [altin, altin.opacity(0.85)],
                                                     startPoint: .top, endPoint: .bottom))
                      : AnyShapeStyle(Color.white.opacity(0.06)))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(siradakiMi ? altin : altin.opacity(0.25), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    // MARK: - Hesaplar / yardımcılar

    private func hesapIlerleme(kalan: KalanSure?, simdi: Date) -> Double {
        guard let k = kalan else { return 0 }
        // Geçmiş vaktin başlangıcından bugüne kalan dilim = kalan'dan küçük bir referans
        // Basit yaklaşım: önceki vakit = şu anın 1 vakit öncesine denk gelen başlangıç.
        // Kalan dilim referansı için (vakit - baslangic) kullanırız; İmsak için 0→vakit.
        let dilim = k.vakit.timeIntervalSince(k.baslangic)
        let gecen = simdi.timeIntervalSince(k.baslangic)
        guard dilim > 0 else { return 0 }
        return min(max(gecen / dilim, 0), 1)
    }

    private func hicriMetin(_ cev: NamazCevap) -> String {
        let h = cev.date.hijri
        // Ay adını dilde çevir, yoksa API'deki "en" adını kullan.
        let ayAd = Dil.rtl ? h.month.ar : HicriAy.ad(h.month.number, yedek: h.month.en)
        return "\(h.day) \(ayAd) \(h.year)"
    }

    private func miladiMetin() -> String {
        let f = DateFormatter()
        f.dateStyle = .long
        f.timeStyle = .none
        f.locale = Locale.current
        return f.string(from: Date())
    }

    private func saatParcalari(_ d: Date) -> (saat: String, dk: String) {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: veri.vakitler?.tz ?? "Europe/Istanbul") ?? .current
        let b = c.component(.hour, from: d)
        let m = c.component(.minute, from: d)
        return (String(format: "%02d", b), String(format: "%02d", m))
    }

    private func saniye(_ d: Date) -> String {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: veri.vakitler?.tz ?? "Europe/Istanbul") ?? .current
        return String(format: "%02d", c.component(.second, from: d))
    }

    private func kalanSuresiMetni(_ interval: TimeInterval) -> String {
        let t = Int(max(0, interval))
        return String(format: "%02d:%02d:%02d", t / 3600, (t % 3600) / 60, t % 60)
    }

    private func bosVakitUyarisi() -> some View {
        Text(Dil.t("yukleniyor"))
            .font(.system(size: 24, weight: .regular, design: .serif))
            .foregroundStyle(.white.opacity(0.62))
    }
}

// MARK: - Sehir Secim Sheet (12 şehir)

private struct SehirSecimView: View {
    let secili: Sehir
    let sec: (Sehir) -> Void
    @EnvironmentObject private var veri: VeriServisi

    private let altin = Color(red: 0xE9/255.0, green: 0xCF/255.0, blue: 0x8F/255.0)

    var body: some View {
        ZStack {
            ZumeRadialArkaplan().ignoresSafeArea()

            VStack(alignment: .leading, spacing: 24) {
                Text(Dil.t("sehir_sec"))
                    .font(.system(size: 40, weight: .bold, design: .serif))
                    .foregroundStyle(altin)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 16)], spacing: 16) {
                    ForEach(Sehirler.tumu) { sehir in
                        Button {
                            sec(sehir)
                        } label: {
                            HStack {
                                Text(sehir.ad)
                                    .font(.system(size: 26, weight: .semibold, design: .serif))
                                Spacer()
                                if sehir == secili {
                                    Image(systemName: "checkmark.seal.fill")
                                        .foregroundStyle(altin)
                                }
                            }
                            .foregroundStyle(sehir == secili ? Color(hex: 0x0C2A20) : .white)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .fill(sehir == secili
                                          ? AnyShapeStyle(altin)
                                          : AnyShapeStyle(Color.white.opacity(0.06)))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .strokeBorder(altin.opacity(0.25), lineWidth: 1)
                            )
                            .focusable(true)
                        }
                        .buttonStyle(.plain)
                    }
                }
                Spacer()
            }
            .padding(56)
        }
    }
}

// MARK: - Zümrüt radyal arka plan

struct ZumeRadialArkaplan: View {
    var body: some View {
        RadialGradient(
            colors: [
                Color(hex: 0x1D4A3A),
                Color(hex: 0x0C2A20),
                Color(hex: 0x061A13)
            ],
            center: UnitPoint(x: 0.5, y: 0.35),
            startRadius: 40,
            endRadius: 1100
        )
    }
}

// MARK: - Renk hex yardımcısı

private extension Color {
    init(hex: UInt32) {
        self = Color(
            red:   Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue:  Double(hex & 0xFF) / 255.0,
            opacity: 1
        )
    }
}
