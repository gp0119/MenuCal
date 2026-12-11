import Foundation

struct CalendarGenerator {
    let calendar: Calendar
    private let holidayCalendar: HolidayCalendarService

    init(calendar: Calendar = .current, holidayCalendar: HolidayCalendarService = .shared) {
        self.calendar = calendar
        self.holidayCalendar = holidayCalendar
    }

    func day(for date: Date, weekStartDay: WeekStartDay = .sunday, today: Date = .now) -> CalendarDay {
        var cal = calendar
        cal.firstWeekday = weekStartDay.firstWeekday
        let todayKey = CalendarDay.makeDayKey(for: today, calendar: cal)
        let c = cal.dateComponents([.year, .month, .day, .weekOfYear, .weekday], from: date)
        let year = c.year ?? 1970
        let month = c.month ?? 1
        let dayNum = c.day ?? 1
        let dayKey = CalendarDay.makeDayKey(year: year, month: month, day: dayNum)
        let weekday = c.weekday ?? 1
        return CalendarDay(
            date: date,
            year: year,
            month: month,
            day: dayNum,
            weekOfYear: c.weekOfYear ?? 1,
            isWeekend: weekday == 1 || weekday == 7,
            isToday: dayKey == todayKey,
            publicHolidayKind: holidayCalendar.kind(forDayKey: dayKey)
        )
    }

    /// Computes the week ID that should be positioned at the top of the scroll view
    /// to show `date` in its month, without generating the entire 5-year week grid.
    func initialVisibleWeekID(showing date: Date, weekStartDay: WeekStartDay) -> String? {
        var cal = calendar
        cal.firstWeekday = weekStartDay.firstWeekday

        guard
            let monthStart = startOfMonth(for: date),
            let firstWeekStart = startOfWeek(containing: monthStart, calendar: cal),
            let dayWeekStart = startOfWeek(containing: date, calendar: cal)
        else {
            return nil
        }

        let weeksBetween = cal.dateComponents([.day], from: firstWeekStart, to: dayWeekStart).day.map { $0 / 7 } ?? 0
        let visibleOffset = max(0, weeksBetween - CalendarGridLayout.rowCount + 1)
        guard let visibleWeekStart = cal.date(byAdding: .day, value: visibleOffset * 7, to: firstWeekStart) else {
            return nil
        }
        return CalendarDay.makeDayID(for: visibleWeekStart, calendar: cal)
    }

    func months(around date: Date = .now, past: Int = 30, future: Int = 29) -> [CalendarMonth] {
        guard let anchor = startOfMonth(for: date) else { return [] }

        var result: [CalendarMonth] = []
        result.reserveCapacity(past + future + 1)
        for offset in -past...future {
            if let monthDate = calendar.date(byAdding: .month, value: offset, to: anchor) {
                result.append(CalendarMonth(startDate: monthDate, calendar: calendar))
            }
        }
        return result
    }

    func month(containing date: Date = .now) -> CalendarMonth? {
        guard let anchor = startOfMonth(for: date) else { return nil }
        return CalendarMonth(startDate: anchor, calendar: calendar)
    }

    func weeks(
        around date: Date = .now,
        past: Int = 30,
        future: Int = 29,
        weekStartDay: WeekStartDay = .sunday,
        today: Date = .now
    ) -> [CalendarWeek] {
        var cal = calendar
        cal.firstWeekday = weekStartDay.firstWeekday

        let columns = CalendarGridLayout.columnCount

        guard
            let anchorMonth = startOfMonth(for: date),
            let firstMonthStart = cal.date(byAdding: .month, value: -past, to: anchorMonth),
            let lastMonthStart = cal.date(byAdding: .month, value: future, to: anchorMonth),
            let lastMonthEnd = cal.date(
                byAdding: DateComponents(month: 1, day: -1), to: lastMonthStart),
            let gridStart = startOfWeek(containing: firstMonthStart, calendar: cal)
        else {
            return []
        }

        let todayKey = CalendarDay.makeDayKey(for: today, calendar: cal)
        let estimatedWeeks = ((past + future + 1) * 31) / 7 + 4
        var result: [CalendarWeek] = []
        result.reserveCapacity(estimatedWeeks)

        var weekStart = gridStart
        // Weeks tile continuously (no gaps, no repeats); a week's owning month is
        // the month of its 4th day, which holds the majority of the week's days.
        while weekStart <= lastMonthEnd {
            var days: [CalendarDay] = []
            days.reserveCapacity(columns)

            for col in 0..<columns {
                guard let dayDate = cal.date(byAdding: .day, value: col, to: weekStart) else {
                    continue
                }
                let c = cal.dateComponents([.year, .month, .day, .weekOfYear, .weekday], from: dayDate)
                let year = c.year ?? 1970
                let month = c.month ?? 1
                let dayNum = c.day ?? 1
                let dayKey = CalendarDay.makeDayKey(year: year, month: month, day: dayNum)
                let weekday = c.weekday ?? 1

                days.append(
                    CalendarDay(
                        date: dayDate,
                        year: year,
                        month: month,
                        day: dayNum,
                        weekOfYear: c.weekOfYear ?? 1,
                        isWeekend: weekday == 1 || weekday == 7,
                        isToday: dayKey == todayKey,
                        publicHolidayKind: holidayCalendar.kind(forDayKey: dayKey)
                    )
                )
            }

            if let firstDay = days.first, let lastDay = days.last {
                let majorityDay = days.count > 3 ? days[3] : firstDay
                result.append(
                    CalendarWeek(
                        id: firstDay.id,
                        monthID: majorityDay.monthID,
                        startDayKey: firstDay.dayKey,
                        endDayKey: lastDay.dayKey,
                        days: days
                    )
                )
            }

            guard let next = cal.date(byAdding: .day, value: columns, to: weekStart) else {
                break
            }
            weekStart = next
        }
        return result
    }

    private func startOfMonth(for date: Date) -> Date? {
        let components = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: components)
    }

    private func startOfWeek(containing date: Date, calendar cal: Calendar) -> Date? {
        let weekday = cal.component(.weekday, from: date)
        let leadingDays = (weekday - cal.firstWeekday + 7) % 7
        return cal.date(byAdding: .day, value: -leadingDays, to: date)
    }
}
