import WidgetKit
import SwiftUI

struct HafizlikEntry: TimelineEntry {
    let date: Date
    let rankTitle: String
    let rankEmoji: String
    let hamCount: Int
    let pismisCount: Int
    let hasCount: Int
    let dueCount: Int
    let healthPercent: Int
    let streakDays: Int
    let nextPageId: Int
    let nextSurahName: String
    let actionLabel: String

    static var placeholder: HafizlikEntry {
        HafizlikEntry(
            date: Date(),
            rankTitle: "Taleb-i Ulûm",
            rankEmoji: "📖",
            hamCount: 1,
            pismisCount: 4,
            hasCount: 12,
            dueCount: 2,
            healthPercent: 92,
            streakDays: 7,
            nextPageId: 582,
            nextSurahName: "Nebe",
            actionLabel: "⚠️ 2 Tekrar Vakti"
        )
    }
}

enum HafizlikDataHelper {
    static func loadEntry() -> HafizlikEntry {
        guard let prefs = WidgetConstants.userDefaults else {
            return .placeholder
        }
        let nextPage = max(1, prefs.integer(forKey: "HifzNextPageId"))
        let healthObj = prefs.object(forKey: "HifzHealthPercent")
        let health = (healthObj as? NSNumber)?.intValue ?? 100
        return HafizlikEntry(
            date: Date(),
            rankTitle: prefs.string(forKey: "HifzRankTitle") ?? "Mübtedi-i Hıfz",
            rankEmoji: prefs.string(forKey: "HifzRankEmoji") ?? "🌱",
            hamCount: max(0, prefs.integer(forKey: "HifzHamCount")),
            pismisCount: max(0, prefs.integer(forKey: "HifzPismisCount")),
            hasCount: max(0, prefs.integer(forKey: "HifzHasCount")),
            dueCount: max(0, prefs.integer(forKey: "HifzDueCount")),
            healthPercent: min(100, max(0, health)),
            streakDays: max(0, prefs.integer(forKey: "HifzStreakDays")),
            nextPageId: nextPage == 0 ? 582 : nextPage,
            nextSurahName: prefs.string(forKey: "HifzNextSurahName") ?? "Nebe",
            actionLabel: prefs.string(forKey: "HifzActionLabel") ?? "📖 Yeni Ders: Sayfa 582"
        )
    }
}

struct HafizlikTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> HafizlikEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (HafizlikEntry) -> Void) {
        completion(HafizlikDataHelper.loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HafizlikEntry>) -> Void) {
        let entry = HafizlikDataHelper.loadEntry()
        let nextRefresh = Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

struct HafizlikWidgetEntryView: View {
    var entry: HafizlikEntry
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.widgetFamily) var family

    var body: some View {
        if #available(iOS 16.0, *) {
            switch family {
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Text("🕌 Hafızlık • %\(entry.healthPercent)")
                        .font(.system(size: 10, weight: .bold))
                    Text("\(entry.rankEmoji) \(entry.rankTitle)")
                        .font(.system(size: 11, weight: .bold))
                        .lineLimit(1)
                    Text(entry.actionLabel)
                        .font(.system(size: 9, weight: .medium))
                        .lineLimit(1)
                }
                .widgetBackground(Color.clear)
            case .accessoryInline:
                Text("🕌 Hıfz: Has \(entry.hasCount) • %\(entry.healthPercent)")
                    .widgetBackground(Color.clear)
            default:
                mainContent
            }
        } else {
            mainContent
        }
    }

    @ViewBuilder
    private var mainContent: some View {
        let isDark = colorScheme == .dark
        let bg = isDark ? Color(hex: 0x0D1512) : Color(hex: 0xF8FCFA)
        let cardSurface = isDark ? Color(hex: 0x182520) : Color(hex: 0xE8F3EE)
        let textPrimary = isDark ? Color(hex: 0xECFAF4) : Color(hex: 0x1A2B25)
        let textSecondary = isDark ? Color(hex: 0x9AB5AB) : Color(hex: 0x526E64)
        let emerald = isDark ? Color(hex: 0x3EA388) : Color(hex: 0x236B56)
        let hasDue = entry.dueCount > 0

        ZStack {
            bg
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("🕌 HAFIZLIK")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(emerald)
                    Spacer()
                    Text(hasDue ? "⚠️ \(entry.dueCount) Tekrar" : "%\(entry.healthPercent)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(hasDue ? Color(hex: 0xD97706) : emerald)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill((hasDue ? Color(hex: 0xF59E0B) : emerald).opacity(0.15)))
                }

                Text("\(entry.rankEmoji) \(entry.rankTitle)")
                    .font(.system(size: family == .systemSmall ? 14 : 16, weight: .bold))
                    .foregroundColor(textPrimary)
                    .lineLimit(1)

                if family != .systemSmall {
                    HStack(spacing: 6) {
                        stagePill("Ham \(entry.hamCount)", color: Color(hex: 0xEF4444))
                        stagePill("Pişmiş \(entry.pismisCount)", color: Color(hex: 0xD97706))
                        stagePill("Has \(entry.hasCount)", color: Color(hex: 0x10B981))
                        stagePill("🔥 \(entry.streakDays)g", color: Color(hex: 0x0284C7))
                    }
                } else {
                    Text("🟢 Has \(entry.hasCount) • 🟡 Pişmiş \(entry.pismisCount)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(textSecondary)
                }

                Spacer(minLength: 0)

                HStack {
                    Text(entry.actionLabel)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(hasDue ? Color(hex: 0xD97706) : textPrimary)
                        .lineLimit(1)
                    Spacer()
                    Text("\(entry.nextSurahName) ›")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(textSecondary)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 10).fill(cardSurface))
            }
            .padding(12)
        }
        .widgetBackground(bg)
    }

    private func stagePill(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 8).fill(color.opacity(0.14)))
    }
}

struct HafizlikWidget: Widget {
    let kind: String = "HafizlikWidget"

    private var supportedFamiliesList: [WidgetFamily] {
        if #available(iOS 16.0, *) {
            return [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline]
        } else {
            return [.systemSmall, .systemMedium]
        }
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HafizlikTimelineProvider()) { entry in
            HafizlikWidgetEntryView(entry: entry)
                .widgetURL(URL(string: "zikirce://ezber?homeWidget"))
        }
        .configurationDisplayName("Hafızlık Rahlesi")
        .description("Ham, Pişmiş ve Has hafızlık durumunuzu ve vakti gelen tekrarları takip edin.")
        .supportedFamilies(supportedFamiliesList)
        .contentMarginsDisabledIfAvailable()
    }
}
