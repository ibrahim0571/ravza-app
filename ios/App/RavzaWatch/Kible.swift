import CoreLocation
import SwiftUI

@MainActor
final class KibleKonumYoneticisi: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var pusulaAcisi: Double = 0
    @Published var lat: Double?
    @Published var lon: Double?

    private let manager = CLLocationManager()

    override init() {
        super.init()
        if UserDefaults.standard.object(forKey: SaatApi.keyLat) != nil,
           UserDefaults.standard.object(forKey: SaatApi.keyLon) != nil {
            lat = UserDefaults.standard.double(forKey: SaatApi.keyLat)
            lon = UserDefaults.standard.double(forKey: SaatApi.keyLon)
        }
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.headingFilter = 2
    }

    func baslat() {
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    func durdur() {
        manager.stopUpdatingHeading()
        manager.stopUpdatingLocation()
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in
            self.lat = loc.coordinate.latitude
            self.lon = loc.coordinate.longitude
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let aci = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        guard aci >= 0 else { return }
        Task { @MainActor in
            self.pusulaAcisi = aci
        }
    }
}

struct KibleView: View {
    @EnvironmentObject private var baglanti: Baglanti
    @StateObject private var konum = KibleKonumYoneticisi()

    private let koyuYesil = Color(red: 0x0E / 255.0, green: 0x6B / 255.0, blue: 0x58 / 255.0)
    private let altin = Color(red: 0xE9 / 255.0, green: 0xC4 / 255.0, blue: 0x6A / 255.0)

    var body: some View {
        let dil = Dil.getir(baglanti.dilKodu)
        let etkinLat = konum.lat ?? baglanti.lat
        let etkinLon = konum.lon ?? baglanti.lon

        VStack(spacing: 8) {
            Text(dil.kible)
                .font(.caption2)
                .foregroundColor(altin)

            if let yLat = etkinLat, let yLon = etkinLon {
                let kibleAcisi = kibleHesapla(lat: yLat, lon: yLon)
                let fark = ((kibleAcisi - konum.pusulaAcisi + 540).truncatingRemainder(dividingBy: 360)) - 180
                let hizali = abs(fark) <= 5

                ZStack {
                    Circle()
                        .stroke(hizali ? altin : koyuYesil, lineWidth: hizali ? 4 : 3)
                        .frame(width: 96, height: 96)

                    Image(systemName: "location.north.fill")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(hizali ? altin : Color(red: 0xF3 / 255.0, green: 0xCF / 255.0, blue: 0x7A / 255.0))
                        .rotationEffect(.degrees(fark))
                }

                Text("\(Int(kibleAcisi.rounded()))°")
                    .font(.headline)
                    .foregroundColor(hizali ? altin : .white)
            } else {
                Text(dil.girisYap)
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }
        }
        .onAppear { konum.baslat() }
        .onDisappear { konum.durdur() }
    }

    private func kibleHesapla(lat: Double, lon: Double) -> Double {
        let lat1 = lat * .pi / 180
        let lon1 = lon * .pi / 180
        let lat2 = 21.4225 * .pi / 180
        let lon2 = 39.8262 * .pi / 180
        let dLon = lon2 - lon1
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }
}
