//
//  DisplayFormats.swift
//  Tachidoku
//
//  The date, time and relative timestamp formats chosen in Appearance.
//

import Foundation

enum DisplayDateFormat: String, Codable, CaseIterable, Identifiable {
    case `default` = "default"
    case monthDayYear = "MM/dd/yy"
    case dayMonthYear = "dd/MM/yy"
    case yearMonthDay = "yyyy-MM-dd"
    case dayMonthNameYear = "dd MMM yyyy"
    case monthNameDayYear = "MMM dd, yyyy"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .default: return "Default"
        case .monthDayYear: return "MM/dd/yy"
        case .dayMonthYear: return "dd/MM/yy"
        case .yearMonthDay: return "yyyy-MM-dd"
        case .dayMonthNameYear: return "dd MMM yyyy"
        case .monthNameDayYear: return "MMM dd, yyyy"
        }
    }

    var pattern: String? {
        switch self {
        case .default: return nil
        default: return rawValue
        }
    }

    var menuTitle: String {
        "\(title) (\(DisplayFormat.absoluteDate(Date(), format: self)))"
    }
}

enum DisplayTimeFormat: String, Codable, CaseIterable, Identifiable {
    case followLanguage = "follow-language"
    case followSystem = "follow-system"
    case twentyFourHour = "24-hour"
    case twelveHour = "12-hour"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .followLanguage: return "Follow language"
        case .followSystem: return "Follow system"
        case .twentyFourHour: return "24-hour"
        case .twelveHour: return "12-hour"
        }
    }

    var menuTitle: String {
        "\(title) (\(DisplayFormat.timeString(DisplayFormat.sampleTime, format: self)))"
    }
}

enum DisplayFormat {
    /// 1:10, the example the time format choices show.
    static let sampleTime: Date = {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        components.hour = 1
        components.minute = 10
        components.second = 0
        return Calendar.current.date(from: components) ?? Date()
    }()

    static func date(_ date: Date, settings: AidokuSettings) -> String {
        if settings.usesRelativeTimestamps, let relative = relativeLabel(for: date) {
            return relative
        }
        return absoluteDate(date, format: settings.displayDateFormat)
    }

    static func dayTitle(_ date: Date, settings: AidokuSettings) -> String {
        DisplayFormat.date(date, settings: settings)
    }

    static func time(_ date: Date, settings: AidokuSettings) -> String {
        timeString(date, format: settings.displayTimeFormat)
    }

    static func dateTime(_ date: Date, settings: AidokuSettings) -> String {
        let timeText = time(date, settings: settings)
        if settings.usesRelativeTimestamps, let relative = relativeLabel(for: date) {
            return "\(relative), \(timeText)"
        }
        return "\(absoluteDate(date, format: settings.displayDateFormat)), \(timeText)"
    }

    static func absoluteDate(_ date: Date, format: DisplayDateFormat) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        if let pattern = format.pattern {
            formatter.dateFormat = pattern
        } else {
            formatter.dateStyle = .short
            formatter.timeStyle = .none
        }
        return formatter.string(from: date)
    }

    static func timeString(_ date: Date, format: DisplayTimeFormat) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        switch format {
        case .followLanguage:
            formatter.setLocalizedDateFormatFromTemplate("j:mm")
        case .followSystem:
            formatter.dateStyle = .none
            formatter.timeStyle = .short
        case .twentyFourHour:
            formatter.dateFormat = "HH:mm"
        case .twelveHour:
            formatter.dateFormat = "h:mm a"
        }
        return formatter.string(from: date)
    }

    private static func relativeLabel(for date: Date) -> String? {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        return nil
    }
}
