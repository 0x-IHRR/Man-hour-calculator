import Foundation
import Observation

@MainActor
@Observable
final class AppModel: WorkCommandHandling {
    let sessionController: SessionController
    let loginItemService: LoginItemService
    let hotkeyService: HotkeyService

    private let reportService: ReportService
    private let lifecycleObserver: LifecycleObserver

    init(
        store: any WorkEventStore = JSONLinesEventStore(),
        calendar: Calendar = .mondayFirst,
        clock: @escaping () -> Date = Date.init
    ) {
        let controller = SessionController(store: store, clock: clock)
        self.sessionController = controller
        self.loginItemService = LoginItemService()
        self.reportService = ReportService(calendar: calendar)
        self.lifecycleObserver = LifecycleObserver { [weak controller] reason in
            Task { @MainActor in
                controller?.stop(source: .lifecycle, reason: .automatic(note: reason))
            }
        }
        self.hotkeyService = HotkeyService { [weak controller] in
            Task { @MainActor in
                if controller?.isRunning == true {
                    controller?.stop(source: .hotkey, reason: .manual)
                } else {
                    controller?.start(source: .hotkey)
                }
            }
        }

        lifecycleObserver.beginObserving()
        hotkeyService.registerToggleShortcut()
    }

    var isRunning: Bool {
        sessionController.isRunning
    }

    var currentSessionStart: Date? {
        sessionController.currentSessionStart
    }

    var weeklySummary: WeeklySummary {
        reportService.currentWeekSummary(events: sessionController.events)
    }

    var latestRecoveredSession: WorkSession? {
        reportService.latestRecoveredSession(in: sessionController.events)
    }

    func handle(_ command: WorkCommand, source: WorkEventSource) {
        switch command {
        case .start:
            sessionController.start(source: source)
        case .stop:
            sessionController.stop(source: source, reason: .manual)
        case .toggle:
            if sessionController.isRunning {
                sessionController.stop(source: source, reason: .manual)
            } else {
                sessionController.start(source: source)
            }
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try loginItemService.setEnabled(enabled)
        } catch {
            loginItemService.lastErrorMessage = error.localizedDescription
        }
    }

    func installAppToApplications() {
        do {
            try loginItemService.installToApplicationsAndRelaunch()
        } catch {
            loginItemService.lastErrorMessage = error.localizedDescription
        }
    }

    func openLoginApprovalSettings() {
        loginItemService.openApprovalSettings()
    }

    func updateShortcut(_ transform: (inout KeyboardShortcut) -> Void) {
        var nextShortcut = hotkeyService.shortcut
        transform(&nextShortcut)
        hotkeyService.updateShortcut(nextShortcut)
    }

    func undoLastAction() {
        sessionController.removeLastEvent()
    }

    func clearErrors() {
        sessionController.lastErrorMessage = nil
        loginItemService.lastErrorMessage = nil
        hotkeyService.lastErrorMessage = nil
    }
}
