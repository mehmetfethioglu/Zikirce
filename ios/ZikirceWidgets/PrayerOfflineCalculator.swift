import Foundation

/// Çevrimdışı Türkiye illeri koordinat tablosu ve astronomik namaz vakti hesaplayıcı.
enum PrayerOfflineCalculator {
    private static let cityCoordinates: [String: (Double, Double)] = [
        "Adana": (37.0000, 35.3213), "Adıyaman": (37.7648, 38.2786), "Afyonkarahisar": (38.7507, 30.5567),
        "Ağrı": (39.7191, 43.0503), "Aksaray": (38.3687, 34.0370), "Amasya": (40.6501, 35.8353),
        "Ankara": (39.9334, 32.8597), "Antalya": (36.8848, 30.7056), "Ardahan": (41.1105, 42.7022),
        "Artvin": (41.1828, 41.8183), "Aydın": (37.8560, 27.8416), "Balıkesir": (39.6484, 27.8826),
        "Bartın": (41.6344, 32.3375), "Batman": (37.8812, 41.1293), "Bayburt": (40.2552, 40.2249),
        "Bilecik": (40.1451, 29.9799), "Bingöl": (38.8853, 40.4983), "Bitlis": (38.4006, 42.1095),
        "Bolu": (40.7358, 31.6061), "Burdur": (37.7203, 30.2908), "Bursa": (40.1885, 29.0610),
        "Çanakkale": (40.1553, 26.4142), "Çankırı": (40.6013, 33.6134), "Çorum": (40.5506, 34.9556),
        "Denizli": (37.7765, 29.0864), "Diyarbakır": (37.9144, 40.2110), "Düzce": (40.8438, 31.1565),
        "Edirne": (41.6768, 26.5603), "Elazığ": (38.6810, 39.2264), "Erzincan": (39.7500, 39.5000),
        "Erzurum": (39.9056, 41.2658), "Eskişehir": (39.7767, 30.5206), "Gaziantep": (37.0662, 37.3833),
        "Giresun": (40.9128, 38.3895), "Gümüşhane": (40.4600, 39.4700), "Hakkari": (37.5833, 43.7333),
        "Hatay": (36.2023, 36.1613), "Iğdır": (39.9200, 44.0400), "Isparta": (37.7648, 30.5566),
        "İstanbul": (41.0082, 28.9784), "İzmir": (38.4192, 27.1287), "Kahramanmaraş": (37.5858, 36.9371),
        "Karabük": (41.2061, 32.6204), "Karaman": (37.1759, 33.2287), "Kars": (40.6013, 43.0975),
        "Kastamonu": (41.3887, 33.7827), "Kayseri": (38.7205, 35.4826), "Kırıkkale": (39.8468, 33.5153),
        "Kırklareli": (41.7355, 27.2252), "Kırşehir": (39.1425, 34.1709), "Kilis": (36.7184, 37.1212),
        "Kocaeli": (40.8533, 29.8815), "Konya": (37.8714, 32.4847), "Kütahya": (39.4167, 29.9833),
        "Malatya": (38.3552, 38.3095), "Manisa": (38.6191, 27.4289), "Mardin": (37.3212, 40.7245),
        "Mersin": (36.8121, 34.6415), "Muğla": (37.2153, 28.3636), "Muş": (38.7432, 41.5064),
        "Nevşehir": (38.6244, 34.7144), "Niğde": (37.9667, 34.6833), "Ordu": (40.9839, 37.8764),
        "Osmaniye": (37.0742, 36.2478), "Rize": (41.0201, 40.5234), "Sakarya": (40.7569, 30.3783),
        "Samsun": (41.2867, 36.3300), "Şanlıurfa": (37.1674, 38.7955), "Siirt": (37.9333, 41.9500),
        "Sinop": (42.0231, 35.1531), "Şırnak": (37.5164, 42.4594), "Sivas": (39.7477, 36.9934),
        "Tekirdağ": (40.9833, 27.5167), "Tokat": (40.3167, 36.5500), "Trabzon": (41.0027, 39.7168),
        "Tunceli": (39.1079, 39.5401), "Uşak": (38.6823, 29.4082), "Van": (38.5012, 43.3730),
        "Yalova": (40.6500, 29.2667), "Yozgat": (39.8181, 34.8147), "Zonguldak": (41.4564, 31.7987)
    ]

    static func calculateOfflineTimes(city: String, for date: Date) -> (imsak: String, gunes: String, ogle: String, ikindi: String, aksam: String, yatsi: String) {
        let coords = cityCoordinates[city] ?? (41.0082, 28.9784)
        let lat = coords.0
        let lng = coords.1

        let cal = Calendar(identifier: .gregorian)
        let dayOfYear = Double(cal.ordinality(of: .day, in: .year, for: date) ?? 1)
        let fractionalYear = (2.0 * Double.pi / 365.0) * (dayOfYear - 1.0)

        let eqt = 229.18 * (0.000075 + 0.001868 * cos(fractionalYear)
                - 0.032077 * sin(fractionalYear)
                - 0.014615 * cos(2.0 * fractionalYear)
                - 0.040849 * sin(2.0 * fractionalYear))

        let declination = 0.006918 - 0.399912 * cos(fractionalYear)
                + 0.070257 * sin(fractionalYear)
                - 0.006758 * cos(2.0 * fractionalYear)
                + 0.000907 * sin(2.0 * fractionalYear)
                - 0.002697 * cos(3.0 * fractionalYear)
                + 0.00148 * sin(3.0 * fractionalYear)

        let latRad = lat * Double.pi / 180.0
        let solarNoon = 12.0 + 3.0 - (lng / 15.0) - (eqt / 60.0)

        func hourAngle(_ zenithDeg: Double) -> Double {
            let zRad = zenithDeg * Double.pi / 180.0
            let c = min(1.0, max(-1.0, (cos(zRad) - sin(latRad) * sin(declination)) / (cos(latRad) * cos(declination))))
            return acos(c) * 180.0 / Double.pi
        }

        let hSunrise = hourAngle(90.833)
        let sunrise = solarNoon - (hSunrise / 15.0) - (7.0 / 60.0)
        let dhuhr = solarNoon + (5.0 / 60.0)
        let sunset = solarNoon + (hSunrise / 15.0) + (7.0 / 60.0)
        let fajr = solarNoon - (hourAngle(108.0) / 15.0)
        let isha = solarNoon + (hourAngle(107.0) / 15.0) + (2.0 / 60.0)

        let asrAngle = atan(1.0 / (1.0 + tan(abs(latRad - declination))))
        let cosHAsr = min(1.0, max(-1.0, (sin(asrAngle) - sin(latRad) * sin(declination)) / (cos(latRad) * cos(declination))))
        let hAsr = acos(cosHAsr) * 180.0 / Double.pi
        let asr = solarNoon + (hAsr / 15.0) + (4.0 / 60.0)

        func fmt(_ dec: Double) -> String {
            var h = Int(floor(dec))
            var m = Int(((dec - Double(h)) * 60.0).rounded())
            if m >= 60 {
                h += 1
                m -= 60
            }
            h = ((h % 24) + 24) % 24
            return String(format: "%02d:%02d", h, m)
        }

        return (fmt(fajr), fmt(sunrise), fmt(dhuhr), fmt(asr), fmt(sunset), fmt(isha))
    }

    static func hhmmToMinutes(_ hhmm: String) -> Int? {
        let clean = hhmm.split(separator: " ").first.map(String.init) ?? hhmm
        let parts = clean.split(separator: ":")
        guard parts.count >= 2,
              let h = Int(parts[0]),
              let m = Int(parts[1]) else { return nil }
        return h * 60 + m
    }

    static func applyDelta(_ targetRaw: String, apiRef: String?, offlineRef: String) -> String {
        guard let apiRef = apiRef,
              let tMin = hhmmToMinutes(targetRaw),
              let aMin = hhmmToMinutes(apiRef),
              let oMin = hhmmToMinutes(offlineRef) else {
            return targetRaw
        }
        let delta = min(45, max(-45, aMin - oMin))
        let total = ((tMin + delta) % 1440 + 1440) % 1440
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}
