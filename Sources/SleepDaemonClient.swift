// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

@objc protocol UnsleptSleepDaemonProtocol {
    func setSleepDisabled(_ disabled: Bool, withReply reply: @escaping (Bool, String?) -> Void)
}

enum SleepDaemonClient {
    private static let serviceName = "com.unslept.app.sleepd"
    private static let installedHelper = "/Library/PrivilegedHelperTools/com.unslept.app.sleepd"
    private static let installedPlist = "/Library/LaunchDaemons/com.unslept.app.sleepd.plist"

    static func setSleepDisabled(
        _ disabled: Bool,
        completion: @escaping (NSXPCConnection?, String?) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async {
            if disabled, let error = installIfNeeded() {
                DispatchQueue.main.async { completion(nil, error) }
                return
            }

            let result = send(disabled, using: nil)
            DispatchQueue.main.async { completion(result.connection, result.error) }
        }
    }

    static func setSleepDisabled(
        _ disabled: Bool,
        using connection: NSXPCConnection,
        completion: @escaping (NSXPCConnection?, String?) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async {
            let result = send(disabled, using: connection)
            DispatchQueue.main.async { completion(result.connection, result.error) }
        }
    }

    private static func installIfNeeded() -> String? {
        guard let source = Bundle.main.url(forAuxiliaryExecutable: "UnsleptDaemon"),
              let installer = Bundle.main.url(forResource: "install-sleep-helper", withExtension: "sh") else {
            return "В сборке не найден компонент для одноразовой настройки."
        }

        if FileManager.default.fileExists(atPath: installedHelper),
           FileManager.default.fileExists(atPath: installedPlist),
           let bundledData = try? Data(contentsOf: source),
           let installedData = try? Data(contentsOf: URL(fileURLWithPath: installedHelper)),
           bundledData == installedData {
            return nil
        }

        let shellCommand = "/bin/bash \(shellQuote(installer.path)) \(shellQuote(source.path))"
        let appleScriptCommand = "do shell script \"\(appleScriptQuote(shellCommand))\" with administrator privileges"
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", appleScriptCommand]
        let errorPipe = Pipe()
        process.standardError = errorPipe
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return "Не удалось запустить одноразовую настройку: \(error.localizedDescription)"
        }

        guard process.terminationStatus == 0 else {
            let details = String(data: errorPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let suffix = details?.isEmpty == false ? "\n\n\(details!)" : ""
            return "Первичная настройка не завершена. Для работы с закрытой крышкой macOS должна один раз разрешить установку системного компонента.\(suffix)"
        }
        return nil
    }

    private static func send(_ disabled: Bool, using existing: NSXPCConnection?) -> (connection: NSXPCConnection?, error: String?) {
        let connection = existing ?? NSXPCConnection(machServiceName: serviceName, options: .privileged)
        connection.remoteObjectInterface = NSXPCInterface(with: UnsleptSleepDaemonProtocol.self)
        if existing == nil { connection.resume() }

        let semaphore = DispatchSemaphore(value: 0)
        let lock = NSLock()
        var finished = false
        var succeeded = false
        var failure: String?
        func finish(success: Bool, error: String?) {
            lock.lock()
            guard !finished else { lock.unlock(); return }
            finished = true
            succeeded = success
            failure = error
            lock.unlock()
            semaphore.signal()
        }

        let proxy = connection.remoteObjectProxyWithErrorHandler { error in
            finish(success: false, error: error.localizedDescription)
        }
        (proxy as? UnsleptSleepDaemonProtocol)?.setSleepDisabled(disabled) { success, error in
            finish(success: success, error: error)
        }

        if semaphore.wait(timeout: .now() + 15) == .timedOut {
            finish(success: false, error: "Системный компонент не ответил вовремя.")
        }

        lock.lock()
        let ok = succeeded
        let message = failure
        lock.unlock()
        if ok {
            if disabled { return (connection, nil) }
            connection.invalidate()
            return (nil, nil)
        }
        connection.invalidate()
        return (nil, message ?? "Не удалось изменить системную настройку сна.")
    }

    private static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private static func appleScriptQuote(_ value: String) -> String {
        value.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }
}
