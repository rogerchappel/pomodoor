import Foundation

/// What the display should show.
public enum Content: Equatable, Sendable {
    case clockFace
    case sign(theme: String, name: String)
    case countdown(text: String, bar: Int, color: String)
}

/// The one place that decides what wins.
///
/// The status you pick is what you're doing, and the timer runs alongside it. In sync:
/// - focus rounds show your status, or "focus" if you haven't picked one
/// - breaks show the break sign, then your status comes back
/// - recording and meeting stay up through breaks
public enum Planner {
    public static func status(manual: ManualStatus?, pomodoro: Pomodoro,
                              settings: Preferences, now: Moment) -> Status? {
        let picked = manual.flatMap { $0.isActive(at: now) ? $0 : nil }
        guard settings.syncWithTimer && pomodoro.isRunning else { return picked?.status }
        if let picked, pomodoro.phase == .focus || picked.duringBreak || picked.status.holdsThroughBreaks {
            return picked.status
        }
        return timerStatus(pomodoro, settings)
    }

    /// The timer's own status for this round.
    public static func timerStatus(_ pomodoro: Pomodoro, _ settings: Preferences) -> Status {
        switch pomodoro.phase {
        case .focus: return .focus
        case .shortBreak: return settings.shortBreakStatus
        case .longBreak: return settings.longBreakStatus
        }
    }

    public static func content(manual: ManualStatus?, pomodoro: Pomodoro,
                               settings: Preferences, now: Moment) -> Content {
        guard let status = Self.status(manual: manual, pomodoro: pomodoro, settings: settings, now: now) else {
            return .clockFace
        }
        // People outside need the recording and meeting signs more than the time.
        if settings.syncWithTimer && pomodoro.isRunning && !status.holdsThroughBreaks
            && showsCountdown(settings.timerDisplay, now) {
            let left = pomodoro.left(at: now, settings)
            let share = left / max(1, pomodoro.total(settings))
            return .countdown(text: clockText(left),
                              bar: max(1, min(52, Int((share * 52).rounded()))),
                              color: pomodoro.phase == .focus ? "#FF8200" : "#28E650")
        }
        return .sign(theme: settings.theme, name: status.signName(allowMummy: settings.allowMummy))
    }

    /// "Both" gives the sign 10 seconds, then the countdown 5.
    private static func showsCountdown(_ display: Preferences.TimerDisplay, _ now: Moment) -> Bool {
        switch display {
        case .sign: return false
        case .countdown: return true
        case .both: return now.truncatingRemainder(dividingBy: 15) >= 10
        }
    }
}
