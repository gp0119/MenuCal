//
//  MenuBarLabelBuilder.swift
//  MenuCal
//
//  Created by gp on 2026/6/8.
//

import Foundation

struct MenuBarCalendarGlyph: Hashable {
    enum Variant: Hashable {
        case minimalCalendar
        case outlinedDay
        case solidDay
        case splitCard
    }

    let variant: Variant
    let headerText: String?
    let bodyText: String
}

struct MenuBarSegment: Identifiable, Hashable {
    enum Kind: Hashable {
        case icon(systemName: String)
        case calendarGlyph(MenuBarCalendarGlyph)
        case text(String)
    }

    let id: MenuBarComponent
    let kind: Kind
}

enum MenuBarLabelBuilder {
    static func segments(
        for settings: MenuBarDisplaySettings,
        date: Date,
        uses24HourTime: Bool,
        showsAMPM: Bool
    ) -> [MenuBarSegment] {
        var result: [MenuBarSegment] = []
        result.reserveCapacity(settings.items.count)
        for item in settings.items where item.isEnabled {
            if let seg = segment(
                for: item.component,
                date: date,
                settings: settings,
                uses24HourTime: uses24HourTime,
                showsAMPM: showsAMPM
            ) {
                result.append(seg)
            }
        }
        return result
    }

    private static func segment(
        for component: MenuBarComponent,
        date: Date,
        settings: MenuBarDisplaySettings,
        uses24HourTime: Bool,
        showsAMPM: Bool
    ) -> MenuBarSegment? {
        let showSeconds = settings.showSeconds
        switch component {
        case .icon:
            return iconSegment(style: settings.iconStyle, date: date)
        case .year:
            return text(component, yearFormatter.string(from: date))
        case .lunarYear:
            return text(component, LunarDateFormatter.shared.lunarYear(for: date))
        case .lunarDay:
            return text(component, LunarDateFormatter.shared.lunarDay(for: date))
        case .date:
            return text(component, dateFormatter.string(from: date))
        case .weekday:
            return text(component, weekdayFormatter.string(from: date))
        case .time:
            let formatter: DateFormatter
            if uses24HourTime {
                formatter = showSeconds ? timeWithSecondsFormatter : timeFormatter
            } else if showsAMPM {
                formatter = showSeconds ? twelveHourTimeWithSecondsFormatter : twelveHourTimeFormatter
            } else {
                formatter = showSeconds
                    ? twelveHourTimeWithoutPeriodWithSecondsFormatter
                    : twelveHourTimeWithoutPeriodFormatter
            }
            return text(component, formatter.string(from: date))
        }
    }

    /// The custom handcrafted calendar glyph for a given icon style.
    /// Shared with the settings picker and preview.
    static func iconGlyph(for style: MenuBarIconStyle, date: Date) -> MenuBarCalendarGlyph? {
        let dayText = dayFormatter.string(from: date)
        switch style {
        case .calendar:
            return MenuBarCalendarGlyph(
                variant: .minimalCalendar,
                headerText: nil,
                bodyText: ""
            )
        case .sfDayOfMonth:
            return MenuBarCalendarGlyph(
                variant: .outlinedDay,
                headerText: nil,
                bodyText: dayText
            )
        case .solidDay:
            return MenuBarCalendarGlyph(
                variant: .solidDay,
                headerText: nil,
                bodyText: dayText
            )
        case .dayOfMonth:
            return MenuBarCalendarGlyph(
                variant: .splitCard,
                headerText: monthFormatter.string(from: date),
                bodyText: dayText
            )
        case .weekday:
            let weekdayIndex = max(0, min(6, calendar.component(.weekday, from: date) - 1))
            return MenuBarCalendarGlyph(
                variant: .splitCard,
                headerText: shortWeekdays[weekdayIndex],
                bodyText: dayText
            )
        }
    }

    static func iconSystemName(for style: MenuBarIconStyle, date: Date) -> String? {
        nil
    }

    private static func iconSegment(style: MenuBarIconStyle, date: Date) -> MenuBarSegment? {
        if let systemName = iconSystemName(for: style, date: date) {
            return MenuBarSegment(id: .icon, kind: .icon(systemName: systemName))
        }

        guard let glyph = iconGlyph(for: style, date: date) else { return nil }
        return MenuBarSegment(id: .icon, kind: .calendarGlyph(glyph))
    }

    private static func text(_ component: MenuBarComponent, _ value: String) -> MenuBarSegment? {
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        return MenuBarSegment(id: component, kind: .text(trimmed))
    }

    private static let locale = Locale(identifier: "zh_CN")
    private static var calendar: Calendar { Calendar.autoupdatingCurrent }
    private static let shortWeekdays = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]

    private static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = .autoupdatingCurrent
        formatter.dateFormat = format
        return formatter
    }

    private static let yearFormatter = formatter("yyyy年")
    private static let monthFormatter = formatter("M月")
    private static let dayFormatter = formatter("d")
    private static let dateFormatter = formatter("M月d日")
    private static let weekdayFormatter = formatter("EEE")
    private static let timeFormatter = formatter("HH:mm")
    private static let timeWithSecondsFormatter = formatter("HH:mm:ss")
    private static let twelveHourTimeFormatter = formatter("a h:mm")
    private static let twelveHourTimeWithSecondsFormatter = formatter("a h:mm:ss")
    private static let twelveHourTimeWithoutPeriodFormatter = formatter("h:mm")
    private static let twelveHourTimeWithoutPeriodWithSecondsFormatter = formatter("h:mm:ss")
}
