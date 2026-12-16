# 桌面控制 · Control

远程桌面一开全屏，三指一划，切走的常是另一台电脑的桌面。给本机留两个悬浮按钮，点左、点右，就能来回切换。

## 第一次用

从[发布页](https://github.com/Smartin524/control/releases)下载压缩包，解压后把应用拖到「应用程序」。支持 macOS 15 及以上。

在系统设置里授予「辅助功能」权限，确认 `⌃←` 和 `⌃→` 能切换空间。若远程窗口仍截走按键，右键点悬浮条，勾选「切换前先抢占焦点」。

用 Xcode 26 构建时，运行 `./build.sh --open`。

[MIT 许可证](LICENSE)

[详细说明（原版）](https://github.com/Smartin524/control/blob/9b43d670493958b33d37eee554d62747b3b4adaa/README.md)
