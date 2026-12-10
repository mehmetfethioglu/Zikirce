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
    let reflectionText: String
    let reflectionSource: String
    let reflectionSlotLabel: String
    let threeDayRows: [SeasonalRowItem]
    let fullMonthDays: [FullMonthDayItem]
    let upcomingDays: [UpcomingDayModel]
}

enum SeasonalWidgetLoader {
    private static let slotLabelsTr = ["İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı"]
    private static let fallbackPoolTr: [(text: String, source: String)] = [
        ("Sahura kalkın, çünkü sahurda bereket vardır.", "Buhârî, Savm 20"),
        ("Allah'ım! Recep ve Şaban'ı bize mübarek kıl, bizi Ramazan'a ulaştır.", "Ahmed b. Hanbel"),
        ("Ey iman edenler! Oruç sizden öncekilere yazıldığı gibi size de yazıldı.", "Bakara, 183"),
        ("Kim inanarak ve sevabını umarak Ramazan orucunu tutarsa günahları bağışlanır.", "Buhârî, Îmân 28"),
        ("Oruçlunun iftar vaktinde yaptığı dua geri çevrilmez.", "İbn Mâce, Sıyâm 48"),
        ("Kullarım sana beni sorduklarında bil ki ben onlara çok yakınım.", "Bakara, 186"),
        ("Tan yerinin beyaz ipliği siyah iplikten seçilinceye kadar yiyin için.", "Bakara, 187"),
        ("Sabah namazının iki rekât sünneti dünyadan ve içindekilerden hayırlıdır.", "Müslim, Müsâfirîn 96"),
        ("Şüphesiz güçlükle beraber bir kolaylık vardır.", "İnşirah, 5"),
        ("Namazlara ve orta namaza devam edin; Allah'a gönülden boyun eğin.", "Bakara, 238"),
        ("Allah sabredenlerle beraberdir; sabır ve namazla yardım dileyin.", "Bakara, 153"),
        ("Kalpler ancak Allah'ı anmakla huzur bulur.", "Ra'd, 28")
    ]

    static func loadEntry(for date: Date = Date()) -> SeasonalWidgetEntry {
        let defaults = WidgetConstants.userDefaults
        let prayer = PrayerDataHelper.fetchPrayerTimes(for: date)

        let city = defaults?.string(forKey: "SelectedCity") ?? prayer.city
        let hijriOffset = PrayerDataHelper.resolvedHijriOffset(prefs: defaults)
        let useLiveOfficial = hijriOffset != 0 || PrayerDataHelper.isInOfficialDiyanetRange(for: date, offsetDays: hijriOffset)
        let hijriDisplay = useLiveOfficial
            ? prayer.hijriDate
            : (defaults?.string(forKey: "HijriDisplayDate") ?? prayer.hijriDate)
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
        let imsakDt = parseDateTime(imsak, base: date, cal: cal)
        let iftarDt = parseDateTime(iftar, base: date, cal: cal)
        let (_, prevDt, targetDt) = resolveWindow(now: date, imsakDt: imsakDt, iftarDt: iftarDt, cal: cal)

        let reflection = resolveReflection(for: date, prayer: prayer, defaults: defaults)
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
            date: date,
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
            reflectionText: reflection.text,
            reflectionSource: reflection.source,
            reflectionSlotLabel: reflection.slotLabel,
            threeDayRows: rows,
            fullMonthDays: fullDays,
            upcomingDays: upcoming
        )
    }

    private static func resolveReflection(
        for date: Date,
        prayer: PrayerTimesEntry,
        defaults: UserDefaults?
    ) -> (text: String, source: String, slotLabel: String) {
        let cal = Calendar.current
        let comp = cal.dateComponents([.hour, .minute], from: date)
        let nowMin = (comp.hour ?? 0) * 60 + (comp.minute ?? 0)
        let slotTimes = [prayer.fajr, prayer.sunrise, prayer.dhuhr, prayer.asr, prayer.maghrib, prayer.isha]

        var slotIdx = 5
        for (idx, t) in slotTimes.enumerated() {
            if let m = hhmmMinutes(t), nowMin >= m {
                slotIdx = idx
            }
        }

        let dayFmt = DateFormatter()
        dayFmt.locale = Locale(identifier: "en_US_POSIX")
        dayFmt.dateFormat = "yyyy-MM-dd"
        let todayKey = dayFmt.string(from: date)

        if let json = defaults?.string(forKey: "PrayerSlotReflectionsJson"),
           let data = json.data(using: .utf8),
           let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           (root["date"] as? String) == todayKey,
           let slots = root["slots"] as? [[String: Any]],
           slots.indices.contains(slotIdx) {
            let item = slots[slotIdx]
            let text = (item["text"] as? String) ?? ""
            let source = (item["source"] as? String) ?? ""
            let label = (item["label"] as? String) ?? slotLabelsTr[slotIdx]
            if !text.isEmpty && !source.isEmpty {
                return (text, source, label)
            }
        }

        let dayOfYear = cal.ordinality(of: .day, in: .year, for: date) ?? 1
        let itemIdx = ((dayOfYear * 6) + slotIdx) % fallbackPoolTr.count
        let picked = fallbackPoolTr[itemIdx]
        return (picked.text, picked.source, slotLabelsTr[slotIdx])
    }

    private static func hhmmMinutes(_ raw: String) -> Int? {
        let clean = raw.split(separator: " ").first.map(String.init) ?? raw
        let parts = clean.split(separator: ":").compactMap { Int($0) }
        guard parts.count >= 2 else { return nil }
        return parts[0] * 60 + parts[1]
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

    private static func parseRows(json: String, prayer: PrayerTimesEntry) -> [SeasonalRowItem] {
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

    private static func parseFullMonth(json: String, prayer: PrayerTimesEntry, ramActive: Bool) -> (String, Int, String, String, [FullMonthDayItem]) {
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

    private static func parseDateTime(_ hhmm: String, base: Date, cal: Calendar) -> Date {
        let parts = hhmm.split(separator: ":").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        return cal.date(bySettingHour: parts.first ?? 5, minute: parts.count > 1 ? parts[1] : 0, second: 0, of: base) ?? base
    }
}

struct SeasonalTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> SeasonalWidgetEntry { SeasonalWidgetLoader.loadEntry() }
    func getSnapshot(in context: Context, completion: @escaping (SeasonalWidgetEntry) -> Void) { completion(SeasonalWidgetLoader.loadEntry()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SeasonalWidgetEntry>) -> Void) {
        let now = Date()
        let cal = Calendar.current
        var entries: [SeasonalWidgetEntry] = [SeasonalWidgetLoader.loadEntry(for: now)]

        var seenSecs = Set<Int>()
        var transitionDates: [Date] = []
        func addTransition(_ d: Date) {
            guard d > now else { return }
            let sec = Int(d.timeIntervalSince1970)
            if seenSecs.insert(sec).inserted {
                transitionDates.append(d)
            }
        }

        for dayOffset in 0...1 {
            guard let refDay = cal.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            let dayPrayer = PrayerDataHelper.fetchPrayerTimes(for: refDay)
            for p in dayPrayer.allPrayers {
                if let pDate = PrayerDataHelper.parseTimeToday(p.time, calendar: cal, referenceDate: refDay) {
                    addTransition(pDate.addingTimeInterval(1))
                }
            }
            if dayOffset == 1 {
                addTransition(cal.startOfDay(for: refDay).addingTimeInterval(2))
            }
        }

        transitionDates.sort()
        for tDate in transitionDates.prefix(10) {
            entries.append(SeasonalWidgetLoader.loadEntry(for: tDate))
        }

        let nextRefresh = cal.date(byAdding: .hour, value: 3, to: now) ?? now.addingTimeInterval(10800)
        completion(Timeline(entries: entries, policy: .after(nextRefresh)))
    }
}

private struct ZikirceMedallionBadge: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x236B56)).frame(width: 24, height: 24)
            Image(systemName: "moon.stars.fill").font(.system(size: 11, weight: .bold)).foregroundColor(.white)
        }
    }
}

private struct ZikirceImsakiyeLogoView: View {
    let isDark: Bool

    var body: some View {
        ZStack {
            Canvas { context, size in
                let cx = size.width / 2.0
                let cy = size.height / 2.0
                let scale = min(size.width, size.height) / 197.0

                func rosettePath(rLobe: CGFloat, rCenter: CGFloat) -> Path {
                    var path = Path()
                    let rc: CGFloat = 55.0 * scale
                    let rl = rLobe * scale
                    let r0 = rCenter * scale
                    path.addEllipse(in: CGRect(x: cx - r0, y: cy - r0, width: r0 * 2, height: r0 * 2))
                    for k in 0..<8 {
                        let angle = Double(k) * .pi / 4.0
                        let lcx = cx + CGFloat(cos(angle)) * rc
                        let lcy = cy + CGFloat(sin(angle)) * rc
                        path.addEllipse(in: CGRect(x: lcx - rl, y: lcy - rl, width: rl * 2, height: rl * 2))
                    }
                    return path
                }

                let outerColor = isDark ? Color(hex: 0x2C2C2E) : Color(hex: 0x236B56)
                let goldMain = isDark ? Color(hex: 0xFAD26B) : Color(hex: 0xC8A353)
                let innerFill = isDark ? Color(hex: 0x121212) : Color(hex: 0xECF3F0)

                context.fill(rosettePath(rLobe: 42.8, rCenter: 88.08), with: .color(outerColor))
                context.fill(rosettePath(rLobe: 32.5, rCenter: 75.58), with: .color(goldMain))
                context.fill(rosettePath(rLobe: 25.5, rCenter: 65.0), with: .color(innerFill))
            }
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(isDark ? Color(hex: 0xFAD26B) : Color(hex: 0x236B56))
        }
        .frame(width: 42, height: 42)
    }
}

struct ReligiousDaysWidgetView: View {
    let entry: SeasonalWidgetEntry
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let isDark = colorScheme == .dark
        let bg = isDark ? Color(hex: 0x000000) : Color(hex: 0xECF3F0)
        let primary = isDark ? Color(hex: 0xFFFFFF) : Color(hex: 0x1E2B27)
        let secondary = isDark ? Color(hex: 0x888888) : Color(hex: 0x506861)
        let accent = isDark ? Color(hex: 0xFAD26B) : Color(hex: 0x236B56)
        let pillBg = isDark ? Color(hex: 0x121212) : Color(hex: 0xE0EBE7)

        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                ZikirceMedallionBadge()
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.hijriDisplay).font(.caption.weight(.bold)).foregroundColor(primary).lineLimit(1)
                    Text("\(entry.gregorianDisplay) • \(entry.threeMonthsLabel)").font(.caption2).foregroundColor(secondary).lineLimit(1)
                }
                Spacer()
                Text(entry.daysLeft <= 0 ? "BU GECE" : "\(entry.daysLeft) GÜN").font(.caption2.weight(.bold)).foregroundColor(accent)
                    .padding(.horizontal, 7).padding(.vertical, 3).background(accent.opacity(0.14)).clipShape(Capsule())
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
                Link(destination: URL(string: "zikirce://namaz?tab=2")!) { Text("İmsakiye").font(.caption2.weight(.bold)).foregroundColor(accent).frame(maxWidth: .infinity).padding(.vertical, 5).background(accent.opacity(0.14)).cornerRadius(8) }
            }.foregroundColor(primary)
        }
        .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).widgetBackground(bg)
    }
}

struct RamadanCountdownWidgetView: View {
    let entry: SeasonalWidgetEntry
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetFamily) private var family

    private func visibleMonthRows(from days: [FullMonthDayItem]) -> [FullMonthDayItem] {
        guard !days.isEmpty else { return [] }
        let targetCount = (family == .systemLarge || family == .systemExtraLarge) ? 10 : 4
        if days.count <= targetCount { return days }
        let todayIdx = days.firstIndex(where: { $0.isToday }) ?? 0
        let before = (family == .systemMedium) ? 1 : 2
        let start = max(0, min(days.count - targetCount, todayIdx - before))
        return Array(days[start..<(start + targetCount)])
    }

    var body: some View {
        let isDark = colorScheme == .dark
        let bg = isDark ? Color(hex: 0x000000) : Color(hex: 0xECF3F0)
        let metaBg = isDark ? Color(hex: 0x121212) : Color(hex: 0xE0EBE7)
        let rowOddBg = isDark ? Color(hex: 0x121212) : Color(hex: 0xF4F8F6)
        let rowEvenBg = isDark ? Color(hex: 0x000000) : Color(hex: 0xFFFFFF)
        let primary = isDark ? Color(hex: 0xFFFFFF) : Color(hex: 0x1E2B27)
        let muted = isDark ? Color(hex: 0x888888) : Color(hex: 0x506861)
        let accent = isDark ? Color(hex: 0xFAD26B) : Color(hex: 0x236B56)
        let aksamColor = isDark ? Color(hex: 0xD4AF37) : Color(hex: 0x3B7E6F)
        let hairline = isDark ? Color(hex: 0x2C2C2E) : Color(hex: 0xD8E5E1)
        let todayFill = isDark ? Color(hex: 0x1C1C1E) : Color(hex: 0x236B56)
        let kadirBg = isDark ? Color(hex: 0x1C160A) : Color(hex: 0xFEF7E6)
        let kadirTint = isDark ? Color(hex: 0xFAD26B) : Color(hex: 0xB45309)

        let rowsToShow = visibleMonthRows(from: entry.fullMonthDays)
        let metaText = entry.hijriDisplay.isEmpty
            ? "\(entry.hijriMonthTitle) \(entry.hijriYear) · \(entry.city)"
            : "\(entry.hijriDisplay) · \(entry.city)"
        let deepLink = URL(string: "zikirce://namaz?tab=\(entry.ramadanActive ? 2 : 0)&homeWidget")

        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 10) {
                ZikirceImsakiyeLogoView(isDark: isDark)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.reflectionText)
                        .font(.system(size: family == .systemMedium ? 11.2 : 12.0, weight: .medium))
                        .foregroundColor(primary)
                        .lineLimit(family == .systemMedium ? 2 : 3)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(entry.reflectionSource) · \(entry.reflectionSlotLabel)")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(accent)
                        .lineLimit(1)
                }
            }

            HStack(spacing: 8) {
                Text(metaText)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundColor(primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                LivePrayerCountdownText(
                    startDate: entry.prevDate,
                    targetDate: entry.targetDate,
                    font: .system(size: 11.5, weight: .heavy),
                    color: accent,
                    alignment: .trailing
                )
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(metaBg)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(hairline, lineWidth: isDark ? 0.7 : 0.4)
            )
            .cornerRadius(10)

            HStack(spacing: 4) {
                Text("GÜN").frame(width: 28, alignment: .leading)
                Text("TARİH").frame(maxWidth: .infinity, alignment: .leading)
                Text("İMSAK").frame(width: 44)
                Text(entry.ramadanActive ? "İFTAR" : "AKŞAM").frame(width: 44)
                Text("YATSI").frame(width: 44)
            }
            .font(.system(size: 9.5, weight: .bold))
            .foregroundColor(muted)
            .padding(.horizontal, 6)

            Rectangle().fill(hairline).frame(height: 0.7)

            VStack(spacing: 2.5) {
                ForEach(Array(rowsToShow.enumerated()), id: \.element.id) { idx, row in
                    let isToday = row.isToday
                    let rowBg: Color = isToday
                        ? todayFill
                        : (row.isKadir ? kadirBg : (idx % 2 == 1 ? rowOddBg : rowEvenBg))
                    let imsakFg: Color = isToday ? (isDark ? accent : .white) : accent
                    let aksamFg: Color = isToday ? (isDark ? accent : .white) : aksamColor
                    let mainFg: Color = isToday ? .white : primary

                    HStack(spacing: 4) {
                        Text("\(row.isKadir ? "★" : "")\(row.day)")
                            .frame(width: 28, alignment: .leading)
                            .foregroundColor(isToday ? imsakFg : (row.isKadir ? kadirTint : mainFg))
                        Text(row.weekday.isEmpty ? row.shortDate : "\(row.shortDate) \(row.weekday)")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .lineLimit(1)
                            .foregroundColor(isToday ? .white : (row.isFriday ? accent : muted))
                        Text(row.imsak)
                            .frame(width: 44)
                            .foregroundColor(imsakFg)
                        Text(row.aksam)
                            .frame(width: 44)
                            .foregroundColor(aksamFg)
                        Text(row.yatsi)
                            .frame(width: 44)
                            .foregroundColor(mainFg)
                    }
                    .font(.system(size: isToday ? 13.0 : 11.2, weight: isToday ? .bold : .medium).monospacedDigit())
                    .padding(.horizontal, 7)
                    .padding(.vertical, isToday ? 6.5 : 3.2)
                    .background(rowBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: isToday ? 9 : 6)
                            .stroke(isToday && isDark ? accent : Color.clear, lineWidth: isToday && isDark ? 1.4 : 0)
                    )
                    .cornerRadius(isToday ? 9 : 6)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .widgetBackground(bg)
        .widgetURL(deepLink)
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
            .description("Mint & Gerçek Siyah temalı, vakitlik ayet/hadisli modern imsakiye.")
            .supportedFamilies([.systemMedium, .systemLarge])
    }
}
