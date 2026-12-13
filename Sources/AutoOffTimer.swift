import Foundation
import Dispatch

struct AutoOffTimer {
    private(set) var deadline: Date?

    mutating func start(minutes: Int, at now: Date) {
        configure(minutes: minutes, isActive: true, at: now)
    }

    mutating func configure(minutes: Int, isActive: Bool, at now: Date) {
        deadline = isActive && minutes > 0
            ? now.addingTimeInterval(TimeInterval(minutes) * 60)
            : nil
    }

    mutating func stop() {
        deadline = nil
    }

    func isExpired(at now: Date) -> Bool {
        guard let deadline else { return false }
        return now >= deadline
    }

    func remainingSeconds(at now: Date) -> Int? {
        guard let deadline else { return nil }
        return max(0, Int(deadline.timeIntervalSince(now)))
    }
}

final class AutoOffScheduler {
    private var workItem: DispatchWorkItem?

    func schedule(
        deadline: Date?,
        queue: DispatchQueue = .main,
        action: @escaping () -> Void
    ) {
        cancel()
        guard let deadline else { return }

        let item = DispatchWorkItem(block: action)
        workItem = item
        queue.asyncAfter(
            deadline: .now() + max(0, deadline.timeIntervalSinceNow),
            execute: item
        )
    }

    func cancel() {
        workItem?.cancel()
        workItem = nil
    }
}
