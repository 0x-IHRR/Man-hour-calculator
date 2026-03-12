import AppKit
import Observation
import SwiftUI

@MainActor
final class StatusItemController: NSObject {
    private let appModel: AppModel
    private let openSettingsAction: () -> Void
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private let hostingController: NSHostingController<MenuBarRootView>
    private var feedbackTask: Task<Void, Never>?
    private var isShowingClickFeedback = false

    init(appModel: AppModel, openSettingsAction: @escaping () -> Void) {
        self.appModel = appModel
        self.openSettingsAction = openSettingsAction
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.popover = NSPopover()
        self.hostingController = NSHostingController(
            rootView: MenuBarRootView(
                appModel: appModel,
                openSettingsAction: openSettingsAction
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

        let isRunning = appModel.sessionController.isRunning
        let symbolName = isRunning ? "record.circle.fill" : "circle"
        let description = appModel.sessionController.isRunning ? "计时中" : "空闲"
        let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: description)?
            .withSymbolConfiguration(configuration)

        image?.isTemplate = !isRunning && !isShowingClickFeedback
        button.image = image
        button.contentTintColor = effectiveTintColor
        button.alphaValue = isShowingClickFeedback ? 0.78 : 1
        button.toolTip = appModel.sessionController.isRunning ? "左击结束本段，右击查看详情" : "左击开始计时，右击查看详情"
    }

    private var effectiveTintColor: NSColor? {
        if isShowingClickFeedback {
            return appModel.sessionController.isRunning ? .systemGreen : .labelColor
        }

        return appModel.sessionController.isRunning ? .systemGreen : nil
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
            flashStatusItem()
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

    private func flashStatusItem() {
        feedbackTask?.cancel()
        isShowingClickFeedback = true
        updateStatusItemAppearance()

        feedbackTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(160))
            guard let self else {
                return
            }

            self.isShowingClickFeedback = false
            self.updateStatusItemAppearance()
        }
    }
}
