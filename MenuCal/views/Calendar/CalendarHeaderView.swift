//
//  CalendarHeaderView.swift
//  MenuCal
//
//  Created by gp on 2026/6/4.
//

import AppKit
import Combine
import Sparkle
import SwiftUI

struct CalendarHeaderView: View {
    let month: CalendarMonth
    let currentDate: Date
    let usesTranslucentBackground: Bool
    let onPreviousMonth: () -> Void
    let onNextMonth: () -> Void
    let onGoToToday: () -> Void
    let onSelectMonth: (Int, Int) -> Void
    let updater: SPUUpdater
    let accentColor: Color

    @Environment(\.openSettings) private var openSettings
    @State private var isPickerPresented = false
    @State private var isMonthHovered = false
    @State private var canCheckForUpdates = false

    private let controlHeight: CGFloat = 28

    var body: some View {
        CalendarControlRow(usesGlass: usesTranslucentBackground) {
            Button {
                isPickerPresented = true
            } label: {
                monthButtonLabel
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.12)) {
                    isMonthHovered = hovering
                }
            }
            .accessibilityHint("跳转到指定年月")
            .help("跳转到指定年月")
            .popover(isPresented: $isPickerPresented, arrowEdge: .bottom) {
                MonthYearPickerView(
                    selectedYear: month.year,
                    selectedMonth: month.month,
                    currentDate: currentDate,
                    accentColor: accentColor
                ) { year, monthValue in
                    isPickerPresented = false
                    onSelectMonth(year, monthValue)
                }
            }

            Spacer(minLength: 6)

            navigationGroup

            Menu {
                Button {
                    showSettings()
                } label: {
                    Label("设置", systemImage: "gearshape")
                }

                Button {
                    updater.checkForUpdates()
                } label: {
                    Label("检查更新", systemImage: "arrow.triangle.2.circlepath")
                }
                .disabled(!canCheckForUpdates)

                Button {
                    showAbout()
                } label: {
                    Label("关于", systemImage: "info.circle")
                }

                Divider()

                Button(role: .destructive) {
                    NSApplication.shared.terminate(nil)
                } label: {
                    Label("退出", systemImage: "power")
                }
            } label: {
                Image(systemName: "ellipsis")
            }
            .menuIndicator(.hidden)
            .buttonStyle(
                HoverIconButtonStyle(
                    size: controlHeight,
                    iconSize: 13,
                    usesGlass: usesTranslucentBackground
                )
            )
            .accessibilityLabel("更多选项")
        }
        .onReceive(updater.publisher(for: \.canCheckForUpdates)) {
            canCheckForUpdates = $0
        }
    }

    @ViewBuilder
    private var navigationGroup: some View {
        let groupContent = HStack(spacing: 1) {
            Button(action: onPreviousMonth) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 10.5, weight: .semibold))
                    .frame(width: 24, height: 23)
            }
            .buttonStyle(SegmentedCapsuleSegmentStyle(isText: false))
            .keyboardShortcut(.leftArrow, modifiers: .command)
            .accessibilityLabel("上个月")
            .help("上个月 (⌘←)")

            Button("今天", action: onGoToToday)
                .font(.system(size: 12, weight: .medium))
                .buttonStyle(SegmentedCapsuleSegmentStyle(isText: true))
                .keyboardShortcut("t", modifiers: .command)
                .accessibilityLabel("返回今天")
                .help("返回今天 (⌘T)")

            Button(action: onNextMonth) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 10.5, weight: .semibold))
                    .frame(width: 24, height: 23)
            }
            .buttonStyle(SegmentedCapsuleSegmentStyle(isText: false))
            .keyboardShortcut(.rightArrow, modifiers: .command)
            .accessibilityLabel("下个月")
            .help("下个月 (⌘→)")
        }
        .padding(.horizontal, 2.5)
        .frame(height: controlHeight)

        if usesTranslucentBackground, #available(macOS 26, *) {
            groupContent
                .glassEffect(.regular.interactive(), in: .capsule)
        } else {
            groupContent
                .background(Capsule().fill(Color.primary.opacity(0.05)))
                .overlay {
                    Capsule().strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.75)
                }
        }
    }

    @ViewBuilder
    private var monthButtonLabel: some View {
        let content = HStack(spacing: 5) {
            Text(String(format: "%d年 %d月", month.year, month.month))
                .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                .foregroundStyle(.primary)

            Image(systemName: "chevron.down")
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 11)
        .frame(height: controlHeight)
        .contentShape(Capsule())

        if usesTranslucentBackground, #available(macOS 26, *) {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
        } else {
            content
                .background(
                    Capsule()
                        .fill(isMonthHovered ? Color.primary.opacity(0.09) : Color.primary.opacity(0.05))
                )
                .overlay {
                    Capsule()
                        .strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.75)
                }
        }
    }

    private func showSettings() {
        bringAppToFront()
        openSettings()

        DispatchQueue.main.async {
            bringAppToFront()
        }
    }

    private func showAbout() {
        bringAppToFront()
        NSApplication.shared.orderFrontStandardAboutPanel(nil)
    }

    private func bringAppToFront() {
        NSApplication.shared.activate(ignoringOtherApps: true)
    }
}

private struct SegmentedCapsuleSegmentStyle: ButtonStyle {
    let isText: Bool
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, isText ? 9 : 0)
            .frame(height: 23)
            .foregroundStyle(.primary)
            .opacity(isHovered || configuration.isPressed ? 1 : 0.85)
            .background {
                Capsule()
                    .fill(
                        configuration.isPressed
                            ? Color.primary.opacity(0.14)
                            : (isHovered ? Color.primary.opacity(0.085) : Color.clear)
                    )
            }
            .contentShape(Capsule())
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.12)) {
                    isHovered = hovering
                }
            }
    }
}

private struct CalendarControlRow<Content: View>: View {
    var usesGlass: Bool = true
    @ViewBuilder let content: Content

    var body: some View {
        if usesGlass, #available(macOS 26, *) {
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) { content }
            }
        } else {
            HStack(spacing: 8) { content }
        }
    }
}

private struct MonthYearPickerView: View {
    let selectedYear: Int
    let selectedMonth: Int
    let currentYear: Int
    let currentMonth: Int
    let accentColor: Color
    let onSelect: (Int, Int) -> Void

    @State private var year: Int
    @State private var hoveredMonth: Int?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 4)

    init(
        selectedYear: Int,
        selectedMonth: Int,
        currentDate: Date,
        accentColor: Color,
        onSelect: @escaping (Int, Int) -> Void
    ) {
        self.selectedYear = selectedYear
        self.selectedMonth = selectedMonth
        let c = Calendar.current.dateComponents([.year, .month], from: currentDate)
        self.currentYear = c.year ?? selectedYear
        self.currentMonth = c.month ?? selectedMonth
        self.accentColor = accentColor
        self.onSelect = onSelect
        _year = State(initialValue: selectedYear)
    }

    var body: some View {
        VStack(spacing: 12) {
            CalendarControlRow(usesGlass: false) {
                Button {
                    year -= 1
                } label: {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(HoverIconButtonStyle(size: 26, iconSize: 11.5, usesGlass: false))
                .accessibilityLabel("上一年")
                .help("上一年")

                Spacer()

                HStack(spacing: 6) {
                    Text(String(format: "%d年", year))
                        .font(.system(size: 14, weight: .semibold).monospacedDigit())

                    if year != currentYear {
                        Button("今年") {
                            year = currentYear
                        }
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(accentColor)
                        .buttonStyle(.plain)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(accentColor.opacity(0.14), in: Capsule())
                    }
                }

                Spacer()

                Button {
                    year += 1
                } label: {
                    Image(systemName: "chevron.right")
                }
                .buttonStyle(HoverIconButtonStyle(size: 26, iconSize: 11.5, usesGlass: false))
                .accessibilityLabel("下一年")
                .help("下一年")
            }

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(1...12, id: \.self) { monthValue in
                    let isSelected = year == selectedYear && monthValue == selectedMonth
                    let isCurrent = year == currentYear && monthValue == currentMonth
                    let isHovered = hoveredMonth == monthValue
                    let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)

                    Button {
                        onSelect(year, monthValue)
                    } label: {
                        Text("\(monthValue)月")
                            .font(.system(size: 12.5, weight: isSelected || isCurrent ? .semibold : .regular).monospacedDigit())
                            .foregroundStyle(
                                isSelected
                                    ? .white
                                    : (isCurrent ? accentColor : .primary)
                            )
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(
                                monthBackground(isSelected: isSelected, isCurrent: isCurrent, isHovered: isHovered),
                                in: shape
                            )
                            .overlay {
                                if isCurrent && !isSelected {
                                    shape.strokeBorder(accentColor.opacity(0.65), lineWidth: 1.2)
                                }
                            }
                            .contentShape(shape)
                    }
                    .buttonStyle(.plain)
                    .onHover { hovering in
                        hoveredMonth = hovering ? monthValue : (hoveredMonth == monthValue ? nil : hoveredMonth)
                    }
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
        .padding(12)
        .frame(width: 244)
    }

    private func monthBackground(isSelected: Bool, isCurrent: Bool, isHovered: Bool) -> Color {
        if isSelected {
            return accentColor
        }
        if isCurrent {
            return accentColor.opacity(isHovered ? 0.18 : 0.11)
        }
        return isHovered ? Color.primary.opacity(0.08) : .clear
    }
}
