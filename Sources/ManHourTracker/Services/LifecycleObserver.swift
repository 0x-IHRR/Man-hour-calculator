import AppKit
import Foundation

final class LifecycleObserver {
    private let autoStop: @Sendable (String) -> Void
    private var notificationTokens: [NSObjectProtocol] = []
    private var distributedNames: [Notification.Name] = []

    init(autoStop: @escaping @Sendable (String) -> Void) {
        self.autoStop = autoStop
    }

    func beginObserving() {
        guard notificationTokens.isEmpty else {
            return
        }

        let autoStop = self.autoStop
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        notificationTokens.append(
            workspaceCenter.addObserver(
                forName: NSWorkspace.willSleepNotification,
                object: nil,
                queue: .main
            ) { _ in
                autoStop("系统休眠时自动结束")
            }
        )
        notificationTokens.append(
            workspaceCenter.addObserver(
                forName: NSWorkspace.willPowerOffNotification,
                object: nil,
                queue: .main
            ) { _ in
                autoStop("系统关机时自动结束")
            }
        )
        notificationTokens.append(
            NotificationCenter.default.addObserver(
                forName: NSApplication.willTerminateNotification,
                object: nil,
                queue: .main
            ) { _ in
                autoStop("应用退出时自动结束")
            }
        )

        let distributedCenter = DistributedNotificationCenter.default()
        let lockedName = Notification.Name("com.apple.screenIsLocked")
        let unlockedName = Notification.Name("com.apple.screenIsUnlocked")
        distributedNames = [lockedName, unlockedName]

        distributedCenter.addObserver(
            self,
            selector: #selector(handleScreenLocked),
            name: lockedName,
            object: nil
        )
        distributedCenter.addObserver(
            self,
            selector: #selector(handleScreenUnlocked),
            name: unlockedName,
            object: nil
        )
    }

    deinit {
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        for token in notificationTokens {
            workspaceCenter.removeObserver(token)
            NotificationCenter.default.removeObserver(token)
        }

        let distributedCenter = DistributedNotificationCenter.default()
        for name in distributedNames {
            distributedCenter.removeObserver(self, name: name, object: nil)
        }
    }

    @objc
    private func handleScreenLocked() {
        autoStop("系统锁屏时自动结束")
    }

    @objc
    private func handleScreenUnlocked() {}
}
