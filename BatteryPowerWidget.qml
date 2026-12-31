import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.Common
import qs.Services
import qs.Widgets
import qs.DCommon.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    // Notch / Island integration: SurfaceWidgetHost binds widgetBackground if exposed on root.
    // PluginComponent does not forward widgetBackground to its internal BasePill children,
    // so we sync it manually to avoid a nested pill box inside the Notch.
    property bool widgetBackground: !(barConfig?.noBackground ?? false)
    readonly property bool isInIsland: !!(surfaceContext && surfaceContext.islandController)

    function syncPillBackground() {
        const list = root.children;
        for (let i = 0; i < list.length; i++) {
            const child = list[i];
            if (child && "widgetBackground" in child) {
                child.widgetBackground = root.widgetBackground;
            }
        }
    }

    onWidgetBackgroundChanged: syncPillBackground()
    onSurfaceContextChanged: syncPillBackground()

    // Settings-backed properties
    readonly property bool showCapsule: pluginData.showCapsule ?? true
    readonly property bool capsuleOnlyWhenCharging: pluginData.capsuleOnlyWhenCharging ?? false
    readonly property string batteryName: {
        const name = String(pluginData.batteryName ?? "BAT0").trim();
        return name !== "" ? name : "BAT0";
    }
    readonly property string acAdapterName: String(pluginData.acAdapterName ?? "").trim()
    readonly property int refreshIntervalMs: {
        if (pluginData.refreshIntervalSec !== undefined) {
            const sec = Number(pluginData.refreshIntervalSec);
            if (isFinite(sec) && sec > 0)
                return Math.max(500, Math.round(sec * 1000));
        }
        const ms = Number(pluginData.refreshIntervalMs ?? 2000);
        return isFinite(ms) && ms > 0 ? Math.max(500, Math.round(ms)) : 2000;
    }
    readonly property int decimals: {
        const d = Number(pluginData.decimals ?? 1);
        return isFinite(d) ? Math.max(0, Math.min(2, Math.round(d))) : 1;
    }
    readonly property bool showSign: pluginData.showSign ?? true
    readonly property bool showIcon: pluginData.showIcon ?? true
    readonly property bool colorByLoad: pluginData.colorByLoad ?? true
    readonly property real warnWatts: Number(pluginData.warnWatts ?? 18) || 18
    readonly property real highWatts: Number(pluginData.highWatts ?? 30) || 30

    // Live telemetry state (from sysfs, with BatteryService fallback)
    readonly property string sysfsBase: "/sys/class/power_supply/" + batteryName
    readonly property string acCustomPath: acAdapterName !== "" ? ("/sys/class/power_supply/" + acAdapterName + "/online") : ""
    property bool sysfsPowerOk: false
    property bool sysfsStatusOk: false
    property bool sysfsCapacityOk: false
    property bool sysfsAcCustomOk: false
    property bool sysfsAcCustomOnline: false
    property bool sysfsAcAutoOk: false
    property bool sysfsAcOnlineAC: false
    property bool sysfsAcOnlineACAD: false
    property bool sysfsAcOnlineAC0: false
    readonly property bool sysfsAcOk: acAdapterName !== "" ? sysfsAcCustomOk : sysfsAcAutoOk
    readonly property bool sysfsAcOnline: acAdapterName !== "" ? sysfsAcCustomOnline : (sysfsAcOnlineAC || sysfsAcOnlineACAD || sysfsAcOnlineAC0)
    property real sysfsWatts: 0
    property string sysfsStatus: ""
    property int sysfsCapacity: 0
    property real voltageVolts: 0
    property real energyNowWh: 0
    property real energyFullWh: 0
    property real energyDesignWh: 0
    property int cycleCount: -1

    readonly property real fallbackWatts: Math.abs(BatteryService.signedChangeRate)
    readonly property string fallbackStatus: BatteryService.isCharging ? "Charging" : (BatteryService.isPluggedIn ? "Full" : "Discharging")

    readonly property real effectiveWatts: sysfsPowerOk ? sysfsWatts : fallbackWatts
    readonly property string effectiveStatus: sysfsStatusOk && sysfsStatus !== "" ? sysfsStatus : fallbackStatus
    readonly property bool acOnline: sysfsAcOk ? sysfsAcOnline : BatteryService.isPluggedIn
    readonly property int batteryPercent: {
        const raw = sysfsCapacityOk ? sysfsCapacity : Math.round(BatteryService.displayBatteryLevel);
        return Math.max(0, Math.min(100, raw));
    }
    readonly property bool isCharging: effectiveStatus === "Charging"
    readonly property bool isDischarging: effectiveStatus === "Discharging"
    readonly property bool isPluggedOrCharging: isCharging || acOnline || BatteryService.isPluggedIn
    readonly property bool capsuleVisible: showCapsule && (!capsuleOnlyWhenCharging || isPluggedOrCharging)
    readonly property bool isIdle: effectiveWatts < 0.05

    readonly property string formattedWatts: {
        if (isIdle) {
            return (0).toFixed(root.decimals) + " W";
        }
        const prefix = root.showSign ? (root.isCharging ? "+" : "-") : "";
        return prefix + root.effectiveWatts.toFixed(root.decimals) + " W";
    }

    readonly property string compactVerticalWatts: {
        if (isIdle)
            return "0W";
        const prefix = root.showSign ? (root.isCharging ? "+" : "-") : "";
        return prefix + Math.round(root.effectiveWatts) + "W";
    }

    readonly property string statusLabel: {
        if (isCharging)
            return "Lädt";
        if (isDischarging)
            return "Entlädt";
        if (effectiveStatus === "Full")
            return "Voll";
        if (effectiveStatus === "Not charging")
            return "Netzbetrieb";
        return effectiveStatus || "Unbekannt";
    }

    readonly property color neutralTextColor: isInIsland ? Theme.surfaceTextSecondary : Theme.widgetTextColor

    readonly property color valueColor: {
        if (isIdle)
            return Theme.surfaceTextSecondary;
        if (isCharging)
            return root.colorByLoad ? Theme.success : (isInIsland ? Theme.surfaceText : Theme.widgetTextColor);
        if (root.colorByLoad) {
            if (root.effectiveWatts >= root.highWatts)
                return Theme.error;
            if (root.effectiveWatts >= root.warnWatts)
                return Theme.warning;
        }
        return root.neutralTextColor;
    }

    readonly property string statusIconName: isIdle && !isDischarging ? "power" : "bolt"

    readonly property color statusIconColor: {
        if (isIdle)
            return Theme.surfaceTextSecondary;
        if (isCharging)
            return Theme.success;
        if (root.colorByLoad) {
            if (root.effectiveWatts >= root.highWatts)
                return Theme.error;
            if (root.effectiveWatts >= root.warnWatts)
                return Theme.warning;
        }
        return root.neutralTextColor;
    }

    readonly property real currentAmps: voltageVolts > 0.1 && !isIdle ? (effectiveWatts / voltageVolts) : 0
    readonly property int healthPercent: {
        if (energyFullWh > 0 && energyDesignWh > 0)
            return Math.min(100, Math.round((energyFullWh / energyDesignWh) * 100));
        return -1;
    }

    readonly property string profileLabel: {
        if (!PowerProfileWatcher.available)
            return "Nicht verfügbar";
        switch (PowerProfileWatcher.currentProfile) {
        case PowerProfile.PowerSaver:
            return "Energiesparen";
        case PowerProfile.Balanced:
            return "Ausgewogen";
        case PowerProfile.Performance:
            return "Leistung";
        default:
            return PowerProfileWatcher.profileSlug(PowerProfileWatcher.currentProfile);
        }
    }

    readonly property real effectiveFontSize: {
        if (root.isInIsland) {
            const tight = root.barConfig?.islandHomeCompactTight ?? false;
            return tight ? Theme.fontSizeSmall : Theme.fontSizeMedium;
        }
        return root.textSize;
    }

    readonly property real effectiveIconSize: {
        if (root.isInIsland)
            return root.effectiveFontSize + Theme.spacingXXS;
        return root.iconSize;
    }

    // Inline Power-Sense iOS/phone-style animated battery capsule
    // Modeled on maxx-bruh/Power-Sense with adaptive Light/Dark contrast
    // and a synchronized two-tone inverse color reveal.
    component PowerSenseCapsule: Item {
        id: capsule

        property int percent: 0
        property bool charging: false
        property bool active: true
        property real capsuleWidth: 34
        property real capsuleHeight: 15
        property bool live: true

        readonly property int clampedPercent: Math.max(0, Math.min(100, percent))
        readonly property bool isCritical: !charging && clampedPercent <= 15
        readonly property bool isLow: !charging && !isCritical && clampedPercent <= 25
        readonly property real targetWidth: capsuleWidth + 3
        readonly property real labelFontSize: Math.max(9, Math.round(capsuleHeight * 0.6))

        readonly property color fillColor: {
            if (charging)
                return "#34d399";
            if (isCritical)
                return "#ef4444";
            if (isLow)
                return "#f59e0b";
            return Theme.surfaceText;
        }

        readonly property color borderColor: {
            if (charging)
                return Theme.withAlpha("#22c55e", Theme.isLightMode ? 0.85 : 0.65);
            if (isCritical)
                return Theme.withAlpha("#ef4444", 0.8);
            if (isLow)
                return Theme.withAlpha("#f59e0b", 0.8);
            return Theme.withAlpha(Theme.surfaceText, 0.45);
        }

        readonly property color trackColor: {
            if (charging)
                return Theme.isLightMode ? Qt.rgba(0.06, 0.14, 0.09, 0.72) : Theme.withAlpha("#22c55e", 0.25);
            if (isCritical)
                return Theme.isLightMode ? Qt.rgba(0.18, 0.06, 0.06, 0.72) : Theme.withAlpha("#ef4444", 0.25);
            if (isLow)
                return Theme.isLightMode ? Qt.rgba(0.18, 0.13, 0.04, 0.72) : Theme.withAlpha("#f59e0b", 0.25);
            return Theme.withAlpha(Theme.surfaceText, 0.14);
        }

        readonly property color nubColor: {
            if (charging)
                return Theme.withAlpha("#22c55e", 0.8);
            if (isCritical)
                return Theme.withAlpha("#ef4444", 0.8);
            if (isLow)
                return Theme.withAlpha("#f59e0b", 0.8);
            return Theme.withAlpha(Theme.surfaceText, 0.5);
        }

        readonly property color baseTextColor: {
            if (charging || isCritical || isLow)
                return "#ffffff";
            return Theme.surfaceText;
        }

        readonly property color fillTextColor: {
            if (charging || isLow)
                return "#0a0a0a";
            if (isCritical)
                return "#ffffff";
            return Theme.surface;
        }

        // Single shared pulse driver so base & clipped overlay bolts stay in phase
        property real boltPulse: 1.0
        SequentialAnimation on boltPulse {
            running: capsule.active && capsule.charging && capsule.live && !Theme.reduceMotion
            loops: Animation.Infinite
            alwaysRunToEnd: false
            NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0.35; duration: 600; easing.type: Easing.InOutSine }
        }
        onChargingChanged: {
            if (!charging)
                boltPulse = 1.0;
        }

        clip: true
        width: active ? targetWidth : 0
        height: capsuleHeight
        opacity: active ? 1.0 : 0.0
        visible: width > 0.5 || opacity > 0.01

        Behavior on width {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
        }

        Behavior on opacity {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
        }

        Item {
            id: capsuleInner
            width: capsule.targetWidth
            height: capsule.capsuleHeight

            Rectangle {
                id: batBody
                width: capsule.capsuleWidth
                height: capsule.capsuleHeight
                radius: 4
                color: capsule.trackColor
                border.width: 1
                border.color: capsule.borderColor

                Behavior on color {
                    enabled: !Theme.reduceMotion
                    ColorAnimation { duration: 280 }
                }
                Behavior on border.color {
                    enabled: !Theme.reduceMotion
                    ColorAnimation { duration: 280 }
                }

                // Base layer: text & bolt across the empty/translucent track
                Row {
                    id: baseLabels
                    anchors.centerIn: parent
                    spacing: 1

                    StyledText {
                        text: capsule.clampedPercent
                        font.pixelSize: capsule.labelFontSize
                        font.weight: Font.Bold
                        color: capsule.baseTextColor
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    StyledText {
                        visible: capsule.charging
                        text: "⚡"
                        font.pixelSize: capsule.labelFontSize
                        color: capsule.baseTextColor
                        opacity: capsule.boltPulse
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                // Charge level fill with clipped inverse two-tone text overlay
                Rectangle {
                    id: batFill
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.margins: 1
                    radius: 3
                    clip: true
                    width: Math.max(0, Math.round((parent.width - 2) * (capsule.clampedPercent / 100)))
                    color: capsule.fillColor

                    Behavior on width {
                        enabled: !Theme.reduceMotion
                        NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
                    }
                    Behavior on color {
                        enabled: !Theme.reduceMotion
                        ColorAnimation { duration: 280 }
                    }

                    Row {
                        x: baseLabels.x - batFill.x
                        y: baseLabels.y - batFill.y
                        spacing: 1

                        StyledText {
                            text: capsule.clampedPercent
                            font.pixelSize: capsule.labelFontSize
                            font.weight: Font.Bold
                            color: capsule.fillTextColor
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        StyledText {
                            visible: capsule.charging
                            text: "⚡"
                            font.pixelSize: capsule.labelFontSize
                            color: capsule.fillTextColor
                            opacity: capsule.boltPulse
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }

            // Battery terminal nub on the right
            Rectangle {
                anchors.left: batBody.right
                anchors.leftMargin: 1
                anchors.verticalCenter: batBody.verticalCenter
                width: 2
                height: Math.max(5, Math.round(capsule.capsuleHeight * 0.35))
                radius: 1
                color: capsule.nubColor

                Behavior on color {
                    enabled: !Theme.reduceMotion
                    ColorAnimation { duration: 280 }
                }
            }
        }
    }

    // Sysfs FileViews (zero subprocess overhead)
    FileView {
        id: powerFile
        path: root.sysfsBase + "/power_now"
        preload: true
        watchChanges: false
        onLoaded: {
            const raw = powerFile.text().trim();
            const uw = Number(raw);
            if (raw !== "" && isFinite(uw) && uw >= 0) {
                root.sysfsWatts = uw / 1000000.0;
                root.sysfsPowerOk = true;
            } else {
                root.sysfsPowerOk = false;
            }
        }
        onLoadFailed: {
            root.sysfsPowerOk = false;
        }
    }

    FileView {
        id: statusFile
        path: root.sysfsBase + "/status"
        preload: true
        watchChanges: false
        onLoaded: {
            const raw = statusFile.text().trim();
            if (raw !== "") {
                root.sysfsStatus = raw;
                root.sysfsStatusOk = true;
            } else {
                root.sysfsStatusOk = false;
            }
        }
        onLoadFailed: {
            root.sysfsStatusOk = false;
        }
    }

    FileView {
        id: capacityFile
        path: root.sysfsBase + "/capacity"
        preload: true
        watchChanges: false
        onLoaded: {
            const raw = capacityFile.text().trim();
            const pct = parseInt(raw, 10);
            if (raw !== "" && !isNaN(pct) && pct >= 0) {
                root.sysfsCapacity = Math.min(100, pct);
                root.sysfsCapacityOk = true;
            } else {
                root.sysfsCapacityOk = false;
            }
        }
        onLoadFailed: {
            root.sysfsCapacityOk = false;
        }
    }

    function updateAutoAcOk() {
        root.sysfsAcAutoOk = acFile.hasValue || acadFile.hasValue || ac0File.hasValue;
    }

    FileView {
        id: acCustomFile
        path: root.acCustomPath
        preload: root.acAdapterName !== ""
        watchChanges: false
        onLoaded: {
            const raw = acCustomFile.text().trim();
            if (raw === "0" || raw === "1") {
                root.sysfsAcCustomOnline = (raw === "1");
                root.sysfsAcCustomOk = true;
            } else {
                root.sysfsAcCustomOk = false;
            }
        }
        onLoadFailed: {
            root.sysfsAcCustomOk = false;
        }
    }

    FileView {
        id: acFile
        property bool hasValue: false
        path: root.acAdapterName === "" ? "/sys/class/power_supply/AC/online" : ""
        preload: root.acAdapterName === ""
        watchChanges: false
        onLoaded: {
            const raw = acFile.text().trim();
            if (raw === "0" || raw === "1") {
                root.sysfsAcOnlineAC = (raw === "1");
                hasValue = true;
            } else {
                root.sysfsAcOnlineAC = false;
                hasValue = false;
            }
            root.updateAutoAcOk();
        }
        onLoadFailed: {
            root.sysfsAcOnlineAC = false;
            hasValue = false;
            root.updateAutoAcOk();
        }
    }

    FileView {
        id: acadFile
        property bool hasValue: false
        path: root.acAdapterName === "" ? "/sys/class/power_supply/ACAD/online" : ""
        preload: root.acAdapterName === ""
        watchChanges: false
        onLoaded: {
            const raw = acadFile.text().trim();
            if (raw === "0" || raw === "1") {
                root.sysfsAcOnlineACAD = (raw === "1");
                hasValue = true;
            } else {
                root.sysfsAcOnlineACAD = false;
                hasValue = false;
            }
            root.updateAutoAcOk();
        }
        onLoadFailed: {
            root.sysfsAcOnlineACAD = false;
            hasValue = false;
            root.updateAutoAcOk();
        }
    }

    FileView {
        id: ac0File
        property bool hasValue: false
        path: root.acAdapterName === "" ? "/sys/class/power_supply/AC0/online" : ""
        preload: root.acAdapterName === ""
        watchChanges: false
        onLoaded: {
            const raw = ac0File.text().trim();
            if (raw === "0" || raw === "1") {
                root.sysfsAcOnlineAC0 = (raw === "1");
                hasValue = true;
            } else {
                root.sysfsAcOnlineAC0 = false;
                hasValue = false;
            }
            root.updateAutoAcOk();
        }
        onLoadFailed: {
            root.sysfsAcOnlineAC0 = false;
            hasValue = false;
            root.updateAutoAcOk();
        }
    }

    // Popout-only extra telemetry
    FileView {
        id: voltageFile
        path: root.sysfsBase + "/voltage_now"
        preload: false
        watchChanges: false
        onLoaded: {
            const uv = Number(voltageFile.text().trim());
            if (isFinite(uv) && uv > 0)
                root.voltageVolts = uv / 1000000.0;
        }
    }

    FileView {
        id: energyNowFile
        path: root.sysfsBase + "/energy_now"
        preload: false
        watchChanges: false
        onLoaded: {
            const uwh = Number(energyNowFile.text().trim());
            if (isFinite(uwh) && uwh >= 0)
                root.energyNowWh = uwh / 1000000.0;
        }
    }

    FileView {
        id: energyFullFile
        path: root.sysfsBase + "/energy_full"
        preload: false
        watchChanges: false
        onLoaded: {
            const uwh = Number(energyFullFile.text().trim());
            if (isFinite(uwh) && uwh > 0)
                root.energyFullWh = uwh / 1000000.0;
        }
    }

    FileView {
        id: energyDesignFile
        path: root.sysfsBase + "/energy_full_design"
        preload: false
        watchChanges: false
        onLoaded: {
            const uwh = Number(energyDesignFile.text().trim());
            if (isFinite(uwh) && uwh > 0)
                root.energyDesignWh = uwh / 1000000.0;
        }
    }

    FileView {
        id: cycleCountFile
        path: root.sysfsBase + "/cycle_count"
        preload: false
        watchChanges: false
        onLoaded: {
            const c = parseInt(cycleCountFile.text().trim(), 10);
            if (!isNaN(c) && c >= 0)
                root.cycleCount = c;
        }
    }

    function reloadTelemetry(includeDetails) {
        powerFile.reload();
        statusFile.reload();
        capacityFile.reload();
        if (root.acAdapterName !== "") {
            acCustomFile.reload();
        } else {
            if (acFile.hasValue)
                acFile.reload();
            if (acadFile.hasValue)
                acadFile.reload();
            if (ac0File.hasValue)
                ac0File.reload();
        }
        if (includeDetails) {
            voltageFile.reload();
            energyNowFile.reload();
            energyFullFile.reload();
            energyDesignFile.reload();
            cycleCountFile.reload();
        }
    }

    Timer {
        id: pollTimer
        interval: root.refreshIntervalMs
        repeat: true
        running: root.surfaceLive
        onTriggered: root.reloadTelemetry(root.interactionActive)
    }

    onInteractionActiveChanged: {
        if (root.interactionActive)
            root.reloadTelemetry(true);
    }

    Component.onCompleted: {
        BatteryService.addRef();
        syncPillBackground();
        reloadTelemetry(true);
    }

    Component.onDestruction: {
        BatteryService.removeRef();
    }

    // Compact horizontal pill (used in Notch / top bar)
    horizontalBarPill: Component {
        Row {
            id: pillRow
            spacing: root.capsuleVisible ? Theme.spacingXS : Theme.spacingXXS
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined

            DIcon {
                visible: root.showIcon && !root.capsuleVisible
                anchors.verticalCenter: parent.verticalCenter
                name: root.statusIconName
                size: root.effectiveIconSize
                color: root.statusIconColor
            }

            NumericText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.formattedWatts
                reserveText: (root.showSign ? "-00" : "00") + (root.decimals > 0 ? "." + "0".repeat(root.decimals) : "") + " W"
                font.pixelSize: root.effectiveFontSize
                color: root.valueColor
                horizontalAlignment: Text.AlignRight
            }

            PowerSenseCapsule {
                anchors.verticalCenter: parent.verticalCenter
                active: root.capsuleVisible
                percent: root.batteryPercent
                charging: root.isPluggedOrCharging
                live: root.surfaceLive
                capsuleWidth: 34
                capsuleHeight: 15
            }
        }
    }

    // Compact vertical pill (fallback if placed on a vertical bar)
    verticalBarPill: Component {
        Column {
            spacing: 1
            anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined

            DIcon {
                visible: root.showIcon
                anchors.horizontalCenter: parent.horizontalCenter
                name: root.statusIconName
                size: root.effectiveIconSize
                color: root.statusIconColor
            }

            NumericText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.compactVerticalWatts
                font.pixelSize: Math.max(9, root.effectiveFontSize - 2)
                color: root.valueColor
            }
        }
    }

    // Click popout with detailed battery telemetry
    popoutWidth: 280
    popoutContent: Component {
        PopoutComponent {
            id: popout
            headerText: "Akku-Leistung"
            detailsText: root.statusLabel
            showCloseButton: false

            Component.onCompleted: root.reloadTelemetry(true)

            Column {
                width: parent.width
                spacing: Theme.spacingM

                // Hero readout card
                Rectangle {
                    width: parent.width
                    height: heroCol.implicitHeight + Theme.spacingL * 2
                    radius: Theme.cornerRadius
                    color: Theme.surfaceContainerHigh

                    Column {
                        id: heroCol
                        anchors.centerIn: parent
                        spacing: Theme.spacingXS

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: Theme.spacingS

                            NumericText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.formattedWatts
                                font.pixelSize: 28
                                font.weight: Font.DemiBold
                                color: root.valueColor
                            }

                            PowerSenseCapsule {
                                anchors.verticalCenter: parent.verticalCenter
                                active: true
                                percent: root.batteryPercent
                                charging: root.isPluggedOrCharging
                                live: root.interactionActive
                                capsuleWidth: 46
                                capsuleHeight: 20
                            }
                        }

                        StyledText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: {
                                const time = BatteryService.formatTimeRemaining();
                                if (root.isIdle)
                                    return root.statusLabel;
                                if (time && time !== "Unknown")
                                    return root.statusLabel + " · " + time + " verbleibend";
                                return root.statusLabel;
                            }
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.surfaceVariantText
                        }
                    }
                }

                // 2-column telemetry grid
                Grid {
                    width: parent.width
                    columns: 2
                    rowSpacing: Theme.spacingS
                    columnSpacing: Theme.spacingS

                    component StatTile: Rectangle {
                        required property string label
                        required property string valueText

                        width: (parent.width - Theme.spacingS) / 2
                        height: tileCol.implicitHeight + Theme.spacingM * 2
                        radius: Theme.cornerRadius
                        color: Theme.surfaceContainer

                        Column {
                            id: tileCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Theme.spacingM
                            anchors.rightMargin: Theme.spacingM
                            spacing: 2

                            StyledText {
                                text: parent.parent.label
                                font.pixelSize: Theme.fontSizeSmall - 1
                                color: Theme.surfaceVariantText
                                elide: Text.ElideRight
                                width: parent.width
                            }

                            StyledText {
                                text: parent.parent.valueText
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.Medium
                                color: Theme.surfaceText
                                elide: Text.ElideRight
                                width: parent.width
                            }
                        }
                    }

                    StatTile {
                        label: "Akkustand"
                        valueText: {
                            const pct = root.batteryPercent + "%";
                            if (root.energyNowWh > 0 && root.energyFullWh > 0)
                                return pct + " (" + root.energyNowWh.toFixed(1) + "/" + root.energyFullWh.toFixed(1) + " Wh)";
                            return pct;
                        }
                    }

                    StatTile {
                        label: "Spannung"
                        valueText: root.voltageVolts > 0 ? root.voltageVolts.toFixed(2) + " V" : "—"
                    }

                    StatTile {
                        label: "Strom"
                        valueText: root.currentAmps > 0 ? root.currentAmps.toFixed(2) + " A" : (root.isIdle ? "0.00 A" : "—")
                    }

                    StatTile {
                        label: "Gesundheit"
                        valueText: root.healthPercent > 0 ? root.healthPercent + "%" : BatteryService.batteryHealth
                    }

                    StatTile {
                        label: "Ladezyklen"
                        valueText: root.cycleCount >= 0 ? String(root.cycleCount) : "—"
                    }

                    StatTile {
                        label: "Energieprofil"
                        valueText: root.profileLabel
                    }
                }
            }
        }
    }
}
