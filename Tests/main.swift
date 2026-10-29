import Foundation

let start = Date(timeIntervalSince1970: 1_800_000_000)

// Turn on without a timer, then select one hour: the full hour starts at selection.
var timer = AutoOffTimer()
timer.start(minutes: 0, at: start)
let selectedAt = start.addingTimeInterval(30 * 60)
timer.configure(minutes: 60, isActive: true, at: selectedAt)
precondition(!timer.isExpired(at: selectedAt.addingTimeInterval(60 * 60 - 1)))
precondition(timer.isExpired(at: selectedAt.addingTimeInterval(60 * 60)))

// Selecting Off clears the deadline.
timer.start(minutes: 60, at: start)
timer.configure(minutes: 0, isActive: true, at: start.addingTimeInterval(20 * 60))
precondition(timer.deadline == nil)
precondition(!timer.isExpired(at: start.addingTimeInterval(3 * 60 * 60)))

// Changing two hours to one hour starts a new one-hour countdown.
timer.start(minutes: 120, at: start)
let changedAt = start.addingTimeInterval(30 * 60)
timer.configure(minutes: 60, isActive: true, at: changedAt)
precondition(!timer.isExpired(at: changedAt.addingTimeInterval(60 * 60 - 1)))
precondition(timer.isExpired(at: changedAt.addingTimeInterval(60 * 60)))

// Manually turning Unslept off clears the deadline.
timer.start(minutes: 60, at: start)
timer.stop()
precondition(timer.deadline == nil)
precondition(!timer.isExpired(at: start.addingTimeInterval(2 * 60 * 60)))

print("Passed: all 4 Auto-off scenarios")
