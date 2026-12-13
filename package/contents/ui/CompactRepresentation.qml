/*
 * SPDX-License-Identifier: MIT
 */
import QtQuick

import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

MouseArea {
    id: compact

    property var applet
    property bool wasExpanded: false

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton

    onPressed: mouse => {
        wasExpanded = applet.expanded;
    }

    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton) {
            applet.cycleProfile();
        } else {
            applet.expanded = !wasExpanded;
        }
    }

    Kirigami.Icon {
        id: mainIcon
        anchors.fill: parent
        source: applet.profile ? applet.profileIcon(applet.profile) : "battery-profile-balanced-symbolic"
        active: compact.containsMouse
    }

    // Small badge for non-default charging modes (rapid / conservation).
    Rectangle {
        visible: Plasmoid.configuration.showChargeBadge
                 && (applet.chargeType === "Fast" || applet.chargeType === "Long_Life")
        width: Math.round(Math.min(compact.width, compact.height) * 0.5)
        height: width
        radius: width / 2
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        color: Kirigami.Theme.backgroundColor

        Kirigami.Icon {
            anchors.fill: parent
            anchors.margins: 1
            source: applet.chargeIcon(applet.chargeType)
            color: applet.chargeType === "Fast" ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.positiveTextColor
            isMask: true
        }
    }
}
