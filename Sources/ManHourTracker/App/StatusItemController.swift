import AppKit
import Observation
import SwiftUI

@MainActor
final class StatusItemController: NSObject {
    private let appModel: AppModel
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private let hostingController: NSHostingController<MenuBarRootView>

    init(appModel: AppModel) {
        self.appModel = appModel
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.popover = NSPopover()
        self.hostingController = NSHostingController(
            rootView: MenuBarRootView(
                appModel: appModel,
                openSettingsAction: StatusItemController.openSettingsWindow
            )
        )

        super.init()
        configureStatusItem()
        configurePopover()
        updateStatusItemAppearance()
        observeAppState()
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else {
            return
        }

        button.target = self
        button.action = #selector(handleStatusItemAction(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .imageOnly
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.animates = false
        hostingController.sizingOptions = [.preferredContentSize]
        popover.contentViewController = hostingController
    }

    private func observeAppState() {
        withObservationTracking {
            _ = appModel.sessionController.isRunning
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.updateStatusItemAppearance()
                self?.observeAppState()
            }
        }
    }

    private func updateStatusItemAppearance() {
        guard let button = statusItem.button else {
            return
        }

        let symbolName = appModel.sessionController.isRunning ? "record.circle.fill" : "circle.dotted"
        let description = appModel.sessionController.isRunning ? "计时中" : "空闲"
        let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: description)?
            .withSymbolConfiguration(configuration)

        button.image = image
        button.contentTintColor = appModel.sessionController.isRunning ? .systemGreen : .secondaryLabelColor
        button.toolTip = appModel.sessionController.isRunning ? "左击结束本段，右击查看详情" : "左击开始计时，右击查看详情"
    }

    @objc
    private func handleStatusItemAction(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            toggleWorkSession()
            return
        }

        switch event.type {
        case .rightMouseUp:
            togglePopover(relativeTo: sender)
        case .leftMouseUp:
            if popover.isShown {
                popover.performClose(nil)
            }
            toggleWorkSession()
        default:
            break
        }
    }

    private func togglePopover(relativeTo button: NSStatusBarButton) {
        if popover.isShown {
            popover.performClose(nil)
            return
        }

        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    private func toggleWorkSession() {
        appModel.handle(.toggle, source: .menu)
    }

    private static func openSettingsWindow() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }
}
