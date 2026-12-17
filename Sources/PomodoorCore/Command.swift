import Foundation

/// Things other apps can ask for by opening a link, such as a Stream Deck key.
///   pomodoor://status/recording?minutes=30
///   pomodoor://clear
///   pomodoor://timer/toggle   (or start, pause, skip, reset)
public enum Command: Equatable, Sendable {
    public enum TimerAction: String, Sendable {
        case toggle, start, pause, skip, reset
    }

    case status(Status, minutes: Int?)
    case clear
    case timer(TimerAction)

    public init?(url: URL) {
        guard url.scheme?.lowercased() == "pomodoor" else { return nil }
        let value = url.lastPathComponent
        switch url.host?.lowercased() {
        case "clear":
            self = .clear
        case "timer":
            guard let action = TimerAction(rawValue: value) else { return nil }
            self = .timer(action)
        case "status":
            guard let status = Status(rawValue: value) else { return nil }
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            var minutes: Int?
            if let text = items.first(where: { $0.name == "minutes" })?.value {
                guard let number = Int(text), (1...600).contains(number) else { return nil }
                minutes = number
            }
            self = .status(status, minutes: minutes)
        default:
            return nil
        }
    }
}
