import AppKit
import SwiftUI

@main
struct ManHourTrackerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsView(appModel: appDelegate.appModel)
                .frame(width: 440)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let appModel = AppModel()

    private var statusItemController: StatusItemController?
    private lazy var settingsWindowController = SettingsWindowController(appModel: appModel)

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        statusItemController = StatusItemController(
            appModel: appModel,
            openSettingsAction: { [weak self] in
                self?.settingsWindowController.showWindowAndActivate()
            }
        )
    }
}
