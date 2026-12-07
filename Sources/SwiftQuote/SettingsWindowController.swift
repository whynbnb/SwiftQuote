import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    private let navigation: SettingsNavigation

    init(navigation: SettingsNavigation = SettingsNavigation()) {
        let settings = AppSettings.shared
        self.navigation = navigation
        let contentSize = NSSize(width: 800, height: 640)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: contentSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered, defer: false)
        let host = NSHostingController(rootView: SettingsView(navigation: navigation).environmentObject(settings))
        // 尺寸由窗口管理，避免 Form 的理想尺寸随切页压缩整个窗口。
        host.sizingOptions = []
        window.contentViewController = host
        window.title = "SwiftQuote"
        window.contentMinSize = NSSize(width: 720, height: 500)
        window.setContentSize(contentSize)
        window.center()

        super.init(window: window)
        window.delegate = self
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) 未实现")
    }

    func selectBlock(_ id: UUID) {
        // 从相同块的菜单重新打开时，保留正在使用的详情页。
        let settings = AppSettings.shared
        if navigation.destination != .block || settings.selectedBlockID != id {
            navigation.finishEditing(in: window)
            settings.selectedBlockID = id
            navigation.blockPage = .content
            navigation.destination = .block
        }
    }

    func windowWillClose(_ notification: Notification) {
        AppSettings.shared.endTextEditing()
        AppSettings.shared.flushPendingSave()
        // 退出 delegate 回调后再释放；同一窗口若已经重新打开，就继续保留。
        DispatchQueue.main.async { [weak self] in
            guard let self, self.window?.isVisible != true else { return }
            StatusBarController.shared.settingsWindowDidClose(self)
        }
    }
}
