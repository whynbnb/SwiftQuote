import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct GeneralSettingsView: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        let s = settings.strings
        VStack(spacing: 0) {
            SettingsHeading(title: s.tabGeneral, subtitle: s.generalSettingsHint)
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
            Divider()

            Form {
                Section(s.groupAppearanceAndLanguage) {
                    Picker(s.groupAppearance, selection: $settings.appearance) {
                        Text(s.appearanceSystem).tag(AppAppearance.system)
                        Text(s.appearanceLight).tag(AppAppearance.light)
                        Text(s.appearanceDark).tag(AppAppearance.dark)
                    }
                    .pickerStyle(.segmented)

                    Picker(s.interfaceLanguage, selection: $settings.language) {
                        Text(s.languageSystem).tag(AppLanguage.system)
                        Text("中文").tag(AppLanguage.chinese)
                        Text("English").tag(AppLanguage.english)
                    }
                    .pickerStyle(.segmented)
                }

                Section(s.groupStartup) {
                    HStack {
                        Toggle(s.launchAtLogin, isOn: Binding(
                            get: { settings.launchAtLogin },
                            set: { settings.launchAtLogin = $0 }))
                            .disabled(!settings.loginItemAvailable)
                        Spacer()
                        let badge = loginStatus(s)
                        Label(badge.title, systemImage: badge.icon)
                            .font(.caption)
                            .foregroundStyle(badge.color)
                    }

                    if let error = settings.loginItemError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .textSelection(.enabled)
                    } else if !settings.loginItemAvailable {
                        Text(s.launchAtLoginUnavailable).font(.caption).foregroundStyle(.secondary)
                    } else if settings.loginItemStatus == .requiresApproval {
                        Text(s.loginItemRequiresApproval).font(.caption).foregroundStyle(.secondary)
                    } else if settings.loginItemStatus == .notFound {
                        Text(s.loginItemNotFound).font(.caption).foregroundStyle(.secondary)
                    }

                    HStack(spacing: 8) {
                        Button(s.openLoginItems) { settings.openLoginItemsSettings() }
                        Button(s.refreshStatus) { settings.refreshLoginItemState() }
                    }
                    .disabled(!settings.loginItemAvailable)
                }
            }
            .formStyle(.grouped)
        }
        .onAppear { settings.refreshLoginItemState() }
    }

    private func loginStatus(_ s: L) -> (title: String, icon: String, color: Color) {
        if !settings.loginItemAvailable { return (s.loginStatusUnavailable, "minus.circle", .secondary) }
        if settings.loginItemError != nil { return (s.loginStatusFailed, "xmark.octagon.fill", .red) }
        switch settings.loginItemStatus {
        case .enabled?:
            return (s.loginStatusEnabled, "checkmark.circle.fill", .green)
        case .requiresApproval?:
            return (s.loginStatusRequiresApproval, "exclamationmark.circle.fill", .orange)
        case .notFound?:
            return (s.loginStatusNotFound, "xmark.octagon.fill", .red)
        case .notRegistered?:
            return (s.loginStatusNotRegistered, "minus.circle", .secondary)
        default:
            return (s.loginStatusUnavailable, "minus.circle", .secondary)
        }
    }
}

struct BackupSettingsView: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        let s = settings.strings
        VStack(spacing: 0) {
            SettingsHeading(title: s.groupBackup, subtitle: s.dataVersion(AppSettings.dataVersion))
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
            Divider()

            Form {
                Section {
                    Button(s.exportSettings, action: exportSettings)
                    Button(s.importSettings, action: importSettings)
                } footer: {
                    Text(s.backupHint)
                }

                Section {
                    Button(s.resetSettings, role: .destructive, action: resetSettings)
                } footer: {
                    Text(s.resetHint)
                }
            }
            .formStyle(.grouped)
        }
    }

    private func exportSettings() {
        let s = settings.strings
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = Self.backupFileName()
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            let data = try settings.exportBackupData()
            try data.write(to: url, options: .atomic)
            showAlert(title: s.exportDoneTitle,
                      message: s.exportDoneMessage(url.lastPathComponent))
        } catch {
            showAlert(title: s.exportFailedTitle, message: error.localizedDescription, style: .warning)
        }
    }

    private func importSettings() {
        let s = settings.strings
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            let preview = try settings.decodeBackup(Data(contentsOf: url))
            let message = s.importConfirmMessage(
                preview.blocks.count, preview.schemaVersion == 0 ? s.legacyDataVersion : "\(preview.schemaVersion)")
            guard confirm(title: s.importConfirmTitle,
                          message: backupMessage(message, dropped: preview.droppedBlocks, version: preview.schemaVersion),
                          confirmTitle: s.importSettings) else { return }

            let result = settings.applyBackup(preview)
            let done = settings.strings
            showAlert(title: done.importDoneTitle,
                      message: backupMessage(done.importDoneMessage(result.importedBlocks),
                                             dropped: result.droppedBlocks, version: result.schemaVersion))
        } catch {
            showAlert(title: s.importFailedTitle, message: s.importInvalidFile, style: .warning)
        }
    }

    private func backupMessage(_ message: String, dropped: Int, version: Int) -> String {
        let s = settings.strings
        var lines = [message]
        if dropped > 0 { lines.append(s.importDropped(dropped)) }
        if version > AppSettings.dataVersion { lines.append(s.importFutureVersion(version, AppSettings.dataVersion)) }
        return lines.joined(separator: "\n")
    }

    private func resetSettings() {
        let s = settings.strings
        guard confirm(title: s.resetConfirmTitle, message: s.resetConfirmMessage,
                      confirmTitle: s.resetConfirmButton) else { return }
        settings.resetToDefaults()
        let done = settings.strings
        showAlert(title: done.resetDoneTitle, message: done.resetDoneMessage)
    }

    private func showAlert(title: String, message: String, style: NSAlert.Style = .informational) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = style
        alert.addButton(withTitle: settings.strings.ok)
        alert.runModal()
    }

    private func confirm(title: String, message: String, confirmTitle: String) -> Bool {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .warning
        // 把取消作为默认项，避免直接按回车替换或清空数据。
        alert.addButton(withTitle: settings.strings.cancel)
        let confirm = alert.addButton(withTitle: confirmTitle)
        confirm.hasDestructiveAction = true
        return alert.runModal() == .alertSecondButtonReturn
    }

    private static func backupFileName() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return "SwiftQuote-Settings-\(formatter.string(from: Date())).json"
    }
}
