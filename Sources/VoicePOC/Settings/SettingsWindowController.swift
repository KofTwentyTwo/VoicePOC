import AppKit
import SwiftUI

@MainActor
public final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    private static let frameDefaultsKey = "VPOC.SettingsWindowFrame"

    public init(infoProvider: (@MainActor () -> SettingsView.SettingsInfo)? = nil) {
        let view = SettingsView(infoProvider: infoProvider)
        let hosting = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: hosting)
        window.title = "VoicePOC Settings"
        window.styleMask = [.titled, .closable, .resizable]
        window.appearance = NSAppearance(named: .darkAqua)
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
        window.delegate = self
        restoreFrame()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) unsupported") }

    private func restoreFrame() {
        guard let window,
              let saved = UserDefaults.standard.string(forKey: SettingsWindowController.frameDefaultsKey) else { return }
        let rect = NSRectFromString(saved)
        if rect.size.width > 0 && rect.size.height > 0 {
            window.setFrame(rect, display: false)
        }
    }

    public func windowWillClose(_ notification: Notification) {
        guard let window else { return }
        UserDefaults.standard.set(NSStringFromRect(window.frame), forKey: SettingsWindowController.frameDefaultsKey)
    }
}
