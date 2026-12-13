// SPDX-License-Identifier: GPL-3.0-or-later
//
// Unslept — keep your Mac awake while AI codes, even with the lid closed.
// Copyright (C) 2026 unkidotaplug
//
// This program is free software: you can redistribute it and/or modify it
// under the terms of the GNU General Public License as published by the Free
// Software Foundation, either version 3 of the License, or (at your option)
// any later version. Distributed WITHOUT ANY WARRANTY. See the GNU General
// Public License <https://www.gnu.org/licenses/> for more details.
//

import Foundation
import ServiceManagement
import Combine

final class AwakeManager: ObservableObject {
    @Published var isActive = false
    @Published var elapsedSeconds = 0
    @Published var errorMessage: String?

    /// Auto-off duration in minutes; 0 = never.
    @Published var autoOffMinutes: Int = 0 {
        didSet {
            UserDefaults.standard.set(autoOffMinutes, forKey: "autoOffMinutes")
            autoOffTimer.configure(minutes: autoOffMinutes, isActive: isActive, at: Date())
            scheduleAutoOff()
        }
    }

    /// Whether the app is registered to launch at login.
    @Published var launchAtLogin: Bool = false

    // caffeinate -i prevents idle system sleep; -d prevents display sleep.
    // Both run without admin rights and are the Apple-recommended mechanism.
    private var caffeinateProc: Process?
    private var daemonConnection: NSXPCConnection?
    private var timerCancellable: AnyCancellable?
    private var autoOffTimer = AutoOffTimer()
    private let autoOffScheduler = AutoOffScheduler()
    private var startDate: Date?
    private var activationPending = false

    init() {
        autoOffMinutes = UserDefaults.standard.integer(forKey: "autoOffMinutes")
        launchAtLogin = (SMAppService.mainApp.status == .enabled)
    }

    // ── Sleep blocking ──────────────────────────────────────────────────────

    func activate() {
        guard !isActive, !activationPending else { return }
        activationPending = true
        errorMessage = nil

        SleepDaemonClient.setSleepDisabled(true) { [weak self] connection, error in
            guard let self else { connection?.invalidate(); return }
            self.activationPending = false
            guard let connection else {
                self.errorMessage = error ?? "Не удалось включить защиту от сна."
                return
            }

            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
            process.arguments = ["-i", "-d"]
            do {
                try process.run()
                self.caffeinateProc = process
                self.daemonConnection = connection
                self.isActive = true
                let activatedAt = Date()
                self.startDate = activatedAt
                self.autoOffTimer.start(minutes: self.autoOffMinutes, at: activatedAt)
                self.scheduleAutoOff()
                self.elapsedSeconds = 0
                self.timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
                    .autoconnect()
                    .sink { [weak self] _ in self?.tick() }
            } catch {
                connection.invalidate()
                self.errorMessage = "Не удалось запустить caffeinate: \(error.localizedDescription)"
            }
        }
    }

    func deactivate() {
        guard isActive else { return }

        let connection = daemonConnection
        daemonConnection = nil
        if let connection {
            SleepDaemonClient.setSleepDisabled(false, using: connection) { _, _ in }
        }

        caffeinateProc?.terminate()
        caffeinateProc = nil

        timerCancellable?.cancel()
        timerCancellable = nil
        autoOffScheduler.cancel()
        autoOffTimer.stop()
        isActive = false
        startDate = nil
        elapsedSeconds = 0
    }

    private func tick() {
        guard isActive, let start = startDate else { return }
        elapsedSeconds = Int(Date().timeIntervalSince(start))

        // auto-off: release the assertion once the limit is reached
        if autoOffTimer.isExpired(at: Date()) {
            deactivate()
        }
    }

    private func scheduleAutoOff() {
        autoOffScheduler.schedule(deadline: autoOffTimer.deadline) { [weak self] in
            guard let self, self.isActive else { return }
            self.deactivate()
        }
    }

    // ── Launch at login (SMAppService) ──────────────────────────────────────

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
        } catch {
            NSLog("Unslept: launch-at-login change failed: \(error)")
        }
        // reflect the real state regardless of success
        launchAtLogin = (SMAppService.mainApp.status == .enabled)
    }

    // ── Timer display ───────────────────────────────────────────────────────

    /// Counts down when auto-off is set, otherwise counts up.
    var timerText: String {
        if let remaining = autoOffTimer.remainingSeconds(at: Date()) {
            return Self.format(remaining) + " left"
        }
        return Self.format(elapsedSeconds)
    }

    static func format(_ total: Int) -> String {
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        if h > 0 { return String(format: "%dh %02dm %02ds", h, m, s) }
        if m > 0 { return String(format: "%dm %02ds", m, s) }
        return String(format: "%ds", s)
    }
}
