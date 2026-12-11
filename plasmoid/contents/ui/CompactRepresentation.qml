import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.ksysguard.sensors as Sensors
import org.kde.kirigami as Kirigami

import "format.js" as Format

// Panel representation: two-line or one-line download/upload rates.
// Width is derived from a reliable TextMetrics measurement of the rendered
// strings (the Grid Positioner implicitWidth is unreliable / lags), so the
// item is always at least as wide as the text it draws and can never spill
// over the neighbouring panel icons. Left/right/top/bottom padding are
// configurable (paddingLeft/Right/Top/Bottom).
Item {
    id: root

    // Safety net: if a font metric is ever slightly optimistic, clip instead
    // of painting over adjacent applets. With a correct implicitWidth this
    // must never cut visible glyphs.
    clip: true

    // F30: make the panel layout honour our computed compact size instead of an
    // internally guessed width. Pin min/preferred/max to the exact measured
    // width so the panel can neither shrink us below the text (which caused the
    // text to paint over the neighbouring icons) nor stretch us unpredictably.
    Layout.preferredWidth: root.implicitWidth
    Layout.minimumWidth: root.implicitWidth
    Layout.maximumWidth: root.implicitWidth
    Layout.preferredHeight: root.implicitHeight
    Layout.minimumHeight: root.implicitHeight
    Layout.maximumHeight: root.implicitHeight
    Layout.fillWidth: false
    Layout.fillHeight: true

    readonly property int fontSize: {
        var value = Number(Plasmoid.configuration.fontSize);
        return (isFinite(value) && value > 0) ? Math.round(value) : 20;
    }
    readonly property string layoutMode: String(Plasmoid.configuration.layout || "combined")
    readonly property string unitMode: String(Plasmoid.configuration.unit || "auto")
    readonly property int decimals: {
        var value = Number(Plasmoid.configuration.decimals);
        return (isFinite(value) && value >= 0) ? Math.round(value) : 1;
    }
    readonly property string iface: String(Plasmoid.configuration["interface"] || "all")

    // F36: independent visibility switches for the optional CPU / memory
    // fragments. Both default to false so a fresh configuration shows only the
    // upload/download rates unless the user enables them in the settings page.
    function boolOption(value, fallback) {
        if (value === undefined || value === null) {
            return fallback;
        }
        return (value === true || value === "true" || value === 1 || value === "1");
    }
    readonly property bool showCpu: boolOption(Plasmoid.configuration.showCpu, false)
    readonly property bool showMemory: boolOption(Plasmoid.configuration.showMemory, false)

    // Configurable padding read from the KConfigXT keys paddingLeft/Right/
    // Top/Bottom (int, clamped to 0..64). Defaults are fixed logical pixels:
    // left 32, right 16, top 4, bottom 4. The left inset is intentionally
    // larger than the previous fixed ~26px per side (32 > 26) so the rates
    // sit clearly further from the left edge. These defaults must stay in
    // sync with the <default> values in contents/config/main.xml.
    function clampPadding(value, fallback) {
        var v = Number(value);
        if (!isFinite(v)) {
            return fallback;
        }
        return Math.max(0, Math.min(64, Math.round(v)));
    }
    // F33/F34 (auto padding): auto (adaptive) horizontal padding. When enabled, the
    // fixed left/right values are ignored and both sides use the theme spacing,
    // so the widget width always hugs the text and adapts as neighbouring icons
    // change.
    readonly property bool autoPadding: {
        var v = Plasmoid.configuration.autoPadding;
        if (v === undefined || v === null) {
            return true;
        }
        return (v === true || v === "true" || v === 1 || v === "1");
    }
    readonly property int autoPad: Math.max(6, Math.round(Kirigami.Units.largeSpacing))
    readonly property int paddingLeft: autoPadding ? autoPad : clampPadding(Plasmoid.configuration.paddingLeft, 32)
    readonly property int paddingRight: autoPadding ? autoPad : clampPadding(Plasmoid.configuration.paddingRight, 16)
    readonly property int paddingTop: clampPadding(Plasmoid.configuration.paddingTop, 4)
    readonly property int paddingBottom: clampPadding(Plasmoid.configuration.paddingBottom, 4)

    // F31: optional placeholder width. 0 means "fit the content"; a positive
    // value reserves at least this many pixels so the panel slot can be made
    // wider than the text. Clamped to 0..800.
    readonly property int minWidth: {
        var v = Number(Plasmoid.configuration.minWidth);
        if (!isFinite(v) || v <= 0) {
            return 0;
        }
        return Math.max(0, Math.min(800, Math.round(v)));
    }

    readonly property string downloadId: (iface === "all")
        ? "network/all/download"
        : ("network/" + iface + "/download")
    readonly property string uploadId: (iface === "all")
        ? "network/all/upload"
        : ("network/" + iface + "/upload")

    // Adaptive vertical layout. Inside a panel the item height equals the panel
    // thickness (root.height), so the font has to shrink to keep both text
    // lines fully visible with clear top/bottom padding instead of being
    // clipped against the panel edges.
    readonly property int lineCount: layoutMode === "combined" ? 1 : 2
    // Effective font size: keep the configured size when it fits, otherwise
    // shrink it to fit the available height. One-line mode keeps the real
    // top/bottom padding; two-line mode only reserves a 1px border (per side)
    // because vertical space is the bottleneck there.
    readonly property int effectiveFontSize: {
        // A horizontal panel's thickness is not exposed to applets, and binding
        // to root.height here creates a loop (height ↔ measured text height ↔
        // font). Use fixed caps tuned for a typical ~48–50px panel instead:
        // one line can use the configured size (readable, up to 30), two lines
        // are capped so BOTH rows plus a small border fit the panel.
        return (lineCount === 1) ? Math.min(fontSize, 28) : Math.min(fontSize, 15);
    }

    Sensors.Sensor {
        id: downSensor
        sensorId: root.downloadId
        updateRateLimit: 500
    }
    Sensors.Sensor {
        id: upSensor
        sensorId: root.uploadId
        updateRateLimit: 500
    }
    // F35: system usage sensors from ksystemstats. `cpu/all/usage` and
    // `memory/physical/usedPercent` both report a percentage (0..100).
    Sensors.Sensor {
        id: cpuSensor
        sensorId: "cpu/all/usage"
        updateRateLimit: 1000
    }
    Sensors.Sensor {
        id: memSensor
        sensorId: "memory/physical/usedPercent"
        updateRateLimit: 1000
    }

    // Return a finite rate value, or NaN when the sensor is missing/invalid.
    // Only a Ready sensor yields a number, so an unavailable interface shows "--".
    function sensorValue(sensor) {
        if (!sensor || sensor.status !== Sensors.Sensor.Ready) {
            return NaN;
        }
        var value = Number(sensor.value);
        if (!isFinite(value) || value < 0) {
            return NaN;
        }
        return value;
    }

    function rateText(sensor) {
        var value = sensorValue(sensor);
        if (!isFinite(value)) {
            return "--";
        }
        return Format.formatRate(value, root.unitMode, root.decimals);
    }

    // F35: percentage text for the CPU / memory fragments. A sensor that is not
    // Ready (or returns an invalid value) renders the "--" placeholder so the
    // fragment never crashes and never shows a bogus number.
    function percentText(sensor) {
        if (!sensor || sensor.status !== Sensors.Sensor.Ready) {
            return "--";
        }
        var value = Number(sensor.value);
        if (!isFinite(value) || value < 0) {
            return "--";
        }
        return Math.round(value) + "%";
    }

    // Rendered strings, shared by the Text elements and the TextMetrics used
    // for width measurement so the two can never disagree.
    readonly property string downTextValue: i18n("下载") + "↓ " + root.rateText(downSensor)
    readonly property string upTextValue: i18n("上传") + "↑ " + root.rateText(upSensor)
    // F35: full fragment text, e.g. "CPU 23%" / "MEM 41%" (or "--" placeholder).
    readonly property string cpuTextValue: i18n("CPU") + " " + root.percentText(cpuSensor)
    readonly property string memTextValue: i18n("内存") + " " + root.percentText(memSensor)
    // F35 colouring: CPU and memory each get a distinct, fixed colour so they are
    // distinguishable from the (blue) download and (orange) upload rates.
    readonly property string cpuColor: "#27ae60"
    readonly property string memColor: "#8e44ad"
    readonly property string cpuRichText: "<font color=\"" + root.cpuColor + "\">" + root.cpuTextValue + "</font>"
    readonly property string memRichText: "<font color=\"" + root.memColor + "\">" + root.memTextValue + "</font>"
    // Combined (one-line) system text: the visible fragments joined by the same
    // separator the RowLayout draws, so its TextMetrics measurement below equals
    // the width the row actually renders (fragments + separators), with no
    // fragmentCount*spacing guesswork that could under-reserve and overflow.
    readonly property string systemInlineText: {
        var parts = [];
        if (root.showCpu) {
            parts.push(root.cpuTextValue);
        }
        if (root.showMemory) {
            parts.push(root.memTextValue);
        }
        return parts.join("  ·  ");
    }
    // Number of fragments currently enabled; 0 hides the whole system block.
    readonly property int systemFragmentCount: (root.showCpu ? 1 : 0) + (root.showMemory ? 1 : 0)

    // Reliable, layout-independent measurement of each line. advanceWidth does
    // not depend on the Positioner and is available synchronously.
    TextMetrics {
        id: downMetrics
        font.pixelSize: root.effectiveFontSize
        font.bold: true
        text: root.downTextValue
    }
    TextMetrics {
        id: upMetrics
        font.pixelSize: root.effectiveFontSize
        font.bold: true
        text: root.upTextValue
    }
    TextMetrics {
        id: cpuMetrics
        font.pixelSize: root.effectiveFontSize
        font.bold: true
        text: root.cpuTextValue
    }
    TextMetrics {
        id: memMetrics
        font.pixelSize: root.effectiveFontSize
        font.bold: true
        text: root.memTextValue
    }
    // Measures the exact joined string the combined layout draws (systemBlockText
    // == systemInlineText in combined mode). advanceWidth tracks the real glyphs
    // and separators, so implicitWidth can never be narrower than the drawn row.
    TextMetrics {
        id: systemBlockMetrics
        font.pixelSize: root.effectiveFontSize
        font.bold: true
        text: root.systemBlockText
    }

    readonly property real downWidth: downMetrics.advanceWidth
    readonly property real upWidth: upMetrics.advanceWidth
    // Inter-column gap in combined (one-line) mode; matches the RowLayout spacing.
    readonly property real columnSpacing: Kirigami.Units.largeSpacing
    // F35: width reserved by the optional system fragment(s). In combined mode
    // the visible fragments are drawn as ONE StyledText joined by "  ·  " (see
    // systemBlockText), so we reserve exactly one columnSpacing plus the measured
    // advanceWidth of that joined string — NOT fragmentCount*columnSpacing, which
    // under-reserved once the separator was wider than the gap and let the row
    // overflow into (and be clipped by) the panel slot. In split mode the
    // fragments form a right-hand column and only the widest one counts. Hidden
    // fragments reserve no space at all.
    readonly property real cpuVisibleWidth: root.showCpu ? cpuMetrics.advanceWidth : 0
    readonly property real memVisibleWidth: root.showMemory ? memMetrics.advanceWidth : 0
    readonly property real systemSuffixWidth: (root.systemFragmentCount > 0)
        ? (root.columnSpacing + systemBlockMetrics.advanceWidth)
        : 0
    readonly property real systemColumnWidth: Math.max(root.cpuVisibleWidth, root.memVisibleWidth)
    readonly property real systemColumnSuffixWidth: (root.systemFragmentCount > 0)
        ? (columnSpacing + root.systemColumnWidth)
        : 0
    // Content width: two stacked lines share the wider line; a single line is
    // the sum of both cells plus the column gap. The measured width of every
    // visible CPU / memory fragment is added so the item grows with the content.
    readonly property real measuredContentWidth: (layoutMode === "combined")
        ? (downWidth + columnSpacing + upWidth + root.systemSuffixWidth)
        : (Math.max(downWidth, upWidth) + root.systemColumnSuffixWidth)
    // Fixed (smaller than natural 1.37×) line height lets both rows be packed
    // into the limited panel height while still using a larger font.
    readonly property real contentLineHeight: effectiveFontSize * (layoutMode === "combined" ? 1.2 : 1.00)
    readonly property real measuredContentHeight: lineCount * contentLineHeight

    // Styled right-side system text: one line joined by a separator in combined
    // mode, one fragment per line in split mode. Empty when both switches off.
    // The combined branch reuses systemInlineText so the string that is drawn and
    // the string that is measured are byte-for-byte identical.
    readonly property string systemBlockText: {
        if (root.layoutMode === "combined") {
            return root.systemInlineText;
        }
        var parts = [];
        if (root.showCpu) {
            parts.push(root.cpuTextValue);
        }
        if (root.showMemory) {
            parts.push(root.memTextValue);
        }
        return parts.join("<br/>");
    }

    // Rich (coloured) variant actually drawn; the plain systemBlockText above is
    // still what TextMetrics measures (colour tags add no advance width), so the
    // measured width continues to match the rendered text exactly.
    readonly property string systemBlockRichText: {
        if (root.layoutMode === "combined") {
            var parts = [];
            if (root.showCpu) {
                parts.push(root.cpuRichText);
            }
            if (root.showMemory) {
                parts.push(root.memRichText);
            }
            return parts.join("  ·  ");
        }
        var parts2 = [];
        if (root.showCpu) {
            parts2.push(root.cpuRichText);
        }
        if (root.showMemory) {
            parts2.push(root.memRichText);
        }
        return parts2.join("<br/>");
    }

    // Total size = measured content width plus the configured left/right and
    // top/bottom padding. measuredContentWidth reserves the ACTUAL joined
    // system-block width (plus the single RowLayout gap) in combined mode, so
    // implicitWidth is never smaller than what the row draws — padding can only
    // make the item wider, it can never let the text overflow or be clipped.
    implicitWidth: Math.max(Math.ceil(measuredContentWidth + paddingLeft + paddingRight), minWidth)
    implicitHeight: (layoutMode === "combined") ? Math.ceil(measuredContentHeight + paddingTop + paddingBottom) : 42

    // Content row: the network rates plus the optional CPU / memory fragment to
    // their right (F35). A RowLayout keeps the system fragment vertically centred
    // against the (one- or two-line) network text. The network text stays a
    // single StyledText so the coloured download/upload spans keep their layout.
    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: (root.paddingLeft - root.paddingRight) / 2
        anchors.verticalCenterOffset: (root.paddingTop - root.paddingBottom) / 2
        spacing: root.columnSpacing

        Text {
            id: networkText
            Layout.alignment: Qt.AlignVCenter
            textFormat: Text.StyledText
            wrapMode: Text.NoWrap
            font.pixelSize: root.effectiveFontSize
            font.bold: true
            lineHeightMode: Text.FixedHeight
            lineHeight: root.contentLineHeight
            text: (root.layoutMode === "combined")
                ? ("<font color=\"#3daee9\">" + root.downTextValue + "</font>&nbsp;&nbsp;<font color=\"#f67400\">" + root.upTextValue + "</font>")
                : ("<font color=\"#3daee9\">" + root.downTextValue + "</font><br/><font color=\"#f67400\">" + root.upTextValue + "</font>")
        }

        Text {
            id: systemText
            visible: root.systemFragmentCount > 0
            Layout.alignment: Qt.AlignVCenter
            textFormat: Text.StyledText
            wrapMode: Text.NoWrap
            color: Kirigami.Theme.textColor
            font.pixelSize: root.effectiveFontSize
            font.bold: true
            lineHeightMode: Text.FixedHeight
            lineHeight: root.contentLineHeight
            text: root.systemBlockRichText
        }
    }
}
