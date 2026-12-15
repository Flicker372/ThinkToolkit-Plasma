/*
 * SPDX-License-Identifier: MIT
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: full

    property var applet

    readonly property bool hasLockedAttr: applet.usbCharging === "locked"
                                          || applet.usbChargingBattery === "locked"
                                          || applet.flipToBoot === "locked"
    readonly property bool hasOtherSection: applet.usbCharging !== ""
                                            || applet.usbChargingBattery !== ""
                                            || applet.flipToBoot !== ""
                                            || (Plasmoid.configuration.showFnLock && applet.fnLock !== "")

    spacing: Kirigami.Units.smallSpacing

    Layout.minimumWidth: Kirigami.Units.gridUnit * 20
    Layout.preferredWidth: Kirigami.Units.gridUnit * 22
    Layout.minimumHeight: Math.min(Kirigami.Units.gridUnit * 16,
                                   topSection.implicitHeight + contentCol.implicitHeight + Kirigami.Units.smallSpacing * 2)
    Layout.preferredHeight: Math.min(Kirigami.Units.gridUnit * 32,
                                     topSection.implicitHeight + contentCol.implicitHeight + Kirigami.Units.smallSpacing * 2)

    ColumnLayout {
        id: topSection
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        // ---- header ----
    RowLayout {
        Layout.fillWidth: true
        Layout.bottomMargin: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Heading {
            Layout.fillWidth: true
            level: 3
            text: applet.laptopModel !== "" ? applet.laptopModel : i18n("Think Toolkit")
            elide: Text.ElideRight
        }

        ColumnLayout {
            visible: applet.cpuShort !== "" || applet.memGb !== "" || applet.biosVersion !== ""
            spacing: 0

            PlasmaComponents3.Label {
                Layout.alignment: Qt.AlignRight
                visible: text !== ""
                font: Kirigami.Theme.smallFont
                opacity: 0.75
                text: {
                    const parts = [];
                    if (applet.cpuShort !== "") parts.push(applet.cpuShort);
                    if (applet.memGb !== "") parts.push(applet.memGb);
                    return parts.join(" · ");
                }
            }

            PlasmaComponents3.Label {
                Layout.alignment: Qt.AlignRight
                visible: text !== ""
                font: Kirigami.Theme.smallFont
                opacity: 0.65
                text: {
                    const parts = [];
                    if (applet.biosVersion !== "") parts.push(i18n("BIOS %1", applet.biosVersion));
                    if (applet.vramGb !== "") parts.push(i18n("VRAM %1", applet.vramGb));
                    return parts.join(" · ");
                }
            }
        }
    }

    // ---- messages ----
    Kirigami.InlineMessage {
        Layout.fillWidth: true
        visible: applet.loaded && applet.helperMissing
        type: Kirigami.MessageType.Warning
        text: i18n("The helper is not installed. Run install.sh from the ThinkToolkit-Plasma folder.")
    }

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        visible: applet.loaded && !applet.helperMissing && !applet.driverPresent
        type: Kirigami.MessageType.Warning
        text: i18n("The ideapad_laptop kernel driver is not loaded. Try: sudo modprobe ideapad_laptop")
    }

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        visible: applet.pendingReboot
        type: Kirigami.MessageType.Information
        text: i18n("BIOS settings have pending changes that require a reboot to take effect.")
    }

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        visible: applet.errorText !== ""
        type: Kirigami.MessageType.Error
        text: applet.errorText
        showCloseButton: true
        // The close button sets visible=false and breaks the binding; restore it.
        onVisibleChanged: {
            if (!visible && applet.errorText !== "") {
                applet.errorText = "";
                visible = Qt.binding(() => applet.errorText !== "");
            }
        }
        }
    }

    PlasmaComponents3.ScrollView {
        id: featureScroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentWidth: availableWidth
        contentHeight: contentCol.implicitHeight
        PlasmaComponents3.ScrollBar.horizontal.policy: PlasmaComponents3.ScrollBar.AlwaysOff

        ColumnLayout {
            id: contentCol
            width: featureScroll.availableWidth
            spacing: Kirigami.Units.smallSpacing

            // ---- power mode ----
    Kirigami.Heading {
        visible: applet.availableProfiles.length > 0
        level: 4
        text: i18n("Power mode")
    }

    RowLayout {
        visible: applet.availableProfiles.length > 0
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: applet.availableProfiles

            PlasmaComponents3.Button {
                required property string modelData

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                checkable: true
                checked: modelData === applet.profile
                display: QQC2.AbstractButton.TextUnderIcon
                icon.name: applet.profileIcon(modelData)
                text: applet.profileName(modelData)

                onClicked: {
                    applet.setProfile(modelData);
                    checked = Qt.binding(() => modelData === applet.profile);
                }
            }
        }
    }

    RowLayout {
        visible: applet.superBoost === "0" || applet.superBoost === "1"
        Layout.fillWidth: true
        Layout.topMargin: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents3.Label {
            Layout.fillWidth: true
            text: i18n("Super Boost (BIOS)")
            elide: Text.ElideRight
        }

        PlasmaComponents3.Button {
            enabled: false
            checkable: true
            checked: applet.superBoost === "1"
            icon.name: "battery-profile-performance-symbolic"
            text: applet.superBoost === "1" ? i18n("Enabled (BIOS)") : i18n("Disabled (BIOS)")
        }
    }

    RowLayout {
        visible: applet.tempSuperBoost !== ""
        Layout.fillWidth: true
        Layout.topMargin: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents3.Label {
            Layout.fillWidth: true
            text: i18n("Power limit tiers")
            elide: Text.ElideRight
        }

        PlasmaComponents3.Label {
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            text: applet.tempSuperBoost !== "0"
                  ? i18n("%1 W active", applet.tempSuperBoost)
                  : i18n("BIOS default")
        }
    }

    Repeater {
        model: applet.tempSuperBoost !== "" ? [["0", "5", "10", "15", "20"], ["25", "30", "40", "45"]] : []

        RowLayout {
            id: tierRow
            required property var modelData

            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: tierRow.modelData

                PlasmaComponents3.Button {
                    required property string modelData

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    checkable: true
                    checked: applet.tempSuperBoost === modelData
                    text: modelData === "0" ? i18n("Default") : i18n("%1 W", modelData)

                    onClicked: {
                        const next = (modelData !== "0" && applet.tempSuperBoost === modelData) ? "0" : modelData;
                        applet.setTempSuperBoost(next);
                        checked = Qt.binding(() => applet.tempSuperBoost === modelData);
                    }
                }
            }
        }
    }

    PlasmaComponents3.Label {
        visible: applet.tempSuperBoost !== ""
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        font: Kirigami.Theme.smallFont
        opacity: 0.7
        text: i18n("Temporarily override STAPM / PPT power limits via ACPI ALIB; 30–45 W switches to Performance mode (resets on reboot or mode switch).")
    }

    // ---- charging mode ----
    Kirigami.Heading {
        visible: applet.availableChargeTypes.length > 0
        Layout.topMargin: Kirigami.Units.smallSpacing
        level: 4
        text: i18n("Battery charging mode")
    }

    RowLayout {
        visible: applet.availableChargeTypes.length > 0
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: applet.availableChargeTypes

            PlasmaComponents3.Button {
                required property string modelData

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                checkable: true
                checked: modelData === applet.chargeType
                display: QQC2.AbstractButton.TextUnderIcon
                icon.name: applet.chargeIcon(modelData)
                text: applet.chargeName(modelData)

                onClicked: {
                    applet.setChargeType(modelData);
                    checked = Qt.binding(() => modelData === applet.chargeType);
                }
            }
        }
    }

    PlasmaComponents3.Label {
        Layout.fillWidth: true
        visible: text !== ""
        wrapMode: Text.WordWrap
        font: Kirigami.Theme.smallFont
        opacity: 0.7
        text: {
            switch (applet.chargeType) {
            case "Long_Life": return i18n("The battery stops charging at about 60–80% to extend its lifespan.");
            case "Fast": return i18n("Charges faster, but may increase battery wear.");
            default: return "";
            }
        }
    }

    PlasmaComponents3.Label {
        Layout.fillWidth: true
        visible: Plasmoid.configuration.showBatteryStatus && applet.batteryCapacity !== ""
        wrapMode: Text.WordWrap
        font: Kirigami.Theme.smallFont
        opacity: 0.7
        text: {
            let line = applet.batteryStatus
                       ? i18n("Battery %1% · %2", applet.batteryCapacity, applet.batteryStatusName(applet.batteryStatus))
                       : i18n("Battery %1%", applet.batteryCapacity);
            if (applet.batteryPowerW !== "") {
                line += " · " + i18n("%1 W", applet.batteryPowerW);
            }
            return line;
        }
    }

    PlasmaComponents3.Label {
        Layout.fillWidth: true
        visible: text !== ""
        wrapMode: Text.WordWrap
        font: Kirigami.Theme.smallFont
        opacity: 0.7
        text: {
            const parts = [];
            if (applet.batteryHealthPct !== "") {
                if (applet.batteryFullWh !== "" && applet.batteryDesignWh !== "") {
                    parts.push(i18n("Battery health %1% (%2 / %3 Wh)",
                                    applet.batteryHealthPct, applet.batteryFullWh, applet.batteryDesignWh));
                } else {
                    parts.push(i18n("Battery health %1%", applet.batteryHealthPct));
                }
            }
            if (applet.batteryCycles !== "") {
                parts.push(i18n("Cycles: %1", applet.batteryCycles));
            }
            return parts.join(" · ");
        }
    }

    // ---- fan control ----
    Kirigami.InlineMessage {
        Layout.fillWidth: true
        Layout.topMargin: Kirigami.Units.smallSpacing
        visible: applet.loaded && Plasmoid.configuration.enableEcFanControl && !applet.fanIoAvailable
        type: Kirigami.MessageType.Information
        text: applet.fanIoReason
              ? i18n("EC fan control unavailable: %1", applet.fanIoReason)
              : i18n("EC fan control is unavailable (/dev/port cannot be accessed).")
    }

    RowLayout {
        visible: Plasmoid.configuration.enableEcFanControl && applet.fanIoAvailable
        Layout.topMargin: Kirigami.Units.smallSpacing
        Layout.fillWidth: true

        Kirigami.Heading {
            Layout.fillWidth: true
            level: 4
            text: i18n("Fan control")
        }

        PlasmaComponents3.Label {
            opacity: 0.75
            font: Kirigami.Theme.smallFont
            text: {
                const tempPart = applet.cpuTempC > 0 ? i18n("CPU %1 °C", Math.round(applet.cpuTempC)) + " · " : "";
                const fanPart = applet.fanControlMode === "auto"
                                ? i18n("BIOS auto")
                                : i18n("%1 RPM", applet.targetFanRpm);
                return tempPart + fanPart;
            }
        }
    }

    RowLayout {
        visible: Plasmoid.configuration.enableEcFanControl && applet.fanIoAvailable
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents3.Button {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            checkable: true
            checked: applet.fanControlMode === "auto"
            text: i18n("Auto (BIOS)")
            onClicked: {
                applet.setFanAuto();
                checked = Qt.binding(() => applet.fanControlMode === "auto");
            }
        }

        PlasmaComponents3.Button {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            checkable: true
            checked: applet.fanControlMode === "curve"
            text: i18n("Temp curve")
            onClicked: {
                applet.startFanCurve();
                checked = Qt.binding(() => applet.fanControlMode === "curve");
            }
        }

        PlasmaComponents3.Button {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            checkable: true
            checked: applet.fanControlMode === "manual"
            text: i18n("Manual")
            onClicked: {
                applet.setFanManual(Math.round(fanSlider.value));
                checked = Qt.binding(() => applet.fanControlMode === "manual");
            }
        }
    }

    RowLayout {
        visible: Plasmoid.configuration.enableEcFanControl
                 && applet.fanIoAvailable
                 && applet.fanControlMode === "manual"
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents3.Slider {
            id: fanSlider
            Layout.fillWidth: true
            from: 1000
            to: Plasmoid.configuration.maxFanRpm
            stepSize: 100
            value: applet.manualFanRpm
            onPressedChanged: {
                if (!pressed) {
                    applet.setFanManual(Math.round(value));
                    value = Qt.binding(() => applet.manualFanRpm);
                }
            }
        }

        PlasmaComponents3.Label {
            Layout.minimumWidth: Kirigami.Units.gridUnit * 4
            horizontalAlignment: Text.AlignRight
            text: i18n("%1 RPM", Math.round(fanSlider.value))
        }

        PlasmaComponents3.Button {
            text: i18n("Max")
            onClicked: {
                applet.setFanManual(Plasmoid.configuration.maxFanRpm);
            }
        }
    }

    PlasmaComponents3.Label {
        Layout.fillWidth: true
        visible: Plasmoid.configuration.enableEcFanControl
                 && applet.fanIoAvailable
                 && applet.fanControlMode === "curve"
        wrapMode: Text.WordWrap
        font: Kirigami.Theme.smallFont
        opacity: 0.7
        text: i18n("Following curve (safety max speed at %1 °C). Edit points in Configure Think Toolkit.",
                   Plasmoid.configuration.safetyTemp)
    }

    // ---- other ----
    RowLayout {
        visible: full.hasOtherSection
        Layout.topMargin: Kirigami.Units.smallSpacing
        Layout.fillWidth: true

        Kirigami.Heading {
            Layout.fillWidth: true
            level: 4
            text: i18n("Other")
        }

        PlasmaComponents3.ToolButton {
            visible: full.hasLockedAttr
            icon.name: "unlock"
            text: i18n("Read")
            onClicked: applet.unlockPrivilegedStatus()
        }
    }

    PlasmaComponents3.Switch {
        visible: applet.flipToBoot !== ""
        enabled: applet.flipToBoot !== "locked"
        Layout.fillWidth: true
        text: i18n("Flip to Boot")
        checked: applet.flipToBoot === "1"
        onToggled: {
            applet.setFlipToBoot(checked);
            checked = Qt.binding(() => applet.flipToBoot === "1");
        }
    }

    PlasmaComponents3.Label {
        visible: applet.flipToBoot !== ""
        Layout.fillWidth: true
        Layout.leftMargin: Kirigami.Units.gridUnit * 2
        wrapMode: Text.WordWrap
        font: Kirigami.Theme.smallFont
        opacity: 0.7
        text: i18n("Automatically power on when opening the laptop lid.")
    }

    PlasmaComponents3.Switch {
        visible: applet.usbCharging !== ""
        enabled: applet.usbCharging !== "locked"
        Layout.fillWidth: true
        text: i18n("Always on USB")
        checked: applet.usbCharging === "1"
        onToggled: {
            applet.setUsbCharging(checked);
            checked = Qt.binding(() => applet.usbCharging === "1");
        }
    }

    PlasmaComponents3.Label {
        visible: applet.usbCharging !== ""
        Layout.fillWidth: true
        Layout.leftMargin: Kirigami.Units.gridUnit * 2
        wrapMode: Text.WordWrap
        font: Kirigami.Theme.smallFont
        opacity: 0.7
        text: i18n("Charge USB devices while the laptop is asleep or turned off.")
    }

    PlasmaComponents3.Switch {
        visible: applet.usbChargingBattery !== ""
        enabled: applet.usbCharging === "1"
                 && applet.usbChargingBattery !== "locked"
                 && !applet.usbChargingBatteryReadOnly
        Layout.fillWidth: true
        text: applet.usbChargingBatteryReadOnly
              ? i18n("Always on USB on battery (BIOS read-only)")
              : i18n("Always on USB on battery")
        checked: applet.usbChargingBattery === "1"
        onToggled: {
            applet.setUsbChargingBattery(checked);
            checked = Qt.binding(() => applet.usbChargingBattery === "1");
        }
    }

    PlasmaComponents3.Label {
        visible: applet.usbChargingBattery !== ""
        Layout.fillWidth: true
        Layout.leftMargin: Kirigami.Units.gridUnit * 2
        wrapMode: Text.WordWrap
        font: Kirigami.Theme.smallFont
        opacity: 0.7
        text: i18n("Allow USB charging even when running on battery power.")
    }

    PlasmaComponents3.Switch {
        visible: Plasmoid.configuration.showFnLock && applet.fnLock !== ""
        Layout.fillWidth: true
        text: i18n("Fn lock")
        checked: applet.fnLock === "1"
        onToggled: {
            applet.setFnLock(checked);
            checked = Qt.binding(() => applet.fnLock === "1");
        }
    }

            PlasmaComponents3.Label {
                visible: Plasmoid.configuration.showFnLock && applet.fnLock !== ""
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.gridUnit * 2
                wrapMode: Text.WordWrap
                font: Kirigami.Theme.smallFont
                opacity: 0.7
                text: i18n("Switch F1–F12 between hotkeys and standard function keys (same as Fn+Esc).")
            }
        }
    }
}
