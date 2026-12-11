//
//  CalendarScrollView.swift
//  MenuCal
//
//  Created by gp on 2026/6/4.
//

import SwiftUI

struct CalendarScrollRequest: Equatable {
    let weekID: String
    let token: Int
    let disablesAnimations: Bool
}

struct CalendarScrollView: View {
    @State private var scrollPosition: ScrollPosition

    let initialScrollWeekID: String?
    let scrollRequest: CalendarScrollRequest?
    let weeks: [CalendarWeek]
    let focusedMonthID: String?
    let showLunarCalendar: Bool
    let showSolarTerms: Bool
    let showPublicHolidays: Bool
    let showWeekNumbers: Bool
    let usesTranslucentBackground: Bool
    let selectedDayKey: Int
    let todayDayKey: Int
    let accentColor: Color
    let holidayColor: Color
    let workdayColor: Color
    let festivalColor: Color
    let solarTermColor: Color
    let onSelectDay: (CalendarDay) -> Void
    let onTopWeekChange: (String?) -> Void

    init(
        initialScrollWeekID: String?,
        scrollRequest: CalendarScrollRequest?,
        weeks: [CalendarWeek],
        focusedMonthID: String?,
        showLunarCalendar: Bool,
        showSolarTerms: Bool,
        showPublicHolidays: Bool,
        showWeekNumbers: Bool,
        usesTranslucentBackground: Bool,
        selectedDayKey: Int,
        todayDayKey: Int,
        accentColor: Color,
        holidayColor: Color,
        workdayColor: Color,
        festivalColor: Color,
        solarTermColor: Color,
        onSelectDay: @escaping (CalendarDay) -> Void,
        onTopWeekChange: @escaping (String?) -> Void
    ) {
        var initialPosition = ScrollPosition(idType: String.self)
        if let initialScrollWeekID {
            initialPosition.scrollTo(id: initialScrollWeekID, anchor: .top)
        }
        _scrollPosition = State(initialValue: initialPosition)
        self.initialScrollWeekID = initialScrollWeekID
        self.scrollRequest = scrollRequest
        self.weeks = weeks
        self.focusedMonthID = focusedMonthID
        self.showLunarCalendar = showLunarCalendar
        self.showSolarTerms = showSolarTerms
        self.showPublicHolidays = showPublicHolidays
        self.showWeekNumbers = showWeekNumbers
        self.usesTranslucentBackground = usesTranslucentBackground
        self.selectedDayKey = selectedDayKey
        self.todayDayKey = todayDayKey
        self.accentColor = accentColor
        self.holidayColor = holidayColor
        self.workdayColor = workdayColor
        self.festivalColor = festivalColor
        self.solarTermColor = solarTermColor
        self.onSelectDay = onSelectDay
        self.onTopWeekChange = onTopWeekChange
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(weeks) { week in
                    // Scope selectedDayKey and todayDayKey to the single week that owns
                    // them so selecting a date only invalidates the 1-2 affected rows.
                    WeekRowView(
                        week: week,
                        focusedMonthID: focusedMonthID,
                        showLunarCalendar: showLunarCalendar,
                        showSolarTerms: showSolarTerms,
                        showPublicHolidays: showPublicHolidays,
                        showWeekNumbers: showWeekNumbers,
                        usesTranslucentBackground: usesTranslucentBackground,
                        selectedDayKey: week.contains(dayKey: selectedDayKey) ? selectedDayKey : nil,
                        todayDayKey: week.contains(dayKey: todayDayKey) ? todayDayKey : nil,
                        accentColor: accentColor,
                        holidayColor: holidayColor,
                        workdayColor: workdayColor,
                        festivalColor: festivalColor,
                        solarTermColor: solarTermColor,
                        onSelectDay: onSelectDay
                    )
                    .equatable()
                }
            }
            .padding(.trailing, CalendarGridLayout.trailingPadding)
            .overlayScrollerStyle()
            .scrollTargetLayout()
        }
        // Every row is one week of uniform height, so ScrollPosition tracks the
        // top-most week and viewAligned snapping ensures rows never settle half-clipped.
        .scrollPosition($scrollPosition, anchor: .top)
        .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: CalendarGridLayout.gridHeight)
        .clipped()
        .onChange(of: scrollPosition.viewID(type: String.self)) { _, topWeekID in
            onTopWeekChange(topWeekID)
        }
        .onChange(of: scrollRequest) { _, request in
            guard let request else { return }
            if request.disablesAnimations {
                var transaction = Transaction(animation: nil)
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    scrollPosition.scrollTo(id: request.weekID, anchor: .top)
                }
            } else {
                withAnimation(.easeInOut(duration: 0.22)) {
                    scrollPosition.scrollTo(id: request.weekID, anchor: .top)
                }
            }
        }
    }
}
