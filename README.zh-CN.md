# Backdrop Video

[English](README.md) | [简体中文](README.zh-CN.md)

**每块屏幕各自的壁纸 —— 现已支持视频壁纸。**

为 Omarchy Quattro shell 提供分屏壁纸：给每台连接的显示器分配不同的
**图片或视频**，未分配的屏幕回落到 Omarchy 全局背景。基于
[lgse/backdrop](https://github.com/lgse/backdrop)（MIT）分叉，已适配并修复
Omarchy 4.6 / Quickshell 0.3.2。

![预览](preview.png)

## 功能特性

- **分屏独立设置** —— 每台显示器各自的壁纸：图片、纯色、渐变或视频。
- **视频壁纸** —— 支持 `.mp4` `.mkv` `.mov` `.webm` `.m4v` `.avi`，
  基于 QtMultimedia（`MediaPlayer` + `VideoOutput`）渲染：循环播放、
  静音、裁剪填满。
- **装完即用** —— 插件加载时自动禁用官方 `omarchy.background` 服务
  （通过 shell 实时 IPC，无需重启），绝不会与你的分屏设置双重渲染。
  即使 Omarchy 更新把官方服务重新启用，下次 shell 启动时插件也会再次
  自动禁用它。
- **按接口名记忆** —— 设置在重启、显示器重新插拔后依然保留，存储于
  `~/.config/omarchy/backdrop/assignments.json`。
- **主题友好** —— 官方背景作为未分配屏幕的回落，`omarchy theme bg set`
  和主题切换照常工作。

## 环境要求

Omarchy 默认自带以下依赖，列出以供核对：

| 依赖 | 用途 |
|---|---|
| `qt6-multimedia` + `qt6-multimedia-ffmpeg` | 视频壁纸播放 |
| `gtk4` + `python-gobject` | 进程外文件选择器（`/usr/bin/python3`） |
| Omarchy 4.6+（Quattro shell，Quickshell 0.3.x） | 运行时 |

## 安装

```bash
omarchy plugin add https://github.com/xiyeming/omarchy-backdrop-video --enable
omarchy restart shell
```

就这两步 —— 插件会自动接管背景：官方 `omarchy.background` shell 插件
和 `owed.service` 壁纸引擎守护进程都会被自动禁用。

## 使用

点击 Omarchy 状态栏的 **Backdrop** 图标，每台显示器一张卡片，五个操作：

| 操作 | 说明 |
|---|---|
| **Themes** | 从已安装的任意 Omarchy 主题里挑选背景 |
| **File** | 从磁盘选择任意**图片或视频** |
| **Solid** | 纯色（预设、十六进制输入、`hyprpicker` 屏幕取色） |
| **Gradient** | 380+ uiGradients 渐变预设，支持自定义角度 |
| **Reset** | 将该屏恢复为 Omarchy 全局背景 |

### IPC 命令

```bash
# 给某块屏分配壁纸（图片或视频）
omarchy-shell -q background setForScreen DP-1 ~/Pictures/wall.mp4

# 某块屏的纯色 / 渐变
omarchy-shell -q background setColorForScreen DP-4 '#111318'

# 清除某块屏的设置（回落到全局背景）
omarchy-shell -q background clearForScreen DP-1

# 查看当前所有分配（JSON）
omarchy-shell -q background assignments

# 修改全局回落背景（未分配的屏幕跟随它）
omarchy theme bg set ~/Pictures/whatever.png
```

## 工作原理

- 以 `WlrLayershell` 背景层表面绘制，每块屏一个 —— 不依赖 swaybg，
  没有额外守护进程。
- 加载时自动禁用官方 `omarchy.background`（见"功能特性"）。如需手动恢复：
  `omarchy plugin enable omarchy.background`。
- 分配按连接器名（`DP-1`、`HDMI-A-1`）记录，存于
  `~/.config/omarchy/backdrop/assignments.json`。
- 锁屏继续使用 Omarchy 的全局当前背景。
- 加载时一个小守卫会自动禁用两个官方背景提供方 —— `omarchy.background`
  shell 插件和 `owed.service` 守护进程
  （`systemctl --user disable --now owed.service`），它们就不会压在
  你的分屏壁纸上。

## 卸载

```bash
omarchy plugin remove xiyeming.backdrop-video
omarchy plugin enable omarchy.background
systemctl --user enable --now owed.service
omarchy restart shell
```

## 常见问题

- **视频黑屏** —— 编解码需要 ffmpeg 后端；Omarchy 开箱支持
  mp4/mkv/webm 中的 H.264/H.265/VP9。
- **更新后两块屏又变成同一张图** —— 更新把官方背景提供方重新启用了；
  重启 shell（`omarchy restart shell`），插件的守卫会再次自动禁用它们。
- **文件选择器不弹出** —— 确认已安装 `python-gobject`、`gtk4`，且
  `/usr/bin/python3` 能导入 `gi`。

## 相对上游（lgse/backdrop）的改动

- 新增视频壁纸渲染，文件选择器支持视频格式。
- 移除 `ScreenMoveRemap`（Quickshell 0.3.2 无此类型）。
- 文件选择器显式使用 `/usr/bin/python3`，避免版本管理器（mise/asdf）
  排在 PATH 前面的无 GTK Python 破坏对话框。
- 为 Omarchy 4.6 的 `BackgroundSwitch` API 增加 `setBackground(path, withIntro)`
  兼容层，主题切换照常工作。
- 新增官方 `omarchy.background` 服务的自动禁用守卫。

## 许可证

MIT。基于 [lgse/backdrop](https://github.com/lgse/backdrop)
（© Pierre Berube，MIT）开发，后者又基于 Omarchy 的 `omarchy.background`
插件（© David Heinemeier Hansson，MIT）。详见 [LICENSE](LICENSE)。
