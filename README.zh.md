# plasma-panel-monitor（面板监控）

[English](README.md) | 简体中文

一款运行在 KDE Plasma 面板（Kubuntu / Plasma 6）上的轻量面板监控小部件，直接在任务栏显示实时下载/上传速率，支持字号调节、一行/两行布局与自适应边距。

![截图](images/screenshot.png)

## 功能

- 在 Plasma 面板小部件中实时显示下载/上传速率。
- 支持一行（`下载↓ … 上传↑ …`）或两行布局。
- 字号可调，配置对话框内即时预览。
- 可选在速率右侧显示 CPU 与内存占用（CPU 绿色、内存紫色）；两个独立开关，默认均关闭。
- “自动边距”模式：宽度随文字自适应，图标增减时自动贴合；也可手动设置左/右/上/下边距。
- 网卡选择（全部物理网卡或指定网卡）、单位与小数位设置。
- 鼠标悬停提示显示当前累计总下载/总上传流量。
- 数据来自 `ksystemstats`，无需常驻后台进程。

## 安装

### 预编译安装包（推荐）

从 [最新发行版](https://github.com/yagh779/plasma-panel-monitor/releases) 下载 `.deb` 后执行：

```bash
sudo apt install ./plasma-applet-plasmapanelmonitor_0.2.0_all.deb
```

然后在面板上右键 → **添加部件…** → 搜索“面板监控”并拖到面板。

### 从源码安装

```bash
kpackagetool6 --type Plasma/Applet --install plasmoid
```

已安装时升级请用 `--upgrade` 代替 `--install`。

## 构建安装包

```bash
packaging/build-deb.sh          # -> dist/plasma-applet-plasmapanelmonitor_0.2.0_all.deb
```

生成的 `.deb` 仅包含小部件运行文件。

推送匹配 `v*` 的标签会触发 GitHub Actions 工作流，自动构建 `.deb` 并附加到对应发行版。

## 目录结构

```
plasmoid/            Plasma 小部件包（metadata.json + contents/）
packaging/           .deb 构建脚本
images/              截图
.github/workflows/   发布时构建并上传 .deb 的 CI
```

## 从 net-speed-tray 迁移

v0.2.0 起项目更名为 **plasma-panel-monitor**（KPlugin Id `org.kde.netspeedtray` → `org.kde.plasmapanelmonitor`）。
面板中指向旧 Id 的条目**不会**自动迁移：

```bash
kpackagetool6 --type Plasma/Applet --remove org.kde.netspeedtray
sudo apt install ./plasma-applet-plasmapanelmonitor_0.2.0_all.deb
```

然后重新把“面板监控”小部件添加到面板。

## 许可证

GPL-2.0-or-later，详见 [LICENSE](LICENSE)。
