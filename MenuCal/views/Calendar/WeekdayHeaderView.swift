//
//  WeekdayHeaderView.swift
//  MenuCal
//
//  Created by gp on 2026/6/4.
//

import SwiftUI

struct WeekdayHeaderView: View {
    let weekStartDay: WeekStartDay
    let showWeekNumbers: Bool

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 0) {
                if showWeekNumbers {
                    Text("周")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.secondary.opacity(0.75))
                        .frame(width: CalendarGridLayout.weekNumberColumnWidth)
                }

                ForEach(weekStartDay.weekdaySymbols, id: \.self) { weekday in
                    let isWeekend = weekday == "日" || weekday == "六"
                    Text(weekday)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .opacity(isWeekend ? 0.72 : 1)
                        .frame(width: CalendarGridLayout.dayCellSize)
                }
            }
            .padding(.trailing, CalendarGridLayout.trailingPadding)
            .frame(maxWidth: .infinity)

            Divider()
                .opacity(0.5)
                .padding(.trailing, CalendarGridLayout.trailingPadding)
        }
    }
}
