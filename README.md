# 桌面控制（Control）

一个极简的 macOS 悬浮小工具：两颗按钮，点一下切换桌面（Space）。

远程桌面全屏时，触摸板的三指/四指滑动会被远程机器"抢走"，或者和本机手势打架。
桌面控制常驻在所有窗口最前面（包括全屏 App 之上），用鼠标点一下就能切桌面，
不会抢走远程桌面的键盘焦点。

界面全部使用 macOS 26 原生 **Liquid Glass** 组件（`GlassEffectContainer` + `.buttonStyle(.glass)`），
在 macOS 15 上自动回退为系统半透明材质。

## 功能

- `‹` / `›`：上一个 / 下一个桌面（等价于 ⌃← / ⌃→）
- 可选：空间编号按钮 `1 2 3 …`，包含普通桌面和全屏应用，按实时顺序切换到目标
- 可选：调度中心按钮（等价于 ⌃↑）
- 无 Dock 图标、无菜单栏图标、无主窗口，只有一条可拖动的玻璃条
- 跟随所有 Space，全屏 App 之上也可见
- 非激活面板：点击按钮不会把焦点从远程桌面上抢走
- 默认位于左下角；未悬停时为 35% 不透明度，移入恢复 100%
- 按住玻璃条任意位置（包括按钮）拖动即可改变位置，位置会记住；轻点按钮仍然是切换桌面；右键可恢复默认位置
- 右键 → 隐藏桌面控制：隐藏直到手动恢复；隐藏后不挡点击，屏幕左侧中间显示锁按钮，点击恢复后锁按钮消失。重启应用会恢复显示。

右键玻璃条可以打开设置菜单：自动空间编号、调度中心按钮、抢占焦点开关、权限入口、恢复默认位置、隐藏和退出。

## 安装

### 方式一：下载

到 [Releases](../../releases) 下载 `桌面控制.zip`，解压后把 `桌面控制.app` 拖到「应用程序」。

因为没有付费开发者签名，第一次打开需要：右键 `桌面控制.app` → 打开 → 再点一次「打开」。
或者在终端执行：

```bash
xattr -dr com.apple.quarantine /Applications/桌面控制.app
```

### 方式二：自己编译

需要 Xcode 26（macOS 26 SDK，Liquid Glass 的 API 在这个 SDK 里）。

```bash
git clone https://github.com/Smartin524/Control.git
```

```bash
cd Control && ./build.sh --open
```

产物在 `build/桌面控制.app`。也可以直接用 Xcode 打开 `Package.swift` 调试运行。

## 首次使用

1. **辅助功能权限**：桌面控制通过模拟 Mission Control 的快捷键来切桌面，
   需要在「系统设置 → 隐私与安全性 → 辅助功能」里勾选“桌面控制”。首次启动会自动弹出提示。
2. **空间编号按钮（可选）**：在右键菜单里开启“自动显示空间编号”。包含普通桌面和全屏应用；无需开启数字快捷键，需保证系统的 ⌃← / ⌃→ 可以正常切换空间。
3. **远程桌面吞掉了快捷键？** 某些远程桌面客户端（全屏时）会把 ⌃← / ⌃→ 转发给远程机器。
   在右键菜单里打开「切换前先抢占焦点」：桌面控制会在发送快捷键前短暂把自己置前，
   发送完立刻把焦点还给原来的 App。

## 工作原理

- 窗口是一个 `NSPanel`：`.nonactivatingPanel` + `.floating` 层级 + `canJoinAllSpaces` + `fullScreenAuxiliary`，
  所以它永远在最前，跨 Space 存在，又不会激活自己的进程。
- 切换桌面是用 `CGEvent` 向系统发送 ⌃← / ⌃→ 等按键序列（按下 Control → 按下方向键 → 松开），
  走的是 Mission Control 自己的快捷键通道，空间列表读取使用私有只读接口。
- 没有第三方依赖，主要源码如下：

| 文件 | 作用 |
| --- | --- |
| `Sources/Control/main.swift` | 入口，设置为无 Dock 图标的后台 App |
| `Sources/Control/AppDelegate.swift` | 启动时创建面板、申请权限 |
| `Sources/Control/FloatingPanel.swift` | 常驻最前的非激活玻璃面板、位置记忆 |
| `Sources/Control/SpaceSwitcher.swift` | 发送 Mission Control 快捷键 |
| `Sources/Control/ControlBar.swift` | Liquid Glass 界面与右键菜单 |
| `Sources/Control/DesktopInventory.swift` | 实时读取普通桌面与全屏空间 |
| `Sources/Control/PanelVisibilityController.swift` | 隐藏悬浮条及左侧锁按钮恢复 |

## 系统要求

- macOS 26 Tahoe：完整 Liquid Glass 效果
- macOS 15 Sequoia：功能一致，玻璃回退为半透明材质


空间编号每秒从 WindowServer 实时读取，包含普通桌面和全屏应用。点击编号按实时顺序逐步切换至目标空间，不需要数字快捷键。读取使用动态加载的 SkyLight 私有只读接口；系统不兼容时隐藏编号，不回退到过期配置。

### 本机更新与授权

运行 `./build.sh --open` 更新：构建、签名和打包成功后，脚本退出旧进程，将新版安装到 `/Applications/桌面控制.app` 并注册到系统应用目录，只清除 `com.smartin.control` 的辅助功能授权，再启动新版申请权限。无需手动删除旧条目或重新拖入应用，但仍需在系统设置中开启新版权限。单独运行 `./build.sh` 仅构建，不修改授权；普通启动应用也不会重置授权。

## License

MIT
