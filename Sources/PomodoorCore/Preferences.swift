import Foundation

public struct Preferences: Codable, Equatable, Sendable {
    /// What the display shows while the timer runs.
    public enum TimerDisplay: String, Codable, CaseIterable, Sendable {
        case sign, countdown, both
    }

    public var focusMinutes = 25
    public var shortBreakMinutes = 5
    public var longBreakMinutes = 15
    public var roundsPerSet = 4
    public var autoStartNext = true
    public var timerDisplay: TimerDisplay = .sign
    /// Whether focus and break rounds change the status. Off, the timer stays private.
    public var syncWithTimer = true
    public var shortBreakStatus: Status = .onBreak
    public var longBreakStatus: Status = .onBreak
    public var allowMummy = false
    public var theme = "arcade"
    public var soundOn = true
    public var displayAddress = ""

    public init() {}

    /// Missing or unknown values keep their defaults, so adding a setting never wipes the others.
    public init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
            (try? c.decodeIfPresent(T.self, forKey: key)) ?? fallback
        }
        focusMinutes = read(.focusMinutes, focusMinutes)
        shortBreakMinutes = read(.shortBreakMinutes, shortBreakMinutes)
        longBreakMinutes = read(.longBreakMinutes, longBreakMinutes)
        roundsPerSet = read(.roundsPerSet, roundsPerSet)
        autoStartNext = read(.autoStartNext, autoStartNext)
        timerDisplay = read(.timerDisplay, timerDisplay)
        syncWithTimer = read(.syncWithTimer, syncWithTimer)
        shortBreakStatus = read(.shortBreakStatus, shortBreakStatus)
        longBreakStatus = read(.longBreakStatus, longBreakStatus)
        allowMummy = read(.allowMummy, allowMummy)
        theme = read(.theme, theme)
        soundOn = read(.soundOn, soundOn)
        displayAddress = read(.displayAddress, displayAddress)
    }
}
