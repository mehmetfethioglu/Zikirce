import Foundation
import WidgetKit

// MARK: - Prayer Times Models
struct PrayerItem: Identifiable {
    let id: String
    let name: String
    let time: String
    let isCurrent: Bool
    let isNext: Bool
}

struct PrayerTimesEntry: TimelineEntry {
    let date: Date
    let city: String
    let hijriDay: String
    let hijriMonth: String
    let hijriYear: String
    let hijriDate: String
    let gregorianDateStr: String
    let weekdayName: String
    let currentPrayerName: String
    let currentPrayerTime: String
    let nextPrayerName: String
    let nextPrayerDirectionalName: String
    let nextPrayerTime: String
    let prevPrayerDate: Date
    let nextPrayerDate: Date
    let progress: Double
    let countdownColorHex: String
    let allPrayers: [PrayerItem]
    let isSample: Bool

    var fajr: String { allPrayers.first(where: { $0.id == "imsak" })?.time ?? "--:--" }
    var sunrise: String { allPrayers.first(where: { $0.id == "gunes" })?.time ?? "--:--" }
    var dhuhr: String { allPrayers.first(where: { $0.id == "ogle" })?.time ?? "--:--" }
    var asr: String { allPrayers.first(where: { $0.id == "ikindi" })?.time ?? "--:--" }
    var maghrib: String { allPrayers.first(where: { $0.id == "aksam" })?.time ?? "--:--" }
    var isha: String { allPrayers.first(where: { $0.id == "yatsi" })?.time ?? "--:--" }

    static var placeholder: PrayerTimesEntry {
        let now = Date()
        let prayers = [
            PrayerItem(id: "imsak", name: "İmsak", time: "05:15", isCurrent: false, isNext: false),
            PrayerItem(id: "gunes", name: "Güneş", time: "06:42", isCurrent: false, isNext: false),
            PrayerItem(id: "ogle", name: "Öğle", time: "13:06", isCurrent: true, isNext: false),
            PrayerItem(id: "ikindi", name: "İkindi", time: "16:20", isCurrent: false, isNext: true),
            PrayerItem(id: "aksam", name: "Akşam", time: "19:22", isCurrent: false, isNext: false),
            PrayerItem(id: "yatsi", name: "Yatsı", time: "20:45", isCurrent: false, isNext: false),
        ]
        return PrayerTimesEntry(
            date: now,
            city: "İstanbul",
            hijriDay: "19",
            hijriMonth: "Rebiülevvel",
            hijriYear: "1448",
            hijriDate: "19 Rebiülevvel 1448",
            gregorianDateStr: "16 EKİM 2026",
            weekdayName: "CUMA",
            currentPrayerName: "Öğle",
            currentPrayerTime: "13:06",
            nextPrayerName: "İkindi",
            nextPrayerDirectionalName: "İKİNDİYE",
            nextPrayerTime: "16:20",
            prevPrayerDate: now.addingTimeInterval(-3600),
            nextPrayerDate: now.addingTimeInterval(5400),
            progress: 0.4,
            countdownColorHex: "#10B981",
            allPrayers: prayers,
            isSample: true
        )
    }
}

struct CalculatedPrayerTime {
    let key: String
    let name: String
    let time: String
    let date: Date
}

enum PrayerDataHelper {
    static func resolvedHijriOffset(prefs: UserDefaults?) -> Int {
        DiyanetHijriHelper.resolvedHijriOffset(prefs: prefs)
    }

    static func isInOfficialDiyanetRange(for date: Date, offsetDays: Int = 0) -> Bool {
        DiyanetHijriHelper.isInOfficialDiyanetRange(for: date, offsetDays: offsetDays)
    }

    static func calculateHijri(for date: Date, offsetDays: Int = 0) -> (day: String, month: String, year: String) {
        DiyanetHijriHelper.calculateHijri(for: date, offsetDays: offsetDays)
    }

    static func calculateOfflineTimes(city: String, for date: Date) -> (imsak: String, gunes: String, ogle: String, ikindi: String, aksam: String, yatsi: String) {
        PrayerOfflineCalculator.calculateOfflineTimes(city: city, for: date)
    }

    static func directionalName(_ prayerName: String) -> String {
        switch prayerName.lowercased() {
        case "imsak", "sabah": return "İMSAĞA"
        case "güneş", "gunes": return "GÜNEŞE"
        case "öğle", "ogle": return "ÖĞLEYE"
        case "ikindi": return "İKİNDİYE"
        case "akşam", "aksam": return "AKŞAMA"
        case "yatsı", "yatsi": return "YATSIYA"
        default: return prayerName.uppercased(with: Locale(identifier: "tr_TR"))
        }
    }

    static func countdownColorHex(prayerName: String, progress: Double) -> String {
        let green = "#10B981"
        let orange = "#F59E0B"
        let red = "#EF4444"
        let bordeaux = "#8B0000"
        let p = min(1.0, max(0.0, progress))

        switch prayerName {
        case "Güneş":
            if p < 0.15 || p > 0.85 { return bordeaux }
            let mid = (p - 0.15) / 0.70
            if mid < 0.30 { return green }
            if mid < 0.70 { return orange }
            return red
        case "Öğle":
            if p < 0.40 { return green }
            if p < 0.70 { return orange }
            if p < 0.90 { return red }
            return bordeaux
        default:
            if p >= 0.85 { return bordeaux }
            let sub = p / 0.85
            if sub < 0.35 { return green }
            if sub < 0.70 { return orange }
            return red
        }
    }

    private static func resolveDayTimings(
        city: String,
        for date: Date,
        prefs: UserDefaults?
    ) -> (imsak: String, gunes: String, ogle: String, ikindi: String, aksam: String, yatsi: String, hDay: String, hMonth: String, hYear: String) {
        let dateFmt = DateFormatter()
        dateFmt.locale = Locale(identifier: "en_US_POSIX")
        dateFmt.dateFormat = "yyyy-MM-dd"
        let targetDayStr = dateFmt.string(from: date)

        let offline = calculateOfflineTimes(city: city, for: date)
        var imsak = offline.imsak
        var gunes = offline.gunes
        var ogle = offline.ogle
        var ikindi = offline.ikindi
        var aksam = offline.aksam
        var yatsi = offline.yatsi

        let hijriOffset = resolvedHijriOffset(prefs: prefs)
        let calcHijri = calculateHijri(for: date, offsetDays: hijriOffset)
        let preferOfficial = hijriOffset != 0 || isInOfficialDiyanetRange(for: date, offsetDays: hijriOffset)
        var hDay = calcHijri.day
        var hMonth = calcHijri.month
        var hYear = calcHijri.year

        if let jsonStr = prefs?.string(forKey: "CachedPrayerTimes_\(city)") ?? prefs?.string(forKey: "PrayerTimesJson"),
           let data = jsonStr.data(using: .utf8),
           let dict = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
            let cachedDate = (dict["Date"] as? String) ?? (dict["date"] as? String) ?? ""
            if cachedDate.isEmpty || cachedDate == targetDayStr {
                imsak = (dict["Imsak"] as? String) ?? imsak
                gunes = (dict["Gunes"] as? String) ?? gunes
                ogle = (dict["Ogle"] as? String) ?? ogle
                ikindi = (dict["Ikindi"] as? String) ?? ikindi
                aksam = (dict["Aksam"] as? String) ?? aksam
                yatsi = (dict["Yatsi"] as? String) ?? yatsi

                if !preferOfficial {
                    if let d = dict["HijriDay"] as? String, !d.isEmpty { hDay = d }
                    if let m = dict["HijriMonth"] as? String, !m.isEmpty { hMonth = m }
                    if let y = dict["HijriYear"] as? String, !y.isEmpty { hYear = y }
                }
            } else if let schedule = dict["Schedule"] as? [String: Any],
                      let dayDict = schedule[targetDayStr] as? [String: Any] {
                imsak = (dayDict["Imsak"] as? String) ?? imsak
                gunes = (dayDict["Gunes"] as? String) ?? gunes
                ogle = (dayDict["Ogle"] as? String) ?? ogle
                ikindi = (dayDict["Ikindi"] as? String) ?? ikindi
                aksam = (dayDict["Aksam"] as? String) ?? aksam
                yatsi = (dayDict["Yatsi"] as? String) ?? yatsi
            } else if let refDate = dateFmt.date(from: cachedDate) {
                let offRef = calculateOfflineTimes(city: city, for: refDate)
                imsak = PrayerOfflineCalculator.applyDelta(offline.imsak, apiRef: dict["Imsak"] as? String, offlineRef: offRef.imsak)
                gunes = PrayerOfflineCalculator.applyDelta(offline.gunes, apiRef: dict["Gunes"] as? String, offlineRef: offRef.gunes)
                ogle = PrayerOfflineCalculator.applyDelta(offline.ogle, apiRef: dict["Ogle"] as? String, offlineRef: offRef.ogle)
                ikindi = PrayerOfflineCalculator.applyDelta(offline.ikindi, apiRef: dict["Ikindi"] as? String, offlineRef: offRef.ikindi)
                aksam = PrayerOfflineCalculator.applyDelta(offline.aksam, apiRef: dict["Aksam"] as? String, offlineRef: offRef.aksam)
                yatsi = PrayerOfflineCalculator.applyDelta(offline.yatsi, apiRef: dict["Yatsi"] as? String, offlineRef: offRef.yatsi)
            }
        }

        return (imsak, gunes, ogle, ikindi, aksam, yatsi, hDay, hMonth, hYear)
    }

    static func fetchPrayerTimes(for date: Date = Date()) -> PrayerTimesEntry {
        let prefs = WidgetConstants.userDefaults
        let city = prefs?.string(forKey: "SelectedCity") ?? "İstanbul"
        let resolved = resolveDayTimings(city: city, for: date, prefs: prefs)
        let hijriStr = "\(resolved.hDay) \(resolved.hMonth) \(resolved.hYear)"

        let trLocale = Locale(identifier: "tr_TR")
        let gregFmt = DateFormatter()
        gregFmt.locale = trLocale
        gregFmt.dateFormat = "d MMMM yyyy"
        let gregorianDateStr = gregFmt.string(from: date).uppercased(with: trLocale)

        let weekdayFmt = DateFormatter()
        weekdayFmt.locale = trLocale
        weekdayFmt.dateFormat = "EEEE"
        let weekdayName = weekdayFmt.string(from: date).uppercased(with: trLocale)

        let rawList: [(key: String, name: String, time: String)] = [
            ("imsak", "İmsak", resolved.imsak),
            ("gunes", "Güneş", resolved.gunes),
            ("ogle", "Öğle", resolved.ogle),
            ("ikindi", "İkindi", resolved.ikindi),
            ("aksam", "Akşam", resolved.aksam),
            ("yatsi", "Yatsı", resolved.yatsi)
        ]

        let calendar = Calendar.current
        var prayerDates: [CalculatedPrayerTime] = []
        for item in rawList {
            if let pDate = parseTimeToday(item.time, calendar: calendar, referenceDate: date) {
                prayerDates.append(CalculatedPrayerTime(key: item.key, name: item.name, time: item.time, date: pDate))
            }
        }

        var currentIdx = max(0, prayerDates.count - 1)
        var nextIdx = 0
        for (idx, p) in prayerDates.enumerated() where date < p.date {
            nextIdx = idx
            currentIdx = (idx == 0) ? (prayerDates.count - 1) : (idx - 1)
            break
        }

        let fallbackCurrent = CalculatedPrayerTime(key: "ogle", name: "Öğle", time: resolved.ogle, date: date)
        let fallbackNext = CalculatedPrayerTime(key: "ikindi", name: "İkindi", time: resolved.ikindi, date: date)
        let current = prayerDates.indices.contains(currentIdx) ? prayerDates[currentIdx] : fallbackCurrent
        var next = prayerDates.indices.contains(nextIdx) ? prayerDates[nextIdx] : fallbackNext

        var prevDate = current.date
        var nextDate = next.date
        if nextIdx == 0 {
            if date >= (prayerDates.last?.date ?? date) {
                let tomorrow = calendar.date(byAdding: .day, value: 1, to: date) ?? date
                let tomorrowImsak = resolveDayTimings(city: city, for: tomorrow, prefs: prefs).imsak
                nextDate = parseTimeToday(tomorrowImsak, calendar: calendar, referenceDate: tomorrow) ?? calendar.date(byAdding: .day, value: 1, to: nextDate) ?? nextDate
                next = CalculatedPrayerTime(key: "imsak", name: "İmsak", time: tomorrowImsak, date: nextDate)
            } else {
                prevDate = calendar.date(byAdding: .day, value: -1, to: prevDate) ?? prevDate
            }
        }

        let totalSec: TimeInterval = max(1.0, nextDate.timeIntervalSince(prevDate))
        let elapsedSec: TimeInterval = max(0.0, date.timeIntervalSince(prevDate))
        let progress: Double = min(1.0, max(0.0, elapsedSec / totalSec))
        let colorHex = countdownColorHex(prayerName: next.name, progress: progress)

        let prayerItems = prayerDates.enumerated().map { (idx, item) in
            PrayerItem(id: item.key, name: item.name, time: item.time, isCurrent: idx == currentIdx, isNext: idx == nextIdx)
        }

        return PrayerTimesEntry(
            date: date,
            city: city,
            hijriDay: resolved.hDay,
            hijriMonth: resolved.hMonth,
            hijriYear: resolved.hYear,
            hijriDate: hijriStr,
            gregorianDateStr: gregorianDateStr,
            weekdayName: weekdayName,
            currentPrayerName: current.name,
            currentPrayerTime: current.time,
            nextPrayerName: next.name,
            nextPrayerDirectionalName: directionalName(next.name),
            nextPrayerTime: next.time,
            prevPrayerDate: prevDate,
            nextPrayerDate: nextDate,
            progress: progress,
            countdownColorHex: colorHex,
            allPrayers: prayerItems,
            isSample: false
        )
    }

    static func loadEntry() -> PrayerTimesEntry {
        fetchPrayerTimes(for: Date())
    }

    static func buildTimeline(from date: Date = Date(), includeProgressSteps: Bool = false) -> Timeline<PrayerTimesEntry> {
        let now = date
        let currentEntry = fetchPrayerTimes(for: now)
        var entries: [PrayerTimesEntry] = [currentEntry]
        let calendar = Calendar.current

        if includeProgressSteps {
            var stepDate = now.addingTimeInterval(900)
            while stepDate < currentEntry.nextPrayerDate {
                entries.append(fetchPrayerTimes(for: stepDate))
                stepDate = stepDate.addingTimeInterval(900)
            }
        }

        var candidateSet = Set<Int>()
        var candidateDates: [Date] = []
        func addCandidate(_ d: Date) {
            guard d > now else { return }
            if candidateSet.insert(Int(d.timeIntervalSince1970)).inserted {
                candidateDates.append(d)
            }
        }

        for dayOffset in 0...2 {
            guard let refDay = calendar.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            let dayEntry = fetchPrayerTimes(for: refDay)
            for p in dayEntry.allPrayers {
                if let pDate = parseTimeToday(p.time, calendar: calendar, referenceDate: refDay) {
                    addCandidate(pDate)
                    addCandidate(pDate.addingTimeInterval(1))
                }
            }
            if dayOffset > 0 {
                let dayStart = calendar.startOfDay(for: refDay)
                addCandidate(dayStart)
                addCandidate(dayStart.addingTimeInterval(1))
            }
        }

        for tDate in candidateDates.sorted() {
            entries.append(fetchPrayerTimes(for: tDate))
        }

        let reloadDate = max(currentEntry.nextPrayerDate.addingTimeInterval(60), now.addingTimeInterval(3600))
        return Timeline(entries: entries, policy: .after(reloadDate))
    }

    static func parseTimeToday(_ timeStr: String, calendar: Calendar, referenceDate: Date) -> Date? {
        let clean = timeStr.split(separator: " ").first.map(String.init) ?? timeStr
        let parts = clean.split(separator: ":")
        guard parts.count >= 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]) else { return nil }

        var components = calendar.dateComponents([.year, .month, .day], from: referenceDate)
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components)
    }
}
