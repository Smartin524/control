import AppKit
import Darwin

/// Read-only WindowServer adapter. Symbols are resolved dynamically because
/// SkyLight is private and may change; failure hides numbers rather than using
/// a stale preferences snapshot. No Dock injection or system settings changes.
enum DesktopInventory {
    struct Space: Identifiable, Equatable {
        let id: UInt64
        let number: Int
        let isFullscreen: Bool
    }
    struct Snapshot {
        let spaces: [Space]
        let currentID: UInt64
    }
    private typealias Connection = @convention(c) () -> Int32
    private typealias CopySpaces = @convention(c) (Int32) -> Unmanaged<CFArray>?
    private static let library = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY)

    static func read(screen: NSScreen?) -> Snapshot? {
        guard let library,
              let connectionSymbol = dlsym(library, "SLSMainConnectionID"),
              let copySymbol = dlsym(library, "SLSCopyManagedDisplaySpaces") else { return nil }
        let connection = unsafeBitCast(connectionSymbol, to: Connection.self)
        let copy = unsafeBitCast(copySymbol, to: CopySpaces.self)
        guard let monitors = copy(connection())?.takeRetainedValue() as? [[String: Any]] else { return nil }
        var displayUUID: String?
        if let display = screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
           let uuid = CGDisplayCreateUUIDFromDisplayID(display.uint32Value)?.takeRetainedValue() {
            displayUUID = CFUUIDCreateString(nil, uuid) as String
        }
        let monitor = monitors.first { ($0["Display Identifier"] as? String) == displayUUID }
            ?? (monitors.count == 1 ? monitors.first : nil)
        guard let monitor else { return nil }
        return parse(monitor)
    }

    static func parse(_ monitor: [String: Any]) -> Snapshot? {
        guard let raw = monitor["Spaces"] as? [[String: Any]],
              let current = monitor["Current Space"] as? [String: Any],
              let currentID = current["ManagedSpaceID"] as? NSNumber else { return nil }
        var spaces: [Space] = []
        var seen = Set<UInt64>()
        for item in raw {
            guard let id = item["ManagedSpaceID"] as? NSNumber, let type = item["type"] as? Int else { return nil }
            guard seen.insert(id.uint64Value).inserted else { continue }
            spaces.append(Space(id: id.uint64Value, number: spaces.count + 1, isFullscreen: type != 0))
        }
        guard spaces.contains(where: { $0.id == currentID.uint64Value }) else { return nil }
        return Snapshot(spaces: spaces, currentID: currentID.uint64Value)
    }
}
