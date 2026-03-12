import SwiftUI

struct SettingsView: View {
    @Bindable var appModel: AppModel

    var body: some View {
        Form {
            Section("启动") {
                Toggle(
                    "登录时自动启动",
                    isOn: Binding(
                        get: { appModel.loginItemService.isEnabled },
                        set: { appModel.setLaunchAtLogin($0) }
                    )
                )
                .disabled(!appModel.loginItemService.isInstalledInApplications)

                Text(appModel.loginItemService.statusDescription)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Text("当前应用位置：\(appModel.loginItemService.currentAppLocationDescription)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                if !appModel.loginItemService.isInstalledInApplications {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("开机自启通常要求应用从“应用程序”目录运行。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)

                        Button("安装到“应用程序”并重新打开") {
                            appModel.installAppToApplications()
                        }
                    }
                }

                if appModel.loginItemService.status == .requiresApproval {
                    Button("打开系统设置进行批准") {
                        appModel.openLoginApprovalSettings()
                    }
                }
            }

            Section("快捷键") {
                Picker(
                    "主按键",
                    selection: Binding(
                        get: { appModel.hotkeyService.shortcut.key },
                        set: { newValue in
                            appModel.updateShortcut { $0.key = newValue }
                        }
                    )
                ) {
                    ForEach(ShortcutKey.allCases) { key in
                        Text(key.title).tag(key)
                    }
                }

                modifierToggle("Command ⌘", keyPath: \.command)
                modifierToggle("Option ⌥", keyPath: \.option)
                modifierToggle("Shift ⇧", keyPath: \.shift)
                modifierToggle("Control ⌃", keyPath: \.control)

                Text("当前快捷键：\(appModel.hotkeyService.shortcut.displayText)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("自动结束说明") {
                Text("当系统休眠、锁屏、关机，或应用退出时，正在进行的会话会自动补一条结束记录，防止整晚被误算为工时。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding(20)
    }

    private func modifierToggle(_ title: String, keyPath: WritableKeyPath<KeyboardShortcut, Bool>) -> some View {
        Toggle(
            title,
            isOn: Binding(
                get: { appModel.hotkeyService.shortcut[keyPath: keyPath] },
                set: { newValue in
                    appModel.updateShortcut { $0[keyPath: keyPath] = newValue }
                }
            )
        )
    }
}
