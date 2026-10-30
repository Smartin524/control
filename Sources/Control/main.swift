import AppKit

// Control: a tiny always-on-top desktop (Space) switcher for remote-desktop sessions.
// No Dock icon, no main menu, just a floating glass bar.
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
