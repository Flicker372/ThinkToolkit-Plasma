/*
 * Think Toolkit for KDE Plasma 6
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

    readonly property string helperPath: "/usr/local/libexec/think-toolkit-helper"

    // ---- hardware state (filled from `think-toolkit-helper status`) ----
    property bool loaded: false
    property bool helperMissing: false
    property bool driverPresent: true
    property string profile: ""
    property var profileChoices: []
    property string chargeType: ""
    property var chargeTypeChoices: []
    property string usbCharging: ""
    property string usbChargingBattery: ""
    property bool usbChargingBatteryReadOnly: false
    property string fnLock: ""
    property string flipToBoot: ""
    property string superBoost: ""
    property string tempSuperBoost: ""
    property bool pendingReboot: false
    property string laptopModel: ""
    property string biosVersion: ""
    property string cpuShort: ""
    property string memGb: ""
    property string vramGb: ""
    property string batteryCapacity: ""
    property string batteryStatus: ""
    property string batteryCycles: ""
    property string batteryPowerW: ""
    property string batteryHealthPct: ""
    property string batteryFullWh: ""
    property string batteryDesignWh: ""
    property real cpuTempC: 0
    property bool fanIoAvailable: false
    property string fanIoReason: ""
    property string fanControlMode: "auto" // "auto" | "curve" | "manual"
    property int manualFanRpm: 3000
    property int targetFanRpm: 0
    property int lastWrittenFanRpm: -1
    property double lastFanWriteMs: 0
    property bool fanWriteInFlight: false
    property int queuedFanRpm: -1
    property double lastLocalProfileWriteMs: 0
    property double lastLocalFnWriteMs: 0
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

    PowerModeOsd {
        id: powerModeOsd
        applet: root
    }

    P5Support.DataSource {
        id: profileWatcher
        engine: "executable"
        connectedSources: []
        property string activeSource: ""

        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            activeSource = "";
            const out = (data["stdout"] || "").trim();
            const exitCode = data["exit code"];
            out.split("\n").forEach(line => {
                const idx = line.indexOf("=");
                if (idx <= 0) {
                    return;
                }
                const key = line.slice(0, idx).trim();
                const val = line.slice(idx + 1).trim();
                if (key === "profile" && val !== "" && val !== root.profile) {
                    root.profile = val;
                    if (Plasmoid.configuration.showProfileOsd
                        && (Date.now() - root.lastLocalProfileWriteMs >= 1500)) {
                        powerModeOsd.showProfile(val);
                    }
                } else if (key === "fn_lock" && (val === "0" || val === "1") && val !== root.fnLock) {
                    root.fnLock = val;
                    if (Plasmoid.configuration.showProfileOsd
                        && (Date.now() - root.lastLocalFnWriteMs >= 1500)) {
                        powerModeOsd.showFnLock(val === "1");
                    }
                }
            });
            if (exitCode === 0 && Plasmoid.configuration.showProfileOsd && !root.helperMissing) {
                watcherRestartTimer.restart();
            }
        }

        function ensureRunning() {
            if (activeSource !== "" || !root.loaded || root.helperMissing
                || (root.profile === "" && root.fnLock === "") || !Plasmoid.configuration.showProfileOsd) {
                return;
            }
            const cmd = root.helperPath + " watch-events "
                        + (root.profile || "-") + " " + (root.fnLock || "-");
            activeSource = cmd;
            connectSource(cmd);
        }

        function stop() {
            watcherRestartTimer.stop();
            if (activeSource !== "") {
                disconnectSource(activeSource);
                activeSource = "";
            }
        }
    }

    Timer {
        id: watcherRestartTimer
        interval: 50
        repeat: false
        onTriggered: profileWatcher.ensureRunning()
    }

    Connections {
        target: Plasmoid.configuration
        function onShowProfileOsdChanged() {
            if (Plasmoid.configuration.showProfileOsd) {
                profileWatcher.ensureRunning();
            } else {
                profileWatcher.stop();
            }
        }
    }

    Component.onDestruction: profileWatcher.stop()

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
        if (map["usb_charging"] !== "locked" || usbCharging === "" || usbCharging === "locked") {
            usbCharging = map["usb_charging"] || "";
        }
        if (map["usb_charging_battery"] !== "locked" || usbChargingBattery === "" || usbChargingBattery === "locked") {
            usbChargingBattery = map["usb_charging_battery"] || "";
        }
        fnLock = map["fn_lock"] || "";
        if (map["flip_to_boot"] !== "locked" || flipToBoot === "" || flipToBoot === "locked") {
            flipToBoot = map["flip_to_boot"] || "";
        }
        superBoost = map["super_boost"] || "";
        tempSuperBoost = map["temp_super_boost"] || "";
        pendingReboot = map["pending_reboot"] === "1";
        laptopModel = map["laptop_model"] || "";
        biosVersion = map["bios_version"] || "";
        cpuShort = map["cpu_short"] || "";
        memGb = map["mem_gb"] || "";
        vramGb = map["vram_gb"] || "";
        batteryCapacity = map["battery_capacity"] || "";
        batteryStatus = map["battery_status"] || "";
        batteryCycles = map["battery_cycles"] || "";
        batteryPowerW = map["battery_power_w"] || "";
        batteryHealthPct = map["battery_health_pct"] || "";
        batteryFullWh = map["battery_full_wh"] || "";
        batteryDesignWh = map["battery_design_wh"] || "";

        const mc = parseInt(map["cpu_temp_mc"] || "", 10);
        cpuTempC = isNaN(mc) ? 0 : (mc / 1000.0);
        fanIoAvailable = map["fan_io_available"] === "1";
        fanIoReason = map["fan_io_reason"] || "";

        if (fanControlMode === "curve" && Plasmoid.configuration.enableEcFanControl && fanIoAvailable) {
            evaluateFanCurve();
        }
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
            if (Plasmoid.configuration.showProfileOsd) {
                profileWatcher.ensureRunning();
            } else {
                profileWatcher.stop();
            }
        });
    }

    function unlockPrivilegedStatus() {
        errorText = "";
        executable.run("pkexec " + helperPath + " status", (code, stdout, stderr) => {
            if (code === 0) {
                parseStatus(stdout);
            } else if (code === 126) {
                errorText = i18n("Authentication was cancelled.");
            } else {
                errorText = stderr.trim() || i18n("Command failed (exit code %1).", code);
            }
        });
    }

    function applySetting(command, value, optimisticUpdate, onFailure) {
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
                } else if (!onFailure || !onFailure(code, stderr)) {
                    errorText = stderr.trim() || i18n("Command failed (exit code %1).", code);
                }
            }
            refresh();
        });
    }

    function setProfile(p, showOsd) {
        if (p !== profile) {
            lastLocalProfileWriteMs = Date.now();
            applySetting("set-profile", p, () => { profile = p; });
            if (showOsd && Plasmoid.configuration.showProfileOsd) {
                powerModeOsd.showProfile(p);
            }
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

    function setUsbChargingBattery(on) {
        const v = on ? "1" : "0";
        applySetting("set-usb-battery", v, () => { usbChargingBattery = v; }, (code) => {
            if (code === 6) {
                usbChargingBatteryReadOnly = true;
                errorText = i18n("Your laptop BIOS does not allow changing 'Always on USB on battery' from the OS. Change it in BIOS Setup.");
                return true;
            }
            if (code === 7) {
                errorText = i18n("BIOS refused via thinklmi. Install acpi-call-dkms and load acpi_call to change 'Always on USB on battery' via ACPI.");
                return true;
            }
            return false;
        });
    }

    function setTempSuperBoost(watts) {
        const w = String(watts);
        if (!/^(0|5|10|15|20|25|30|40|45)$/.test(w)) {
            return;
        }
        applySetting("set-temp-super-boost", w, () => {
            tempSuperBoost = w;
            if (w === "0") {
                lastLocalProfileWriteMs = Date.now();
            } else if (parseInt(w, 10) >= 30 && profile !== "performance" && profileChoices.indexOf("performance") !== -1) {
                lastLocalProfileWriteMs = Date.now();
                profile = "performance";
            }
        }, (code) => {
            if (code === 7) {
                errorText = i18n("Install acpi-call-dkms and load acpi_call to adjust power limit tiers via ACPI ALIB.");
                return true;
            }
            return false;
        });
    }

    function setFnLock(on) {
        const v = on ? "1" : "0";
        lastLocalFnWriteMs = Date.now();
        applySetting("set-fn-lock", v, () => { fnLock = v; });
    }

    function setFlipToBoot(on) {
        const v = on ? "1" : "0";
        applySetting("set-flip-to-boot", v, () => { flipToBoot = v; });
    }

    function cycleProfile() {
        const list = availableProfiles;
        if (list.length === 0) {
            return;
        }
        const next = list[(list.indexOf(profile) + 1) % list.length];
        setProfile(next, true);
    }

    // ---- EC fan control (ThinkBook 0x68/0x6C) ----
    function parseFanCurve() {
        const pts = [];
        (Plasmoid.configuration.fanCurve || "").split(",").forEach(part => {
            const kv = part.split(":");
            if (kv.length === 2) {
                const t = parseInt(kv[0], 10);
                const s = parseInt(kv[1], 10);
                if (!isNaN(t) && !isNaN(s)) {
                    pts.push({ t: t, s: s });
                }
            }
        });
        pts.sort((a, b) => a.t - b.t);
        return pts;
    }

    function computeCurveRpm(tempC) {
        const maxRpm = Plasmoid.configuration.maxFanRpm;
        const safetyTemp = Plasmoid.configuration.safetyTemp;
        if (tempC >= safetyTemp) {
            return maxRpm;
        }
        const pts = parseFanCurve();
        if (pts.length === 0) {
            return Math.round(maxRpm * 0.5 / 100) * 100;
        }
        let pct = pts[0].s;
        if (tempC <= pts[0].t) {
            pct = pts[0].s;
        } else if (tempC >= pts[pts.length - 1].t) {
            pct = pts[pts.length - 1].s;
        } else {
            for (let i = 0; i < pts.length - 1; i++) {
                if (tempC >= pts[i].t && tempC <= pts[i + 1].t) {
                    const span = pts[i + 1].t - pts[i].t;
                    const ratio = span > 0 ? (tempC - pts[i].t) / span : 0;
                    pct = pts[i].s + ratio * (pts[i + 1].s - pts[i].s);
                    break;
                }
            }
        }
        const raw = Math.round((maxRpm * Math.max(0, Math.min(100, pct)) / 100) / 100) * 100;
        return raw === 0 ? 0 : Math.max(1000, Math.min(maxRpm, raw));
    }

    function writeFanRpm(rpm, isKeepAlive) {
        if (!fanIoAvailable) {
            return;
        }
        const val = Math.max(0, Math.min(6500, Math.round(rpm / 100) * 100));
        if (fanWriteInFlight) {
            if (!isKeepAlive) {
                queuedFanRpm = val;
            }
            return;
        }
        errorText = "";
        fanWriteInFlight = true;
        executable.run("pkexec " + helperPath + " set-fan " + val, (code, stdout, stderr) => {
            fanWriteInFlight = false;
            if (code !== 0) {
                queuedFanRpm = -1;
                if (code === 126) {
                    errorText = i18n("Authentication was cancelled.");
                } else {
                    errorText = stderr.trim() || i18n("Command failed (exit code %1).", code);
                }
                if (fanControlMode === "curve" || fanControlMode === "manual") {
                    fanControlMode = "auto";
                    targetFanRpm = 0;
                    lastWrittenFanRpm = -1;
                }
                return;
            }
            lastWrittenFanRpm = val;
            lastFanWriteMs = Date.now();
            targetFanRpm = val;
            if (queuedFanRpm >= 0) {
                const next = queuedFanRpm;
                queuedFanRpm = -1;
                if (next !== val) {
                    writeFanRpm(next, false);
                }
            }
        });
    }

    function evaluateFanCurve() {
        if (cpuTempC <= 0) {
            return;
        }
        const desired = computeCurveRpm(cpuTempC);
        targetFanRpm = desired;

        if (lastWrittenFanRpm < 0) {
            writeFanRpm(desired);
            return;
        }

        const now = Date.now();
        const elapsedSec = (now - lastFanWriteMs) / 1000.0;
        const delta = desired - lastWrittenFanRpm;
        const emergency = cpuTempC >= (Plasmoid.configuration.safetyTemp - 5) && delta > 0;

        if (emergency) {
            writeFanRpm(desired);
        } else if (delta >= Plasmoid.configuration.upHysteresisRpm
                   && elapsedSec >= Plasmoid.configuration.upMinIntervalSec) {
            writeFanRpm(desired);
        } else if (-delta >= Plasmoid.configuration.downHysteresisRpm
                   && elapsedSec >= Plasmoid.configuration.downMinIntervalSec) {
            writeFanRpm(desired);
        }
    }

    function setFanAuto() {
        fanControlMode = "auto";
        targetFanRpm = 0;
        lastWrittenFanRpm = -1;
        writeFanRpm(0);
    }

    function startFanCurve() {
        fanControlMode = "curve";
        lastWrittenFanRpm = -1;
        evaluateFanCurve();
    }

    function setFanManual(rpm) {
        const clamped = Math.max(1000, Math.min(Plasmoid.configuration.maxFanRpm, Math.round(rpm / 100) * 100));
        fanControlMode = "manual";
        manualFanRpm = clamped;
        targetFanRpm = clamped;
        writeFanRpm(clamped);
    }

    Timer {
        interval: (root.expanded || root.fanControlMode === "curve")
                  ? 2000
                  : (Math.max(2, Plasmoid.configuration.pollIntervalSeconds) * 1000)
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        id: fanKeepAliveTimer
        interval: Math.max(2, Plasmoid.configuration.fanKeepAliveSec) * 1000
        running: Plasmoid.configuration.enableEcFanControl
                 && root.fanIoAvailable
                 && Plasmoid.configuration.fanKeepAliveSec > 0
                 && (root.fanControlMode === "manual" || root.fanControlMode === "curve")
                 && root.targetFanRpm > 0
        repeat: true
        onTriggered: {
            if (Date.now() - root.lastFanWriteMs >= 1500) {
                root.writeFanRpm(root.targetFanRpm, true);
            }
        }
    }

    onExpandedChanged: {
        if (expanded) {
            refresh();
        }
    }

    // ---- appearance ----
    Plasmoid.icon: profile ? profileIcon(profile) : "battery-profile-balanced-symbolic"
    Plasmoid.status: PlasmaCore.Types.ActiveStatus

    toolTipMainText: i18n("Think Toolkit")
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
        if (Plasmoid.configuration.enableEcFanControl && cpuTempC > 0) {
            parts.push(fanControlMode === "auto"
                       ? i18n("CPU: %1 °C · Fan: Auto", Math.round(cpuTempC))
                       : i18n("CPU: %1 °C · Fan: %2 RPM", Math.round(cpuTempC), targetFanRpm));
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

    // ---- right-click context menu quick switches (mirrors TrayIconView) ----
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Conservation")
            icon.name: "security-high-symbolic"
            visible: root.availableChargeTypes.indexOf("Long_Life") !== -1
            checkable: true
            checked: root.chargeType === "Long_Life"
            onTriggered: {
                root.setChargeType("Long_Life");
                checked = Qt.binding(() => root.chargeType === "Long_Life");
            }
        },
        PlasmaCore.Action {
            text: i18n("Normal")
            icon.name: "battery-good-symbolic"
            visible: root.availableChargeTypes.indexOf("Standard") !== -1
            checkable: true
            checked: root.chargeType === "Standard"
            onTriggered: {
                root.setChargeType("Standard");
                checked = Qt.binding(() => root.chargeType === "Standard");
            }
        },
        PlasmaCore.Action {
            text: i18n("Rapid charging")
            icon.name: "battery-full-charging-symbolic"
            visible: root.availableChargeTypes.indexOf("Fast") !== -1
            checkable: true
            checked: root.chargeType === "Fast"
            onTriggered: {
                root.setChargeType("Fast");
                checked = Qt.binding(() => root.chargeType === "Fast");
            }
        },
        PlasmaCore.Action {
            isSeparator: true
            visible: root.availableChargeTypes.length > 0 && root.availableProfiles.length > 0
        },
        PlasmaCore.Action {
            text: i18n("Battery saving")
            icon.name: "battery-profile-powersave-symbolic"
            visible: root.availableProfiles.indexOf("low-power") !== -1
            checkable: true
            checked: root.profile === "low-power"
            onTriggered: {
                root.setProfile("low-power", !root.expanded);
                checked = Qt.binding(() => root.profile === "low-power");
            }
        },
        PlasmaCore.Action {
            text: i18n("Intelligent cooling")
            icon.name: "battery-profile-balanced-symbolic"
            visible: root.availableProfiles.indexOf("balanced") !== -1
            checkable: true
            checked: root.profile === "balanced"
            onTriggered: {
                root.setProfile("balanced", !root.expanded);
                checked = Qt.binding(() => root.profile === "balanced");
            }
        },
        PlasmaCore.Action {
            text: i18n("Extreme performance")
            icon.name: "battery-profile-performance-symbolic"
            visible: root.availableProfiles.indexOf("performance") !== -1
            checkable: true
            checked: root.profile === "performance"
            onTriggered: {
                root.setProfile("performance", !root.expanded);
                checked = Qt.binding(() => root.profile === "performance");
            }
        },
        PlasmaCore.Action {
            isSeparator: true
            visible: Plasmoid.configuration.enableEcFanControl && root.fanIoAvailable
        },
        PlasmaCore.Action {
            text: i18n("Fan: Auto (BIOS)")
            icon.name: "speedometer"
            visible: Plasmoid.configuration.enableEcFanControl && root.fanIoAvailable
            checkable: true
            checked: root.fanControlMode === "auto"
            onTriggered: {
                root.setFanAuto();
                checked = Qt.binding(() => root.fanControlMode === "auto");
            }
        },
        PlasmaCore.Action {
            text: i18n("Fan: Curve")
            icon.name: "speedometer"
            visible: Plasmoid.configuration.enableEcFanControl && root.fanIoAvailable
            checkable: true
            checked: root.fanControlMode === "curve"
            onTriggered: {
                root.startFanCurve();
                checked = Qt.binding(() => root.fanControlMode === "curve");
            }
        },
        PlasmaCore.Action {
            text: i18n("Fan: Max (%1 RPM)", Plasmoid.configuration.maxFanRpm)
            icon.name: "speedometer"
            visible: Plasmoid.configuration.enableEcFanControl && root.fanIoAvailable
            checkable: true
            checked: root.fanControlMode === "manual" && root.targetFanRpm === Plasmoid.configuration.maxFanRpm
            onTriggered: {
                root.setFanManual(Plasmoid.configuration.maxFanRpm);
                checked = Qt.binding(() => root.fanControlMode === "manual" && root.targetFanRpm === Plasmoid.configuration.maxFanRpm);
            }
        },
        PlasmaCore.Action {
            isSeparator: true
        },
        PlasmaCore.Action {
            text: i18n("Refresh")
            icon.name: "view-refresh"
            onTriggered: root.refresh()
        }
    ]
}
