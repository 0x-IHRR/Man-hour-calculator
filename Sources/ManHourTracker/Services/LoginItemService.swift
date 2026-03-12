import Foundation
import Observation
import ServiceManagement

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
}
