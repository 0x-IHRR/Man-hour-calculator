import AppKit
import Foundation
import Observation
import ServiceManagement

enum LoginItemServiceError: LocalizedError {
    case unsupportedAppLocation
    case missingBundleURL

    var errorDescription: String? {
        switch self {
        case .unsupportedAppLocation:
            return "请先将应用安装到“应用程序”目录，再开启开机自启。"
        case .missingBundleURL:
            return "无法定位当前应用包。"
        }
    }
}

@MainActor
@Observable
final class LoginItemService {
    private(set) var status: SMAppService.Status
    var lastErrorMessage: String?

    init() {
        self.status = SMAppService.mainApp.status
    }

    var isEnabled: Bool {
        status == .enabled
    }

    var isInstalledInApplications: Bool {
        guard let currentAppURL = currentAppURL else {
            return false
        }

        return applicationDirectories.contains { directory in
            currentAppURL.path.hasPrefix(directory.path + "/") || currentAppURL == directory
        }
    }

    var currentAppLocationDescription: String {
        currentAppURL?.path(percentEncoded: false) ?? "未知位置"
    }

    var statusDescription: String {
        switch status {
        case .enabled:
            return "已启用"
        case .requiresApproval:
            return "需要在系统设置里批准"
        case .notRegistered:
            return "未启用"
        case .notFound:
            return "当前运行方式不支持开机自启"
        @unknown default:
            return "状态未知"
        }
    }

    func refreshStatus() {
        status = SMAppService.mainApp.status
    }

    func setEnabled(_ enabled: Bool) throws {
        guard !enabled || isInstalledInApplications else {
            lastErrorMessage = LoginItemServiceError.unsupportedAppLocation.localizedDescription
            refreshStatus()
            throw LoginItemServiceError.unsupportedAppLocation
        }

        let service = SMAppService.mainApp
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
            lastErrorMessage = nil
            refreshStatus()
        } catch {
            refreshStatus()
            lastErrorMessage = "设置开机自启失败：\(error.localizedDescription)"
            throw error
        }
    }

    func installToApplicationsAndRelaunch() throws {
        guard let currentAppURL else {
            lastErrorMessage = LoginItemServiceError.missingBundleURL.localizedDescription
            throw LoginItemServiceError.missingBundleURL
        }

        let destinationDirectory = preferredApplicationsDirectory
        let destinationURL = destinationDirectory.appendingPathComponent(currentAppURL.lastPathComponent, isDirectory: true)
        let fileManager = FileManager.default

        do {
            try fileManager.createDirectory(at: destinationDirectory, withIntermediateDirectories: true)

            if destinationURL.standardizedFileURL != currentAppURL.standardizedFileURL,
               fileManager.fileExists(atPath: destinationURL.path(percentEncoded: false)) {
                try fileManager.removeItem(at: destinationURL)
            }

            if destinationURL.standardizedFileURL != currentAppURL.standardizedFileURL {
                try fileManager.copyItem(at: currentAppURL, to: destinationURL)
            }

            lastErrorMessage = nil
            NSWorkspace.shared.open(destinationURL)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                NSApp.terminate(nil)
            }
        } catch {
            lastErrorMessage = "安装到应用程序失败：\(error.localizedDescription)"
            throw error
        }
    }

    func openApprovalSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    private var currentAppURL: URL? {
        Bundle.main.bundleURL.standardizedFileURL
    }

    private var preferredApplicationsDirectory: URL {
        FileManager.default.urls(for: .applicationDirectory, in: .userDomainMask).first
        ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Applications", isDirectory: true)
    }

    private var applicationDirectories: [URL] {
        let fileManager = FileManager.default
        var directories = fileManager.urls(for: .applicationDirectory, in: .userDomainMask)
        directories.append(fileManager.urls(for: .applicationDirectory, in: .localDomainMask).first ?? URL(fileURLWithPath: "/Applications", isDirectory: true))
        return directories.map(\.standardizedFileURL)
    }
}
