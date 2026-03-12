import AppKit
import SwiftUI

struct MenuBarRootView: View {
    @Bindable var appModel: AppModel
    let openSettingsAction: () -> Void
    @State private var displayNow = Date()
    @State private var isPrimaryActionHovered = false
    @State private var isSettingsHovered = false
    @State private var isUndoHovered = false
    @State private var isQuitHovered = false
    private let panelWidth: CGFloat = 320
    private let panelMaxHeight: CGFloat = 440

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.ultraThinMaterial)

            LinearGradient(
                colors: [
                    Color.white.opacity(0.28),
                    Color(red: 0.84, green: 0.90, blue: 1.0).opacity(0.12)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 12) {
                    headerCard
                    WeeklySummaryView(summary: appModel.weeklySummary)
                    if let errorMessage = appModel.sessionController.lastErrorMessage ?? appModel.loginItemService.lastErrorMessage ?? appModel.hotkeyService.lastErrorMessage {
                        errorBanner(errorMessage)
                    }
                    footerActions
                }
                .padding(12)
            }
            .frame(maxHeight: panelMaxHeight)
        }
        .frame(width: panelWidth, alignment: .top)
        .fixedSize(horizontal: false, vertical: true)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.34), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.10), radius: 18, y: 8)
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
        VStack(spacing: 10) {
            statusBadge

            VStack(spacing: 6) {
                Text(elapsedText)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, alignment: .center)
                Text(appModel.sessionController.isRunning ? "实时计时" : "等待开始")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }

            Button(action: toggleFromMenu) {
                HStack {
                    Image(systemName: appModel.sessionController.isRunning ? "stop.circle.fill" : "play.circle.fill")
                    Text(appModel.sessionController.isRunning ? "结束工作" : "开始工作")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
            .background(
                Color.white.opacity(isPrimaryActionHovered ? 0.22 : 0.12),
                in: Capsule(style: .continuous)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.white.opacity(isPrimaryActionHovered ? 0.42 : 0.30), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(isPrimaryActionHovered ? 0.12 : 0.04), radius: isPrimaryActionHovered ? 10 : 4, y: isPrimaryActionHovered ? 4 : 1)
            .scaleEffect(isPrimaryActionHovered ? 1.015 : 1)
            .animation(.easeOut(duration: 0.14), value: isPrimaryActionHovered)
            .onHover { isHovered in
                isPrimaryActionHovered = isHovered
            }
        }
        .padding(12)
        .background(
            .thinMaterial,
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
        )
    }

    private var statusBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(appModel.sessionController.isRunning ? Color.green : Color.gray.opacity(0.5))
                .frame(width: 7, height: 7)
            Text(appModel.sessionController.isRunning ? "计时中" : "空闲")
                .font(.system(size: 10, weight: .semibold))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule(style: .continuous)
                .fill(appModel.sessionController.isRunning ? Color.green.opacity(0.12) : Color.gray.opacity(0.12))
        )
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
        .background(
            .thinMaterial,
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
    }

    private var footerActions: some View {
        HStack(spacing: 8) {
            footerIconButton(
                systemImage: "gearshape",
                helpText: "设置",
                isHovered: isSettingsHovered
            ) {
                openSettingsAction()
            } onHover: { isHovered in
                isSettingsHovered = isHovered
            }

            Spacer()

            footerIconButton(
                systemImage: "arrow.uturn.backward",
                helpText: "撤销",
                isEnabled: appModel.sessionController.canUndoLastEvent,
                isHovered: isUndoHovered
            ) {
                appModel.undoLastAction()
            } onHover: { isHovered in
                isUndoHovered = isHovered
            }

            footerIconButton(
                systemImage: "power",
                helpText: "退出",
                isHovered: isQuitHovered
            ) {
                NSApp.terminate(nil)
            } onHover: { isHovered in
                isQuitHovered = isHovered
            }
        }
    }

    private func footerIconButton(
        systemImage: String,
        helpText: String,
        isEnabled: Bool = true,
        isHovered: Bool,
        action: @escaping () -> Void,
        onHover: @escaping (Bool) -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .semibold))
                .frame(width: 28, height: 24)
                .background(
                    Color.white.opacity(
                        isEnabled
                        ? (isHovered ? 0.26 : 0.16)
                        : 0.08
                    ),
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .help(helpText)
        .foregroundStyle(isEnabled ? .primary : .secondary)
        .opacity(isEnabled ? 1 : 0.45)
        .scaleEffect(isEnabled && isHovered ? 1.04 : 1)
        .shadow(color: Color.black.opacity(isEnabled && isHovered ? 0.10 : 0), radius: 8, y: 3)
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .onHover(perform: onHover)
        .disabled(!isEnabled)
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
