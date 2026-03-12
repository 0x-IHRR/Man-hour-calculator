import SwiftUI

struct StatusMenuBarLabel: View {
    @Bindable var appModel: AppModel

    var body: some View {
        Image(systemName: appModel.sessionController.isRunning ? "record.circle.fill" : "circle.dotted")
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(appModel.sessionController.isRunning ? Color.green : Color.secondary)
            .help(appModel.sessionController.isRunning ? "计时中" : "空闲")
    }
}
