/*
 * SPDX-License-Identifier: MIT
 */
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: fanConfigPage

    property alias cfg_enableEcFanControl: enableFanCheck.checked
    property alias cfg_maxFanRpm: maxRpmSpin.value
    property alias cfg_safetyTemp: safetyTempSpin.value
    property alias cfg_upHysteresisRpm: upHystSpin.value
    property alias cfg_downHysteresisRpm: downHystSpin.value
    property alias cfg_upMinIntervalSec: upIntSpin.value
    property alias cfg_downMinIntervalSec: downIntSpin.value
    property alias cfg_fanKeepAliveSec: keepAliveSpin.value
    property string cfg_fanCurve: "30:35,50:50,60:65,70:80,80:95,90:100"

    property var points: [
        { t: 30, s: 35 },
        { t: 50, s: 50 },
        { t: 60, s: 65 },
        { t: 70, s: 80 },
        { t: 80, s: 95 },
        { t: 90, s: 100 }
    ]
    property bool loading: false

    function loadCurve(str) {
        loading = true;
        const parsed = [];
        (str || "").split(",").forEach(part => {
            const kv = part.split(":");
            if (kv.length === 2) {
                const t = parseInt(kv[0], 10);
                const s = parseInt(kv[1], 10);
                if (!isNaN(t) && !isNaN(s)) {
                    parsed.push({ t: Math.max(20, Math.min(100, t)), s: Math.max(0, Math.min(100, s)) });
                }
            }
        });
        if (parsed.length === 6) {
            points = parsed;
        }
        loading = false;
    }

    function savePoints() {
        if (loading) {
            return;
        }
        cfg_fanCurve = points.map(p => p.t + ":" + p.s).join(",");
    }

    function applyPreset(list) {
        points = list;
        savePoints();
    }

    Component.onCompleted: loadCurve(cfg_fanCurve)
    onCfg_fanCurveChanged: {
        const current = points.map(p => p.t + ":" + p.s).join(",");
        if (cfg_fanCurve !== current) {
            loadCurve(cfg_fanCurve);
        }
    }

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: enableFanCheck
            Kirigami.FormData.label: i18n("EC fan control:")
            text: i18n("Enable ThinkBook EC port fan control (0x68/0x6C)")
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            opacity: 0.75
            text: i18n("Direct EC port control is verified on ThinkBook 15 G3 ACL and 16p series. Other models may use different EC registers.")
        }

        QQC2.SpinBox {
            id: maxRpmSpin
            enabled: enableFanCheck.checked
            Kirigami.FormData.label: i18n("Max fan speed (RPM):")
            from: 2000
            to: 6500
            stepSize: 100
        }

        QQC2.SpinBox {
            id: safetyTempSpin
            enabled: enableFanCheck.checked
            Kirigami.FormData.label: i18n("Safety max-speed temp (°C):")
            from: 75
            to: 105
            stepSize: 1
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Temperature curve (6 points)")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Presets:")
            enabled: enableFanCheck.checked
            spacing: Kirigami.Units.smallSpacing

            QQC2.Button {
                text: i18n("Balanced")
                onClicked: fanConfigPage.applyPreset([
                    { t: 30, s: 35 }, { t: 50, s: 50 }, { t: 60, s: 65 },
                    { t: 70, s: 80 }, { t: 80, s: 95 }, { t: 90, s: 100 }
                ])
            }
            QQC2.Button {
                text: i18n("Quiet")
                onClicked: fanConfigPage.applyPreset([
                    { t: 40, s: 25 }, { t: 55, s: 35 }, { t: 65, s: 50 },
                    { t: 75, s: 70 }, { t: 85, s: 90 }, { t: 92, s: 100 }
                ])
            }
            QQC2.Button {
                text: i18n("Full speed")
                onClicked: fanConfigPage.applyPreset([
                    { t: 30, s: 100 }, { t: 50, s: 100 }, { t: 60, s: 100 },
                    { t: 70, s: 100 }, { t: 80, s: 100 }, { t: 90, s: 100 }
                ])
            }
        }

        Repeater {
            model: 6

            RowLayout {
                required property int index
                enabled: enableFanCheck.checked
                Kirigami.FormData.label: i18n("Point %1:", index + 1)
                spacing: Kirigami.Units.smallSpacing

                QQC2.SpinBox {
                    from: 20
                    to: 100
                    value: fanConfigPage.points[index].t
                    textFromValue: (v) => v + " °C"
                    valueFromText: (txt) => parseInt(txt, 10)
                    onValueModified: {
                        const copy = fanConfigPage.points.slice();
                        copy[index] = { t: value, s: copy[index].s };
                        fanConfigPage.points = copy;
                        fanConfigPage.savePoints();
                    }
                }

                QQC2.Label {
                    text: "→"
                }

                QQC2.SpinBox {
                    from: 0
                    to: 100
                    stepSize: 5
                    value: fanConfigPage.points[index].s
                    textFromValue: (v) => v + " %"
                    valueFromText: (txt) => parseInt(txt, 10)
                    onValueModified: {
                        const copy = fanConfigPage.points.slice();
                        copy[index] = { t: copy[index].t, s: value };
                        fanConfigPage.points = copy;
                        fanConfigPage.savePoints();
                    }
                }
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Hysteresis (anti-oscillation)")
        }

        QQC2.SpinBox {
            id: upHystSpin
            enabled: enableFanCheck.checked
            Kirigami.FormData.label: i18n("Ramp-up min delta (RPM):")
            from: 100
            to: 2000
            stepSize: 100
        }

        QQC2.SpinBox {
            id: downHystSpin
            enabled: enableFanCheck.checked
            Kirigami.FormData.label: i18n("Ramp-down min delta (RPM):")
            from: 100
            to: 3000
            stepSize: 100
        }

        QQC2.SpinBox {
            id: upIntSpin
            enabled: enableFanCheck.checked
            Kirigami.FormData.label: i18n("Ramp-up min interval (s):")
            from: 2
            to: 120
        }

        QQC2.SpinBox {
            id: downIntSpin
            enabled: enableFanCheck.checked
            Kirigami.FormData.label: i18n("Ramp-down min interval (s):")
            from: 5
            to: 300
        }

        QQC2.SpinBox {
            id: keepAliveSpin
            enabled: enableFanCheck.checked
            Kirigami.FormData.label: i18n("Keep-alive rewrite interval (s, 0=off):")
            from: 0
            to: 60
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            opacity: 0.75
            text: i18n("Some ThinkBook models (such as 15 G3 ACL) revert fan speed to BIOS auto after ~10–15 s unless refreshed periodically. Set 5 s to keep speed locked; set 0 on models that dip on rewrite.")
        }
    }
}
