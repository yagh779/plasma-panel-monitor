#!/usr/bin/env bash
# Build a binary .deb that contains ONLY the Plasma applet runtime files.
# Usage: packaging/build-deb.sh [version]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PKG="plasma-applet-netspeedtray"
VERSION="${1:-0.1.0}"
ARCH="all"
OUT="$ROOT/dist"
STAGE="$OUT/stage/${PKG}_${VERSION}_${ARCH}"

APPDIR="$STAGE/usr/share/plasma/plasmoids/org.kde.netspeedtray"

rm -rf "$STAGE"
mkdir -p "$STAGE/DEBIAN" "$APPDIR"

# Copy only the applet runtime; drop development-only files and the
# source-tree compatibility symlink so the package is self-contained.
cp -r "$ROOT/plasmoid/." "$APPDIR/"
rm -f "$APPDIR/install.sh" "$APPDIR/uninstall.sh"
rm -f "$APPDIR/contents/config/ConfigGeneral.qml"

cat > "$STAGE/DEBIAN/control" <<EOF
Package: $PKG
Version: $VERSION
Section: utils
Priority: optional
Architecture: $ARCH
Depends: plasmashell | plasma-workspace
Maintainer: yagh779 <yagh779@users.noreply.github.com>
Homepage: https://github.com/yagh779/net-speed-tray
Description: Net speed monitor applet for KDE Plasma
 A small Plasma panel applet that shows real-time download/upload rates with a
 configurable font size, one-line/two-line layout and adaptive margins.
EOF

# Normalise ownership/permissions for a reproducible package.
find "$STAGE" -type d -exec chmod 755 {} +
find "$STAGE" -type f -exec chmod 644 {} +
chmod 755 "$STAGE/DEBIAN"

mkdir -p "$OUT"
dpkg-deb --root-owner-group -Zxz --build "$STAGE" "$OUT/${PKG}_${VERSION}_${ARCH}.deb"
echo "Built $OUT/${PKG}_${VERSION}_${ARCH}.deb"
