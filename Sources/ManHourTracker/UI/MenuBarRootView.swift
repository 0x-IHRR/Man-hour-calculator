import AppKit
import SwiftUI

struct MenuBarRootView: View {
    @Bindable var appModel: AppModel
    @Environment(\.openSettings) private var openSettings
    @State private var displayNow = Date()
    private let panelWidth: CGFloat = 320
    private let panelMaxHeight: CGFloat = 440

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 12) {
                headerCard
                if let latestRecoveredSession = appModel.latestRecoveredSession {
                    recoveryBanner(for: latestRecoveredSession)
                }
                WeeklySummaryView(summary: appModel.weeklySummary)
                if let errorMessage = appModel.sessionController.lastErrorMessage ?? appModel.loginItemService.lastErrorMessage ?? appModel.hotkeyService.lastErrorMessage {
                    errorBanner(errorMessage)
                }
                footerActions
            }
            .padding(12)
        }
        .frame(width: panelWidth, height: panelMaxHeight, alignment: .top)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.98, green: 0.97, blue: 0.94),
                    Color(red: 0.94, green: 0.96, blue: 0.95)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .task(id: appModel.sessionController.isRunning) {
            guard appModel.sessionController.isRunning else {
                displayNow = Date()
                return
            }

            while appModel.sessionController.isRunning, !Task.isCancelled {
                displayNow = Date()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("工时记录")
                        .font(.system(size: 16, weight: .semibold))
                    Text(appModel.sessionController.isRunning ? "正在记录当前工时" : "当前处于空闲状态")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                statusBadge
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(elapsedText)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text(appModel.sessionController.isRunning ? "当前会话进行中，面板打开时会实时刷新" : "准备开始今天的下一段工作")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Button(action: toggleFromMenu) {
                HStack {
                    Image(systemName: appModel.sessionController.isRunning ? "stop.circle.fill" : "play.circle.fill")
                    Text(appModel.sessionController.isRunning ? "结束工作" : "开始工作")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var statusBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(appModel.sessionController.isRunning ? Color.green : Color.gray.opacity(0.5))
                .frame(width: 8, height: 8)
            Text(appModel.sessionController.isRunning ? "计时中" : "空闲")
                .font(.system(size: 11, weight: .semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule(style: .continuous)
                .fill(appModel.sessionController.isRunning ? Color.green.opacity(0.14) : Color.gray.opacity(0.14))
        )
    }

    private func recoveryBanner(for session: WorkSession) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 4) {
                Text("已自动补齐上次未结束记录")
                    .font(.system(size: 12, weight: .semibold))
                Text("\(DateText.timeFormatter.string(from: session.startAt)) - \(DateText.timeFormatter.string(from: session.endAt))")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(10)
        .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func errorBanner(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                Text(message)
                    .font(.system(size: 12, weight: .medium))
                Spacer()
            }

            Button("清除提示") {
                appModel.clearErrors()
            }
            .buttonStyle(.plain)
            .font(.system(size: 11, weight: .semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var footerActions: some View {
        HStack(spacing: 12) {
            Button {
                openSettings()
                NSApp.activate(ignoringOtherApps: true)
            } label: {
                Label("设置", systemImage: "gearshape")
            }
            .buttonStyle(.plain)

            Spacer()

            Button("撤销上一步") {
                appModel.undoLastAction()
            }
            .buttonStyle(.plain)
            .disabled(!appModel.sessionController.canUndoLastEvent)

            Button("退出") {
                NSApp.terminate(nil)
            }
        }
        .font(.system(size: 12, weight: .medium))
    }

    private var elapsedText: String {
        guard let currentSessionStart = appModel.sessionController.currentSessionStart else {
            return "未开始"
        }

        return DurationText.live(displayNow.timeIntervalSince(currentSessionStart))
    }

    private func toggleFromMenu() {
        appModel.handle(.toggle, source: .menu)
    }
}
