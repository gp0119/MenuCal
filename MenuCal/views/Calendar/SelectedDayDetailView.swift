import SwiftUI

struct SelectedDayDetailView: View {
    let day: CalendarDay
    let referenceDate: Date
    let showLunarCalendar: Bool
    let showSolarTerms: Bool
    let showPublicHolidays: Bool
    let usesTranslucentBackground: Bool
    let accentColor: Color
    let holidayColor: Color
    let workdayColor: Color
    let festivalColor: Color
    let solarTermColor: Color

    private var relativeDayLabel: String? {
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: referenceDate)
        let startOfDay = calendar.startOfDay(for: day.date)
        guard let diff = calendar.dateComponents([.day], from: startOfToday, to: startOfDay).day else {
            return nil
        }
        switch diff {
        case 0: return "今天"
        case 1: return "明天"
        case -1: return "昨天"
        case 2...: return "\(diff)天后"
        default: return "\(-diff)天前"
        }
    }

    var body: some View {
        let metadata = LunarDateFormatter.shared.metadata(for: day)
        let lunar = showLunarCalendar ? metadata.lunarFullDate : ""
        let festival = showLunarCalendar ? metadata.festival : nil
        let solarTerm = showSolarTerms ? metadata.solarTerm : nil
        let holidayKind = showPublicHolidays ? day.publicHolidayKind : nil

        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(metadata.formattedDate)
                        .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    if let relativeDayLabel {
                        let isToday = relativeDayLabel == "今天"
                        Text(relativeDayLabel)
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(isToday ? accentColor : .secondary)
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 1.5)
                            .background(
                                isToday
                                    ? accentColor.opacity(usesTranslucentBackground ? 0.22 : 0.14)
                                    : Color.primary.opacity(usesTranslucentBackground ? 0.11 : 0.06),
                                in: Capsule()
                            )
                            .overlay {
                                if isToday {
                                    Capsule()
                                        .strokeBorder(
                                            accentColor.opacity(usesTranslucentBackground ? 0.38 : 0.22),
                                            lineWidth: 0.6
                                        )
                                }
                            }
                    }
                }

                HStack(spacing: 5) {
                    if !lunar.isEmpty {
                        Text(lunar)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        Text("·")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary.opacity(0.6))
                    }

                    Text("第\(day.weekOfYear)周")
                        .font(.system(size: 11).monospacedDigit())
                        .foregroundStyle(.secondary.opacity(0.85))
                        .lineLimit(1)
                        .fixedSize()

                    if let festival {
                        detailTag(festival, color: festivalColor)
                    }

                    if let solarTerm {
                        detailTag(solarTerm, color: solarTermColor)
                    }
                }
            }

            Spacer(minLength: 4)

            if let holidayKind {
                let badgeColor = holidayKind == .holiday ? holidayColor : workdayColor
                Text(holidayKind.displayName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(badgeColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(
                        badgeColor.opacity(usesTranslucentBackground ? 0.22 : 0.13),
                        in: Capsule()
                    )
                    .overlay {
                        Capsule()
                            .strokeBorder(
                                badgeColor.opacity(usesTranslucentBackground ? 0.42 : 0.22),
                                lineWidth: 0.7
                            )
                    }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func detailTag(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .background(
                color.opacity(usesTranslucentBackground ? 0.20 : 0.12),
                in: Capsule()
            )
            .overlay {
                Capsule()
                    .strokeBorder(
                        color.opacity(usesTranslucentBackground ? 0.35 : 0.18),
                        lineWidth: 0.6
                    )
            }
            .lineLimit(1)
            .fixedSize()
    }
}
