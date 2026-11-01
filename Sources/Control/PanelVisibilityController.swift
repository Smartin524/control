import AppKit

/// The full bar and recovery button are separate windows so a hidden bar has
/// no invisible hit area covering desktop icons.
@MainActor
final class PanelVisibilityController: NSObject {
    private let panel: FloatingPanel
    private let lockPanel: NSPanel
    private var hidden = false

    init(panel: FloatingPanel) {
        self.panel = panel
        lockPanel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 40, height: 40),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        super.init()
        lockPanel.level = .floating
        lockPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        lockPanel.hidesOnDeactivate = false
        lockPanel.isReleasedWhenClosed = false
        lockPanel.isOpaque = false
        lockPanel.backgroundColor = .clear
        lockPanel.hasShadow = true
        let background = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: 40, height: 40))
        background.material = .hudWindow
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 20
        background.layer?.masksToBounds = true
        let button = NSButton(frame: background.bounds)
        button.image = NSImage(systemSymbolName: "lock.fill", accessibilityDescription: "恢复桌面控制")
        button.isBordered = false
        button.target = self
        button.action = #selector(restore)
        button.toolTip = "恢复桌面控制"
        button.setAccessibilityLabel("恢复桌面控制")
        background.addSubview(button)
        lockPanel.contentView = background
        NotificationCenter.default.addObserver(self, selector: #selector(repositionLock),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    func hide() {
        hidden = true
        repositionLock()
        lockPanel.orderFrontRegardless()
        panel.orderOut(nil)
    }

    @objc func restore() {
        hidden = false
        lockPanel.orderOut(nil)
        panel.setHovered(false)
        panel.orderFrontRegardless()
    }

    @objc private func repositionLock() {
        guard hidden, let screen = panel.screen ?? NSScreen.main ?? NSScreen.screens.first else { return }
        let visible = screen.visibleFrame
        lockPanel.setFrameOrigin(NSPoint(x: visible.minX + 8, y: visible.midY - 20))
    }
}
