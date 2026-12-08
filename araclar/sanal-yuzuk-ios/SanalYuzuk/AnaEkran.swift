import SwiftUI

/// Deneme ekranı: büyük "Dokun" düğmesi, durum satırı ve son 30 günlük satırı.
struct AnaEkran: View {
    @ObservedObject var yuzuk: SanalYuzuk

    private var durumSatiri: String {
        let reklam = yuzuk.reklamAktif ? "açık" : "kapalı"
        let komut = yuzuk.sonKomut.isEmpty ? "-" : yuzuk.sonKomut
        return "Reklam: \(reklam) · Bağlı merkez: \(yuzuk.bagliMerkezSayisi) · "
            + "Sayaç: \(yuzuk.sayac) · Son komut: \(komut)"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("\(yuzuk.sayac)")
                    .font(.system(size: 72, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .accessibilityLabel("Sayaç \(yuzuk.sayac)")

                Text(durumSatiri)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                Button {
                    yuzuk.dokun()
                } label: {
                    Text("Dokun")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .frame(maxWidth: .infinity, minHeight: 120)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                HStack(spacing: 12) {
                    Button("33 dokun") {
                        yuzuk.dokun(n: 33, araMs: 300)
                    }
                    .buttonStyle(.bordered)

                    Button("Kop") {
                        yuzuk.kop()
                    }
                    .buttonStyle(.bordered)
                    .tint(.orange)

                    Button("Sıfırla") {
                        yuzuk.sifirla()
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Günlük (son 30 satır)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    List(yuzuk.gunluk.indices, id: \.self) { i in
                        Text(yuzuk.gunluk[i])
                            .font(.system(.caption, design: .monospaced))
                    }
                    .listStyle(.plain)
                }
            }
            .padding(.horizontal)
            .padding(.top)
            .navigationTitle("Sanal Yüzük")
        }
    }
}
