import PomodoorCore
import ServiceManagement
import SwiftUI

struct MenuView: View {
    @Bindable var model: AppModel
    @State private var minutes = 0
    @State private var showSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            statusPicker
            Divider()
            timer
            Toggle("Keep the sign in sync with the timer", isOn: $model.settings.syncWithTimer)
            if let problem = model.problem {
                Label("Can't reach the display: \(problem)", systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Divider()
            DisclosureGroup("Settings", isExpanded: $showSettings) {
                SettingsView(model: model).padding(.top, 8)
            }
            HStack {
                Spacer()
                Button("Quit Pomodoor") { NSApplication.shared.terminate(nil) }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(width: 320)
    }

    private var statusPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                ForEach(Status.everyday) { status in
                    StatusButton(status: status, isOn: model.status == status) { choose(status) }
                }
                holidayMenu
                Button { model.clear() } label: {
                    Text("Clear").frame(maxWidth: .infinity, minHeight: 24)
                }
                .disabled(model.manual == nil)
            }
            Picker("For", selection: $minutes) {
                Text("Until I change it").tag(0)
                ForEach([15, 30, 45, 60, 90, 120], id: \.self) { Text("\($0) minutes").tag($0) }
            }
            Toggle("Mummy can still come in", isOn: $model.settings.allowMummy)
        }
    }

    private var holidayMenu: some View {
        let current = model.status.flatMap { Status.holidays.contains($0) ? $0 : nil }
        return Menu {
            ForEach(Status.holidays) { status in
                Toggle("\(status.emoji) \(status.title)", isOn: Binding(get: { current == status }, set: { _ in choose(status) }))
            }
        } label: {
            Text(current.map { "\($0.emoji) \($0.title)" } ?? "🎉 Holidays")
        }
        .frame(maxWidth: .infinity, minHeight: 24)
        .background(current != nil ? Color.accentColor.opacity(0.25) : Color.clear, in: RoundedRectangle(cornerRadius: 6))
    }

    /// Choosing the status that's already up takes it down.
    private func choose(_ status: Status) {
        if model.manual?.status == status && model.status == status {
            model.clear()
        } else {
            model.pick(status, minutes: minutes == 0 ? nil : minutes)
        }
    }

    private var timer: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text(model.timeLeft)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text("\(model.pomodoro.phase.title), round \(model.pomodoro.round) of \(model.settings.roundsPerSet)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button { model.timer(.toggle) } label: {
                Image(systemName: model.pomodoro.isRunning ? "pause.fill" : "play.fill").frame(width: 20, height: 20)
            }
            .buttonStyle(.borderedProminent)
            .help(model.pomodoro.isRunning ? "Pause" : "Start")
            Button { model.timer(.skip) } label: { Image(systemName: "forward.end.fill") }
                .help("Skip to the next part")
            Button { model.timer(.reset) } label: { Image(systemName: "arrow.counterclockwise") }
                .help("Start again from round 1")
        }
    }
}

private struct StatusButton: View {
    let status: Status
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(status.emoji)
                Text(status.title).lineLimit(1)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 24)
        }
        .tint(isOn ? Color.accentColor : nil)
        .background(isOn ? Color.accentColor.opacity(0.25) : Color.clear, in: RoundedRectangle(cornerRadius: 6))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct SettingsView: View {
    @Bindable var model: AppModel
    @State private var address = ""
    @State private var openAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("Display IP address", text: $address, prompt: Text("192.168.1.50"))
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(saveAddress)
                Button("Save", action: saveAddress)
                    .disabled(address == model.settings.displayAddress)
            }
            Text("Ulanzi TC002. Leave empty to use Pomodoor without one.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Picker("Sign theme", selection: $model.settings.theme) {
                ForEach(["arcade", "vintage", "station", "classic"], id: \.self) { Text($0.capitalized).tag($0) }
            }
            Picker("While the timer runs, show", selection: $model.settings.timerDisplay) {
                Text("The sign").tag(Preferences.TimerDisplay.sign)
                Text("The countdown").tag(Preferences.TimerDisplay.countdown)
                Text("Both, taking turns").tag(Preferences.TimerDisplay.both)
            }
            .disabled(!model.settings.syncWithTimer)
            Picker("Short breaks show", selection: $model.settings.shortBreakStatus) { breakChoices }
                .disabled(!model.settings.syncWithTimer)
            Picker("Long breaks show", selection: $model.settings.longBreakStatus) { breakChoices }
                .disabled(!model.settings.syncWithTimer)
            Divider()
            Stepper("Focus: \(model.settings.focusMinutes) min", value: $model.settings.focusMinutes, in: 5...120, step: 5)
            Stepper("Break: \(model.settings.shortBreakMinutes) min", value: $model.settings.shortBreakMinutes, in: 1...60)
            Stepper("Long break: \(model.settings.longBreakMinutes) min", value: $model.settings.longBreakMinutes, in: 5...90, step: 5)
            Stepper("Long break after \(model.settings.roundsPerSet) rounds", value: $model.settings.roundsPerSet, in: 2...12)
            Toggle("Start the next part by itself", isOn: $model.settings.autoStartNext)
            Divider()
            Toggle("Sounds", isOn: $model.settings.soundOn)
            Toggle("Open at login", isOn: $openAtLogin)
                .onChange(of: openAtLogin) { _, on in
                    do {
                        if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    } catch {
                        openAtLogin = SMAppService.mainApp.status == .enabled
                    }
                }
        }
        .onAppear { address = model.settings.displayAddress }
    }

    private var breakChoices: some View {
        ForEach([Status.onBreak, .almostPlaytime, .playtime, .mummyOnly]) { Text($0.title).tag($0) }
    }

    /// Saved on request, so a half-typed address is never contacted.
    private func saveAddress() {
        model.settings.displayAddress = address.trimmingCharacters(in: .whitespaces)
    }
}
