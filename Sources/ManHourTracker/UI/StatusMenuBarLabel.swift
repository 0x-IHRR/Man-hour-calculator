import SwiftUI

struct StatusMenuBarLabel: View {
    let appModel: AppModel

    var body: some View {
        Image(systemName: appModel.isRunning ? "record.circle.fill" : "circle.dotted")
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(appModel.isRunning ? Color.green : Color.secondary)
            .help(appModel.isRunning ? "计时中" : "空闲")
    }
}
