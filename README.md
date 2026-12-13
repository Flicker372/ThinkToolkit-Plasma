# IdeapadToolkit-Plasma

这是 [Ideapad Toolkit](https://github.com/havlif/IdeapadToolkit) 的 KDE Plasma 6 版本，做成了一个 Plasma 小部件，可以放在系统托盘、面板或桌面上。

它不需要 `PowerBattery.dll`，直接读写 Linux 内核 `ideapad_laptop` 驱动提供的 sysfs 接口。

| 功能 | 内核接口 |
| --- | --- |
| 电源模式（省电 / 智能 / 野兽） | `/sys/firmware/acpi/platform_profile` 或 `/sys/class/platform-profile/*/profile` |
| 电池充电模式（正常 / 养护 / 快充） | `/sys/class/power_supply/BAT*/charge_types`（旧内核回退到 `conservation_mode`，此时没有快充） |
| USB 持续供电 | `/sys/bus/platform/drivers/ideapad_acpi/VPC2004:*/usb_charging` |
| Fn 锁定 | `/sys/bus/platform/drivers/ideapad_acpi/VPC2004:*/fn_lock` |

## 安装

```bash
cd IdeapadToolkit-Plasma
./install.sh
```

装好后，右键系统托盘 → **配置系统托盘** → **条目**，把 **Ideapad Toolkit** 设为“总是显示”。也可以通过“添加部件”把它放到面板或桌面上。

- **左键**：打开设置面板
- **中键**：在各电源模式之间循环切换
- 图标右下角的小角标：⚡ 表示快速充电，盾牌表示电池养护

卸载：`./uninstall.sh`

## 权限说明

修改 sysfs 需要 root 权限。组件通过 `pkexec` 调用 `/usr/local/libexec/ideapad-toolkit-helper` 来修改设置。这个辅助程序只接受固定的几个命令，并且会校验参数。

polkit 策略（`/usr/share/polkit-1/actions/com.github.flicker372.ideapadtoolkit.policy`）默认允许**本地活动会话免密码**修改设置。如果希望每次修改都输入密码，把 `<allow_active>yes</allow_active>` 改成 `auth_admin_keep` 即可。

## 命令行用法

```bash
/usr/local/libexec/ideapad-toolkit-helper status
pkexec /usr/local/libexec/ideapad-toolkit-helper set-profile performance   # low-power | balanced | performance
pkexec /usr/local/libexec/ideapad-toolkit-helper set-charge Long_Life      # Standard | Long_Life | Fast
pkexec /usr/local/libexec/ideapad-toolkit-helper set-usb-charging 1
pkexec /usr/local/libexec/ideapad-toolkit-helper set-fn-lock 0
```

## 说明

- Plasma 自带的电池小部件也能切换电源模式（通过 power-profiles-daemon），两者会保持同步。
- Windows 版的“开盖开机（Flip to Boot）”还没有移植。它需要写 UEFI 变量 `FBSWIF-d743491e-f484-4952-a87d-8d5dd189b70c`，风险较高。
