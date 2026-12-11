//
//  MenuBarLabelView.swift
//  MenuCal
//
//  Created by gp on 2026/6/8.
//

import AppKit
import Combine
import SwiftUI

@MainActor
private final class MenuBarClock: ObservableObject {
    enum Cadence: Equatable {
        case everySecond
        case everyMinute
        case daily
    }

    @Published private(set) var now = Date.now

    private var cadence: Cadence = .everyMinute
    private var timer: Timer?
    private var cancellables: Set<AnyCancellable> = []

    init() {
        let refreshNotifications: [Notification.Name] = [
            .NSCalendarDayChanged,
            .NSSystemClockDidChange,
            .NSSystemTimeZoneDidChange,
        ]
        for name in refreshNotifications {
            NotificationCenter.default.publisher(for: name)
                .receive(on: RunLoop.main)
                .sink { [weak self] _ in
                    self?.refreshAndReschedule()
                }
                .store(in: &cancellables)
        }

        NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didWakeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshAndReschedule()
            }
            .store(in: &cancellables)
    }

    deinit {
        timer?.invalidate()
    }

    func updateCadence(_ newCadence: Cadence) {
        guard cadence != newCadence || timer == nil else { return }
        cadence = newCadence
        refreshAndReschedule()
    }

    private func refreshAndReschedule() {
        now = Date.now
        scheduleNextTick()
    }

    private func scheduleNextTick() {
        timer?.invalidate()

        let current = Date.now
        let delay: TimeInterval
        let tolerance: TimeInterval

        switch cadence {
        case .everySecond:
            let fractional = current.timeIntervalSince1970.truncatingRemainder(dividingBy: 1)
            delay = max(0.05, 1.0 - fractional + 0.01)
            tolerance = 0.05
        case .everyMinute:
            let second = Calendar.current.component(.second, from: current)
            let fractional = current.timeIntervalSince1970.truncatingRemainder(dividingBy: 1)
            delay = max(0.2, 60.0 - Double(second) - fractional + 0.05)
            tolerance = 0.25
        case .daily:
            let calendar = Calendar.current
            let nextMidnight = calendar.nextDate(
                after: current,
                matching: DateComponents(hour: 0, minute: 0, second: 0),
                matchingPolicy: .nextTime
            ) ?? current.addingTimeInterval(3600)
            delay = max(1.0, nextMidnight.timeIntervalSince(current) + 0.5)
            tolerance = 1.0
        }

        let newTimer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshAndReschedule()
            }
        }
        newTimer.tolerance = tolerance
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }
}

struct MenuBarLabelView: View {
    @Environment(SettingsStore.self) private var store
    @StateObject private var clock = MenuBarClock()

    // The menu bar status item renders a SwiftUI Text label through its plain
    // string title and drops inline image attachments, so the whole label (icon +
    // text) is baked into one template image. Refreshed by an adaptive boundary-
    // aligned timer rather than TimelineView, which can drop the whole item.
    private var cadence: MenuBarClock.Cadence {
        let showsTime = store.menuBar.items.contains { $0.component == .time && $0.isEnabled }
        guard showsTime else { return .daily }
        return store.menuBar.showSeconds ? .everySecond : .everyMinute
    }

    var body: some View {
        let segments = MenuBarLabelBuilder.segments(
            for: store.menuBar,
            date: clock.now,
            uses24HourTime: store.uses24HourTime,
            showsAMPM: store.showsAMPM
        )
        Image(nsImage: MenuBarIconImage.label(segments))
            .onAppear {
                clock.updateCadence(cadence)
            }
            .onChange(of: cadence) { _, newCadence in
                clock.updateCadence(newCadence)
            }
    }
}
