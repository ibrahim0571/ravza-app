import Network
import SwiftUI
import WatchKit

@MainActor
final class TesbihSenkron: ObservableObject {
    @Published var gonderiliyor = false
    private let monitor = NWPathMonitor()
    private var agVar = true
    private var aktifGorev: Task<Void, Never>?

    private let keyKuyruk = "ravza.saat.kuyruk"
    private let keyToplam = "ravza.saat.toplam"
    private let keyBekleyenAdet = "ravza.saat.bekleyen.adet"
    private let keyBekleyenReq = "ravza.saat.bekleyen.req"

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let bagli = path.status == .satisfied
            Task { @MainActor in
                self?.agVar = bagli
                if bagli { self?.gonder() }
            }
        }
        monitor.start(queue: DispatchQueue.global(qos: .utility))
    }

    deinit {
        monitor.cancel()
    }

    func gonder() {
        guard agVar, aktifGorev == nil else { return }
        let defaults = UserDefaults.standard
        let bekleyen = defaults.integer(forKey: keyBekleyenAdet)
        let kuyruk = defaults.integer(forKey: keyKuyruk)
        guard bekleyen > 0 || kuyruk > 0 else { return }
        guard let jeton = defaults.string(forKey: SaatApi.keyJeton), !jeton.isEmpty else { return }

        aktifGorev = Task { [weak self] in
            guard let self else { return }
            self.gonderiliyor = true
            defer {
                self.gonderiliyor = false
                self.aktifGorev = nil
            }

            while self.agVar {
                var paket = defaults.integer(forKey: self.keyBekleyenAdet)
                var reqId = defaults.string(forKey: self.keyBekleyenReq) ?? ""

                if paket <= 0 || reqId.isEmpty {
                    let mevcut = defaults.integer(forKey: self.keyKuyruk)
                    guard mevcut > 0 else { break }
                    paket = min(mevcut, 100)
                    reqId = UUID().uuidString
                    defaults.set(mevcut - paket, forKey: self.keyKuyruk)
                    defaults.set(paket, forKey: self.keyBekleyenAdet)
                    defaults.set(reqId, forKey: self.keyBekleyenReq)
                }

                let sonuc = await SaatApi.tesbihGonder(adet: paket, requestId: reqId)
                if sonuc.ok {
                    defaults.set(0, forKey: self.keyBekleyenAdet)
                    defaults.set("", forKey: self.keyBekleyenReq)
                    if let t = sonuc.toplam {
                        defaults.set(t, forKey: self.keyToplam)
                    }
                } else {
                    break
                }
            }
        }
    }
}

struct TesbihView: View {
    @AppStorage("ravza.saat.sayac") private var sayac: Int = 0
    @AppStorage("ravza.saat.kuyruk") private var kuyruk: Int = 0
    @AppStorage("ravza.saat.toplam") private var toplam: Int = 0
    @AppStorage("ravza.saat.bekleyen.adet") private var bekleyen: Int = 0

    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var baglanti: Baglanti
    @StateObject private var senkron = TesbihSenkron()

    private let koyuYesil = Color(red: 0x0E / 255.0, green: 0x6B / 255.0, blue: 0x58 / 255.0)
    private let altin = Color(red: 0xE9 / 255.0, green: 0xC4 / 255.0, blue: 0x6A / 255.0)

    var body: some View {
        let dil = Dil.getir(baglanti.dilKodu)
        let bekleyenToplam = kuyruk + bekleyen

        VStack(spacing: 8) {
            Text(baglanti.jetonVar && toplam > 0 ? "\(dil.tesbih) · \(toplam)" : dil.tesbih)
                .font(.caption2)
                .foregroundColor(altin)
                .lineLimit(1)

            Button {
                sayac += 1
                kuyruk += 1
                if sayac % 100 == 0 || sayac % 99 == 0 || sayac % 33 == 0 {
                    WKInterfaceDevice.current().play(.success)
                } else {
                    WKInterfaceDevice.current().play(.click)
                }
                if baglanti.jetonVar {
                    senkron.gonder()
                }
            } label: {
                Text("\(sayac)")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(width: 112, height: 112)
                    .background(Circle().fill(koyuYesil))
                    .overlay(Circle().stroke(altin, lineWidth: 2))
            }
            .buttonStyle(.plain)

            if !baglanti.jetonVar {
                Text(dil.girisYap)
                    .font(.system(size: 10))
                    .foregroundColor(altin)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            } else if senkron.gonderiliyor || bekleyenToplam > 0 {
                Text("\(dil.gonderiliyor) (\(bekleyenToplam))")
                    .font(.system(size: 10))
                    .foregroundColor(altin.opacity(0.9))
            } else {
                Button(dil.sifirla) {
                    sayac = 0
                }
                .font(.caption2)
                .tint(koyuYesil)
            }
        }
        .padding(.horizontal, 6)
        .onChange(of: scenePhase) { _, yeni in
            if yeni == .active && baglanti.jetonVar {
                senkron.gonder()
            }
        }
        .onChange(of: baglanti.jeton) { _, _ in
            if baglanti.jetonVar {
                senkron.gonder()
            }
        }
        .onAppear {
            if baglanti.jetonVar {
                senkron.gonder()
            }
        }
    }
}
