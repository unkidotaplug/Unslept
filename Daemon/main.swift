// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import Darwin

@objc protocol UnsleptSleepDaemonProtocol {
    func setSleepDisabled(_ disabled: Bool, withReply reply: @escaping (Bool, String?) -> Void)
}

private let serviceName = "com.unslept.app.sleepd"

private final class SleepController: NSObject, UnsleptSleepDaemonProtocol {
    func setSleepDisabled(_ disabled: Bool, withReply reply: @escaping (Bool, String?) -> Void) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["disablesleep", disabled ? "1" : "0"]
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else {
                reply(false, "pmset завершился с кодом \(process.terminationStatus)")
                return
            }
            reply(true, nil)
        } catch {
            reply(false, error.localizedDescription)
        }
    }
}

private final class DaemonDelegate: NSObject, NSXPCListenerDelegate {
    private let controller = SleepController()
    private var activeClient: NSXPCConnection?

    override init() {
        super.init()
        _ = setSleepDisabled(false)
    }

    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        var consoleInfo = stat()
        guard stat("/dev/console", &consoleInfo) == 0,
              connection.effectiveUserIdentifier == consoleInfo.st_uid,
              activeClient == nil else {
            return false
        }

        activeClient = connection
        connection.exportedInterface = NSXPCInterface(with: UnsleptSleepDaemonProtocol.self)
        connection.exportedObject = controller
        connection.invalidationHandler = { [weak self] in
            DispatchQueue.main.async {
                guard let self, self.activeClient === connection else { return }
                self.activeClient = nil
                // If Unslept exits unexpectedly, release the system-wide sleep lock.
                _ = self.setSleepDisabled(false)
            }
        }
        connection.resume()
        return true
    }

    private func setSleepDisabled(_ disabled: Bool) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["disablesleep", disabled ? "1" : "0"]
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            NSLog("UnsleptDaemon: pmset failed: %@", error.localizedDescription)
            return false
        }
    }
}

private let delegate = DaemonDelegate()
private let listener = NSXPCListener(machServiceName: serviceName)
listener.delegate = delegate
listener.resume()
RunLoop.main.run()
