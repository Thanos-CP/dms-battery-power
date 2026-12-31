import QtQuick
import qs.Modules.Plugins

PluginSettings {
    id: root
    pluginId: "batteryPower"

    ToggleSetting {
        settingKey: "showCapsule"
        label: "Power-Sense Batteriekapsel"
        description: "Zeigt die animierte iOS-Batteriekapsel mit Zwei-Ton-Füllstand direkt neben der Watt-Anzeige."
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "capsuleOnlyWhenCharging"
        label: "Kapsel nur beim Laden anzeigen"
        description: "Blendet die Batteriekapsel im Akkubetrieb aus und zeigt sie wie im originalen Power-Sense nur am Netzteil an."
        defaultValue: false
    }

    ToggleSetting {
        settingKey: "showSign"
        label: "Vorzeichen anzeigen"
        description: "Zeigt '-' beim Entladen und '+' beim Laden an."
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "showIcon"
        label: "Blitz-Icon anzeigen"
        description: "Zeigt ein kompaktes Icon vor der Watt-Zahl an (wenn die Kapsel ausgeblendet ist)."
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "colorByLoad"
        label: "Farbcodierung nach Verbrauch"
        description: "Färbt hohe Entladeleistung mit der Theme-Warn-/Fehlerfarbe und Laden in der DMS-Akzentfarbe."
        defaultValue: true
    }

    SliderSetting {
        settingKey: "decimals"
        label: "Nachkommastellen"
        description: "Anzahl der Dezimalstellen für die Watt-Anzeige (0 bis 2)."
        minimum: 0
        maximum: 2
        defaultValue: 1
    }

    SliderSetting {
        settingKey: "refreshIntervalSec"
        label: "Aktualisierungsintervall"
        description: "Wie oft die Leistungswerte aus sysfs neu gelesen werden."
        minimum: 1
        maximum: 10
        defaultValue: 2
        unit: " s"
    }

    StringSetting {
        settingKey: "batteryName"
        label: "Sysfs-Akku"
        description: "Gerätename unter /sys/class/power_supply/ (z. B. BAT0)."
        placeholder: "BAT0"
        defaultValue: "BAT0"
    }

    StringSetting {
        settingKey: "acAdapterName"
        label: "AC-Adapter (optional)"
        description: "Sysfs-Name unter /sys/class/power_supply/ (z. B. AC, ACAD, AC0). Leer lassen für automatische Erkennung."
        placeholder: "Automatisch (AC / ACAD / AC0)"
        defaultValue: ""
    }
}
