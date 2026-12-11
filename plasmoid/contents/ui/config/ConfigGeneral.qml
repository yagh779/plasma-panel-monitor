import QtQuick
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

// General configuration page shown by the applet "Configure" dialog.
// Located at contents/ui/config/ConfigGeneral.qml so that the category source
// "config/ConfigGeneral.qml" (resolved relative to contents/ui) loads it.
// Root MUST be a KCM.SimpleKCM: a bare Kirigami.FormLayout is not treated as a
// configuration page by Plasma and therefore renders no controls. Every cfg_
// property maps to a KConfigXT key in contents/config/main.xml and persists
// through the Plasma configuration dialog.
KCM.SimpleKCM {
    id: page

    property alias cfg_fontSize: fontSizeSpin.value
    property string cfg_interface: "all"
    property alias cfg_decimals: decimalsSpin.value
    property alias cfg_paddingLeft: padLeftSpin.value
    property alias cfg_paddingRight: padRightSpin.value
    property alias cfg_paddingTop: padTopSpin.value
    property alias cfg_paddingBottom: padBottomSpin.value
    property alias cfg_minWidth: minWidthSpin.value
    property alias cfg_autoPadding: autoPadCheck.checked
    // F36: independent visibility switches for the CPU / memory fragments.
    property alias cfg_showCpu: showCpuCheck.checked
    property alias cfg_showMemory: showMemoryCheck.checked

    property string cfg_layout: "split"
    property string cfg_unit: "auto"

    readonly property var layoutModel: [
        { text: i18n("两行"), value: "split" },
        { text: i18n("一行"), value: "combined" }
    ]
    readonly property var unitModel: [
        { text: i18n("自动"), value: "auto" },
        { text: i18n("KB/s"), value: "kb" },
        { text: i18n("MB/s"), value: "mb" }
    ]

    function indexOfValue(model, value) {
        for (var i = 0; i < model.length; i++) {
            if (model[i].value === value) {
                return i;
            }
        }
        return 0;
    }

    // F29/F30: push a value into the live applet configuration so the compact
    // representation updates while the configuration dialog is still open
    // (instant preview, no "Apply" needed). In the KCM page context Plasmoid
    // may be unreachable; then this is a harmless no-op and Plasma's normal
    // apply path still persists the cfg_* values on accept.
    function applyLivePreview(key, value) {
        try {
            if (typeof Plasmoid !== "undefined" && Plasmoid.configuration) {
                Plasmoid.configuration[key] = value;
                if (typeof Plasmoid.configuration.writeConfig === "function") {
                    Plasmoid.configuration.writeConfig();
                }
            }
        } catch (e) {
            // Plasmoid not available from this page context.
        }
    }

    // Interface list: a leading "all interfaces" entry followed by the machine's
    // physical NICs, detected via the Plasma5Support executable data engine
    // (a NIC is physical when /sys/class/net/<if>/device exists).
    ListModel {
        id: interfaceModel
        ListElement { text: "全部网卡(all)"; value: "all" }
    }

    P5Support.DataSource {
        id: interfaceSource
        engine: "executable"
        connectedSources: []
        onNewData: function(source, data) {
            // Some Plasma5Support versions pass the result map directly, others
            // key it by the source string; accept both shapes.
            var payload = (data && data[source]) ? data[source] : data;
            var out = (payload && payload["stdout"]) ? payload["stdout"] : "";
            // Keep only the leading "all" entry, then refill the physical NICs.
            while (interfaceModel.count > 1) {
                interfaceModel.remove(interfaceModel.count - 1);
            }
            var lines = out.split("\n");
            for (var i = 0; i < lines.length; i++) {
                var name = lines[i].trim();
                if (name.length > 0) {
                    interfaceModel.append({ "text": name, "value": name });
                }
            }
            interfaceCombo.syncFromConfig();
        }
        Component.onCompleted: {
            connectSource("sh -c 'for i in /sys/class/net/*; do [ -e \"$i/device\" ] && basename \"$i\"; done'");
        }
    }

    Kirigami.FormLayout {
        Controls.SpinBox {
            id: fontSizeSpin
            Kirigami.FormData.label: i18n("字号：")
            from: 8
            to: 96
            stepSize: 1
            editable: true
        }

        Controls.ComboBox {
            id: layoutCombo
            Kirigami.FormData.label: i18n("布局：")
            textRole: "text"
            valueRole: "value"
            model: page.layoutModel
            Component.onCompleted: currentIndex = page.indexOfValue(page.layoutModel, page.cfg_layout)
            onActivated: page.cfg_layout = page.layoutModel[currentIndex].value
            Connections {
                target: page
                function onCfg_layoutChanged() {
                    layoutCombo.currentIndex = page.indexOfValue(page.layoutModel, page.cfg_layout);
                }
            }
        }

        // Non-editable interface list: pick a detected physical NIC or
        // "全部网卡(all)". The current value is always injected into the list
        // so a stale/custom value still echoes instead of leaving it blank.
        Controls.ComboBox {
            id: interfaceCombo
            Kirigami.FormData.label: i18n("网卡：")
            editable: false
            textRole: "text"
            valueRole: "value"
            model: interfaceModel

            function hasValue(value) {
                for (var i = 0; i < interfaceModel.count; i++) {
                    if (String(interfaceModel.get(i).value) === value) {
                        return true;
                    }
                }
                return false;
            }
            function ensureInterface(value) {
                if (!value || value.length === 0) {
                    return;
                }
                if (!hasValue(value)) {
                    interfaceModel.append({ "text": value, "value": value });
                }
            }
            function syncFromConfig() {
                var value = String(page.cfg_interface || "all");
                ensureInterface(value);
                for (var i = 0; i < interfaceModel.count; i++) {
                    if (String(interfaceModel.get(i).value) === value) {
                        currentIndex = i;
                        return;
                    }
                }
                currentIndex = 0;
            }

            Component.onCompleted: syncFromConfig()
            onActivated: {
                if (currentIndex >= 0 && currentIndex < interfaceModel.count) {
                    page.cfg_interface = String(interfaceModel.get(currentIndex).value);
                }
            }
            Connections {
                target: page
                function onCfg_interfaceChanged() {
                    interfaceCombo.syncFromConfig();
                }
            }
        }

        Controls.ComboBox {
            id: unitCombo
            Kirigami.FormData.label: i18n("单位：")
            textRole: "text"
            valueRole: "value"
            model: page.unitModel
            Component.onCompleted: currentIndex = page.indexOfValue(page.unitModel, page.cfg_unit)
            onActivated: page.cfg_unit = page.unitModel[currentIndex].value
            Connections {
                target: page
                function onCfg_unitChanged() {
                    unitCombo.currentIndex = page.indexOfValue(page.unitModel, page.cfg_unit);
                }
            }
        }

        Controls.SpinBox {
            id: decimalsSpin
            Kirigami.FormData.label: i18n("小数位：")
            from: 0
            to: 3
            stepSize: 1
            editable: true
        }

        Controls.CheckBox {
            id: autoPadCheck
            Kirigami.FormData.label: i18n("边距：")
            text: i18n("自动边距（按内容自适应左右）")
            onToggled: page.applyLivePreview("autoPadding", checked)
        }

        Controls.SpinBox {
            id: padLeftSpin
            Kirigami.FormData.label: i18n("左边距：")
            from: 0
            to: 64
            stepSize: 1
            editable: true
            enabled: !page.cfg_autoPadding
            onValueChanged: page.applyLivePreview("paddingLeft", value)
        }

        Controls.SpinBox {
            id: padRightSpin
            Kirigami.FormData.label: i18n("右边距：")
            from: 0
            to: 64
            stepSize: 1
            editable: true
            enabled: !page.cfg_autoPadding
            onValueChanged: page.applyLivePreview("paddingRight", value)
        }

        Controls.SpinBox {
            id: padTopSpin
            Kirigami.FormData.label: i18n("上边距：")
            from: 0
            to: 64
            stepSize: 1
            editable: true
            enabled: !page.cfg_autoPadding
            onValueChanged: page.applyLivePreview("paddingTop", value)
        }

        Controls.SpinBox {
            id: padBottomSpin
            Kirigami.FormData.label: i18n("下边距：")
            from: 0
            to: 64
            stepSize: 1
            editable: true
            enabled: !page.cfg_autoPadding
            onValueChanged: page.applyLivePreview("paddingBottom", value)
        }

        Controls.SpinBox {
            id: minWidthSpin
            Kirigami.FormData.label: i18n("占位宽度(0=自适应)：")
            from: 0
            to: 800
            stepSize: 4
            editable: true
            onValueChanged: page.applyLivePreview("minWidth", value)
        }

        // F36: two independent switches; both default off (only upload/download).
        Controls.CheckBox {
            id: showCpuCheck
            Kirigami.FormData.label: i18n("系统占用：")
            text: i18n("显示 CPU 占用")
            onToggled: page.applyLivePreview("showCpu", checked)
        }

        Controls.CheckBox {
            id: showMemoryCheck
            Kirigami.FormData.label: i18n("")
            text: i18n("显示内存占用")
            onToggled: page.applyLivePreview("showMemory", checked)
        }

        Controls.Label {
            text: i18n("修改后立即生效；设置由 Plasma 配置持久化。")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            wrapMode: Text.WordWrap
        }
    }
}
