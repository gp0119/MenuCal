//
//  MenuCalApp.swift
//  MenuCal
//
//  Created by gp on 2026/6/3.
//

import AppKit
import Combine
import Sparkle
import SwiftUI

@MainActor
private final class CalendarDayClock: ObservableObject {
    @Published private(set) var currentDate = Date.now

    private var timer: Timer?
    private var cancellables: Set<AnyCancellable> = []

    init() {
        let notifications: [Notification.Name] = [
            .NSCalendarDayChanged,
            .NSSystemClockDidChange,
            .NSSystemTimeZoneDidChange,
        ]
        for name in notifications {
            NotificationCenter.default.publisher(for: name)
                .receive(on: RunLoop.main)
                .sink { [weak self] _ in
                    self?.update(to: .now)
                }
                .store(in: &cancellables)
        }

        NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didWakeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.update(to: .now)
            }
            .store(in: &cancellables)

        scheduleMidnightTimer()
    }

    deinit {
        timer?.invalidate()
    }

    private func update(to date: Date) {
        scheduleMidnightTimer(from: date)
        guard !Calendar.current.isDate(date, inSameDayAs: currentDate) else { return }
        currentDate = date
    }

    private func scheduleMidnightTimer(from now: Date = .now) {
        timer?.invalidate()
        let calendar = Calendar.current
        let nextMidnight = calendar.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0, second: 0),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(3600)
        let delay = max(1.0, nextMidnight.timeIntervalSince(now) + 0.5)
        let newTimer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.update(to: .now)
            }
        }
        newTimer.tolerance = 1.0
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }
}

@main
struct MenuCalApp: App {
    @State private var settingsStore = SettingsStore()
    @StateObject private var dayClock = CalendarDayClock()
    private let updaterController: SPUStandardUpdaterController

    init() {
        updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
    }

    var body: some Scene {
        MenuBarExtra {
            CalendarMenuView(
                weekStartDay: settingsStore.calendar.weekStartDay,
                updater: updaterController.updater,
                currentDate: dayClock.currentDate
            )
                .id(settingsStore.calendar.weekStartDay)
                .environment(settingsStore)
        } label: {
            MenuBarLabelView()
                .environment(settingsStore)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(settingsStore)
        }
    }
}
