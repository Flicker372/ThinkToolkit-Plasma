/*
 * Ideapad Toolkit for KDE Plasma 6
 * SPDX-License-Identifier: MIT
 */
import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property string helperPath: "/usr/local/libexec/ideapad-toolkit-helper"

    // ---- hardware state (filled from `ideapad-toolkit-helper status`) ----
    property bool loaded: false
    property bool helperMissing: false
    property bool driverPresent: true
    property string profile: ""
    property var profileChoices: []
    property string chargeType: ""
    property var chargeTypeChoices: []
    property string usbCharging: ""
    property string fnLock: ""
    property string batteryCapacity: ""
    property string batteryStatus: ""
    property string errorText: ""
    property int pendingWrites: 0

    // Charging modes in the order the original Windows app shows them.
    readonly property var chargeOrder: ["Standard", "Long_Life", "Fast"]
    readonly property var availableChargeTypes: chargeOrder.filter(c => chargeTypeChoices.indexOf(c) !== -1)
    // "custom" is a read-only state reported by some firmwares.
    readonly property var availableProfiles: profileChoices.filter(p => p !== "custom")

    function profileIcon(p) {
        switch (p) {
        case "low-power":
        case "quiet":
        case "cool":
            return "battery-profile-powersave-symbolic";
        case "performance":
        case "balanced-performance":
            return "battery-profile-performance-symbolic";
        default:
            return "battery-profile-balanced-symbolic";
        }
    }

    function profileName(p) {
        switch (p) {
        case "low-power": return i18n("Battery saving");
        case "balanced": return i18n("Intelligent cooling");
        case "performance": return i18n("Extreme performance");
        case "quiet": return i18n("Quiet");
        case "cool": return i18n("Cool");
        case "balanced-performance": return i18n("Balanced performance");
        case "custom": return i18n("Custom");
        default: return p;
        }
    }

    function chargeIcon(c) {
        switch (c) {
        case "Fast": return "battery-full-charging-symbolic";
        case "Long_Life": return "security-high-symbolic";
        default: return "battery-good-symbolic";
        }
    }

    function chargeName(c) {
        switch (c) {
        case "Standard": return i18n("Normal");
        case "Long_Life": return i18n("Conservation");
        case "Fast": return i18n("Rapid charging");
        default: return c;
        }
    }

    function batteryStatusName(s) {
        switch (s) {
        case "Charging": return i18n("Charging");
        case "Discharging": return i18n("Discharging");
        case "Full": return i18n("Fully charged");
        case "Not charging": return i18n("Not charging");
        default: return s;
        }
    }

    // ---- command execution ----
    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        property var callbacks: ({})

        onNewData: (sourceName, data) => {
            const cb = callbacks[sourceName];
            delete callbacks[sourceName];
            disconnectSource(sourceName);
            if (cb) {
                cb(data["exit code"], data["stdout"] || "", data["stderr"] || "");
            }
        }

        function run(cmd, cb) {
            callbacks[cmd] = cb;
            connectSource(cmd);
        }
    }

    function parseStatus(stdout) {
        const map = {};
        stdout.split("\n").forEach(line => {
            const i = line.indexOf("=");
            if (i > 0) {
                map[line.slice(0, i)] = line.slice(i + 1).trim();
            }
        });
        const words = s => (s || "").split(/\s+/).filter(w => w.length > 0);

        driverPresent = map["driver"] === "1";
        profile = map["profile"] || "";
        profileChoices = words(map["profile_choices"]);
        chargeType = map["charge_type"] || "";
        chargeTypeChoices = words(map["charge_type_choices"]);
        usbCharging = map["usb_charging"] || "";
        fnLock = map["fn_lock"] || "";
        batteryCapacity = map["battery_capacity"] || "";
        batteryStatus = map["battery_status"] || "";
    }

    function refresh() {
        executable.run(helperPath + " status", (code, stdout, stderr) => {
            loaded = true;
            if (code === 127 || code === 126) {
                helperMissing = true;
                return;
            }
            helperMissing = false;
            // Don't overwrite optimistic UI state while a write is in flight.
            if (pendingWrites > 0) {
                return;
            }
            parseStatus(stdout);
        });
    }

    function applySetting(command, value, optimisticUpdate) {
        if (!/^[A-Za-z0-9_-]+$/.test(value)) {
            return;
        }
        errorText = "";
        optimisticUpdate();
        pendingWrites++;
        executable.run("pkexec " + helperPath + " " + command + " " + value, (code, stdout, stderr) => {
            pendingWrites--;
            if (code !== 0) {
                if (code === 126) {
                    errorText = i18n("Authentication was cancelled.");
                } else {
                    errorText = stderr.trim() || i18n("Command failed (exit code %1).", code);
                }
            }
            refresh();
        });
    }

    function setProfile(p) {
        if (p !== profile) {
            applySetting("set-profile", p, () => { profile = p; });
        }
    }

    function setChargeType(c) {
        if (c !== chargeType) {
            applySetting("set-charge", c, () => { chargeType = c; });
        }
    }

    function setUsbCharging(on) {
        const v = on ? "1" : "0";
        applySetting("set-usb-charging", v, () => { usbCharging = v; });
    }

    function setFnLock(on) {
        const v = on ? "1" : "0";
        applySetting("set-fn-lock", v, () => { fnLock = v; });
    }

    function cycleProfile() {
        const list = availableProfiles;
        if (list.length === 0) {
            return;
        }
        const next = list[(list.indexOf(profile) + 1) % list.length];
        setProfile(next);
    }

    Timer {
        interval: root.expanded ? 2000 : 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    onExpandedChanged: {
        if (expanded) {
            refresh();
        }
    }

    // ---- appearance ----
    Plasmoid.icon: profile ? profileIcon(profile) : "battery-profile-balanced-symbolic"
    Plasmoid.status: PlasmaCore.Types.ActiveStatus

    toolTipMainText: i18n("Ideapad Toolkit")
    toolTipSubText: {
        if (helperMissing) {
            return i18n("Helper not installed");
        }
        const parts = [];
        if (profile) {
            parts.push(i18n("Power mode: %1", profileName(profile)));
        }
        if (chargeType) {
            parts.push(i18n("Charging: %1", chargeName(chargeType)));
        }
        if (parts.length > 0) {
            parts.push(i18n("Middle-click to switch power mode"));
        }
        return parts.join("\n");
    }

    switchWidth: Kirigami.Units.gridUnit * 14
    switchHeight: Kirigami.Units.gridUnit * 12

    compactRepresentation: CompactRepresentation {
        applet: root
    }

    fullRepresentation: FullRepresentation {
        applet: root
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh")
            icon.name: "view-refresh"
            onTriggered: root.refresh()
        }
    ]
}
