import AppKit
import SwiftUI

/// The floating glass bar. On macOS 26+ every button is a native Liquid Glass
/// element inside a `GlassEffectContainer`; on macOS 15 it falls back to the
/// system material so the tool still works there.
struct ControlBar: View {
    var onHide: () -> Void

    @AppStorage("showDesktopButtons") private var showDesktopButtons = false
    @State private var spaces: [DesktopInventory.Space] = []
    @AppStorage("showMissionControl") private var showMissionControl = false
    @AppStorage("grabFocusBeforeSending") private var grabFocus = false

    var body: some View {
        bar
            .padding(10)
            .contentShape(Rectangle())
            .onHover { FloatingPanel.shared?.setHovered($0) }
            .contextMenu { menu }
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { size in
                FloatingPanel.shared?.fit(to: size)
            }
            .task(id: showDesktopButtons) {
                guard showDesktopButtons else { return }
                while !Task.isCancelled {
                    spaces = DesktopInventory.read(screen: FloatingPanel.shared?.screen)?.spaces ?? []
                    do { try await Task.sleep(for: .seconds(1)) }
                    catch { return }
                }
            }
            .onAppear {
                SpaceSwitcher.grabFocusBeforeSending = grabFocus
            }
            .onChange(of: grabFocus) { _, newValue in
                SpaceSwitcher.grabFocusBeforeSending = newValue
            }
    }

    // MARK: - Bar

    @ViewBuilder
    private var bar: some View {
        if #available(macOS 26, *) {
            GlassEffectContainer(spacing: 6) {
                buttons
            }
        } else {
            buttons
        }
    }

    private var buttons: some View {
        HStack(spacing: 6) {
            GlassButton(symbol: "chevron.left", help: "上一个桌面  ⌃←") {
                SpaceSwitcher.perform(.previous)
            }

            if showDesktopButtons {
                ForEach(spaces) { space in
                    GlassButton(text: "\(space.number)", help: "切换到空间 \(space.number)" + (space.isFullscreen ? "（全屏应用）" : "（桌面）")) {
                        SpaceSwitcher.jump(to: space.id)
                    }
                }
            }

            if showMissionControl {
                GlassButton(symbol: "square.grid.3x3", help: "调度中心  ⌃↑") {
                    SpaceSwitcher.perform(.missionControl)
                }
            }

            GlassButton(symbol: "chevron.right", help: "下一个桌面  ⌃→") {
                SpaceSwitcher.perform(.next)
            }
        }
    }

    // MARK: - Context menu

    @ViewBuilder
    private var menu: some View {
        Toggle("自动显示空间编号", isOn: $showDesktopButtons)
        if showDesktopButtons && spaces.isEmpty {
            Text("暂时无法读取空间列表")
        }
        Toggle("显示调度中心按钮", isOn: $showMissionControl)
        Toggle("切换前先抢占焦点", isOn: $grabFocus)
        Divider()
        Button("辅助功能权限…") {
            SpaceSwitcher.openAccessibilitySettings()
        }
        Button("恢复默认位置") {
            FloatingPanel.shared?.resetPosition()
        }
        Divider()
        Button("隐藏桌面控制") { onHide() }
        Button("退出桌面控制") {
            NSApp.terminate(nil)
        }
    }
}

// MARK: - Glass button

private struct GlassButton: View {
    private enum Content {
        case symbol(String)
        case text(String)
    }

    private let content: Content
    private let help: String
    private let action: () -> Void

    init(symbol: String, help: String, action: @escaping () -> Void) {
        self.content = .symbol(symbol)
        self.help = help
        self.action = action
    }

    init(text: String, help: String, action: @escaping () -> Void) {
        self.content = .text(text)
        self.help = help
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            label
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .frame(width: 22, height: 22)
        }
        .help(help)
        .modifier(GlassButtonStyling())
    }

    @ViewBuilder
    private var label: some View {
        switch content {
        case .symbol(let name):
            Image(systemName: name)
        case .text(let text):
            Text(text)
        }
    }
}

private struct GlassButtonStyling: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
        } else {
            content
                .buttonStyle(.plain)
                .padding(8)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.18), lineWidth: 0.5))
        }
    }
}
