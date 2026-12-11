//
//  SettingsStore.swift
//  MenuCal
//
//  Created by gp on 2026/6/8.
//

import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class SettingsStore {
    var menuBar: MenuBarDisplaySettings {
        didSet {
            guard menuBar != oldValue else { return }
            persist(menuBar, forKey: Keys.menuBar)
        }
    }

    var calendar: CalendarDisplaySettings {
        didSet {
            guard calendar != oldValue else { return }
            scheduleCalendarPersist()
        }
    }

    var uses24HourTime: Bool {
        didSet {
            guard uses24HourTime != oldValue else { return }
            defaults.set(uses24HourTime, forKey: Keys.uses24HourTime)
        }
    }

    var showsAMPM: Bool {
        didSet {
            guard showsAMPM != oldValue else { return }
            defaults.set(showsAMPM, forKey: Keys.showsAMPM)
        }
    }

    var remembersLastDisplayedDate: Bool {
        didSet {
            guard remembersLastDisplayedDate != oldValue else { return }
            defaults.set(
                remembersLastDisplayedDate,
                forKey: Keys.remembersLastDisplayedDate
            )
        }
    }

    var showsWeekNumbers: Bool {
        didSet {
            guard showsWeekNumbers != oldValue else { return }
            defaults.set(showsWeekNumbers, forKey: Keys.showsWeekNumbers)
        }
    }

    var appearance: AppAppearance {
        didSet {
            guard appearance != oldValue else { return }
            defaults.set(appearance.rawValue, forKey: Keys.appearance)
            Self.applyAppearance(appearance)
        }
    }

    var usesTranslucentCalendarBackground: Bool {
        didSet {
            guard usesTranslucentCalendarBackground != oldValue else { return }
            defaults.set(
                usesTranslucentCalendarBackground,
                forKey: Keys.usesTranslucentCalendarBackground
            )
        }
    }

    private enum Keys {
        static let menuBar = "menuBarDisplaySettings"
        static let calendar = "calendarDisplaySettings"
        static let uses24HourTime = "uses24HourTime"
        static let showsAMPM = "showsAMPM"
        static let remembersLastDisplayedDate = "remembersLastDisplayedDate"
        static let showsWeekNumbers = "showsWeekNumbers"
        static let appearance = "appearance"
        static let usesTranslucentCalendarBackground = "usesTranslucentCalendarBackground"
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let encoder = JSONEncoder()
    @ObservationIgnored private var calendarPersistTask: Task<Void, Never>?
    @ObservationIgnored private var terminateObserver: NSObjectProtocol?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        menuBar = Self.load(MenuBarDisplaySettings.self, forKey: Keys.menuBar, from: defaults)?
            .normalized() ?? .default
        calendar = Self.load(
            CalendarDisplaySettings.self,
            forKey: Keys.calendar,
            from: defaults
        ) ?? .default
        uses24HourTime = defaults.object(forKey: Keys.uses24HourTime) as? Bool ?? true
        showsAMPM = defaults.object(forKey: Keys.showsAMPM) as? Bool ?? true
        remembersLastDisplayedDate =
            defaults.object(forKey: Keys.remembersLastDisplayedDate) as? Bool ?? false
        showsWeekNumbers =
            defaults.object(forKey: Keys.showsWeekNumbers) as? Bool ?? false
        appearance = AppAppearance(
            rawValue: defaults.string(forKey: Keys.appearance) ?? ""
        ) ?? .system
        usesTranslucentCalendarBackground =
            defaults.object(forKey: Keys.usesTranslucentCalendarBackground) as? Bool ?? true
        Self.applyAppearance(appearance)

        terminateObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.flushPendingCalendarPersist()
            }
        }
    }

    deinit {
        calendarPersistTask?.cancel()
        if let terminateObserver {
            NotificationCenter.default.removeObserver(terminateObserver)
        }
    }

    private static func applyAppearance(_ appearance: AppAppearance) {
        if let app = NSApp {
            app.appearance = appearance.nsAppearance
        } else {
            DispatchQueue.main.async {
                NSApplication.shared.appearance = appearance.nsAppearance
            }
        }
    }

    /// Coalesces rapid calendar settings edits (such as dragging a ColorPicker)
    /// into a single UserDefaults write while keeping live UI updates instant.
    private func scheduleCalendarPersist() {
        calendarPersistTask?.cancel()
        calendarPersistTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled, let self else { return }
            self.persist(self.calendar, forKey: Keys.calendar)
            self.calendarPersistTask = nil
        }
    }

    private func flushPendingCalendarPersist() {
        guard calendarPersistTask != nil else { return }
        calendarPersistTask?.cancel()
        calendarPersistTask = nil
        persist(calendar, forKey: Keys.calendar)
    }

    private func persist<T: Encodable>(_ value: T, forKey key: String) {
        guard let data = try? encoder.encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    private static func load<T: Decodable>(_ type: T.Type, forKey key: String, from defaults: UserDefaults) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
