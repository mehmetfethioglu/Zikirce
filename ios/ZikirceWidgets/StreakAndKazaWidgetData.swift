import Foundation
import WidgetKit

// MARK: - Streak & Spiritual Heart Health Models
struct StreakEntry: TimelineEntry {
    let date: Date
    let currentStreak: Int
    let todayCount: Int
    let dailyGoal: Int
    let isCompleted: Bool
    let isGoldCompleted: Bool
    let weeklyCounts: [Int]
    let activeDatesInWeek: Set<String>
    let isSample: Bool

    var streakCount: Int { currentStreak }
    var progress: Double {
        guard dailyGoal > 0 else { return 0.0 }
        return min(1.0, max(0.0, Double(todayCount) / Double(dailyGoal)))
    }
    var weekDaysCompleted: [Bool] {
        if weeklyCounts.isEmpty {
            return Array(repeating: false, count: 7)
        }
        return weeklyCounts.map { $0 > 0 }
    }

    static var placeholder: StreakEntry {
        StreakEntry(
            date: Date(),
            currentStreak: 12,
            todayCount: 150,
            dailyGoal: 100,
            isCompleted: true,
            isGoldCompleted: false,
            weeklyCounts: [80, 120, 95, 140, 110, 160, 150],
            activeDatesInWeek: [],
            isSample: true
        )
    }
}

enum StreakDataHelper {
    static func loadEntry() -> StreakEntry {
        fetchStreak()
    }

    static func fetchStreak() -> StreakEntry {
        guard let prefs = WidgetConstants.userDefaults else {
            return .placeholder
        }

        let streak = max(0, prefs.integer(forKey: "CurrentStreak"))
        let todayCount = max(0, prefs.integer(forKey: "TodayZikirCount"))
        var dailyGoal = prefs.integer(forKey: "ZikirDailyGoal")
        if dailyGoal <= 0 { dailyGoal = 100 }
        let isGold = prefs.bool(forKey: "IsTodayGoldCompleted")
        let isCompleted = isGold || (todayCount > 0 && todayCount >= dailyGoal) || todayCount > 0

        var weeklyCounts: [Int] = [0, 0, 0, 0, 0, 0, todayCount]
        if let weeklyStr = prefs.string(forKey: "WeeklyDhikrCounts"), !weeklyStr.isEmpty {
            let parsed = weeklyStr.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            if parsed.count == 7 {
                weeklyCounts = parsed
            }
        }

        var activeDates = Set<String>()
        if let activeStr = prefs.string(forKey: "ActiveDatesInWeek"), !activeStr.isEmpty {
            for item in activeStr.split(separator: ",") {
                activeDates.insert(String(item).trimmingCharacters(in: .whitespaces))
            }
        } else {
            let cal = Calendar.current
            let now = Date()
            let fmt = DateFormatter()
            fmt.locale = Locale(identifier: "en_US_POSIX")
            fmt.dateFormat = "yyyy-MM-dd"
            for i in 0..<7 {
                if weeklyCounts[i] > 0, let d = cal.date(byAdding: .day, value: -(6 - i), to: now) {
                    activeDates.insert(fmt.string(from: d))
                }
            }
        }

        return StreakEntry(
            date: Date(),
            currentStreak: streak,
            todayCount: todayCount,
            dailyGoal: dailyGoal,
            isCompleted: isCompleted,
            isGoldCompleted: isGold,
            weeklyCounts: weeklyCounts,
            activeDatesInWeek: activeDates,
            isSample: false
        )
    }
}

// MARK: - Kaza Prayer Models
struct KazaEntry: TimelineEntry {
    let date: Date
    let sabah: Int
    let ogle: Int
    let ikindi: Int
    let aksam: Int
    let yatsi: Int
    let vitir: Int
    let totalDebt: Int
    let highestPrayerName: String
    let highestPrayerCount: Int
    let hasCompletedToday: Bool

    var fajr: Int { sabah }
    var dhuhr: Int { ogle }
    var asr: Int { ikindi }
    var maghrib: Int { aksam }
    var isha: Int { yatsi }
    var witr: Int { vitir }
    var totalRemaining: Int { totalDebt }
    var completedToday: Bool { hasCompletedToday }

    static var placeholder: KazaEntry {
        KazaEntry(
            date: Date(),
            sabah: 0,
            ogle: 0,
            ikindi: 0,
            aksam: 0,
            yatsi: 0,
            vitir: 0,
            totalDebt: 0,
            highestPrayerName: "Sabah",
            highestPrayerCount: 0,
            hasCompletedToday: false
        )
    }
}

enum KazaDataHelper {
    static func loadEntry() -> KazaEntry {
        fetchKaza()
    }

    static func fetchKaza() -> KazaEntry {
        let prefs = WidgetConstants.userDefaults
        let sabah = max(0, prefs?.integer(forKey: "KazaCount_Sabah") ?? 0)
        let ogle = max(0, prefs?.integer(forKey: "KazaCount_Öğle") ?? 0)
        let ikindi = max(0, prefs?.integer(forKey: "KazaCount_İkindi") ?? 0)
        let aksam = max(0, prefs?.integer(forKey: "KazaCount_Akşam") ?? 0)
        let yatsi = max(0, prefs?.integer(forKey: "KazaCount_Yatsı") ?? 0)
        let vitir = max(0, prefs?.integer(forKey: "KazaCount_Vitir") ?? 0)

        let total = sabah + ogle + ikindi + aksam + yatsi + vitir
        let pairs: [(String, Int)] = [
            ("Sabah", sabah), ("Öğle", ogle), ("İkindi", ikindi), ("Akşam", aksam), ("Yatsı", yatsi), ("Vitir", vitir)
        ]
        var maxName = "Sabah"
        var maxVal = -1
        for (name, c) in pairs where c > maxVal {
            maxVal = c
            maxName = name
        }

        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        let todayStr = fmt.string(from: Date())
        let lastDate = prefs?.string(forKey: "KazaLastCompletedDate") ?? ""
        let completedToday = (lastDate == todayStr)

        return KazaEntry(
            date: Date(),
            sabah: sabah,
            ogle: ogle,
            ikindi: ikindi,
            aksam: aksam,
            yatsi: yatsi,
            vitir: vitir,
            totalDebt: total,
            highestPrayerName: maxName,
            highestPrayerCount: max(0, maxVal),
            hasCompletedToday: completedToday
        )
    }
}
