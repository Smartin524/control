import AppKit
import SwiftUI

/// A borderless, non-activating panel that stays above every other window,
/// follows the user across Spaces and full-screen apps, and never steals focus
/// from the remote-desktop client underneath it.
final class FloatingPanel: NSPanel {
    nonisolated(unsafe) static weak var shared: FloatingPanel?

    private static let frameKey = "ControlPanelFrame"

    init<Content: View>(rootView: Content) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 160, height: 56),
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isFloatingPanel = true
        becomesKeyOnlyIfNeeded = true
        hidesOnDeactivate = false
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        animationBehavior = .utilityWindow

        let host = FirstMouseHostingView(rootView: rootView)
        host.sizingOptions = [.intrinsicContentSize]
        contentView = host

        setContentSize(host.fittingSize)
        restorePositionOrPlaceAtTopRight()
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// Called from SwiftUI whenever the bar's content size changes
    /// (e.g. when desktop-number buttons are toggled).
    func fit(to size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        var newFrame = frame
        let newWidth = ceil(size.width)
        let newHeight = ceil(size.height)
        // Keep the top-right corner anchored so the bar grows to the left.
        newFrame.origin.x += newFrame.width - newWidth
        newFrame.origin.y += newFrame.height - newHeight
        newFrame.size = NSSize(width: newWidth, height: newHeight)
        guard newFrame != frame else { return }
        setFrame(newFrame, display: true, animate: true)
        savePosition()
    }

    func resetPosition() {
        UserDefaults.standard.removeObject(forKey: Self.frameKey)
        placeAtTopRight()
    }

    override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)
        savePosition()
    }

    // MARK: - Position persistence

    private func savePosition() {
        UserDefaults.standard.set(NSStringFromRect(frame), forKey: Self.frameKey)
    }

    private func restorePositionOrPlaceAtTopRight() {
        if let saved = UserDefaults.standard.string(forKey: Self.frameKey) {
            let rect = NSRectFromString(saved)
            let onScreen = NSScreen.screens.contains { $0.visibleFrame.intersects(rect) }
            if onScreen {
                setFrameOrigin(rect.origin)
                return
            }
        }
        placeAtTopRight()
    }

    private func placeAtTopRight() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let visible = screen.visibleFrame
        let inset: CGFloat = 16
        let origin = NSPoint(
            x: visible.maxX - frame.width - inset,
            y: visible.maxY - frame.height - inset
        )
        setFrameOrigin(origin)
        savePosition()
    }
}

/// Lets buttons react to the very first click even when the panel is not key.
private final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
