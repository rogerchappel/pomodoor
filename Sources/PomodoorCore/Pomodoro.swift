import Foundation

/// Focus and break rounds. Every method takes the time, so tests don't have to wait.
public struct Pomodoro: Equatable, Sendable {
    public enum Phase: Equatable, Sendable {
        case focus, shortBreak, longBreak

        public var title: String {
            switch self {
            case .focus: return "Focus"
            case .shortBreak: return "Break"
            case .longBreak: return "Long break"
            }
        }
    }

    public enum Clock: Equatable, Sendable {
        case stopped
        case running(until: Moment)
        case paused(left: TimeInterval)
    }

    public private(set) var phase: Phase = .focus
    public private(set) var round = 1
    public private(set) var clock: Clock = .stopped

    public init() {}

    public var isRunning: Bool {
        if case .running = clock { return true }
        return false
    }

    public func total(_ settings: Preferences) -> TimeInterval {
        switch phase {
        case .focus: return TimeInterval(settings.focusMinutes * 60)
        case .shortBreak: return TimeInterval(settings.shortBreakMinutes * 60)
        case .longBreak: return TimeInterval(settings.longBreakMinutes * 60)
        }
    }

    public func left(at now: Moment, _ settings: Preferences) -> TimeInterval {
        switch clock {
        case .stopped: return total(settings)
        case .running(let until): return max(0, until - now)
        case .paused(let left): return left
        }
    }

    public mutating func start(at now: Moment, _ settings: Preferences) {
        guard !isRunning else { return }
        clock = .running(until: now + left(at: now, settings))
    }

    public mutating func pause(at now: Moment, _ settings: Preferences) {
        guard isRunning else { return }
        clock = .paused(left: left(at: now, settings))
    }

    public mutating func skip(at now: Moment, _ settings: Preferences) {
        let wasRunning = isRunning
        advance(settings)
        clock = .stopped
        if wasRunning && settings.autoStartNext { start(at: now, settings) }
    }

    public mutating func reset() {
        self = Pomodoro()
    }

    /// Call often. Returns true when a phase has just finished.
    public mutating func tick(at now: Moment, _ settings: Preferences) -> Bool {
        guard case .running(let until) = clock, now >= until else { return false }
        skip(at: now, settings)
        return true
    }

    private mutating func advance(_ settings: Preferences) {
        switch phase {
        case .focus:
            phase = round >= settings.roundsPerSet ? .longBreak : .shortBreak
        case .shortBreak:
            round += 1
            phase = .focus
        case .longBreak:
            round = 1
            phase = .focus
        }
    }
}

public func clockText(_ seconds: TimeInterval) -> String {
    let whole = max(0, Int(seconds.rounded(.up)))
    return String(format: "%d:%02d", whole / 60, whole % 60)
}
