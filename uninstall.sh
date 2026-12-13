#!/bin/bash
# Remove the Ideapad Toolkit Plasma widget, helper and polkit policy.
set -uo pipefail

PLUGIN_ID=com.github.flicker372.ideapadtoolkit

if [ "$(id -u)" -eq 0 ]; then
    echo "请以普通用户运行此脚本（需要时会自动调用 sudo）。" >&2
    exit 1
fi

kpackagetool6 -t Plasma/Applet --remove "$PLUGIN_ID" || true
sudo rm -f /usr/local/libexec/ideapad-toolkit-helper "/usr/share/polkit-1/actions/$PLUGIN_ID.policy"

echo "已卸载。如面板上仍有残留，请重启 Plasma：systemctl --user restart plasma-plasmashell"
