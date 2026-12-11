import SwiftUI

struct DayCellView: View, Equatable {
    let day: CalendarDay
    let isFocusedMonth: Bool
    let showLunarCalendar: Bool
    let showSolarTerms: Bool
    let showPublicHolidays: Bool
    let usesTranslucentBackground: Bool
    let isSelected: Bool
    let isToday: Bool
    let accentColor: Color
    let holidayColor: Color
    let workdayColor: Color
    let festivalColor: Color
    let solarTermColor: Color
    let onSelect: (CalendarDay) -> Void

    @State private var isHovered = false

    static func == (lhs: DayCellView, rhs: DayCellView) -> Bool {
        lhs.day == rhs.day
            && lhs.isFocusedMonth == rhs.isFocusedMonth
            && lhs.showLunarCalendar == rhs.showLunarCalendar
            && lhs.showSolarTerms == rhs.showSolarTerms
            && lhs.showPublicHolidays == rhs.showPublicHolidays
            && lhs.usesTranslucentBackground == rhs.usesTranslucentBackground
            && lhs.isSelected == rhs.isSelected
            && lhs.isToday == rhs.isToday
            && lhs.accentColor == rhs.accentColor
            && lhs.holidayColor == rhs.holidayColor
            && lhs.workdayColor == rhs.workdayColor
            && lhs.festivalColor == rhs.festivalColor
            && lhs.solarTermColor == rhs.solarTermColor
    }

    private func secondaryContent(from metadata: DayLunarMetadata) -> (text: String, markerColor: Color?)? {
        if showLunarCalendar, let festival = metadata.festival {
            return (festival, festivalColor)
        }
        if showSolarTerms, let solarTerm = metadata.solarTerm {
            return (solarTerm, solarTermColor)
        }
        if showLunarCalendar, !metadata.lunarDay.isEmpty {
            return (metadata.lunarDay, nil)
        }
        return nil
    }

    var body: some View {
        let metadata = LunarDateFormatter.shared.metadata(for: day)
        let secondary = secondaryContent(from: metadata)
        let holidayKind = showPublicHolidays ? day.publicHolidayKind : nil
        let holidayTint = holidayKind.map { $0 == .holiday ? holidayColor : workdayColor }
        let isSolidToday = isToday && isSelected
        let isEmphasized = isToday || isSelected || isFocusedMonth
        let cellShape = RoundedRectangle(cornerRadius: 9, style: .continuous)

        Button {
            onSelect(day)
        } label: {
            VStack(spacing: 1.5) {
                Text("\(day.day)")
                    .font(.system(size: 13.5, weight: dayNumberWeight).monospacedDigit())
                    .foregroundStyle(dayNumberColor(isSolidToday: isSolidToday, isEmphasized: isEmphasized))

                if let secondary {
                    Text(secondary.text)
                        .font(.system(size: 10, weight: secondary.markerColor != nil ? .semibold : .regular))
                        .foregroundStyle(
                            secondaryTextColor(
                                markerColor: secondary.markerColor,
                                isSolidToday: isSolidToday
                            )
                        )
                        .lineLimit(1)
                }
            }
            .opacity(isEmphasized ? 1 : 0.5)
            .frame(
                width: CalendarGridLayout.dayContentSize,
                height: CalendarGridLayout.dayContentSize
            )
            .background(
                cellBackground(holidayTint: holidayTint, isSolidToday: isSolidToday),
                in: cellShape
            )
            .overlay {
                if let border = cellBorder(holidayTint: holidayTint, isSolidToday: isSolidToday) {
                    cellShape.strokeBorder(border.color, lineWidth: border.width)
                }
            }
            .overlay(alignment: .topTrailing) {
                if let holidayKind, let holidayTint {
                    holidayCornerBadge(
                        text: holidayKind == .holiday ? "休" : "班",
                        tint: holidayTint,
                        isSolidToday: isSolidToday,
                        isEmphasized: isEmphasized
                    )
                }
            }
            .frame(
                width: CalendarGridLayout.dayCellSize,
                height: CalendarGridLayout.dayCellSize
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                isHovered = hovering
            }
        }
        .accessibilityLabel(metadata.formattedDate)
        .accessibilityValue(
            [isToday ? "今天" : nil, holidayKind?.displayName, secondary?.text]
                .compactMap { $0 }
                .joined(separator: "，")
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func holidayCornerBadge(
        text: String,
        tint: Color,
        isSolidToday: Bool,
        isEmphasized: Bool
    ) -> some View {
        let badgeShape = RoundedRectangle(cornerRadius: 3.5, style: .continuous)
        return Text(text)
            .font(.system(size: 7.5, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 12, height: 12)
            .background(
                isSolidToday ? Color.white.opacity(0.28) : tint.opacity(isEmphasized ? 0.9 : 0.55),
                in: badgeShape
            )
            .offset(x: 1.5, y: -1.5)
    }

    private var dayNumberWeight: Font.Weight {
        if isToday || isSelected { return .semibold }
        return .medium
    }

    private func dayNumberColor(isSolidToday: Bool, isEmphasized: Bool) -> Color {
        if isSolidToday {
            return .white
        }
        if isToday {
            return accentColor
        }
        if !isEmphasized {
            return .secondary
        }
        if day.isWeekend && !isSelected {
            return .primary.opacity(0.76)
        }
        return .primary
    }

    private func secondaryTextColor(markerColor: Color?, isSolidToday: Bool) -> Color {
        if isSolidToday {
            return .white.opacity(0.9)
        }
        if let markerColor {
            return markerColor
        }
        return .secondary
    }

    private func cellBackground(holidayTint: Color?, isSolidToday: Bool) -> Color {
        if isSolidToday {
            return accentColor
        }
        if isToday {
            let base: Double = usesTranslucentBackground ? 0.20 : 0.13
            return accentColor.opacity(isHovered ? base + 0.07 : base)
        }
        if let holidayTint {
            if isSelected {
                return holidayTint.opacity(usesTranslucentBackground ? 0.30 : 0.22)
            }
            let base: Double = if isFocusedMonth {
                usesTranslucentBackground ? 0.20 : 0.12
            } else {
                usesTranslucentBackground ? 0.09 : 0.05
            }
            return holidayTint.opacity(isHovered ? base + 0.07 : base)
        }
        if isSelected {
            return accentColor.opacity(usesTranslucentBackground ? 0.20 : 0.12)
        }
        let hoverOpacity: Double = usesTranslucentBackground ? 0.10 : 0.065
        return isHovered ? Color.primary.opacity(hoverOpacity) : .clear
    }

    private func cellBorder(holidayTint: Color?, isSolidToday: Bool) -> (color: Color, width: CGFloat)? {
        if isSolidToday {
            return nil
        }
        if isToday {
            return (accentColor.opacity(0.9), 1.5)
        }
        if isSelected {
            return ((holidayTint ?? accentColor).opacity(0.65), 1.25)
        }
        if let holidayTint {
            let borderOpacity: Double = if isFocusedMonth {
                usesTranslucentBackground ? 0.40 : 0.24
            } else {
                usesTranslucentBackground ? 0.18 : 0.10
            }
            return (holidayTint.opacity(borderOpacity), 0.75)
        }
        return nil
    }
}
