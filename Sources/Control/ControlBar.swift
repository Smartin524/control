import AppKit
import SwiftUI

/// The floating glass bar. On macOS 26+ every button is a native Liquid Glass
/// element inside a `GlassEffectContainer`; on macOS 15 it falls back to the
/// system material so the tool still works there.
struct ControlBar: View {
    @AppStorage("desktopButtonCount") private var desktopButtonCount = 0
    @AppStorage("showMissionControl") private var showMissionControl = false
    @AppStorage("grabFocusBeforeSending") private var grabFocus = false

    var body: some View {
        bar
            .padding(10)
            .contextMenu { menu }
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { size in
                FloatingPanel.shared?.fit(to: size)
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

            if desktopButtonCount > 0 {
                ForEach(1...desktopButtonCount, id: \.self) { index in
                    GlassButton(text: index == 10 ? "0" : "\(index)", help: "切换到桌面 \(index)  ⌃\(index % 10)") {
                        SpaceSwitcher.perform(.desktop(index))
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
        Menu("桌面编号按钮") {
            Picker("桌面编号按钮", selection: $desktopButtonCount) {
                Text("关闭").tag(0)
                ForEach(2...10, id: \.self) { count in
                    Text("\(count) 个").tag(count)
                }
            }
            .pickerStyle(.inline)
            Divider()
            Button("打开键盘快捷键设置…") {
                SpaceSwitcher.openKeyboardShortcutSettings()
            }
        }
        Toggle("显示调度中心按钮", isOn: $showMissionControl)
        Toggle("切换前先抢占焦点", isOn: $grabFocus)
        Divider()
        Button("辅助功能权限…") {
            SpaceSwitcher.openAccessibilitySettings()
        }
        Button("重置位置") {
            FloatingPanel.shared?.resetPosition()
        }
        Divider()
        Button("退出 Control") {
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
