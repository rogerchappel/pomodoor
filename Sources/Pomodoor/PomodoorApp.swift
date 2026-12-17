import AppKit
import SwiftUI

@main
struct PomodoorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            MenuView(model: delegate.model)
        } label: {
            MenuLabel(model: delegate.model)
        }
        .menuBarExtraStyle(.window)
    }
}

private struct MenuLabel: View {
    let model: AppModel

    /// A template image: macOS draws it white or black to suit the menu bar.
    private static let idleIcon: NSImage = {
        let url = Bundle.main.url(forResource: "MenuIcon", withExtension: "png")
        let image = url.flatMap { NSImage(contentsOf: $0) } ?? NSImage()
        image.size = NSSize(width: 18, height: 18)
        image.isTemplate = true
        return image
    }()

    var body: some View {
        HStack {
            if let status = model.status {
                Image(systemName: status.symbol)
            } else {
                Image(nsImage: MenuLabel.idleIcon)
            }
            if let time = model.menuTime {
                Text(time).monospacedDigit()
            }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel()

    /// Two copies would fight over the display, so a second one hands over and quits.
    func applicationWillFinishLaunching(_ notification: Notification) {
        guard let id = Bundle.main.bundleIdentifier else { return }
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: id)
            .filter { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated }
        if !others.isEmpty { exit(0) }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls { model.open(url) }
    }
}
