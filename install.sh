#!/bin/bash
# Install the Think Toolkit Plasma widget.
#   - helper, polkit policy, udev rule -> system-wide (needs sudo)
#   - Plasma widget                    -> current user (~/.local/share/plasma/plasmoids)
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")"

PLUGIN_ID=com.github.flicker372.thinktoolkit
OLD_PLUGIN_ID=com.github.flicker372.ideapadtoolkit
HELPER_DEST=/usr/local/libexec/think-toolkit-helper
POLICY_DEST=/usr/share/polkit-1/actions/$PLUGIN_ID.policy
UDEV_DEST=/etc/udev/rules.d/99-think-toolkit.rules

if [ "$(id -u)" -eq 0 ]; then
    echo "请以普通用户运行此脚本（需要时会自动调用 sudo）。" >&2
    exit 1
fi

if ! ls /sys/bus/platform/drivers/ideapad_acpi/VPC2004:* >/dev/null 2>&1; then
    echo "警告：未检测到 ideapad_laptop 驱动设备，部分功能可能不可用。" >&2
fi

echo "==> 编译翻译文件"
rm -rf package/contents/locale
for po in po/*.po; do
    lang=$(basename "$po" .po)
    mkdir -p "package/contents/locale/$lang/LC_MESSAGES"
    python3 tools/po2mo.py "$po" "package/contents/locale/$lang/LC_MESSAGES/plasma_applet_$PLUGIN_ID.mo"
done

echo "==> 安装辅助程序、polkit 策略与 udev 规则（需要 sudo）"
sudo install -D -o root -g root -m 0755 helper/think-toolkit-helper "$HELPER_DEST"
sudo install -D -o root -g root -m 0644 "polkit/$PLUGIN_ID.policy" "$POLICY_DEST"
sudo install -D -o root -g root -m 0644 udev/99-think-toolkit.rules "$UDEV_DEST"

# Clean up legacy Ideapad Toolkit installation if present.
if kpackagetool6 -t Plasma/Applet --show "$OLD_PLUGIN_ID" >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet --remove "$OLD_PLUGIN_ID" || true
fi
sudo rm -f /usr/local/libexec/ideapad-toolkit-helper \
    "/usr/share/polkit-1/actions/$OLD_PLUGIN_ID.policy" \
    /etc/udev/rules.d/99-ideapad-toolkit.rules

sudo udevadm control --reload-rules
sudo udevadm trigger --subsystem-match=firmware-attributes --action=change || true

echo "==> 安装 Plasma 组件"
if kpackagetool6 -t Plasma/Applet --show "$PLUGIN_ID" >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet --upgrade package
    UPGRADED=1
else
    kpackagetool6 -t Plasma/Applet --install package
    UPGRADED=0
fi

echo
echo "安装完成。"
echo "  · 系统托盘：右键托盘 → 配置系统托盘 → 条目 → “Think Toolkit” 设为“总是显示”"
echo "  · 或者：右键面板/桌面 → 添加部件 → 搜索 “Think Toolkit”"
if [ "$UPGRADED" -eq 1 ]; then
    echo "  · 这是一次升级，请重启 Plasma 以加载新版本：systemctl --user restart plasma-plasmashell"
fi
if [ ! -e /proc/acpi/call ] && ! /sbin/modinfo acpi_call >/dev/null 2>&1; then
    echo "  · 可选依赖：若当前机型需要通过 ACPI 修改“电池模式 USB 持续供电”，请安装 acpi-call-dkms"
fi
