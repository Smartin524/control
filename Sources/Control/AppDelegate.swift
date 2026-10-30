import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: FloatingPanel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let panel = FloatingPanel(rootView: ControlBar())
        self.panel = panel
        FloatingPanel.shared = panel
        panel.orderFrontRegardless()

        // Ask for Accessibility up front so the first click already works.
        SpaceSwitcher.isTrusted(prompt: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
