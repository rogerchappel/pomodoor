import AppKit
import Foundation
import Observation
import PomodoorCore

@MainActor
@Observable
final class AppModel {
    var settings: Preferences {
        didSet { if settings != oldValue { save(); refresh() } }
    }
    private(set) var manual: ManualStatus?
    private(set) var pomodoro = Pomodoro()
    private(set) var now: Moment = Date.timeIntervalSinceReferenceDate
    private(set) var problem: String?

    @ObservationIgnored private var sender: DisplaySender?
    @ObservationIgnored private var lastContent: Content?
    @ObservationIgnored private var lastAddress = ""
    @ObservationIgnored private var order = 0
    @ObservationIgnored private var sound: NSSound?
    @ObservationIgnored private var ticker: Timer?

    init() {
        settings = AppModel.load()
        sender = DisplaySender { [weak self] text in
            Task { @MainActor [weak self] in self?.problem = text }
        }
        let ticker = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.tick() }
        }
        RunLoop.main.add(ticker, forMode: .common)       // keeps going while the menu is open
        self.ticker = ticker
    }

    // MARK: What to show

    var status: Status? {
        Planner.status(manual: manual, pomodoro: pomodoro, settings: settings, now: now)
    }

    var timeLeft: String { clockText(pomodoro.left(at: now, settings)) }

    /// Time to show beside the menu bar icon, if something is counting down.
    var menuTime: String? {
        if let manual, manual.isActive(at: now) { return manual.until.map { clockText($0 - now) } }
        return pomodoro.clock == .stopped ? nil : timeLeft
    }

    var hasDisplay: Bool { TC002.baseURL(settings.displayAddress) != nil }

    // MARK: Actions

    func pick(_ status: Status, minutes: Int?) {
        now = Date.timeIntervalSinceReferenceDate
        manual = ManualStatus(status: status, until: minutes.map { now + Double($0) * 60 },
                              duringBreak: pomodoro.isRunning && pomodoro.phase != .focus)
        refresh()
        play(status)
    }

    func clear() {
        manual = nil
        refresh()
    }

    func timer(_ action: Command.TimerAction) {
        now = Date.timeIntervalSinceReferenceDate
        let before = status
        switch action {
        case .toggle:
            if pomodoro.isRunning { pomodoro.pause(at: now, settings) } else { pomodoro.start(at: now, settings) }
        case .start: pomodoro.start(at: now, settings)
        case .pause: pomodoro.pause(at: now, settings)
        case .skip:
            pomodoro.skip(at: now, settings)
            manual?.duringBreak = false
        case .reset: pomodoro.reset()
        }
        announce(since: before)
    }

    func open(_ url: URL) {
        switch Command(url: url) {
        case .status(let status, let minutes): pick(status, minutes: minutes)
        case .clear: clear()
        case .timer(let action): timer(action)
        case nil: NSSound.beep()
        }
    }

    // MARK: Internals

    private func tick() {
        now = Date.timeIntervalSinceReferenceDate
        let before = status
        if let manual, !manual.isActive(at: now) { self.manual = nil }
        let finished = pomodoro.tick(at: now, settings)
        if finished { manual?.duringBreak = false }
        announce(since: before, finished: finished)
    }

    /// Refresh the display, and play a sound if the status changed by itself or a round ended.
    private func announce(since before: Status?, finished: Bool = false) {
        refresh()
        if status?.holdsThroughBreaks == true {
            if status != before, let status { play(status) }       // no round-end sounds while recording
        } else if finished {
            play(Planner.timerStatus(pomodoro, settings))
        } else if let status, status != before {
            play(status)
        }
    }

    private func refresh() {
        let content = Planner.content(manual: manual, pomodoro: pomodoro, settings: settings, now: now)
        let address = settings.displayAddress
        guard hasDisplay else { problem = nil; lastContent = nil; return }
        guard content != lastContent || address != lastAddress else { return }
        // At launch there's nothing to clear, and the clock may be showing something from its dial.
        if lastContent == nil && content == .clockFace { return }
        lastContent = content
        lastAddress = address
        var gif: Data?
        if case .sign(let theme, let name) = content { gif = resource("signs/\(theme)/\(name).gif") }
        order += 1
        Task { [sender, order, gif] in await sender?.show(content, gif: gif, address: address, order: order) }
    }

    private func play(_ status: Status) {
        guard settings.soundOn, let data = resource("sounds/\(status.rawValue).wav") else { return }
        sound?.stop()
        sound = NSSound(data: data)
        sound?.volume = 0.6
        sound?.play()
    }

    private func resource(_ path: String) -> Data? {
        guard let folder = Bundle.main.resourceURL else { return nil }
        return try? Data(contentsOf: folder.appendingPathComponent(path))
    }

    private static let key = "settings"

    private func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(settings), forKey: AppModel.key)
    }

    private static func load() -> Preferences {
        var settings = Preferences()
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(Preferences.self, from: data) {
            settings = saved
        }
        if settings.displayAddress.isEmpty { settings.displayAddress = pixelSignAddress() ?? "" }
        return settings
    }

    /// If pixel-sign-skill is already set up on this Mac, use the same clock.
    private static func pixelSignAddress() -> String? {
        let file = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/pixel-sign/config.json")
        guard let data = try? Data(contentsOf: file),
              let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        else { return nil }
        return json["ip"] as? String
    }
}
