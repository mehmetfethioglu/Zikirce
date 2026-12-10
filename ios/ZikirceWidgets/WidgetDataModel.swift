import Foundation
import SwiftUI

// MARK: - Constants & Shared Preferences
enum WidgetConstants {
    static let appGroupId = "group.com.akarworks.zikirce"

    static var userDefaults: UserDefaults? {
        return UserDefaults(suiteName: appGroupId)
    }
}

// MARK: - Color Hex Helper
extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xff) / 255.0
        let green = Double((hex >> 8) & 0xff) / 255.0
        let blue = Double(hex & 0xff) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    init(hex: Int, alpha: Double = 1.0) {
        self.init(hex: UInt(bitPattern: hex), alpha: alpha)
    }

    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch clean.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Zero-Battery Live Countdown View
struct LivePrayerCountdownText: View {
    let startDate: Date
    let targetDate: Date
    var font: Font = .body
    var color: Color = .primary
    var alignment: TextAlignment = .center

    var body: some View {
        let safeStart = min(startDate, targetDate.addingTimeInterval(-1))
        let safeEnd = max(targetDate, safeStart.addingTimeInterval(1))
        Group {
            if #available(iOS 16.0, *) {
                Text(timerInterval: safeStart...safeEnd, countsDown: true, showsHours: true)
            } else {
                Text(safeEnd, style: .timer)
            }
        }
        .font(font)
        .foregroundColor(color)
        .multilineTextAlignment(alignment)
        .monospacedDigit()
    }
}

// MARK: - Widget View Extension for Cross-iOS Compatibility
extension View {
    @ViewBuilder
    func widgetContainerBackground(_ backgroundView: some View) -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(for: .widget) {
                backgroundView
            }
        } else {
            self.background(backgroundView)
        }
    }

    @ViewBuilder
    func widgetBackground(_ backgroundView: some View) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            containerBackground(for: .widget) {
                backgroundView
            }
        } else {
            background(backgroundView)
        }
    }
}
