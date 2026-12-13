/*
 * SPDX-License-Identifier: MIT
 */
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: configPage

    property alias cfg_pollIntervalSeconds: pollSpinBox.value
    property alias cfg_showBatteryStatus: showBatteryCheck.checked
    property alias cfg_showChargeBadge: showBadgeCheck.checked
    property alias cfg_showFnLock: showFnLockCheck.checked
    property alias cfg_showProfileOsd: showOsdCheck.checked

    Kirigami.FormLayout {
        QQC2.SpinBox {
            id: pollSpinBox
            Kirigami.FormData.label: i18n("Background refresh interval (seconds):")
            from: 2
            to: 300
            stepSize: 1
        }

        QQC2.CheckBox {
            id: showBatteryCheck
            Kirigami.FormData.label: i18n("Appearance:")
            text: i18n("Show battery percentage and status in popup")
        }

        QQC2.CheckBox {
            id: showBadgeCheck
            text: i18n("Show charging mode badge on panel icon")
        }

        QQC2.CheckBox {
            id: showFnLockCheck
            text: i18n("Show Fn lock switch")
        }

        QQC2.CheckBox {
            id: showOsdCheck
            text: i18n("Show center-screen OSD when power mode changes (Fn+Q)")
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.75
            text: i18n("Autostart, tray visibility and language are managed by KDE Plasma: keep this widget enabled in System Tray Settings, and change language in KDE Regional Settings.")
        }
    }
}
