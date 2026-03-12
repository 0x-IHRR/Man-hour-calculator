import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    private static let contentSize = NSSize(width: 460, height: 520)

    init(appModel: AppModel) {
        let hostingController = NSHostingController(
            rootView: SettingsView(appModel: appModel)
                .frame(width: Self.contentSize.width, height: Self.contentSize.height)
        )
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: Self.contentSize),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )

        window.title = "设置"
        window.isReleasedWhenClosed = false
        window.setContentSize(Self.contentSize)
        window.contentMinSize = Self.contentSize
        window.center()
        window.contentViewController = hostingController
        hostingController.view.frame = NSRect(origin: .zero, size: Self.contentSize)

        super.init(window: window)
        window.delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    func showWindowAndActivate() {
        guard let window else {
            return
        }

        NSApp.activate(ignoringOtherApps: true)
        if !window.isVisible {
            window.center()
        }
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        window?.orderOut(nil)
    }
}
