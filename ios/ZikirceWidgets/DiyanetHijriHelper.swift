import Foundation

/// 2025–2030 Diyanet İşleri Başkanlığı resmi Hicri ay başlangıç tablosu (SSOT).
/// Resmi aralık dışındaki tarihler için astronomik formüle düşer.
enum DiyanetHijriHelper {
    private static let hijriMonthNamesTr = [
        "Muharrem", "Safer", "Rebiülevvel", "Rebiülahir",
        "Cemaziyelevvel", "Cemaziyelahir", "Recep", "Şaban",
        "Ramazan", "Şevval", "Zilkade", "Zilhicce"
    ]

    private static let diyanetMonthStarts: [(Int, Int, Int, Int, Int)] = [
        (2025, 1, 1, 1446, 7), (2025, 1, 31, 1446, 8), (2025, 3, 1, 1446, 9),
        (2025, 3, 30, 1446, 10), (2025, 4, 29, 1446, 11), (2025, 5, 28, 1446, 12),
        (2025, 6, 26, 1447, 1), (2025, 7, 26, 1447, 2), (2025, 8, 24, 1447, 3),
        (2025, 9, 23, 1447, 4), (2025, 10, 23, 1447, 5), (2025, 11, 21, 1447, 6),
        (2025, 12, 21, 1447, 7), (2026, 1, 20, 1447, 8), (2026, 2, 19, 1447, 9),
        (2026, 3, 20, 1447, 10), (2026, 4, 18, 1447, 11), (2026, 5, 18, 1447, 12),
        (2026, 6, 16, 1448, 1), (2026, 7, 15, 1448, 2), (2026, 8, 14, 1448, 3),
        (2026, 9, 12, 1448, 4), (2026, 10, 12, 1448, 5), (2026, 11, 10, 1448, 6),
        (2026, 12, 10, 1448, 7), (2027, 1, 9, 1448, 8), (2027, 2, 8, 1448, 9),
        (2027, 3, 9, 1448, 10), (2027, 4, 8, 1448, 11), (2027, 5, 7, 1448, 12),
        (2027, 6, 6, 1449, 1), (2027, 7, 5, 1449, 2), (2027, 8, 3, 1449, 3),
        (2027, 9, 2, 1449, 4), (2027, 10, 1, 1449, 5), (2027, 10, 31, 1449, 6),
        (2027, 11, 29, 1449, 7), (2027, 12, 29, 1449, 8), (2028, 1, 28, 1449, 9),
        (2028, 2, 26, 1449, 10), (2028, 3, 27, 1449, 11), (2028, 4, 26, 1449, 12),
        (2028, 5, 25, 1450, 1), (2028, 6, 24, 1450, 2), (2028, 7, 23, 1450, 3),
        (2028, 8, 21, 1450, 4), (2028, 9, 20, 1450, 5), (2028, 10, 19, 1450, 6),
        (2028, 11, 18, 1450, 7), (2028, 12, 17, 1450, 8), (2029, 1, 16, 1450, 9),
        (2029, 2, 14, 1450, 10), (2029, 3, 16, 1450, 11), (2029, 4, 15, 1450, 12),
        (2029, 5, 14, 1451, 1), (2029, 6, 13, 1451, 2), (2029, 7, 13, 1451, 3),
        (2029, 8, 11, 1451, 4), (2029, 9, 10, 1451, 5), (2029, 10, 9, 1451, 6),
        (2029, 11, 7, 1451, 7), (2029, 12, 7, 1451, 8), (2030, 1, 5, 1451, 9),
        (2030, 2, 4, 1451, 10), (2030, 3, 5, 1451, 11), (2030, 4, 4, 1451, 12),
        (2030, 5, 4, 1452, 1), (2030, 6, 2, 1452, 2), (2030, 7, 2, 1452, 3),
        (2030, 8, 1, 1452, 4), (2030, 8, 30, 1452, 5), (2030, 9, 29, 1452, 6),
        (2030, 10, 28, 1452, 7), (2030, 11, 26, 1452, 8), (2030, 12, 26, 1452, 9)
    ]

    private static func julianDayNumber(_ year: Int, _ month: Int, _ day: Int) -> Int {
        let a = (14 - month) / 12
        let y = year + 4800 - a
        let m = month + 12 * a - 3
        return day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
    }

    static func resolvedHijriOffset(prefs: UserDefaults?) -> Int {
        let raw = (prefs?.object(forKey: "HijriOffsetDays") as? Int)
            ?? (prefs?.object(forKey: "HijriDateOffsetDays") as? Int)
            ?? 0
        return min(1, max(-1, raw))
    }

    static func isInOfficialDiyanetRange(for date: Date, offsetDays: Int = 0) -> Bool {
        let cal = Calendar(identifier: .gregorian)
        let comp = cal.dateComponents([.year, .month, .day], from: date)
        let jdn = julianDayNumber(comp.year ?? 2026, comp.month ?? 1, comp.day ?? 1) + min(1, max(-1, offsetDays))
        return jdn >= julianDayNumber(2025, 1, 1) && jdn < julianDayNumber(2031, 1, 25)
    }

    static func calculateHijri(for date: Date, offsetDays: Int = 0) -> (day: String, month: String, year: String) {
        let cal = Calendar(identifier: .gregorian)
        let comp = cal.dateComponents([.year, .month, .day], from: date)
        let clampedOffset = min(1, max(-1, offsetDays))
        let targetJdn = julianDayNumber(comp.year ?? 2026, comp.month ?? 1, comp.day ?? 1) + clampedOffset
        if targetJdn >= julianDayNumber(2025, 1, 1) && targetJdn < julianDayNumber(2031, 1, 25) {
            for entry in diyanetMonthStarts.reversed() {
                let startJdn = julianDayNumber(entry.0, entry.1, entry.2)
                if startJdn <= targetJdn {
                    let hDay = min(30, max(1, targetJdn - startJdn + 1))
                    let mIdx = min(11, max(0, entry.4 - 1))
                    return ("\(hDay)", hijriMonthNamesTr[mIdx], "\(entry.3)")
                }
            }
        }
        let shifted = clampedOffset == 0 ? date : (cal.date(byAdding: .day, value: clampedOffset, to: date) ?? date)
        let sComp = cal.dateComponents([.year, .month, .day], from: shifted)
        var y = Double(sComp.year ?? 2026)
        var m = Double(sComp.month ?? 1)
        let d = Double(sComp.day ?? 1)

        if m < 3 {
            y -= 1
            m += 12
        }
        let a = floor(y / 100.0)
        let b = 2.0 - a + floor(a / 4.0)
        var jd = floor(365.25 * (y + 4716.0)) + floor(30.6001 * (m + 1.0)) + d + b - 1524.5
        jd = floor(jd) + 0.5
        var l = jd - 1948440.0 + 10632.0
        let n = floor((l - 1.0) / 10631.0)
        l = l - 10631.0 * n + 354.0
        let j = floor((10985.0 - l) / 5316.0) * floor((50.0 * l) / 17719.0) +
                floor(l / 5670.0) * floor((43.0 * l) / 15238.0)
        l = l - floor((30.0 - j) / 15.0) * floor((17719.0 * j) / 50.0) -
                floor(j / 16.0) * floor((15238.0 * j) / 43.0) + 29.0
        let hMonth = min(12, max(1, Int(floor((24.0 * l) / 709.0))))
        let hDay = min(30, max(1, Int(l - floor((709.0 * Double(hMonth)) / 24.0))))
        let hYear = Int(30.0 * n + j - 30.0)

        return ("\(hDay)", hijriMonthNamesTr[hMonth - 1], "\(hYear)")
    }
}
