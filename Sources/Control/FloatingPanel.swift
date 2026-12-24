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
        // Dragging is handled in sendEvent so it also works when the drag
        // starts on a button; the SwiftUI host never reports itself movable.
        isMovableByWindowBackground = false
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

    // MARK: - Dragging

    /// Distance the pointer must travel before a press turns into a drag,
    /// so ordinary clicks on the buttons still switch desktops.
    private static let dragThreshold: CGFloat = 4

    private var dragStart: (mouse: NSPoint, origin: NSPoint)?
    private var isDragging = false

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            dragStart = (NSEvent.mouseLocation, frame.origin)
            isDragging = false
            super.sendEvent(event)

        case .leftMouseDragged:
            guard let start = dragStart else {
                super.sendEvent(event)
                return
            }
            let mouse = NSEvent.mouseLocation
            let dx = mouse.x - start.mouse.x
            let dy = mouse.y - start.mouse.y
            if !isDragging {
                guard hypot(dx, dy) >= Self.dragThreshold else {
                    super.sendEvent(event)
                    return
                }
                isDragging = true
                cancelPendingClick(for: event)
            }
            setFrameOrigin(NSPoint(x: start.origin.x + dx, y: start.origin.y + dy))

        case .leftMouseUp:
            let wasDragging = isDragging
            dragStart = nil
            isDragging = false
            if wasDragging {
                keepOnScreen()
                savePosition()
            } else {
                super.sendEvent(event)
            }

        default:
            super.sendEvent(event)
        }
    }

    /// Releases the pressed button far outside the window so SwiftUI treats
    /// the press as cancelled and does not fire its action after the drag.
    private func cancelPendingClick(for event: NSEvent) {
        guard let release = NSEvent.mouseEvent(
            with: .leftMouseUp,
            location: NSPoint(x: -10_000, y: -10_000),
            modifierFlags: event.modifierFlags,
            timestamp: event.timestamp,
            windowNumber: windowNumber,
            context: nil,
            eventNumber: event.eventNumber,
            clickCount: 1,
            pressure: 0
        ) else { return }
        super.sendEvent(release)
    }

    /// Pulls the bar back inside the visible area of the screen it was dropped on.
    private func keepOnScreen() {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) })
            ?? screen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        var origin = frame.origin
        origin.x = min(max(origin.x, visible.minX), visible.maxX - frame.width)
        origin.y = min(max(origin.y, visible.minY), visible.maxY - frame.height)
        if origin != frame.origin { setFrameOrigin(origin) }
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
