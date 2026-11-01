import AppKit
import ApplicationServices
import Carbon.HIToolbox
import OSLog

/// Drives Mission Control through its own keyboard shortcuts, posted as
/// synthetic HID events. This is the only public, sandbox-friendly way to
/// change the current Space.
///
/// Requires the Accessibility permission
/// (System Settings > Privacy & Security > Accessibility).
enum SpaceSwitcher {
    private static let logger = Logger(subsystem: "com.smartin.control", category: "SpaceSwitcher")
    enum Action: Equatable {
        /// Control + Left Arrow
        case previous
        /// Control + Right Arrow
        case next
        /// Control + Up Arrow
        case missionControl
        /// Control + 1 ... Control + 0. These shortcuts are OFF by default and must be
        /// enabled in System Settings > Keyboard > Keyboard Shortcuts > Mission Control.
        case desktop(Int)
    }

    /// When true, Control briefly activates itself before sending the shortcut and then
    /// hands focus straight back. Useful when a remote-desktop client swallows the
    /// Control + Arrow chord and forwards it to the remote machine instead.
    nonisolated(unsafe) static var grabFocusBeforeSending = false

    @discardableResult
    static func isTrusted(prompt: Bool) -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: prompt] as CFDictionary)
    }

    static func perform(_ action: Action) {
        let trusted = isTrusted(prompt: false)
        logger.notice("Switch requested: \(String(describing: action), privacy: .public); accessibility: \(trusted)")
        guard trusted else {
            showPermissionHelp()
            return
        }
        guard let keyCode = keyCode(for: action) else { return }

        if grabFocusBeforeSending {
            let previous = NSWorkspace.shared.frontmostApplication
            NSApp.activate(ignoringOtherApps: true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                post(control: keyCode)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    previous?.activate()
                }
            }
        } else {
            post(control: keyCode)
        }
    }

    @MainActor private static var jumpTask: Task<Void, Never>?

    /// Re-read after each transition, so full-screen spaces and reordering are
    /// handled by stable IDs rather than Control+digit desktop shortcuts.
    @MainActor static func jump(to targetID: UInt64) {
        jumpTask?.cancel()
        guard isTrusted(prompt: false) else { showPermissionHelp(); return }
        let screen = FloatingPanel.shared?.screen ?? NSScreen.main
        jumpTask = Task { @MainActor in
            for _ in 0..<64 {
                guard !Task.isCancelled,
                      let snapshot = DesktopInventory.read(screen: screen),
                      let current = snapshot.spaces.firstIndex(where: { $0.id == snapshot.currentID }),
                      let target = snapshot.spaces.firstIndex(where: { $0.id == targetID }) else { return }
                if current == target { return }
                perform(current < target ? .next : .previous)
                var changed = false
                for _ in 0..<20 {
                    do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
                    if let next = DesktopInventory.read(screen: screen), next.currentID != snapshot.currentID {
                        changed = true
                        break
                    }
                }
                guard changed else { return }
                do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
            }
        }
    }

    static func openAccessibilitySettings() {
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    }

    static func openKeyboardShortcutSettings() {
        open("x-apple.systempreferences:com.apple.Keyboard-Settings.extension?Shortcuts")
    }

    // MARK: - Private

    private static func showPermissionHelp() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "桌面控制尚未获得辅助功能权限"
        alert.informativeText = "请在系统设置中允许“桌面控制”控制电脑。如果开关已经打开，请关闭后重新打开。重新编译或更换应用后，原有授权可能失效。"
        alert.addButton(withTitle: "打开系统设置")
        alert.addButton(withTitle: "取消")
        if alert.runModal() == .alertFirstButtonReturn {
            openAccessibilitySettings()
        }
    }

    private static func open(_ string: String) {
        if let url = URL(string: string) {
            NSWorkspace.shared.open(url)
        }
    }

    private static func keyCode(for action: Action) -> CGKeyCode? {
        switch action {
        case .previous:
            return CGKeyCode(kVK_LeftArrow)
        case .next:
            return CGKeyCode(kVK_RightArrow)
        case .missionControl:
            return CGKeyCode(kVK_UpArrow)
        case .desktop(let n):
            let digits: [Int: Int] = [
                1: kVK_ANSI_1, 2: kVK_ANSI_2, 3: kVK_ANSI_3, 4: kVK_ANSI_4, 5: kVK_ANSI_5,
                6: kVK_ANSI_6, 7: kVK_ANSI_7, 8: kVK_ANSI_8, 9: kVK_ANSI_9, 10: kVK_ANSI_0,
            ]
            guard let code = digits[n] else { return nil }
            return CGKeyCode(code)
        }
    }

    /// Posts Control + key as a full down/up sequence so Mission Control sees a real chord.
    private static func post(control keyCode: CGKeyCode) {
        let source = CGEventSource(stateID: .hidSystemState)
        let control = CGKeyCode(kVK_Control)

        func make(_ key: CGKeyCode, down: Bool, flags: CGEventFlags) -> CGEvent? {
            let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down)
            // Arrow events carry intrinsic numeric-pad/function flags. Replacing
            // all flags with Control drops those bits and can prevent matching
            // the system's registered Mission Control shortcuts. Preserve only
            // those key-specific bits, not unrelated held modifiers.
            let keyFlags = event?.flags.intersection([.maskNumericPad, .maskSecondaryFn]) ?? []
            event?.flags = flags.union(keyFlags)
            return event
        }

        let sequence: [CGEvent?] = [
            make(control, down: true, flags: .maskControl),
            make(keyCode, down: true, flags: .maskControl),
            make(keyCode, down: false, flags: .maskControl),
            make(control, down: false, flags: []),
        ]
        for event in sequence {
            event?.post(tap: .cghidEventTap)
        }
        logger.notice("Posted shortcut for key code \(keyCode)")
    }
}
