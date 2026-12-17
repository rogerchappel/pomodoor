import Foundation

/// What you're doing. The raw value is also the sign and sound file name.
public enum Status: String, CaseIterable, Codable, Identifiable, Sendable {
    case recording
    case meeting
    case focus
    case working
    case onBreak = "break"
    case mummyOnly = "mummy-only"
    case almostPlaytime = "almost-playtime"
    case playtime
    case christmas
    case easter
    case thanksgiving
    case halloween

    /// These have their own menu, so the everyday buttons stay short.
    public static let holidays: [Status] = [.christmas, .easter, .thanksgiving, .halloween]
    public static let everyday = allCases.filter { !holidays.contains($0) }

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .recording: return "Recording"
        case .meeting: return "Meeting"
        case .focus: return "Focus"
        case .working: return "Working"
        case .onBreak: return "Break"
        case .mummyOnly: return "Mummy only"
        case .almostPlaytime: return "Almost playtime"
        case .playtime: return "Playtime"
        case .christmas: return "Christmas"
        case .easter: return "Easter"
        case .thanksgiving: return "Thanksgiving"
        case .halloween: return "Halloween"
        }
    }

    public var emoji: String {
        switch self {
        case .recording: return "🔴"
        case .meeting: return "💬"
        case .focus: return "🎯"
        case .working: return "💻"
        case .onBreak: return "☕️"
        case .mummyOnly: return "🔑"
        case .almostPlaytime: return "⏳"
        case .playtime: return "🎮"
        case .christmas: return "🎄"
        case .easter: return "🐣"
        case .thanksgiving: return "🦃"
        case .halloween: return "🎃"
        }
    }

    /// SF Symbol for the menu bar, where macOS picks the colour so it stays readable.
    public var symbol: String {
        switch self {
        case .recording: return "record.circle"
        case .meeting: return "bubble.left.and.bubble.right.fill"
        case .focus: return "target"
        case .working: return "laptopcomputer"
        case .onBreak: return "cup.and.saucer.fill"
        case .mummyOnly: return "key.fill"
        case .almostPlaytime: return "hourglass"
        case .playtime: return "gamecontroller.fill"
        case .christmas: return "gift.fill"
        case .easter: return "hare.fill"
        case .thanksgiving: return "leaf.fill"
        case .halloween: return "moon.stars.fill"
        }
    }

    /// Busy signs can alternate with "mummy only".
    public var canAllowMummy: Bool {
        switch self {
        case .recording, .meeting, .focus, .working, .onBreak: return true
        case .mummyOnly, .almostPlaytime, .playtime, .christmas, .easter, .thanksgiving, .halloween: return false
        }
    }

    /// Still true when the timer reaches a break. Showing "break" during a recording would bring everyone in.
    public var holdsThroughBreaks: Bool { self == .recording || self == .meeting }

    public func signName(allowMummy: Bool) -> String {
        allowMummy && canAllowMummy ? rawValue + "+mummy-only" : rawValue
    }
}

/// Seconds since the reference date. Plain numbers, because comparing `Date`s crashed on a macOS 27.2 beta.
public typealias Moment = TimeInterval

/// A status you picked by hand: what you are doing, whether or not the timer is running.
public struct ManualStatus: Equatable, Sendable {
    public var status: Status
    public var until: Moment?
    /// Picked during a break, so it shows for the rest of that break.
    public var duringBreak: Bool

    public init(status: Status, until: Moment? = nil, duringBreak: Bool = false) {
        self.status = status
        self.until = until
        self.duringBreak = duringBreak
    }

    public func isActive(at now: Moment) -> Bool {
        guard let until else { return true }
        return now < until
    }
}
