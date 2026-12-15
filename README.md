# ThinkToolkit-Plasma

基于 [Ideapad Toolkit](https://github.com/havlif/IdeapadToolkit) 思路重写的 KDE Plasma 6 小部件，面向联想 ThinkBook / IdeaPad，支持放到系统托盘、面板或桌面上。

它不需要 `PowerBattery.dll`，直接读写 Linux 内核与硬件接口：

| 功能 | Linux 接口 |
| --- | --- |
| 电源模式（省电 / 智能 / 野兽） | `/sys/firmware/acpi/platform_profile` 或 `/sys/class/platform-profile/*/profile` |
| 超野兽模式（Super Boost，只读展示） | UEFI `Setup-a04a27f4-df00-4d42-b552-39511302113d`（已通过 IFR 验证：`GQCN*` 偏移 `0x0268`，`HFCN*` 偏移 `0x0259`，固件写保护仅支持展示） |
| 功耗墙档位（5–45 W） | 通过 `acpi_call` 调用 `\_SB.ALIB` (`0x0c`) 动态调整 STAPM 与 PPT Slow/Fast 功耗墙（`30–45 W` 自动切入 `performance`，重启或切换电源模式后恢复） |
| 电池充电模式（正常 / 养护 / 快充） | `/sys/class/power_supply/BAT*/charge_types`（旧内核回退到 `conservation_mode`） |
| USB 持续供电 | `/sys/bus/platform/drivers/ideapad_acpi/VPC2004:*/usb_charging`（或 `thinklmi/AlwaysOnUSB`） |
| 电池模式 USB 持续供电 | ACPI `VPC0.HALS` / `VPC0.SALS (0x12/0x13)`（需 `acpi-call-dkms`），或回退到 `thinklmi/ChargeInBatteryMode` |
| 开盖开机（Flip to Boot） | `/sys/firmware/efi/efivars/FBSWIF-d743491e-f484-4952-a87d-8d5dd189b70c` |
| Fn 锁定 | `/sys/bus/platform/drivers/ideapad_acpi/VPC2004:*/fn_lock` |
| 风扇转速 / 温控曲线（ThinkBook EC） | `/dev/port` 直写 `0x6C` (`0x46`) → `0x68` (`RPM/100`，`0` 交还 BIOS 自动) + `hwmon` CPU 温度 |

> 各功能会根据当前机型和内核自动显示或隐藏（未提供对应硬件接口时不显示）。

## 安装

```bash
cd ThinkToolkit-Plasma
./install.sh
```

装好后，右键系统托盘 → **配置系统托盘** → **条目**，把 **Think Toolkit** 设为“总是显示”。也可以通过“添加部件”把它放到面板或桌面上。

- **左键**：打开控制面板
- **中键**：在各电源模式之间循环切换（同时在屏幕中央弹出图标提示）
- **Fn+Q / Fn+Esc**：实时监听内核 `platform_profile` 与 `fn_lock` 事件，在屏幕中央弹出毛玻璃居中 OSD 提示（电源模式 / Fn 锁定状态）
- **右键**：快速切换电池充电模式、电源模式、风扇模式，或打开“配置 Think Toolkit”调整刷新间隔、温控曲线与界面选项
- 图标右下角小角标：⚡ 表示快速充电，盾牌表示电池养护

多语言支持：内建英文、简体中文（`zh_CN`）、捷克语（`cs`）、法语（`fr`）和土耳其语（`tr`），自动跟随 KDE 区域语言设置。

卸载：`./uninstall.sh`

## 权限说明

- **读取状态**：普通用户直接执行 `think-toolkit-helper status`。安装脚本会附带一条 udev 规则（`/etc/udev/rules.d/99-think-toolkit.rules`），仅将 `thinklmi` 下的 `ChargeInBatteryMode/current_value` 与 `AlwaysOnUSB/current_value` 设为普通用户可读（`0644`），避免后台轮询触发提权。
- **修改设置**：通过 `pkexec` 调用 `/usr/local/libexec/think-toolkit-helper`。辅助程序仅接受固定子命令并校验参数。
- polkit 策略（`/usr/share/polkit-1/actions/com.github.flicker372.thinktoolkit.policy`）默认允许**本地活动会话免密码**修改设置；如需每次输入密码，把 `<allow_active>yes</allow_active>` 改成 `auth_admin_keep` 即可。

## 命令行用法

```bash
/usr/local/libexec/think-toolkit-helper status
pkexec /usr/local/libexec/think-toolkit-helper set-profile performance   # low-power | balanced | performance
pkexec /usr/local/libexec/think-toolkit-helper set-charge Long_Life      # Standard | Long_Life | Fast
pkexec /usr/local/libexec/think-toolkit-helper set-usb-charging 1
pkexec /usr/local/libexec/think-toolkit-helper set-usb-battery 1
pkexec /usr/local/libexec/think-toolkit-helper set-flip-to-boot 1
pkexec /usr/local/libexec/think-toolkit-helper set-temp-super-boost 40  # 0 (BIOS 默认) | 5 | 10 | 15 | 20 | 25 | 30 | 40 | 45
pkexec /usr/local/libexec/think-toolkit-helper set-fn-lock 0
pkexec /usr/local/libexec/think-toolkit-helper set-fan 3500              # 0 = 交还 BIOS 自动，或 100..6500 RPM
```

## 说明

- Plasma 自带的电池小部件也能切换电源模式（通过 power-profiles-daemon），两者会保持同步。
- 在部分机型上修改 `thinklmi`（BIOS）属性后可能需要重启才能生效，若固件报告 `pending_reboot=1`，小部件顶部会给出提示；ThinkBook 15 G3 ACL 上 `thinklmi` 的 `ChargeInBatteryMode` 会返回 `Access Denied`，安装 `acpi-call-dkms`（关闭 Secure Boot 或完成 MOK 签名）后，辅助程序会自动改用与 `PowerBattery.dll`（`EnergyDrv`）等价的 ACPI `VPC0.SALS (0x12/0x13)` 与 `HALS` 进行读写。
- **EC 风扇控制说明**：参考自 `FanController`（端口 `0x6C`/`0x68`，已验证支持 ThinkBook 15 G3 ACL / 16p 系列）。需关闭 Secure Boot（即 `/sys/kernel/security/lockdown` 为 `[none]`）才可访问 `/dev/port`；内置 6 点温度曲线、非对称滞后防抖、高温安全满速保护，以及定时保活续写（默认 `5 s`，防止 ThinkBook 15 G3 ACL 约 10–15 秒后被 BIOS 自动接管）。如不希望使用，可在“配置 Think Toolkit → 风扇控制”中关闭或将保活间隔设为 `0`。
