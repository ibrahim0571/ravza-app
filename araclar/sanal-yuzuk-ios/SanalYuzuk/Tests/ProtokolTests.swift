import Foundation
import XCTest
@testable import SanalYuzuk

/// `Protokol.swift` içindeki cevap üretiminin Android ile aynı olduğunu doğrular.
final class ProtokolTests: XCTestCase {

    func testP01SaatOnayi() {
        var d = Durum()
        XCTAssertEqual(Protokol.cevap("P01,0,0", &d), "Q01,1")
    }

    func testP02PilDurumuVeKademeSiniri() {
        var d = Durum()
        d.pil = 2
        XCTAssertEqual(
            Protokol.cevap("P02", &d),
            "Q02,0,2,V1.0.0,20260101,3900,Sanal"
        )

        d.pil = 9
        XCTAssertEqual(
            Protokol.cevap("P02", &d),
            "Q02,0,4,V1.0.0,20260101,3900,Sanal"
        )

        d.pil = -3
        XCTAssertEqual(
            Protokol.cevap("P02", &d),
            "Q02,0,0,V1.0.0,20260101,3900,Sanal"
        )
    }

    func testP12SakliSayilar() {
        var d = Durum()
        d.sayac = 41
        d.gorev = 8
        d.bugun = 17
        XCTAssertEqual(Protokol.cevap("P12,0", &d), "Q12,0,41,8,17,0")
    }

    func testP13AyarlarOnayi() {
        var d = Durum()
        XCTAssertEqual(Protokol.cevap("P13,0", &d), "Q13,0")
    }

    func testP07GelenTickYankilanir() {
        var d = Durum()
        d.sayac = 5
        d.gorev = 2
        d.bugun = 5
        let cevap = Protokol.cevap("P07,0,1700000123", &d)
        XCTAssertEqual(cevap, "Q07,5,1700000123,1,2,0,0,5,0")
        XCTAssertEqual(d.sonTick, "1700000123")
    }

    func testP07TickYoksaSonTickKullanilir() {
        var d = Durum()
        d.sonTick = "1700000999"
        let cevap = Protokol.cevap("P07", &d)
        XCTAssertEqual(cevap, "Q07,0,1700000999,1,0,0,0,0,0")
        XCTAssertEqual(d.sonTick, "1700000999")
    }

    func testP37CihazBilgisi() {
        var d = Durum()
        d.pil = 3
        XCTAssertEqual(
            Protokol.cevap("P37,0", &d),
            "Q37,0,0,3,0,0,V1.0.0,Sanal"
        )
    }

    func testBilinmeyenKomutlar() {
        var d = Durum()
        XCTAssertEqual(Protokol.cevap("P99,1", &d), "Q99,0")
        XCTAssertEqual(Protokol.cevap("ABC", &d), "")
        XCTAssertEqual(Protokol.cevap("P0", &d), "")
    }

    func testDokunSayaciArttirirVe33teSifirlanir() {
        var d = Durum()
        for i in 1...33 {
            _ = Protokol.dokun(&d, tick: "1700000000")
            XCTAssertEqual(d.sayac, i)
            XCTAssertEqual(d.bugun, i)
        }
        XCTAssertEqual(d.sayac, 33)
        XCTAssertEqual(d.gorev, 0)

        _ = Protokol.dokun(&d, tick: "1700000001")
        XCTAssertEqual(d.sayac, 34)
        XCTAssertEqual(d.gorev, 1)
    }

    func testZamanBicimiSaniye() {
        let an = Date(timeIntervalSince1970: 1_700_000_123)
        XCTAssertEqual(Protokol.zaman(an), "1700000123")
    }
}
