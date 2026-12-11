//
//  CalendarSettingsView.swift
//  MenuCal
//
//  Created by gp on 2026/6/8.
//

import SwiftUI

struct CalendarSettingsView: View {
    @Environment(SettingsStore.self) private var store

    private var hasCustomColors: Bool {
        store.calendar.accentColor != nil
            || store.calendar.holidayColor != nil
            || store.calendar.workdayColor != nil
            || store.calendar.festivalColor != nil
            || store.calendar.solarTermColor != nil
    }

    var body: some View {
        @Bindable var store = store
        Form {
            Section("显示内容") {
                Toggle("显示农历", isOn: $store.calendar.showLunarCalendar)
                Toggle("显示节气", isOn: $store.calendar.showSolarTerms)
                Toggle("显示节假日", isOn: $store.calendar.showPublicHolidays)
            }

            Section("每周开始于") {
                Picker("每周开始于", selection: $store.calendar.weekStartDay) {
                    ForEach(WeekStartDay.allCases) { day in
                        Text(day.displayName)
                            .tag(day)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Section {
                CalendarColorPickerRow(
                    title: "今日颜色",
                    defaultColor: .defaultAccent,
                    selection: calendarColorBinding(
                        \.accentColor,
                        fallback: .defaultAccent
                    )
                )
                CalendarColorPickerRow(
                    title: "休息日",
                    defaultColor: .defaultHoliday,
                    selection: calendarColorBinding(
                        \.holidayColor,
                        fallback: .defaultHoliday
                    )
                )
                CalendarColorPickerRow(
                    title: "调休上班",
                    defaultColor: .defaultWorkday,
                    selection: calendarColorBinding(
                        \.workdayColor,
                        fallback: .defaultWorkday
                    )
                )
                CalendarColorPickerRow(
                    title: "节日",
                    defaultColor: .defaultFestival,
                    selection: calendarColorBinding(
                        \.festivalColor,
                        fallback: .defaultFestival
                    )
                )
                CalendarColorPickerRow(
                    title: "节气",
                    defaultColor: .defaultSolarTerm,
                    selection: calendarColorBinding(
                        \.solarTermColor,
                        fallback: .defaultSolarTerm
                    )
                )
            } header: {
                HStack {
                    Text("颜色")
                    Spacer()
                    if hasCustomColors {
                        Button("恢复全部默认") {
                            resetAllColors()
                        }
                        .font(.caption)
                        .buttonStyle(.link)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func resetAllColors() {
        var settings = store.calendar
        settings.accentColor = nil
        settings.holidayColor = nil
        settings.workdayColor = nil
        settings.festivalColor = nil
        settings.solarTermColor = nil
        store.calendar = settings
    }

    private func calendarColorBinding(
        _ keyPath: WritableKeyPath<CalendarDisplaySettings, CalendarColor?>,
        fallback: CalendarColor
    ) -> Binding<CalendarColor> {
        Binding(
            get: {
                store.calendar[keyPath: keyPath] ?? fallback
            },
            set: { color in
                var settings = store.calendar
                let tolerance = 0.001
                let isDefault = abs(color.red - fallback.red) < tolerance
                    && abs(color.green - fallback.green) < tolerance
                    && abs(color.blue - fallback.blue) < tolerance
                settings[keyPath: keyPath] = isDefault ? nil : color
                store.calendar = settings
            }
        )
    }
}

private struct CalendarColorPickerRow: View {
    let title: String
    let defaultColor: CalendarColor
    @Binding var selection: CalendarColor

    var body: some View {
        HStack {
            Text(title)

            Spacer()

            HStack(spacing: 9) {
                ColorPicker(
                    "选择任意颜色",
                    selection: customColorBinding,
                    supportsOpacity: false
                )
                .labelsHidden()
                .controlSize(.mini)

                Button {
                    selection = defaultColor
                } label: {
                    Circle()
                        .fill(defaultColor.color)
                        .overlay {
                            Circle()
                                .stroke(.black.opacity(0.18), lineWidth: 1)
                        }
                        .overlay {
                            if isUsingDefaultColor {
                                Circle()
                                    .fill(.white)
                                    .frame(width: 4, height: 4)
                            }
                        }
                        .frame(width: 14, height: 14)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help("恢复默认颜色")
            }
        }
    }

    private var customColorBinding: Binding<Color> {
        Binding(
            get: { selection.color },
            set: { color in
                guard let color = CalendarColor(color) else { return }
                selection = color
            }
        )
    }

    private var isUsingDefaultColor: Bool {
        let tolerance = 0.001
        return abs(selection.red - defaultColor.red) < tolerance
            && abs(selection.green - defaultColor.green) < tolerance
            && abs(selection.blue - defaultColor.blue) < tolerance
    }
}
