# 分区与挂载布局

> Android 5.1 电视为 Android 分区布局，刷机走 recovery，**只涉及 `/system` 分区**，不涉及 Linux 侧的 boot/userdata 分区概念。
> 本文只列本项目涉及的分区与挂载点。

## 1. 关键分区（设备端）

| 分区（Android） | 挂载点 | 本项目是否碰 | 说明 |
|---|---|---|---|
| `/system` | `/system`（root 可写） | ✅ **只写这里** | 电视 1 写入 OTA root 包与 su；电视 2 注入 rootkit 脚本到 `/system/bin` |
| `/system/app` | `/system/app` | ✅ 清理预装、替换桌面补丁 | 预装 APK 放此；桌面补丁 APK 部署到此；清理用 mv 到 `app_disabled` |
| `/system/etc` | `/system/etc` | ❌ 不动 | 系统配置，不动 |
| `/system/lib` | `/system/lib` | ❌ 不动 | 系统库，避免破坏系统服务 |
| `/system/priv-app` | `/system/priv-app` | ❌ 不动 | 系统关键服务（SystemUI、SettingsProvider 等），删了会无系统功能 |
| `/system/framework` | `/system/framework` | ❌ 不动 | 框架层，避免破坏框架 |
| `/data` | `/data` | ⚠️ 电视 2 清理前备份 | 电视 2 数据区应用在 `/data/app`，清理用 `pm uninstall`；保留备份 |

> **不涉及** `boot` / `userdata` / `vbmeta` 等分区：本项目不刷 boot、不重装系统，不动原厂引导分区，避免变砖。

## 2. 关键挂载点（root 写入位置）

| 位置 | 用途 | 电视 1 | 电视 2 |
|---|---|---|---|
| `/system/bin` | rootkit 脚本（su/suwrap/sudaemon/watchdog） | 电视 2 写入 | — |
| `/system/xbin` | su、静态 toybox（watchdog 依赖） | — | 写入 `/system/xbin/toybox` |
| `/system/app` | 预装清理、桌面补丁 APK | 清理 mv 到 `app_disabled`；桌面补丁部署 | 预装删除 |
| `/data/local/tmp` | 临时日志/部署（recovery 内可用性有限，不依赖） | — | — |
| `/dev/sud` | su 参数桥 FIFO（电视 2） | — | 写入 FIFO 用于 su 转发 |

## 3. 权限与可写性

- 两电视 `/system` 均为 `rw` 可写（电视 1 recovery 内已确认 `nosuid` 不存在、setuid 机制有效；电视 2 `/system` 可 remount rw）。
- SELinux 均为 `Disabled`，不会因策略拦截写入。
- 电视 1 的 su 放在 `/system/xbin`（因 Android 的 PATH 里 `/sbin` 排在最前，且 `/sbin` 权限受限，放 `/system/xbin` 更稳定）；电视 2 的三段式 su 脚本写入 `/system/bin`。

## 4. 备份与回退

- 电视 1 必保原厂整包固件（救砖备份），见 `releases/` 说明。
- 电视 2 需保留原预装备份：恢复用 APK 在 `releases/desktop/restore_apk/`（VADR、filemanager_T950），用于恢复被清理的预装应用。
