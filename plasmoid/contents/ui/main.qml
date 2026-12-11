import QtQuick
import org.kde.plasma.plasmoid
import org.kde.ksysguard.sensors as Sensors

import "format.js" as Format

// Root applet item: provides the panel (compact) and popup (full) representations
// and a tooltip that shows the current cumulative download/upload totals.
PlasmoidItem {
    id: root

    // Mirror the compact representation's measured width so the panel slot always
    // reserves the full text width + padding (never draws over adjacent icons).
    implicitWidth: compactRepresentationItem ? compactRepresentationItem.implicitWidth : 0

    // Cumulative since-boot totals from ksystemstats (all interfaces).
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

    function totalText(sensor) {
        if (!sensor || sensor.status !== Sensors.Sensor.Ready) {
            return "--";
        }
        var value = Number(sensor.value);
        if (!isFinite(value) || value < 0) {
            return "--";
        }
        return Format.formatBytes(value, 1);
    }

    compactRepresentation: CompactRepresentation {
    }

    fullRepresentation: FullRepresentation {
    }

    // Hover tooltip: show cumulative totals instead of an introduction.
    toolTipMainText: i18n("总下载 %1", totalText(totalDown))
    toolTipSubText: i18n("总上传 %1", totalText(totalUp))
}
