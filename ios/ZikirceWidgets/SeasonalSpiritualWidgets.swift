import WidgetKit
import SwiftUI

struct SeasonalRowItem: Identifiable {
    let id = UUID()
    let dayTag: String
    let shortDate: String
    let label: String
    let imsak: String
    let mid: String
    let aksam: String
    let isToday: Bool
    let isKadir: Bool
}

struct FullMonthDayItem: Identifiable {
    let id = UUID()
    let day: Int
    let shortDate: String
    let weekday: String
    let imsak: String
    let ogle: String
    let aksam: String
    let yatsi: String
    let isToday: Bool
    let isFriday: Bool
    let isKadir: Bool
    let isEyyam: Bool
}

struct UpcomingDayModel: Identifiable {
    let id = UUID()
    let emoji: String
    let title: String
    let shortDate: String
    let hijriLabel: String
    let daysLeft: Int
    let isTonight: Bool
}

struct SeasonalWidgetEntry: TimelineEntry {
    let date: Date
    let city: String
    let hijriDisplay: String
    let gregorianDisplay: String
    let fullTitle: String
    let hijriYear: Int
    let hijriMonthTitle: String
    let hijriDayLabel: String
    let kadirDateStr: String
    let daysLeft: Int
    let threeMonthsStage: Int
    let threeMonthsLabel: String
    let voluntaryFastCount: Int
    let ramadanActive: Bool
    let ramadanLabel: String
    let imsak: String
    let iftar: String
    let targetDate: Date
    let prevDate: Date
    let threeDayRows: [SeasonalRowItem]
    let fullMonthDays: [FullMonthDayItem]
    let upcomingDays: [UpcomingDayModel]
}

enum SeasonalWidgetLoader {
    static func loadEntry() -> SeasonalWidgetEntry {
        let now = Date()
        let defaults = WidgetConstants.userDefaults
        let prayer = PrayerDataHelper.loadEntry()

        let city = defaults?.string(forKey: "SelectedCity") ?? prayer.city
        let hijriDisplay = defaults?.string(forKey: "HijriDisplayDate") ?? prayer.hijriDate
        let gregDisplay = defaults?.string(forKey: "GregorianDisplayDate") ?? ""
        let daysLeft = defaults?.integer(forKey: "NextSpecialDayDaysLeft") ?? 0
        let stageIdx = defaults?.integer(forKey: "ThreeMonthsStageIndex") ?? 0
        let tmLabel = defaults?.string(forKey: "ThreeMonthsDayLabel") ?? "Üç Aylar Takvimi"
        let fastCount = defaults?.integer(forKey: "VoluntaryFastCount") ?? 0
        let ramActive = defaults?.bool(forKey: "RamadanActive") ?? false
        let ramLabel = defaults?.string(forKey: "RamadanDayLabel") ?? "Ramazan İmsakiyesi"
        let imsak = defaults?.string(forKey: "RamadanImsak") ?? prayer.fajr
        let iftar = defaults?.string(forKey: "RamadanIftar") ?? prayer.maghrib

        let cal = Calendar.current
        let imsakDt = parseToday(imsak, base: now, cal: cal)
        let iftarDt = parseToday(iftar, base: now, cal: cal)
        let (_, prevDt, targetDt) = resolveWindow(now: now, imsakDt: imsakDt, iftarDt: iftarDt, cal: cal)

        let rows = parseRows(json: defaults?.string(forKey: "SeasonalImsakiye3DayJson") ?? "", prayer: prayer)
        let (fullTitle, hYear, hMonth, kadirStr, fullDays) = parseFullMonth(
            json: defaults?.string(forKey: "FullMonthImsakiyeJson") ?? "",
            prayer: prayer,
            ramActive: ramActive
        )
        let upcoming = parseUpcoming(
            json: defaults?.string(forKey: "UpcomingReligiousDaysJson") ?? "",
            defaults: defaults,
            hijriDisplay: hijriDisplay
        )

        return SeasonalWidgetEntry(
            date: now,
            city: city,
            hijriDisplay: hijriDisplay,
            gregorianDisplay: gregDisplay,
            fullTitle: fullTitle,
            hijriYear: hYear,
            hijriMonthTitle: hMonth,
            hijriDayLabel: "\(fullDays.first(where: { $0.isToday })?.day ?? 1) / \(max(29, fullDays.count))",
            kadirDateStr: kadirStr,
            daysLeft: daysLeft,
            threeMonthsStage: stageIdx,
            threeMonthsLabel: tmLabel,
            voluntaryFastCount: fastCount,
            ramadanActive: ramActive,
            ramadanLabel: ramLabel,
            imsak: imsak,
            iftar: iftar,
            targetDate: targetDt,
            prevDate: prevDt,
            threeDayRows: rows,
            fullMonthDays: fullDays,
            upcomingDays: upcoming
        )
    }

    private static func resolveWindow(now: Date, imsakDt: Date, iftarDt: Date, cal: Calendar) -> (Bool, Date, Date) {
        if now < imsakDt {
            return (false, cal.date(byAdding: .day, value: -1, to: iftarDt) ?? now, imsakDt)
        } else if now < iftarDt {
            return (true, imsakDt, iftarDt)
        } else {
            return (false, iftarDt, cal.date(byAdding: .day, value: 1, to: imsakDt) ?? now.addingTimeInterval(3600))
        }
    }

    private static func parseRows(json: String, prayer: PrayerData) -> [SeasonalRowItem] {
        if let data = json.data(using: .utf8),
           let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]], !arr.isEmpty {
            return arr.prefix(3).enumerated().map { idx, o in
                SeasonalRowItem(
                    dayTag: (o["dayTag"] as? String) ?? "",
                    shortDate: (o["shortDate"] as? String) ?? "",
                    label: (o["label"] as? String) ?? "",
                    imsak: (o["imsak"] as? String) ?? prayer.fajr,
                    mid: (o["ogle"] as? String) ?? prayer.dhuhr,
                    aksam: (o["aksam"] as? String) ?? prayer.maghrib,
                    isToday: (o["isToday"] as? Bool) ?? (idx == 0),
                    isKadir: (o["isKadir"] as? Bool) ?? false
                )
            }
        }
        return [SeasonalRowItem(dayTag: "Bugün", shortDate: "", label: "1. Gün", imsak: prayer.fajr, mid: prayer.dhuhr, aksam: prayer.maghrib, isToday: true, isKadir: false)]
    }

    private static func parseFullMonth(json: String, prayer: PrayerData, ramActive: Bool) -> (String, Int, String, String, [FullMonthDayItem]) {
        if let data = json.data(using: .utf8),
           let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let arr = root["days"] as? [[String: Any]], !arr.isEmpty {
            let items = arr.prefix(30).map { o in
                FullMonthDayItem(
                    day: (o["d"] as? Int) ?? 1,
                    shortDate: (o["gd"] as? String) ?? "",
                    weekday: (o["wd"] as? String) ?? "",
                    imsak: (o["im"] as? String) ?? prayer.fajr,
                    ogle: (o["og"] as? String) ?? prayer.dhuhr,
                    aksam: (o["ak"] as? String) ?? prayer.maghrib,
                    yatsi: (o["ya"] as? String) ?? prayer.isha,
                    isToday: (o["today"] as? Bool) ?? false,
                    isFriday: (o["fri"] as? Bool) ?? false,
                    isKadir: (o["kadir"] as? Bool) ?? false,
                    isEyyam: (o["eyyam"] as? Bool) ?? false
                )
            }
            return (
                (root["title"] as? String) ?? "İmsakiye",
                (root["hijriYear"] as? Int) ?? 1448,
                (root["monthName"] as? String) ?? "Ramazan",
                (root["kadirDateStr"] as? String) ?? "",
                items
            )
        }
        return (ramActive ? "Ramazan İmsakiyesi" : "Hicri İmsakiye", 1448, "Ramazan", "", [])
    }

    private static func parseUpcoming(json: String, defaults: UserDefaults?, hijriDisplay: String) -> [UpcomingDayModel] {
        if let data = json.data(using: .utf8),
           let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]], !arr.isEmpty {
            return arr.prefix(3).map { o in
                UpcomingDayModel(
                    emoji: (o["emoji"] as? String) ?? "✨",
                    title: (o["title"] as? String) ?? "Mübarek Gün",
                    shortDate: (o["shortDate"] as? String) ?? "",
                    hijriLabel: (o["hijriLabel"] as? String) ?? hijriDisplay,
                    daysLeft: (o["daysLeft"] as? Int) ?? 0,
                    isTonight: (o["isTonight"] as? Bool) ?? false
                )
            }
        }
        return [UpcomingDayModel(emoji: defaults?.string(forKey: "NextSpecialDayEmoji") ?? "✨", title: defaults?.string(forKey: "NextSpecialDayTitle") ?? "Mübarek Gün", shortDate: defaults?.string(forKey: "NextSpecialDayDate") ?? "", hijriLabel: hijriDisplay, daysLeft: defaults?.integer(forKey: "NextSpecialDayDaysLeft") ?? 0, isTonight: false)]
    }

    private static func parseToday(_ hhmm: String, base: Date, cal: Calendar) -> Date {
        let parts = hhmm.split(separator: ":").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        return cal.date(bySettingHour: parts.first ?? 5, minute: parts.count > 1 ? parts[1] : 0, second: 0, of: base) ?? base
    }
}

struct SeasonalTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> SeasonalWidgetEntry { SeasonalWidgetLoader.loadEntry() }
    func getSnapshot(in context: Context, completion: @escaping (SeasonalWidgetEntry) -> Void) { completion(SeasonalWidgetLoader.loadEntry()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SeasonalWidgetEntry>) -> Void) {
        let entry = SeasonalWidgetLoader.loadEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: entry.date) ?? entry.date.addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

private struct ZikirceMedallionBadge: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x059669)).frame(width: 24, height: 24)
            Image(systemName: "moon.stars.fill").font(.system(size: 11, weight: .bold)).foregroundColor(.white)
        }
    }
}

struct ReligiousDaysWidgetView: View {
    let entry: SeasonalWidgetEntry
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let bg = colorScheme == .dark ? Color(hex: 0x0B0F14) : Color(hex: 0xFFFFFF)
        let primary = colorScheme == .dark ? Color(hex: 0xF8FAFC) : Color(hex: 0x0F172A)
        let secondary = colorScheme == .dark ? Color(hex: 0x94A3B8) : Color(hex: 0x64748B)
        let emerald = Color(hex: 0x059669)
        let pillBg = colorScheme == .dark ? Color(hex: 0x17202C) : Color(hex: 0xEEF2F6)

        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                ZikirceMedallionBadge()
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.hijriDisplay).font(.caption.weight(.bold)).foregroundColor(primary).lineLimit(1)
                    Text("\(entry.gregorianDisplay) • \(entry.threeMonthsLabel)").font(.caption2).foregroundColor(secondary).lineLimit(1)
                }
                Spacer()
                Text(entry.daysLeft <= 0 ? "BU GECE" : "\(entry.daysLeft) GÜN").font(.caption2.weight(.bold)).foregroundColor(emerald)
                    .padding(.horizontal, 7).padding(.vertical, 3).background(emerald.opacity(0.14)).clipShape(Capsule())
            }
            ForEach(entry.upcomingDays.prefix(3)) { item in
                HStack {
                    Text("\(item.emoji) \(item.title)").font(.caption2.weight(.bold)).foregroundColor(primary).lineLimit(1)
                    Spacer()
                    Text("\(item.shortDate) • \(item.isTonight || item.daysLeft <= 0 ? "BU GECE" : "\(item.daysLeft)g")")
                        .font(.caption2.weight(.semibold)).foregroundColor(secondary)
                }.padding(.horizontal, 7).padding(.vertical, 3).background(pillBg).cornerRadius(8)
            }
            HStack(spacing: 6) {
                Link(destination: URL(string: "zikirce://namaz?tab=0")!) { Text("Vakitler").font(.caption2.weight(.bold)).frame(maxWidth: .infinity).padding(.vertical, 5).background(pillBg).cornerRadius(8) }
                Link(destination: URL(string: "zikirce://namaz?tab=1")!) { Text("Üç Aylar").font(.caption2.weight(.bold)).frame(maxWidth: .infinity).padding(.vertical, 5).background(pillBg).cornerRadius(8) }
                Link(destination: URL(string: "zikirce://namaz?tab=2")!) { Text("İmsakiye").font(.caption2.weight(.bold)).foregroundColor(emerald).frame(maxWidth: .infinity).padding(.vertical, 5).background(emerald.opacity(0.14)).cornerRadius(8) }
            }.foregroundColor(primary)
        }
        .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).containerBackground(for: .widget) { bg }
    }
}

struct RamadanCountdownWidgetView: View {
    let entry: SeasonalWidgetEntry
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let isDark = colorScheme == .dark
        let bg = isDark ? Color(hex: 0x0B0F14) : Color(hex: 0xFFFFFF)
        let pillBg = isDark ? Color(hex: 0x17202C) : Color(hex: 0xEEF2F6)
        let primary = isDark ? Color(hex: 0xF8FAFC) : Color(hex: 0x0F172A)
        let muted = isDark ? Color(hex: 0x94A3B8) : Color(hex: 0x64748B)
        let emerald = isDark ? Color(hex: 0x34D399) : Color(hex: 0x059669)
        let indigo = isDark ? Color(hex: 0x818CF8) : Color(hex: 0x4F46E5)
        let rowsToShow = (family == .systemLarge || family == .systemExtraLarge) ? Array(entry.fullMonthDays.prefix(15)) : Array(entry.fullMonthDays.filter { $0.isToday || $0.day <= 3 }.prefix(4))

        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 7) {
                ZikirceMedallionBadge()
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.fullTitle).font(.system(size: 13, weight: .bold)).foregroundColor(primary).lineLimit(1)
                    Text("\(entry.city) • \(entry.hijriYear) Hicri").font(.system(size: 10)).foregroundColor(muted).lineLimit(1)
                }
                Spacer()
                LivePrayerCountdownText(startDate: entry.prevDate, targetDate: entry.targetDate, font: .caption.weight(.heavy), color: emerald, alignment: .trailing)
            }
            HStack(spacing: 5) {
                VStack(spacing: 1) { Text("İMSAK").font(.system(size: 7.5, weight: .bold)).foregroundColor(muted); Text(entry.imsak).font(.system(size: 11, weight: .bold)).foregroundColor(emerald) }.frame(maxWidth: .infinity).padding(.vertical, 3).background(pillBg).cornerRadius(8)
                VStack(spacing: 1) { Text(entry.ramadanActive ? "İFTAR" : "AKŞAM").font(.system(size: 7.5, weight: .bold)).foregroundColor(muted); Text(entry.iftar).font(.system(size: 11, weight: .bold)).foregroundColor(indigo) }.frame(maxWidth: .infinity).padding(.vertical, 3).background(pillBg).cornerRadius(8)
                VStack(spacing: 1) { Text("GÜN").font(.system(size: 7.5, weight: .bold)).foregroundColor(muted); Text(entry.hijriDayLabel).font(.system(size: 11, weight: .bold)).foregroundColor(primary) }.frame(maxWidth: .infinity).padding(.vertical, 3).background(pillBg).cornerRadius(8)
            }
            HStack {
                Text("GÜN").frame(width: 24, alignment: .leading)
                Text("TARİH").frame(maxWidth: .infinity, alignment: .leading)
                Text("İMSAK").frame(width: 40)
                Text(entry.ramadanActive ? "İFTAR" : "AKŞAM").frame(width: 40)
                Text("YATSI").frame(width: 40)
            }.font(.system(size: 8.5, weight: .bold)).foregroundColor(muted).padding(.horizontal, 5)
            ForEach(rowsToShow) { row in
                HStack {
                    Text("\(row.isKadir ? "★" : "")\(row.day)").frame(width: 24, alignment: .leading)
                    Text("\(row.shortDate) \(row.weekday)").frame(maxWidth: .infinity, alignment: .leading).lineLimit(1)
                    Text(row.imsak).frame(width: 40).foregroundColor(row.isToday ? .white : emerald)
                    Text(row.aksam).frame(width: 40).foregroundColor(row.isToday ? .white : indigo)
                    Text(row.yatsi).frame(width: 40)
                }
                .font(.system(size: 9.5, weight: row.isToday ? .bold : .medium, design: .monospaced))
                .foregroundColor(row.isToday ? .white : primary)
                .padding(.horizontal, 6).padding(.vertical, 2.5)
                .background(row.isToday ? Color(hex: 0x059669) : Color.clear).cornerRadius(6)
            }
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                Link(destination: URL(string: "zikirce://namaz?tab=0")!) { Text("Vakitler").font(.system(size: 10, weight: .bold)).frame(maxWidth: .infinity).padding(.vertical, 4).background(pillBg).cornerRadius(8) }
                Link(destination: URL(string: "zikirce://namaz?tab=1")!) { Text("Üç Aylar").font(.system(size: 10, weight: .bold)).frame(maxWidth: .infinity).padding(.vertical, 4).background(pillBg).cornerRadius(8) }
                Link(destination: URL(string: "zikirce://namaz?tab=2")!) { Text("Tam Takvim").font(.system(size: 10, weight: .bold)).foregroundColor(emerald).frame(maxWidth: .infinity).padding(.vertical, 4).background(emerald.opacity(0.14)).cornerRadius(8) }
            }.foregroundColor(primary)
        }
        .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).containerBackground(for: .widget) { bg }
    }
}

struct ReligiousDaysWidget: Widget {
    let kind: String = "ReligiousDaysWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SeasonalTimelineProvider()) { entry in ReligiousDaysWidgetView(entry: entry) }
            .configurationDisplayName("Dini Günler & Üç Aylar")
            .description("Üç Aylar ilerlemesi, yaklaşan 3 dini gün ve hızlı erişim butonları.")
            .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct RamadanCountdownWidget: Widget {
    let kind: String = "RamadanCountdownWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SeasonalTimelineProvider()) { entry in RamadanCountdownWidgetView(entry: entry) }
            .configurationDisplayName("Modern Tam Ekran İmsakiye")
            .description("Çerçevesiz, modern ve tam ekran Ramazan ve Hicri aylık imsakiye.")
            .supportedFamilies([.systemMedium, .systemLarge])
    }
}
