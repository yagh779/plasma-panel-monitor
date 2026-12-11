import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors

import "format.js" as Format

// Popup representation: live rates, cumulative totals, per-interface detail and
// configuration / close buttons. Closing collapses the popup only.
Item {
    id: root

    readonly property int baseFontSize: {
        var value = Number(Plasmoid.configuration.fontSize);
        return (isFinite(value) && value > 0) ? Math.round(value) : 18;
    }
    readonly property int bigFontSize: Math.round(baseFontSize * 1.4)
    readonly property string unitMode: String(Plasmoid.configuration.unit || "auto")
    readonly property int decimals: {
        var value = Number(Plasmoid.configuration.decimals);
        return (isFinite(value) && value >= 0) ? Math.round(value) : 1;
    }
    readonly property string iface: String(Plasmoid.configuration["interface"] || "all")

    readonly property string downloadId: (iface === "all")
        ? "network/all/download"
        : ("network/" + iface + "/download")
    readonly property string uploadId: (iface === "all")
        ? "network/all/upload"
        : ("network/" + iface + "/upload")

    implicitWidth: Kirigami.Units.gridUnit * 20
    implicitHeight: content.implicitHeight + Kirigami.Units.largeSpacing * 3

    Sensors.Sensor {
        id: mainDown
        sensorId: root.downloadId
        updateRateLimit: 500
    }
    Sensors.Sensor {
        id: mainUp
        sensorId: root.uploadId
        updateRateLimit: 500
    }
    Sensors.Sensor {
        id: allDown
        sensorId: "network/all/download"
        updateRateLimit: 500
    }
    Sensors.Sensor {
        id: allUp
        sensorId: "network/all/upload"
        updateRateLimit: 500
    }
    Sensors.Sensor {
        id: totalDown
        sensorId: "network/all/totalDownload"
        updateRateLimit: 1000
    }
    Sensors.Sensor {
        id: totalUp
        sensorId: "network/all/totalUpload"
        updateRateLimit: 1000
    }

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

    function bytesText(sensor) {
        var value = sensorValue(sensor);
        if (!isFinite(value)) {
            return "--";
        }
        return Format.formatBytes(value, root.decimals);
    }

    function openConfiguration() {
        var action = Plasmoid.action("configure");
        if (action) {
            action.trigger();
        }
    }

    ColumnLayout {
        id: content
        x: Kirigami.Units.largeSpacing * 1.5
        y: Kirigami.Units.largeSpacing * 1.5
        width: root.implicitWidth - Kirigami.Units.largeSpacing * 3
        spacing: Kirigami.Units.largeSpacing

        PlasmaComponents3.Label {
            text: i18n("面板监控")
            font.bold: true
            font.pixelSize: Math.round(root.baseFontSize * 1.1)
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Kirigami.Units.largeSpacing * 1.5
            rowSpacing: Kirigami.Units.largeSpacing

            PlasmaComponents3.Label {
                text: i18n("下行")
                color: "#3daee9"
            }
            PlasmaComponents3.Label {
                text: "↓ " + root.rateText(mainDown)
                color: "#3daee9"
                font.pixelSize: root.bigFontSize
                font.bold: true
                Layout.fillWidth: true
            }
            PlasmaComponents3.Label {
                text: i18n("上行")
                color: "#f67400"
            }
            PlasmaComponents3.Label {
                text: "↑ " + root.rateText(mainUp)
                color: "#f67400"
                font.pixelSize: root.bigFontSize
                font.bold: true
                Layout.fillWidth: true
            }
        }

        PlasmaComponents3.Label {
            Layout.fillWidth: true
            opacity: 0.85
            text: i18n("累计  ↓ %1  ↑ %2", root.bytesText(totalDown), root.bytesText(totalUp))
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            height: 1
            color: Kirigami.Theme.disabledTextColor
            opacity: 0.4
        }

        PlasmaComponents3.Label {
            Layout.fillWidth: true
            visible: root.iface !== "all"
            elide: Text.ElideRight
            text: root.iface + "   ↓ " + root.rateText(mainDown) + "   ↑ " + root.rateText(mainUp)
        }
        PlasmaComponents3.Label {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: i18n("全部网卡") + "   ↓ " + root.rateText(allDown) + "   ↑ " + root.rateText(allUp)
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            Item {
                Layout.fillWidth: true
            }
            PlasmaComponents3.Button {
                text: i18n("配置")
                icon.name: "configure"
                onClicked: root.openConfiguration()
            }
            PlasmaComponents3.Button {
                text: i18n("关闭")
                icon.name: "window-close"
                onClicked: Plasmoid.expanded = false
            }
        }
    }
}
