//
//  MenuBarIconStyle.swift
//  MenuCal
//
//  Created by gp on 2026/6/8.
//

import Foundation

enum MenuBarIconStyle: String, CaseIterable, Codable, Identifiable, Sendable {
    case calendar
    case sfDayOfMonth
    case solidDay
    case dayOfMonth
    case weekday

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .calendar: "简约日历"
        case .sfDayOfMonth: "线框日期"
        case .solidDay: "实心日期"
        case .dayOfMonth: "月日卡片"
        case .weekday: "星期卡片"
        }
    }
}
