import org.kde.plasma.configuration

// Registers the configuration category shown in the applet settings dialog.
ConfigModel {
    ConfigCategory {
        name: i18n("常规")
        icon: "preferences-system"
        source: "config/ConfigGeneral.qml"
    }
}
