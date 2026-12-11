import Foundation

/// 查表返回国务院公布的法定放假日与调休上班日。
/// 数据来自打包的 `PublicHolidays.json`（来源 holiday-cn / 国务院办公厅通知）。
struct HolidayCalendarService: Sendable {
    static let shared = HolidayCalendarService()

    private let lookup: [Int: PublicHolidayKind]

    init() {
        lookup = Self.loadLookup()
    }

    func kind(forDayKey dayKey: Int) -> PublicHolidayKind? {
        lookup[dayKey]
    }

    func kind(for date: Date, calendar: Calendar = .current) -> PublicHolidayKind? {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = components.year, let month = components.month, let day = components.day else {
            return nil
        }
        return lookup[year * 10_000 + month * 100 + day]
    }

    private static func loadLookup() -> [Int: PublicHolidayKind] {
        guard
            let url = Bundle.main.url(forResource: "PublicHolidays", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let raw = try? JSONDecoder().decode([String: String].self, from: data)
        else {
            return [:]
        }
        var result: [Int: PublicHolidayKind] = [:]
        result.reserveCapacity(raw.count)
        for (key, value) in raw {
            if let intKey = Int(key), let kind = PublicHolidayKind(rawValue: value) {
                result[intKey] = kind
            }
        }
        return result
    }
}
