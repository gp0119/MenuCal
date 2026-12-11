import Foundation
import os

struct DayLunarMetadata: Hashable, Sendable {
    let lunarDay: String
    let lunarFullDate: String
    let festival: String?
    let solarTerm: String?
    let formattedDate: String
}

/// 把公历 `Date` 转成日历格子里显示的农历短文本，并缓存单日农历/节日/节气/格式化日期元数据。
///
/// 显示优先级：传统节日 > 节气 > 农历日期。
///
/// - 农历日期、传统节日：由 Foundation 的 `Calendar(identifier: .chinese)` 精确推算。
/// - 24 节气：Foundation 不提供，改用打包的天文真值表 `SolarTerms.json`（按年查表，
///   每年 24 个 `MMDD`，顺序为立春…大寒）。有效范围 1900–2100，超出范围不显示节气。
final class LunarDateFormatter: @unchecked Sendable {
    static let shared = LunarDateFormatter()

    private let chinese = Calendar(identifier: .chinese)
    private let gregorian = Calendar(identifier: .gregorian)
    private let fullDateFormatter: DateFormatter

    private struct CacheState {
        var timeZoneID: String
        var metadataByDayKey: [Int: DayLunarMetadata]
    }

    private let cacheLock: OSAllocatedUnfairLock<CacheState>

    init() {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日 EEEE"
        self.fullDateFormatter = formatter
        self.cacheLock = OSAllocatedUnfairLock(
            initialState: CacheState(
                timeZoneID: TimeZone.current.identifier,
                metadataByDayKey: [:]
            )
        )
    }

    /// 一次查询并缓存指定日期的全部农历/节日/节气/格式化文本，避免在 SwiftUI 渲染热路径重复调用农历推算。
    func metadata(for day: CalendarDay) -> DayLunarMetadata {
        let tzID = TimeZone.current.identifier
        if let cached = cacheLock.withLock({ state -> DayLunarMetadata? in
            if state.timeZoneID != tzID {
                state.timeZoneID = tzID
                state.metadataByDayKey.removeAll(keepingCapacity: true)
                return nil
            }
            return state.metadataByDayKey[day.dayKey]
        }) {
            return cached
        }

        let computed = computeMetadata(
            for: day.date,
            year: day.year,
            month: day.month,
            day: day.day
        )

        cacheLock.withLock { state in
            if state.timeZoneID != tzID {
                state.timeZoneID = tzID
                state.metadataByDayKey.removeAll(keepingCapacity: true)
            }
            if state.metadataByDayKey.count > 2_500 {
                state.metadataByDayKey.removeAll(keepingCapacity: true)
            }
            state.metadataByDayKey[day.dayKey] = computed
        }
        return computed
    }

    func shortText(
        for date: Date,
        showLunarCalendar: Bool = true,
        showSolarTerms: Bool = true
    ) -> String {
        if showLunarCalendar, let festival = festival(for: date) { return festival }
        if showSolarTerms, let term = solarTerm(for: date) { return term }
        return showLunarCalendar ? lunarDay(for: date) : ""
    }

    /// 农历年的干支表示，例如 "乙巳年"。
    func lunarYear(for date: Date) -> String {
        let year = chinese.component(.year, from: date)
        return lunarYearString(forChineseYear: year)
    }

    /// 完整农历日期，例如 "乙巳年 四月初八"。
    func lunarDate(for date: Date) -> String {
        let components = chinese.dateComponents([.year, .month, .day, .isLeapMonth], from: date)
        return lunarFullDateString(from: components)
    }

    func festivalText(for date: Date) -> String? {
        festival(for: date)
    }

    func solarTermText(for date: Date) -> String? {
        solarTerm(for: date)
    }

    /// 纯农历日文本（不含节日/节气替换），例如 "初八"、"正月"。
    func lunarDay(for date: Date) -> String {
        let components = chinese.dateComponents([.month, .day, .isLeapMonth], from: date)
        return lunarDayString(from: components)
    }

    func formattedFullDate(for date: Date) -> String {
        cacheLock.withLock { _ in
            fullDateFormatter.timeZone = .current
            return fullDateFormatter.string(from: date)
        }
    }

    // MARK: - 内部合并计算

    private func computeMetadata(
        for date: Date,
        year: Int,
        month: Int,
        day: Int
    ) -> DayLunarMetadata {
        var localChinese = chinese
        localChinese.timeZone = .current

        let lunar = localChinese.dateComponents([.year, .month, .day, .isLeapMonth], from: date)
        let lunarDayText = lunarDayString(from: lunar)
        let lunarFullText = lunarFullDateString(from: lunar)
        let festivalText = festival(
            for: date,
            solarMonth: month,
            solarDay: day,
            lunarComponents: lunar,
            chineseCalendar: localChinese
        )
        let solarTermText = Self.solarTermTable[year]?[month * 100 + day]
        let formattedDate = formattedFullDate(for: date)

        return DayLunarMetadata(
            lunarDay: lunarDayText,
            lunarFullDate: lunarFullText,
            festival: festivalText,
            solarTerm: solarTermText,
            formattedDate: formattedDate
        )
    }

    private func lunarYearString(forChineseYear year: Int) -> String {
        guard year >= 1 else { return "" }
        let stem = Self.heavenlyStems[(year - 1) % 10]
        let branch = Self.earthlyBranches[(year - 1) % 12]
        return "\(stem)\(branch)年"
    }

    private func lunarDayString(from components: DateComponents) -> String {
        // Foundation's chinese calendar reports day == 0 for a few boundary dates
        // (e.g. 2057-09-28), so reject anything outside 1...30 to keep the lookups
        // below in range instead of crashing on a negative index.
        guard let month = components.month, let day = components.day, (1...30).contains(day), (1...12).contains(month) else {
            return ""
        }
        if day == 1 {
            let name = Self.lunarMonthNames[month - 1]
            return components.isLeapMonth == true ? "闰" + name : name
        }
        return Self.lunarDayNames[day - 1]
    }

    private func lunarFullDateString(from components: DateComponents) -> String {
        guard
            let year = components.year,
            let month = components.month,
            let day = components.day,
            (1...12).contains(month),
            (1...30).contains(day)
        else {
            return ""
        }

        let leapPrefix = components.isLeapMonth == true ? "闰" : ""
        let monthName = Self.lunarMonthNames[month - 1]
        let dayName = Self.lunarDayNames[day - 1]
        return "\(lunarYearString(forChineseYear: year)) \(leapPrefix)\(monthName)\(dayName)"
    }

    // MARK: - 节日

    private func festival(for date: Date) -> String? {
        var localChinese = chinese
        localChinese.timeZone = .current
        var localGregorian = gregorian
        localGregorian.timeZone = .current

        let lunar = localChinese.dateComponents([.month, .day, .isLeapMonth], from: date)
        let solar = localGregorian.dateComponents([.month, .day], from: date)
        guard let solarMonth = solar.month, let solarDay = solar.day else {
            return nil
        }
        return festival(
            for: date,
            solarMonth: solarMonth,
            solarDay: solarDay,
            lunarComponents: lunar,
            chineseCalendar: localChinese
        )
    }

    private func festival(
        for date: Date,
        solarMonth: Int,
        solarDay: Int,
        lunarComponents lunar: DateComponents,
        chineseCalendar: Calendar
    ) -> String? {
        if lunar.isLeapMonth != true, let month = lunar.month, let day = lunar.day {
            if month == 12, day >= 29, isLunarNewYearEve(date, chineseCalendar: chineseCalendar) {
                return "除夕"
            }
            if let festival = Self.lunarFestivals[month * 100 + day] {
                return festival
            }
        }

        if let festival = Self.solarFestivals[solarMonth * 100 + solarDay] {
            return festival
        }
        return nil
    }

    private func isLunarNewYearEve(_ date: Date, chineseCalendar: Calendar) -> Bool {
        var localGregorian = gregorian
        localGregorian.timeZone = .current
        guard let next = localGregorian.date(byAdding: .day, value: 1, to: date) else { return false }
        let components = chineseCalendar.dateComponents([.month, .day], from: next)
        return components.month == 1 && components.day == 1
    }

    // MARK: - 节气（O(1) 查表）

    private func solarTerm(for date: Date) -> String? {
        var localGregorian = gregorian
        localGregorian.timeZone = .current
        let components = localGregorian.dateComponents([.year, .month, .day], from: date)
        guard let year = components.year, let month = components.month, let day = components.day else {
            return nil
        }
        return Self.solarTermTable[year]?[month * 100 + day]
    }
}

// MARK: - 静态数据

private extension LunarDateFormatter {
    static let lunarDayNames = [
        "初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
        "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
        "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十",
    ]

    static let lunarMonthNames = [
        "正月", "二月", "三月", "四月", "五月", "六月",
        "七月", "八月", "九月", "十月", "冬月", "腊月",
    ]

    static let heavenlyStems = ["甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸"]

    static let earthlyBranches = ["子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥"]

    static let lunarFestivals: [Int: String] = [
        101: "春节", 115: "元宵", 202: "龙头节",
        505: "端午", 707: "七夕", 715: "中元",
        815: "中秋", 909: "重阳", 1208: "腊八", 1223: "小年",
    ]

    static let solarFestivals: [Int: String] = [
        101: "元旦", 308: "妇女节", 501: "劳动节",
        601: "儿童节", 910: "教师节", 1001: "国庆",
    ]

    // 顺序与 SolarTerms.json 每年数组一致：立春、雨水、惊蛰…大寒。
    static let solarTermNames = [
        "立春", "雨水", "惊蛰", "春分", "清明", "谷雨", "立夏", "小满",
        "芒种", "夏至", "小暑", "大暑", "立秋", "处暑", "白露", "秋分",
        "寒露", "霜降", "立冬", "小雪", "大雪", "冬至", "小寒", "大寒",
    ]

    // 年份 -> (MMDD Int -> 节气名) 字典，O(1) 查表，避免线性扫描与 String(format:) 分配。
    static let solarTermTable: [Int: [Int: String]] = {
        guard
            let url = Bundle.main.url(forResource: "SolarTerms", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let raw = try? JSONDecoder().decode([String: [String]].self, from: data)
        else {
            return [:]
        }
        var table: [Int: [Int: String]] = [:]
        table.reserveCapacity(raw.count)
        for (yearKey, dates) in raw {
            guard let year = Int(yearKey) else { continue }
            var yearMap: [Int: String] = [:]
            yearMap.reserveCapacity(dates.count)
            for (index, mmdd) in dates.enumerated() where index < solarTermNames.count {
                if let monthDay = Int(mmdd) {
                    yearMap[monthDay] = solarTermNames[index]
                }
            }
            table[year] = yearMap
        }
        return table
    }()
}
