import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: FloatingPanel?
    private var visibilityController: PanelVisibilityController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Preserve whether numbered buttons were enabled in earlier builds.
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "showDesktopButtons") == nil {
            defaults.set(defaults.integer(forKey: "desktopButtonCount") > 0, forKey: "showDesktopButtons")
        }
        let panel = FloatingPanel(rootView: ControlBar { [weak self] in
            self?.visibilityController?.hide()
        })
        self.panel = panel
        visibilityController = PanelVisibilityController(panel: panel)
        FloatingPanel.shared = panel
        panel.orderFrontRegardless()

        // Ask for Accessibility up front so the first click already works.
        SpaceSwitcher.isTrusted(prompt: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
