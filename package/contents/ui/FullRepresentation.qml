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
    Layout.minimumHeight: implicitHeight
    Layout.preferredHeight: implicitHeight

    // ---- header ----
    RowLayout {
        Layout.fillWidth: true
        Layout.bottomMargin: Kirigami.Units.smallSpacing

        Kirigami.Heading {
            Layout.fillWidth: true
            level: 3
            text: i18n("Ideapad Toolkit")
            elide: Text.ElideRight
        }

        PlasmaComponents3.Label {
            visible: Plasmoid.configuration.showBatteryStatus && applet.batteryCapacity !== ""
            text: applet.batteryStatus
                  ? i18n("Battery %1% · %2", applet.batteryCapacity, applet.batteryStatusName(applet.batteryStatus))
                  : i18n("Battery %1%", applet.batteryCapacity)
            opacity: 0.7
        }
    }

    // ---- messages ----
    Kirigami.InlineMessage {
        Layout.fillWidth: true
        visible: applet.loaded && applet.helperMissing
        type: Kirigami.MessageType.Warning
        text: i18n("The helper is not installed. Run install.sh from the IdeapadToolkit-Plasma folder.")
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

    Item {
        Layout.fillHeight: true
    }
}
