//
//  WeekRowView.swift
//  MenuCal
//
//  Created by gp on 2026/6/4.
//

import SwiftUI

struct WeekRowView: View, Equatable {
    let week: CalendarWeek
    let focusedMonthID: String?
    let showLunarCalendar: Bool
    let showSolarTerms: Bool
    let showPublicHolidays: Bool
    let showWeekNumbers: Bool
    let usesTranslucentBackground: Bool
    let selectedDayKey: Int?
    let todayDayKey: Int?
    let accentColor: Color
    let holidayColor: Color
    let workdayColor: Color
    let festivalColor: Color
    let solarTermColor: Color
    let onSelectDay: (CalendarDay) -> Void

    static func == (lhs: WeekRowView, rhs: WeekRowView) -> Bool {
        lhs.week == rhs.week
            && lhs.focusedMonthID == rhs.focusedMonthID
            && lhs.showLunarCalendar == rhs.showLunarCalendar
            && lhs.showSolarTerms == rhs.showSolarTerms
            && lhs.showPublicHolidays == rhs.showPublicHolidays
            && lhs.showWeekNumbers == rhs.showWeekNumbers
            && lhs.usesTranslucentBackground == rhs.usesTranslucentBackground
            && lhs.selectedDayKey == rhs.selectedDayKey
            && lhs.todayDayKey == rhs.todayDayKey
            && lhs.accentColor == rhs.accentColor
            && lhs.holidayColor == rhs.holidayColor
            && lhs.workdayColor == rhs.workdayColor
            && lhs.festivalColor == rhs.festivalColor
            && lhs.solarTermColor == rhs.solarTermColor
    }

    var body: some View {
        HStack(spacing: 0) {
            if showWeekNumbers, let weekOfYear = week.days.first?.weekOfYear {
                Text("\(weekOfYear)")
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary.opacity(0.75))
                    .frame(width: CalendarGridLayout.weekNumberColumnWidth)
            }

            ForEach(week.days) { day in
                DayCellView(
                    day: day,
                    isFocusedMonth: day.monthID == focusedMonthID,
                    showLunarCalendar: showLunarCalendar,
                    showSolarTerms: showSolarTerms,
                    showPublicHolidays: showPublicHolidays,
                    usesTranslucentBackground: usesTranslucentBackground,
                    isSelected: day.dayKey == selectedDayKey,
                    isToday: day.dayKey == todayDayKey,
                    accentColor: accentColor,
                    holidayColor: holidayColor,
                    workdayColor: workdayColor,
                    festivalColor: festivalColor,
                    solarTermColor: solarTermColor,
                    onSelect: onSelectDay
                )
                .equatable()
            }
        }
        .frame(maxWidth: .infinity)
        // Fixed row height keeps every scroll item uniform, so programmatic
        // scrollTo lands precisely without estimating variable month heights.
        .frame(height: CalendarGridLayout.dayCellSize)
    }
}
