# plasma-panel-monitor

English | [简体中文](README.zh.md)

A lightweight network speed monitor for the KDE Plasma panel (Kubuntu / Plasma 6). It shows real-time download/upload throughput directly in the taskbar, with a configurable font size, one-line or two-line layout, and adaptive margins.

![Screenshot](images/screenshot.png)

## Features

- Real-time download/upload rates rendered in a Plasma panel applet.
- One-line (`下载↓ … 上传↑ …`) or two-line layout.
- Adjustable font size with live preview from the configuration dialog.
- Optional CPU and memory usage shown to the right of the rates (CPU green, memory purple); two independent switches, both off by default.
- "Automatic margins" mode: the widget width hugs its text and adapts as neighbouring icons change; or set left/right/top/bottom padding manually.
- Interface selector (all physical interfaces, or a specific NIC) and unit/decimals control.
- Hover tooltip shows the current cumulative download/upload totals.
- Data comes from `ksystemstats`, so no background daemon is required.

## Install

### Prebuilt package (recommended)

Download the `.deb` from the [latest release](https://github.com/yagh779/plasma-panel-monitor/releases) and run:

```bash
sudo apt install ./plasma-applet-plasmapanelmonitor_0.2.0_all.deb
```

Then add the widget: right-click the panel → **Add Widgets…** → search for “Panel Monitor” and drag it onto the panel.

### From source

```bash
kpackagetool6 --type Plasma/Applet --install plasmoid
```

To update an existing installation, use `--upgrade` instead of `--install`.

## Build the package

```bash
packaging/build-deb.sh          # -> dist/plasma-applet-plasmapanelmonitor_0.2.0_all.deb
```

The generated `.deb` contains only the applet runtime files.

Pushing a tag matching `v*` runs the GitHub Actions workflow, which builds the
`.deb` and attaches it to the corresponding release.

## Project layout

```
plasmoid/            Plasma applet package (metadata.json + contents/)
packaging/           .deb build script
images/              screenshots
.github/workflows/   CI that builds and publishes the .deb on release
```

## Migrating from net-speed-tray

The project was renamed to **plasma-panel-monitor** in v0.2.0 (KPlugin Id
`org.kde.netspeedtray` → `org.kde.plasmapanelmonitor`). Existing panel entries
that point at the old id are **not** migrated automatically:

```bash
kpackagetool6 --type Plasma/Applet --remove org.kde.netspeedtray
sudo apt install ./plasma-applet-plasmapanelmonitor_0.2.0_all.deb
```

Then re-add the "Panel Monitor" widget to the panel.

## License

GPL-2.0-or-later. See [LICENSE](LICENSE).
