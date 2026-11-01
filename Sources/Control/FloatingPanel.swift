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

        alphaValue = 0.35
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
        restorePositionOrPlaceAtBottomLeft()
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
        // Keep the bottom-left corner anchored as optional buttons are added.
        newFrame.size = NSSize(width: newWidth, height: newHeight)
        guard newFrame != frame else { return }
        setFrame(newFrame, display: true, animate: true)
        savePosition()
    }

    func setHovered(_ hovered: Bool) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.18
            animator().alphaValue = hovered ? 1 : 0.35
        }
    }

    func resetPosition() {
        UserDefaults.standard.removeObject(forKey: Self.frameKey)
        placeAtBottomLeft()
    }

    override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)
        savePosition()
    }

    // MARK: - Position persistence

    private func savePosition() {
        UserDefaults.standard.set(NSStringFromRect(frame), forKey: Self.frameKey)
    }

    private func restorePositionOrPlaceAtBottomLeft() {
        if let saved = UserDefaults.standard.string(forKey: Self.frameKey) {
            let rect = NSRectFromString(saved)
            let onScreen = NSScreen.screens.contains { $0.visibleFrame.intersects(rect) }
            if onScreen {
                setFrameOrigin(rect.origin)
                return
            }
        }
        placeAtBottomLeft()
    }

    private func placeAtBottomLeft() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let visible = screen.visibleFrame
        let inset: CGFloat = 16
        let origin = NSPoint(
            x: visible.minX + inset,
            y: visible.minY + inset
        )
        setFrameOrigin(origin)
        savePosition()
    }
}

/// Lets buttons react to the very first click even when the panel is not key.
private final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
