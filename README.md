# Control

一个极简的 macOS 悬浮小工具：两颗按钮，点一下切换桌面（Space）。

远程桌面全屏时，触摸板的三指/四指滑动会被远程机器"抢走"，或者和本机手势打架。
Control 常驻在所有窗口最前面（包括全屏 App 之上），用鼠标点一下就能切桌面，
不会抢走远程桌面的键盘焦点。

界面全部使用 macOS 26 原生 **Liquid Glass** 组件（`GlassEffectContainer` + `.buttonStyle(.glass)`），
在 macOS 15 上自动回退为系统半透明材质。

## 功能

- `‹` / `›`：上一个 / 下一个桌面（等价于 ⌃← / ⌃→）
- 可选：桌面编号按钮 `1 2 3 …`，一键直达（等价于 ⌃1 … ⌃9 / ⌃0）
- 可选：调度中心按钮（等价于 ⌃↑）
- 无 Dock 图标、无菜单栏图标、无主窗口，只有一条可拖动的玻璃条
- 跟随所有 Space，全屏 App 之上也可见
- 非激活面板：点击按钮不会把焦点从远程桌面上抢走
- 位置会记住，右键菜单里可以重置

右键玻璃条可以打开设置菜单：桌面编号按钮数量、调度中心按钮、抢占焦点开关、权限入口、退出。

## 安装

### 方式一：下载

到 [Releases](../../releases) 下载 `Control.zip`，解压后把 `Control.app` 拖到「应用程序」。

因为没有付费开发者签名，第一次打开需要：右键 `Control.app` → 打开 → 再点一次「打开」。
或者在终端执行：

```bash
xattr -dr com.apple.quarantine /Applications/Control.app
```

### 方式二：自己编译

需要 Xcode 26（macOS 26 SDK，Liquid Glass 的 API 在这个 SDK 里）。

```bash
git clone https://github.com/Smartin524/Control.git
```

```bash
cd Control && ./build.sh --open
```

产物在 `build/Control.app`。也可以直接用 Xcode 打开 `Package.swift` 调试运行。

## 首次使用

1. **辅助功能权限**：Control 通过模拟 Mission Control 的快捷键来切桌面，
   需要在「系统设置 → 隐私与安全性 → 辅助功能」里勾选 Control。首次启动会自动弹出提示。
2. **桌面编号按钮（可选）**：⌃1 … ⌃9 这组快捷键 macOS 默认是关闭的。
   到「系统设置 → 键盘 → 键盘快捷键 → 调度中心」里勾选「切换到桌面 1/2/3…」，
   然后在 Control 右键菜单里打开对应数量的编号按钮。
3. **远程桌面吞掉了快捷键？** 某些远程桌面客户端（全屏时）会把 ⌃← / ⌃→ 转发给远程机器。
   在右键菜单里打开「切换前先抢占焦点」：Control 会在发送快捷键前短暂把自己置前，
   发送完立刻把焦点还给原来的 App。

## 工作原理

- 窗口是一个 `NSPanel`：`.nonactivatingPanel` + `.floating` 层级 + `canJoinAllSpaces` + `fullScreenAuxiliary`，
  所以它永远在最前，跨 Space 存在，又不会激活自己的进程。
- 切换桌面是用 `CGEvent` 向系统发送 ⌃← / ⌃→ 等按键序列（按下 Control → 按下方向键 → 松开），
  走的是 Mission Control 自己的快捷键通道，不依赖任何私有 API。
- 源码只有五个文件，没有第三方依赖：

| 文件 | 作用 |
| --- | --- |
| `Sources/Control/main.swift` | 入口，设置为无 Dock 图标的后台 App |
| `Sources/Control/AppDelegate.swift` | 启动时创建面板、申请权限 |
| `Sources/Control/FloatingPanel.swift` | 常驻最前的非激活玻璃面板、位置记忆 |
| `Sources/Control/SpaceSwitcher.swift` | 发送 Mission Control 快捷键 |
| `Sources/Control/ControlBar.swift` | Liquid Glass 界面与右键菜单 |

## 系统要求

- macOS 26 Tahoe：完整 Liquid Glass 效果
- macOS 15 Sequoia：功能一致，玻璃回退为半透明材质

## License

MIT
