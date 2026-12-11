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
    // F35: auto (adaptive) horizontal padding. When enabled, the fixed
    // left/right values are ignored and both sides use the theme spacing, so the
    // widget width always hugs the text and adapts as neighbouring icons change.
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

    // Rendered strings, shared by the Text elements and the TextMetrics used
    // for width measurement so the two can never disagree.
    readonly property string downTextValue: i18n("下载") + "↓ " + root.rateText(downSensor)
    readonly property string upTextValue: i18n("上传") + "↑ " + root.rateText(upSensor)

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

    readonly property real downWidth: downMetrics.advanceWidth
    readonly property real upWidth: upMetrics.advanceWidth
    // Inter-column gap in combined (one-line) mode; matches Grid.columnSpacing.
    readonly property real columnSpacing: Kirigami.Units.largeSpacing
    // Content width: two stacked lines share the wider line; a single line is
    // the sum of both cells plus the column gap.
    readonly property real measuredContentWidth: (layoutMode === "combined")
        ? downWidth + columnSpacing + upWidth
        : Math.max(downWidth, upWidth)
    // Fixed (smaller than natural 1.37×) line height lets both rows be packed
    // into the limited panel height while still using a larger font.
    readonly property real contentLineHeight: effectiveFontSize * (layoutMode === "combined" ? 1.2 : 1.00)
    readonly property real measuredContentHeight: lineCount * contentLineHeight

    // Total size = measured content plus the configured left/right and
    // top/bottom padding. Because it is built from the measured text width,
    // the padding can only make the item wider, never let text overflow.
    implicitWidth: Math.max(Math.ceil(measuredContentWidth + paddingLeft + paddingRight), minWidth)
    implicitHeight: (layoutMode === "combined") ? Math.ceil(measuredContentHeight + paddingTop + paddingBottom) : 42

    // Single StyledText for both layouts: coloured spans for download/upload,
    // a <br/> for the two-line layout. Fixed line height keeps the block inside
    // the panel so the font can be larger without the second row being clipped.
    Text {
        id: content
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: (root.paddingLeft - root.paddingRight) / 2
        anchors.verticalCenterOffset: (root.paddingTop - root.paddingBottom) / 2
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
}
