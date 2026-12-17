import XCTest
@testable import PomodoorCore

final class PomodoorCoreTests: XCTestCase {
    private let t0: Moment = 1_000_000
    private var settings = Preferences()

    private func after(_ minutes: Double) -> Moment { t0 + minutes * 60 }

    func testFullSetEndsInALongBreak() {
        settings.roundsPerSet = 2
        var p = Pomodoro()
        p.start(at: t0, settings)
        XCTAssertFalse(p.tick(at: after(24.9), settings))
        XCTAssertTrue(p.tick(at: after(25), settings))
        XCTAssertEqual(p.phase, .shortBreak)
        XCTAssertTrue(p.tick(at: after(30), settings))
        XCTAssertEqual(p.phase, .focus)
        XCTAssertEqual(p.round, 2)
        XCTAssertTrue(p.tick(at: after(55), settings))
        XCTAssertEqual(p.phase, .longBreak)
        XCTAssertTrue(p.isRunning)
    }

    func testPauseKeepsTheTimeLeft() {
        var p = Pomodoro()
        p.start(at: t0, settings)
        p.pause(at: after(10), settings)
        XCTAssertEqual(p.left(at: after(60), settings), 15 * 60)
        p.start(at: after(60), settings)
        XCTAssertEqual(p.left(at: after(65), settings), 10 * 60)
    }

    func testWaitsBetweenPartsWhenAutoStartIsOff() {
        settings.autoStartNext = false
        var p = Pomodoro()
        p.start(at: t0, settings)
        XCTAssertTrue(p.tick(at: after(25), settings))
        XCTAssertEqual(p.phase, .shortBreak)
        XCTAssertFalse(p.isRunning)
    }

    private func status(_ manual: ManualStatus?, _ p: Pomodoro, _ now: Moment) -> Status? {
        Planner.status(manual: manual, pomodoro: p, settings: settings, now: now)
    }

    /// Running, 25 minutes in: the first short break has just begun.
    private func onBreak() -> Pomodoro {
        var p = Pomodoro()
        p.start(at: t0, settings)
        _ = p.tick(at: after(25), settings)
        return p
    }

    func testYourStatusRunsAlongsideTheTimer() {
        var p = Pomodoro()
        XCTAssertNil(status(nil, p, t0))
        XCTAssertEqual(status(ManualStatus(status: .working), p, t0), .working)
        p.start(at: t0, settings)
        XCTAssertEqual(status(nil, p, t0), .focus)
        XCTAssertEqual(status(ManualStatus(status: .working), p, t0), .working)
        XCTAssertEqual(status(ManualStatus(status: .working), onBreak(), after(25)), .onBreak)
    }

    func testHolidaysGiveWayToBreaks() {
        XCTAssertEqual(Status.everyday.count, 8)
        XCTAssertEqual(status(ManualStatus(status: .christmas), onBreak(), after(26)), .onBreak)
        XCTAssertEqual(Status.christmas.signName(allowMummy: true), "christmas")
    }

    func testRecordingAndMeetingStayUpThroughBreaks() {
        XCTAssertEqual(status(ManualStatus(status: .recording), onBreak(), after(26)), .recording)
        XCTAssertEqual(status(ManualStatus(status: .meeting), onBreak(), after(26)), .meeting)
    }

    func testStatusPickedDuringABreakShowsStraightAway() {
        XCTAssertEqual(status(ManualStatus(status: .playtime, duringBreak: true), onBreak(), after(26)), .playtime)
    }

    func testTimedStatusGivesWayToTheTimer() {
        var p = Pomodoro()
        p.start(at: t0, settings)
        let manual = ManualStatus(status: .recording, until: after(10))
        XCTAssertEqual(status(manual, p, after(5)), .recording)
        XCTAssertEqual(status(manual, p, after(10)), .focus)
    }

    func testOutOfSyncTheTimerStaysPrivate() {
        settings.syncWithTimer = false
        XCTAssertNil(status(nil, onBreak(), after(26)))
        XCTAssertEqual(status(ManualStatus(status: .working), onBreak(), after(26)), .working)
    }

    func testSignAndCountdown() {
        var p = Pomodoro()
        p.start(at: 0, settings)
        func content(_ manual: ManualStatus?, _ now: Moment) -> Content {
            Planner.content(manual: manual, pomodoro: p, settings: settings, now: now)
        }
        settings.allowMummy = true
        let sign = Content.sign(theme: "arcade", name: "focus+mummy-only")
        XCTAssertEqual(content(nil, 750), sign)
        settings.timerDisplay = .countdown
        XCTAssertEqual(content(nil, 750), .countdown(text: "12:30", bar: 26, color: "#FF8200"))
        XCTAssertEqual(content(ManualStatus(status: .recording), 750), .sign(theme: "arcade", name: "recording+mummy-only"))
        settings.timerDisplay = .both
        XCTAssertEqual(content(nil, 750), sign)
        XCTAssertEqual(content(nil, 760), .countdown(text: "12:20", bar: 26, color: "#FF8200"))
    }

    func testLinks() throws {
        func command(_ text: String) throws -> Command? { Command(url: try XCTUnwrap(URL(string: text))) }
        XCTAssertEqual(try command("pomodoor://status/mummy-only"), .status(.mummyOnly, minutes: nil))
        XCTAssertEqual(try command("pomodoor://status/recording?minutes=30"), .status(.recording, minutes: 30))
        XCTAssertEqual(try command("pomodoor://status/break"), .status(.onBreak, minutes: nil))
        XCTAssertEqual(try command("pomodoor://timer/toggle"), .timer(.toggle))
        XCTAssertEqual(try command("pomodoor://clear"), .clear)
        XCTAssertNil(try command("pomodoor://status/recording?minutes=0"))
        XCTAssertNil(try command("pomodoor://status/nope"))
        XCTAssertNil(try command("https://status/recording"))
    }

    func testDisplayRequests() throws {
        let sign = Content.sign(theme: "arcade", name: "focus")
        let steps = try TC002.steps(for: sign, gif: Data([1, 2, 3]), bringToFront: true)
        XCTAssertEqual(steps.map(\.path), ["/api/custom?name=doorsign", "/api/switchDiyApp?name=doorsign"])
        XCTAssertEqual(try TC002.steps(for: .countdown(text: "1:00", bar: 5, color: "#FF8200"),
                                       gif: nil, bringToFront: false).count, 1)
        XCTAssertThrowsError(try TC002.steps(for: sign, gif: nil, bringToFront: true))
        XCTAssertNotNil(TC002.baseURL("192.168.1.50"))
        XCTAssertNil(TC002.baseURL("192.168.1.50/path"))
        XCTAssertNil(TC002.baseURL(""))
    }

    func testOldSettingsKeepTheirValues() throws {
        let old = Data(#"{"focusMinutes": 50, "theme": "station", "shortBreakStatus": "gone"}"#.utf8)
        let loaded = try JSONDecoder().decode(Preferences.self, from: old)
        XCTAssertEqual(loaded.focusMinutes, 50)
        XCTAssertEqual(loaded.theme, "station")
        XCTAssertEqual(loaded.shortBreakStatus, .onBreak)
    }

    func testEverySignAndSoundIsIncluded() {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources")
        for status in Status.allCases {
            XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent("sounds/\(status.rawValue).wav").path))
            for theme in ["arcade", "vintage", "station", "classic"] {
                for mummy in [false, true] {
                    let name = status.signName(allowMummy: mummy)
                    XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent("signs/\(theme)/\(name).gif").path), name)
                }
            }
        }
    }
}
