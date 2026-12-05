import SwiftUI
import WidgetKit

struct VakitGirdi: TimelineEntry {
    let date: Date
    let ad: String
    let saat: String
    let hedefTarih: Date
    let baslik: String
}

struct VakitSaglayici: TimelineProvider {
    func placeholder(in context: Context) -> VakitGirdi {
        let dil = Dil.getir()
        return VakitGirdi(
            date: Date(),
            ad: dil.ogle,
            saat: "12:41",
            hedefTarih: Date().addingTimeInterval(2400),
            baslik: dil.sonrakiVakit
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (VakitGirdi) -> Void) {
        Task {
            let dil = Dil.getir()
            if let vakit = await SaatApi.vakitleriGetir(),
               let s = SaatApi.sonrakiVakit(vakit, dil: dil) {
                completion(VakitGirdi(date: Date(), ad: s.ad, saat: s.saat, hedefTarih: s.hedefTarih, baslik: dil.sonrakiVakit))
            } else {
                completion(placeholder(in: context))
            }
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VakitGirdi>) -> Void) {
        Task {
            let dil = Dil.getir()
            let simdi = Date()
            guard let vakit = await SaatApi.vakitleriGetir() else {
                let yedek = VakitGirdi(
                    date: simdi,
                    ad: dil.ogle,
                    saat: "--:--",
                    hedefTarih: simdi.addingTimeInterval(900),
                    baslik: dil.sonrakiVakit
                )
                completion(Timeline(entries: [yedek], policy: .after(simdi.addingTimeInterval(900))))
                return
            }

            let cal = Calendar.current
            let satirlar = vakit.satirlar(dil: dil)
            var anlar: [Date] = [simdi]
            for satir in satirlar {
                if let t = SaatApi.tarihCoz(satir.saat, gun: simdi, cal: cal), t > simdi {
                    anlar.append(t.addingTimeInterval(1))
                }
            }

            var girdiler: [VakitGirdi] = []
            for an in anlar.prefix(6) {
                if let s = SaatApi.sonrakiVakit(vakit, dil: dil, simdi: an) {
                    girdiler.append(VakitGirdi(date: an, ad: s.ad, saat: s.saat, hedefTarih: s.hedefTarih, baslik: dil.sonrakiVakit))
                }
            }
            while girdiler.count < 6, let son = girdiler.last {
                let sonrakiAn = son.hedefTarih.addingTimeInterval(1)
                if let s = SaatApi.sonrakiVakit(vakit, dil: dil, simdi: sonrakiAn) {
                    girdiler.append(VakitGirdi(date: sonrakiAn, ad: s.ad, saat: s.saat, hedefTarih: s.hedefTarih, baslik: dil.sonrakiVakit))
                } else {
                    break
                }
            }

            completion(Timeline(entries: girdiler, policy: .atEnd))
        }
    }
}

struct VakitKomplikasyonGorunum: View {
    @Environment(\.widgetFamily) private var family
    let entry: VakitGirdi

    private let altin = Color(red: 0xE9 / 255.0, green: 0xC4 / 255.0, blue: 0x6A / 255.0)

    var body: some View {
        switch family {
        case .accessoryCircular:
            VStack(spacing: 1) {
                Text(entry.ad)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(altin)
                    .lineLimit(1)
                Text(entry.hedefTarih, style: .timer)
                    .font(.system(size: 11, weight: .bold))
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
            }
            .containerBackground(.clear, for: .widget)

        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.baslik)
                    .font(.system(size: 10))
                    .foregroundColor(altin)
                    .lineLimit(1)
                Text("\(entry.ad) \(entry.saat)")
                    .font(.system(size: 14, weight: .bold))
                    .lineLimit(1)
                Text(entry.hedefTarih, style: .timer)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(altin)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(.clear, for: .widget)

        case .accessoryInline:
            ViewThatFits {
                Text("\(entry.ad) \(entry.saat) · ") + Text(entry.hedefTarih, style: .timer)
                Text("\(entry.ad) \(entry.saat)")
            }
            .containerBackground(.clear, for: .widget)

        default:
            Text("\(entry.ad) \(entry.saat)")
                .containerBackground(.clear, for: .widget)
        }
    }
}

@main
struct RavzaWatchKomplikasyon: Widget {
    let kind: String = "RavzaWatchKomplikasyon"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VakitSaglayici()) { entry in
            VakitKomplikasyonGorunum(entry: entry)
        }
        .configurationDisplayName("Ravza")
        .description("Sonraki namaz vakti")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}
