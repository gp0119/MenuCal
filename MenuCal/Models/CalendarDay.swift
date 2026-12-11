import Foundation

struct CalendarDay: Identifiable, Hashable, Sendable {
    let id: String
    let dayKey: Int
    let monthID: String
    let date: Date
    let year: Int
    let month: Int
    let day: Int
    let weekOfYear: Int
    let isWeekend: Bool
    let isToday: Bool
    let publicHolidayKind: PublicHolidayKind?

    var formattedDate: String {
        LunarDateFormatter.shared.metadata(for: self).formattedDate
    }

    init(
        date: Date,
        year: Int,
        month: Int,
        day: Int,
        weekOfYear: Int,
        isWeekend: Bool,
        isToday: Bool,
        publicHolidayKind: PublicHolidayKind? = nil
    ) {
        self.date = date
        self.year = year
        self.month = month
        self.day = day
        self.weekOfYear = weekOfYear
        self.isWeekend = isWeekend
        self.isToday = isToday
        self.publicHolidayKind = publicHolidayKind
        self.dayKey = Self.makeDayKey(year: year, month: month, day: day)
        self.monthID = Self.makeMonthID(year: year, month: month)
        self.id = Self.makeDayID(year: year, month: month, day: day)
    }

    init(
        date: Date,
        day: Int? = nil,
        isToday: Bool,
        publicHolidayKind: PublicHolidayKind? = nil,
        calendar: Calendar = .current
    ) {
        let components = calendar.dateComponents([.year, .month, .day, .weekOfYear, .weekday], from: date)
        let resolvedYear = components.year ?? 1970
        let resolvedMonth = components.month ?? 1
        let resolvedDay = day ?? components.day ?? 1
        let weekday = components.weekday ?? 1
        self.init(
            date: date,
            year: resolvedYear,
            month: resolvedMonth,
            day: resolvedDay,
            weekOfYear: components.weekOfYear ?? 1,
            isWeekend: weekday == 1 || weekday == 7,
            isToday: isToday,
            publicHolidayKind: publicHolidayKind
        )
    }

    static func makeDayKey(year: Int, month: Int, day: Int) -> Int {
        year * 10_000 + month * 100 + day
    }

    static func makeDayKey(for date: Date, calendar: Calendar = .current) -> Int {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return makeDayKey(year: c.year ?? 1970, month: c.month ?? 1, day: c.day ?? 1)
    }

    static func makeMonthID(year: Int, month: Int) -> String {
        let monthStr = month < 10 ? "0\(month)" : "\(month)"
        return "\(year)-\(monthStr)"
    }

    static func makeDayID(year: Int, month: Int, day: Int) -> String {
        let monthStr = month < 10 ? "0\(month)" : "\(month)"
        let dayStr = day < 10 ? "0\(day)" : "\(day)"
        return "\(year)-\(monthStr)-\(dayStr)"
    }

    static func makeDayID(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return makeDayID(year: c.year ?? 1970, month: c.month ?? 1, day: c.day ?? 1)
    }
}
