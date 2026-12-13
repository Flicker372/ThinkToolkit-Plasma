/*
 * SPDX-License-Identifier: MIT
 */
import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("General")
        icon: "configure"
        source: "ConfigGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Fan control")
        icon: "speedometer"
        source: "ConfigFan.qml"
    }
}
