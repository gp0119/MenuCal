import AppKit
import Combine
import Sparkle
import SwiftUI

@MainActor
private final class CalendarMenuModel: ObservableObject {
    private struct Data {
        let weeks: [CalendarWeek]
        let fallbackMonth: CalendarMonth
        let monthsByID: [String: CalendarMonth]
        let daysByID: [String: CalendarDay]
        let weekIndexByID: [String: Int]
        let firstDayWeekIDByMonthID: [String: String]
        let todayDayKey: Int
        let today: CalendarDay?
    }

    @Published private var data: Data

    var weeks: [CalendarWeek] { data.weeks }
    var today: CalendarDay? { data.today }
    var todayDayKey: Int { data.todayDayKey }
    var fallbackMonth: CalendarMonth { data.fallbackMonth }
    var monthsByID: [String: CalendarMonth] { data.monthsByID }
    var weekIndexByID: [String: Int] { data.weekIndexByID }
    var firstDayWeekIDByMonthID: [String: String] { data.firstDayWeekIDByMonthID }

    init(weekStartDay: WeekStartDay, today: Date = .now) {
        data = Self.makeData(around: today, weekStartDay: weekStartDay, today: today)
    }

    func regenerate(around date: Date, weekStartDay: WeekStartDay, today: Date = .now) {
        data = Self.makeData(around: date, weekStartDay: weekStartDay, today: today)
    }

    func day(matching id: String) -> CalendarDay? {
        data.daysByID[id]
    }

    /// Returns true if the target month is already loaded with sufficient scroll buffer
    /// on both sides so we can jump directly without regenerating the 5-year range.
    func canScrollDirectly(toMonthID monthID: String, marginWeeks: Int = 24) -> Bool {
        guard
            let weekID = firstDayWeekIDByMonthID[monthID],
            let index = weekIndexByID[weekID]
        else {
            return false
        }
        return index >= marginWeeks && index <= weeks.count - marginWeeks
    }

    func firstVisibleWeekID(showing day: CalendarDay) -> String? {
        guard
            let firstWeekID = firstDayWeekIDByMonthID[day.monthID],
            let firstWeekIndex = weekIndexByID[firstWeekID],
            let dayWeekIndex = weeks[firstWeekIndex...].firstIndex(where: { week in
                week.contains(dayKey: day.dayKey)
            })
        else { return nil }

        let firstVisibleIndex = max(firstWeekIndex, dayWeekIndex - CalendarGridLayout.rowCount + 1)
        return weeks[firstVisibleIndex].id
    }

    private static func makeData(around date: Date, weekStartDay: WeekStartDay, today: Date) -> Data {
        let generator = CalendarGenerator()
        let weeks = generator.weeks(around: date, weekStartDay: weekStartDay, today: today)
        let todayKey = CalendarDay.makeDayKey(for: today)

        var weekIndexByID: [String: Int] = [:]
        weekIndexByID.reserveCapacity(weeks.count)
        var firstDayWeekIDByMonthID: [String: String] = [:]
        firstDayWeekIDByMonthID.reserveCapacity(64)
        var daysByID: [String: CalendarDay] = [:]
        daysByID.reserveCapacity(weeks.count * CalendarGridLayout.columnCount)
        var todayDay: CalendarDay?

        for (index, week) in weeks.enumerated() {
            weekIndexByID[week.id] = index
            for day in week.days {
                daysByID[day.id] = day
                if day.day == 1 {
                    firstDayWeekIDByMonthID[day.monthID] = week.id
                }
                if day.dayKey == todayKey {
                    todayDay = day
                }
            }
        }

        let months = generator.months(around: date)
        return Data(
            weeks: weeks,
            fallbackMonth: generator.month(containing: date) ?? months[months.count / 2],
            monthsByID: Dictionary(uniqueKeysWithValues: months.map { ($0.id, $0) }),
            daysByID: daysByID,
            weekIndexByID: weekIndexByID,
            firstDayWeekIDByMonthID: firstDayWeekIDByMonthID,
            todayDayKey: todayKey,
            today: todayDay
        )
    }
}

struct CalendarMenuView: View {
    @Environment(SettingsStore.self) private var store

    private let weekStartDay: WeekStartDay
    private let updater: SPUUpdater
    private let currentDate: Date
    @StateObject private var model: CalendarMenuModel

    private let initialScrollWeekID: String?

    @State private var scrollRequest: CalendarScrollRequest?
    @State private var scrollRequestToken = 0
    @State private var visibleMonth: CalendarMonth
    @State private var selectedDay: CalendarDay
    @State private var lastResetDayID: String

    private var accentColor: Color {
        store.calendar.accentColor?.color ?? CalendarColor.defaultAccent.color
    }

    private var holidayColor: Color {
        store.calendar.holidayColor?.color ?? CalendarColor.defaultHoliday.color
    }

    private var workdayColor: Color {
        store.calendar.workdayColor?.color ?? CalendarColor.defaultWorkday.color
    }

    private var festivalColor: Color {
        store.calendar.festivalColor?.color ?? CalendarColor.defaultFestival.color
    }

    private var solarTermColor: Color {
        store.calendar.solarTermColor?.color ?? CalendarColor.defaultSolarTerm.color
    }

    init(weekStartDay: WeekStartDay = .sunday, updater: SPUUpdater, currentDate: Date = .now) {
        self.weekStartDay = weekStartDay
        self.updater = updater
        self.currentDate = currentDate

        // Pass the constructor directly into StateObject's @autoclosure so SwiftUI
        // only generates the 5-year week grid ONCE instead of on every re-init.
        _model = StateObject(
            wrappedValue: CalendarMenuModel(weekStartDay: weekStartDay, today: currentDate)
        )

        let generator = CalendarGenerator()
        let initialToday = generator.day(for: currentDate, weekStartDay: weekStartDay, today: currentDate)
        let initialVisibleMonth = generator.month(containing: currentDate)
            ?? CalendarMonth(startDate: currentDate, calendar: .current)
        initialScrollWeekID = generator.initialVisibleWeekID(
            showing: currentDate,
            weekStartDay: weekStartDay
        )
        _visibleMonth = State(initialValue: initialVisibleMonth)
        _selectedDay = State(initialValue: initialToday)
        _lastResetDayID = State(initialValue: initialToday.id)
    }

    private var currentDayID: String {
        CalendarDay.makeDayID(for: currentDate)
    }

    private var currentDayKey: Int {
        CalendarDay.makeDayKey(for: currentDate)
    }

    private func month(focusedBy topWeekID: String?) -> CalendarMonth {
        guard
            let topWeekID,
            let topIndex = model.weekIndexByID[topWeekID]
        else {
            return model.fallbackMonth
        }
        // Focus the month a few rows below the top-most week so the next month
        // lights up while it is still scrolling into view, rather than only once
        // its 1st reaches the very top.
        let monthFocusLookahead = 2
        let focusIndex = min(topIndex + monthFocusLookahead, model.weeks.count - 1)
        let monthID = model.weeks[focusIndex].monthID
        return model.monthsByID[monthID] ?? model.fallbackMonth
    }

    private var displayedSelectedDay: CalendarDay {
        if
            !store.remembersLastDisplayedDate,
            selectedDay.id == lastResetDayID,
            lastResetDayID != currentDayID,
            let currentDay = model.day(matching: currentDayID)
        {
            return currentDay
        }
        return selectedDay
    }

    private func navigateToMonth(year: Int, month: Int, animated: Bool = false) {
        let monthID = CalendarDay.makeMonthID(year: year, month: month)
        if model.canScrollDirectly(toMonthID: monthID) {
            if let targetMonth = model.monthsByID[monthID] {
                visibleMonth = targetMonth
            }
            scrollToLoadedMonth(monthID: monthID, disablesAnimations: !animated)
            return
        }

        guard
            let date = Calendar.current.date(
                from: DateComponents(year: year, month: month, day: 1))
        else {
            return
        }

        model.regenerate(around: date, weekStartDay: weekStartDay, today: currentDate)
        if let targetMonth = model.monthsByID[monthID] {
            visibleMonth = targetMonth
        }
        Task { @MainActor in
            await Task.yield()
            scrollToLoadedMonth(monthID: monthID, disablesAnimations: true)
        }
    }

    private func stepMonth(by delta: Int) {
        guard
            let targetDate = Calendar.current.date(
                byAdding: .month,
                value: delta,
                to: visibleMonth.startDate
            )
        else {
            return
        }
        let components = Calendar.current.dateComponents([.year, .month], from: targetDate)
        guard let year = components.year, let month = components.month else { return }
        navigateToMonth(year: year, month: month, animated: true)
    }

    private func scrollToLoadedMonth(monthID: String, disablesAnimations: Bool = false) {
        guard let weekID = model.firstDayWeekIDByMonthID[monthID] else { return }
        requestScroll(to: weekID, disablesAnimations: disablesAnimations)
    }

    private func requestScroll(to weekID: String, disablesAnimations: Bool = false) {
        scrollRequestToken += 1
        scrollRequest = CalendarScrollRequest(
            weekID: weekID,
            token: scrollRequestToken,
            disablesAnimations: disablesAnimations
        )
    }

    private func resetToCurrentMonth(referenceDate: Date = .now, animated: Bool = false) {
        let targetKey = CalendarDay.makeDayKey(for: referenceDate)
        let targetID = CalendarDay.makeDayID(for: referenceDate)

        // Reuse the existing 5-year week grid whenever today is already loaded
        // and up-to-date, avoiding ~1,825 day allocations on every popover close.
        if
            model.todayDayKey == targetKey,
            let existingToday = model.day(matching: targetID),
            let weekID = model.firstVisibleWeekID(showing: existingToday)
        {
            selectedDay = existingToday
            lastResetDayID = existingToday.id
            if let todayMonth = model.monthsByID[existingToday.monthID] {
                visibleMonth = todayMonth
            }
            requestScroll(to: weekID, disablesAnimations: !animated)
            return
        }

        model.regenerate(around: referenceDate, weekStartDay: weekStartDay, today: referenceDate)
        let today = model.today
            ?? CalendarGenerator().day(for: referenceDate, weekStartDay: weekStartDay, today: referenceDate)
        selectedDay = today
        lastResetDayID = today.id
        if let todayMonth = model.monthsByID[today.monthID] {
            visibleMonth = todayMonth
        }
        Task { @MainActor in
            await Task.yield()
            if let weekID = model.firstVisibleWeekID(showing: today) {
                requestScroll(to: weekID, disablesAnimations: true)
            }
        }
    }

    var body: some View {
        let activeSelectedDay = displayedSelectedDay
        let todayKey = currentDayKey

        VStack(alignment: .leading, spacing: 10) {
            CalendarHeaderView(
                month: visibleMonth,
                currentDate: currentDate,
                usesTranslucentBackground: store.usesTranslucentCalendarBackground,
                onPreviousMonth: { stepMonth(by: -1) },
                onNextMonth: { stepMonth(by: 1) },
                onGoToToday: { resetToCurrentMonth(referenceDate: currentDate, animated: true) },
                onSelectMonth: { year, month in
                    navigateToMonth(year: year, month: month, animated: false)
                },
                updater: updater,
                accentColor: accentColor
            )
            .padding(.trailing, CalendarGridLayout.trailingPadding)

            VStack(spacing: 4) {
                WeekdayHeaderView(
                    weekStartDay: weekStartDay,
                    showWeekNumbers: store.showsWeekNumbers
                )

                CalendarScrollView(
                    initialScrollWeekID: initialScrollWeekID,
                    scrollRequest: scrollRequest,
                    weeks: model.weeks,
                    focusedMonthID: visibleMonth.id,
                    showLunarCalendar: store.calendar.showLunarCalendar,
                    showSolarTerms: store.calendar.showSolarTerms,
                    showPublicHolidays: store.calendar.showPublicHolidays,
                    showWeekNumbers: store.showsWeekNumbers,
                    usesTranslucentBackground: store.usesTranslucentCalendarBackground,
                    selectedDayKey: activeSelectedDay.dayKey,
                    todayDayKey: todayKey,
                    accentColor: accentColor,
                    holidayColor: holidayColor,
                    workdayColor: workdayColor,
                    festivalColor: festivalColor,
                    solarTermColor: solarTermColor,
                    onSelectDay: { selectedDay = $0 },
                    onTopWeekChange: { topWeekID in
                        let newVisibleMonth = month(focusedBy: topWeekID)
                        if newVisibleMonth.id != visibleMonth.id {
                            visibleMonth = newVisibleMonth
                        }
                    }
                )
            }

            Divider()
                .opacity(0.6)
                .padding(.trailing, CalendarGridLayout.trailingPadding)

            SelectedDayDetailView(
                day: activeSelectedDay,
                referenceDate: currentDate,
                showLunarCalendar: store.calendar.showLunarCalendar,
                showSolarTerms: store.calendar.showSolarTerms,
                showPublicHolidays: store.calendar.showPublicHolidays,
                usesTranslucentBackground: store.usesTranslucentCalendarBackground,
                accentColor: accentColor,
                holidayColor: holidayColor,
                workdayColor: workdayColor,
                festivalColor: festivalColor,
                solarTermColor: solarTermColor
            )
            .padding(.trailing, CalendarGridLayout.trailingPadding)
        }
        .padding(.top, 14)
        .padding(.leading, CalendarGridLayout.menuLeadingPadding)
        .padding(.bottom, 14)
        .padding(.trailing, CalendarGridLayout.menuTrailingPadding)
        .frame(width: CalendarGridLayout.windowWidth(showWeekNumbers: store.showsWeekNumbers))
        .background {
            if !store.usesTranslucentCalendarBackground {
                Color(nsColor: .windowBackgroundColor)
            } else if #unavailable(macOS 26) {
                Rectangle().fill(.regularMaterial)
            }
        }
        .onChange(of: currentDayID) { _, _ in
            if !store.remembersLastDisplayedDate {
                resetToCurrentMonth(referenceDate: currentDate)
            }
        }
        .onAppear {
            if
                !store.remembersLastDisplayedDate,
                selectedDay.id == lastResetDayID,
                lastResetDayID != currentDayID
            {
                resetToCurrentMonth(referenceDate: currentDate)
            }
        }
        .onDisappear {
            if !store.remembersLastDisplayedDate {
                resetToCurrentMonth(referenceDate: currentDate)
            }
        }
    }
}
