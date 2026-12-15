/*
 * Centered on-screen display (OSD) for power mode changes (e.g. Fn+Q).
 * Uses PlasmaCore.Dialog so background translucency, contrast and blur
 * automatically follow KDE's compositor / desktop theme settings.
 * SPDX-License-Identifier: MIT
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Window

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import org.kde.layershell as LayerShellQt

PlasmaCore.Dialog {
    id: osdWindow

    property var applet

    property string currentProfile: ""
    property string iconName: "battery-profile-balanced-symbolic"
    property string titleText: ""
    property string subtitleText: ""
    property color accentColor: Kirigami.Theme.textColor

    visible: false
    type: PlasmaCore.Dialog.OnScreenDisplay
    location: PlasmaCore.Types.Floating
    backgroundHints: PlasmaCore.Dialog.StandardBackground
    outputOnly: true
    hideOnWindowDeactivate: false

    LayerShellQt.Window.layer: LayerShellQt.Window.LayerOverlay
    LayerShellQt.Window.anchors: LayerShellQt.Window.AnchorNone
    LayerShellQt.Window.keyboardInteractivity: LayerShellQt.Window.KeyboardInteractivityNone
    LayerShellQt.Window.wantsToBeOnActiveScreen: true
    LayerShellQt.Window.activateOnShow: false
    LayerShellQt.Window.scope: "osd"

    x: Math.round((Screen.width - width) / 2)
    y: Math.round((Screen.height - height) / 2)

    function profileColor(p) {
        switch (p) {
        case "low-power":
        case "quiet":
        case "cool":
            return Kirigami.Theme.positiveTextColor;
        case "performance":
        case "balanced-performance":
            return (applet && (applet.superBoost === "1" || parseInt(applet.tempSuperBoost, 10) >= 30))
                   ? Kirigami.Theme.negativeTextColor
                   : Kirigami.Theme.neutralTextColor;
        default:
            return Kirigami.Theme.highlightColor;
        }
    }

    function showProfile(p) {
        if (!applet || !p) {
            return;
        }
        currentProfile = p;
        iconName = applet.profileIcon(p);
        titleText = applet.profileName(p);
        const w = parseInt(applet.tempSuperBoost, 10);
        if (w > 0) {
            subtitleText = (p === "performance" && w >= 30)
                           ? i18n("Super Boost (%1 W)", applet.tempSuperBoost)
                           : i18n("Power limit %1 W", applet.tempSuperBoost);
        } else if (p === "performance" && applet.superBoost === "1") {
            subtitleText = "Super Boost";
        } else {
            subtitleText = "";
        }
        accentColor = profileColor(p);

        hideAnim.stop();
        opacity = 1.0;
        visible = true;
        hideAnim.restart();
    }

    function showFnLock(enabled) {
        iconName = enabled ? "object-locked-symbolic" : "object-unlocked-symbolic";
        titleText = enabled ? i18n("Fn lock enabled") : i18n("Fn lock disabled");
        subtitleText = enabled ? i18n("F1–F12 function keys") : i18n("F1–F12 hotkeys");
        accentColor = enabled ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.textColor;

        hideAnim.stop();
        opacity = 1.0;
        visible = true;
        hideAnim.restart();
    }

    mainItem: Item {
        implicitWidth: Math.max(Kirigami.Units.gridUnit * 10, osdContent.implicitWidth + Kirigami.Units.largeSpacing * 2)
        implicitHeight: osdContent.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: osdContent
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing

            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Kirigami.Units.smallSpacing
                implicitWidth: Kirigami.Units.iconSizes.huge
                implicitHeight: Kirigami.Units.iconSizes.huge

                Kirigami.Icon {
                    anchors.fill: parent
                    source: osdWindow.iconName
                    color: osdWindow.accentColor
                    isMask: true
                }
            }

            Kirigami.Heading {
                Layout.alignment: Qt.AlignHCenter
                Layout.leftMargin: Kirigami.Units.smallSpacing
                Layout.rightMargin: Kirigami.Units.smallSpacing
                level: 3
                text: osdWindow.titleText
                horizontalAlignment: Text.AlignHCenter
            }

            PlasmaComponents3.Label {
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: Kirigami.Units.smallSpacing
                visible: osdWindow.subtitleText !== ""
                font: Kirigami.Theme.smallFont
                opacity: 0.75
                text: osdWindow.subtitleText
            }
        }

        SequentialAnimation {
            id: hideAnim
            PauseAnimation { duration: 1500 }
            NumberAnimation {
                target: osdWindow
                property: "opacity"
                from: 1.0
                to: 0.0
                duration: Kirigami.Units.longDuration
                easing.type: Easing.InQuad
            }
            ScriptAction {
                script: {
                    osdWindow.visible = false;
                    osdWindow.opacity = 1.0;
                }
            }
        }
    }
}
