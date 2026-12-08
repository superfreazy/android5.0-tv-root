# 桌面 APK 角色识别（dex 解包结论）

> 本文件记录 2026-12-08 对 `releases/desktop/` 下各 APK 解包 dex/resources.arsc
> 得到的包名与应用名证据，用于确认「哪个 APK 是桌面、角色是什么」，避免误判。
> 结论：本项目桌面临替均为**自研打补丁**的 TV Launcher（在 wiiguy `com.tvlauncher` 1.6.2 /
> GPL-3.0 基础上定制），两电视共用同一款自研 TV Launcher，网上无同版本直接下载。

## 共用默认桌面：`tvlauncher.apk`（`com.tvlauncher`，自研打补丁版）

两电视均用同一款自研打补丁版 TV Launcher 作为默认桌面，
dex 内引用 `com.amazon.tv.launcher` / `com.amazon.device.settings` / `com.mitv.tvhome` 等，
是 TV Launcher 自带的「跨厂商 TV HOME 活动兼容」常量（非本设备包名），不代表那些包被安装。

## 电视 1（192.168.28.118，国内 FUNTV StarkOS）

旧桌面：`com.cvte.tv.launcher.fighter`（LauncherFighter，厂商预装，**系统默认注册的 launcher 包名**，dumpsys 里会拉起它作为 HOME）。
本次实际加载的桌面是 **`com.tvlauncher`（自研打补丁版 TV Launcher）**，`com.cvte.tv.launcher.fighter` 仅为系统识别的旧注册包名（迷惑电视加载），不再是实际桌面。

Manifest 解包证据：
- `tvlauncher.apk`：注册 `com.tvlauncher`，主活动 `com.tvlauncher.MainActivity`。
- `tvl_homefix2.apk` / `tvl_icons.apk`：注册 `com.tvlauncher`，Manifest 里含 `com.cvte.tv.launcher.home` 常量
  —— 这是 TV Launcher 源码里「跨厂商 TV_HOME 活动兼容」常量，使自研 TV Launcher 也能匹配旧厂商 HOME 活动，从而在电视 1 上生效。
  不是这些补丁包自己的注册包名。

| APK | 自有注册包名 | Manifest 里引用的其它包名 | 角色 |
|---|---|---|---|
| `tvlauncher.apk` | `com.tvlauncher` | 无 | **电视 1 实际加载的默认桌面**（自研打补丁版） |
| `tvl_homefix2.apk` | `com.tvlauncher` | `com.cvte.tv.launcher.home`（HOME 兼容常量） | 图标/列表/活动 补齐补丁 |
| `tvl_icons.apk` | `com.tvlauncher` | `com.cvte.tv.launcher.home`、`com.cvte.settings`（HOME 兼容常量） | 图标资源补丁 |

## 电视 2（192.168.1.100，CV920H）

旧桌面 `lh.oslauncher`（云视听@视）已在 `docs/03` 移除，改为 TV Launcher 为默认。

| APK | dex 证据 | 角色 |
|---|---|---|
| `tvlauncher.apk` | `com.tvlauncher` | **电视 2 默认桌面**（自研打补丁版） |
| `ltvlauncher.apk` | `com.leanbitlab.ltv`（Flutter） | 备选 TV 桌面，未实测，默认不部署 |
| `tvcleaner.apk` | 轻量清理工具 | Cx 清理工具（配套，非桌面） |
| `aerial.apk`（`.optional`） | 壁纸/媒体方案 | 备选未验证，已隔离 |

## 判定依据

- dex 字符串中的 `com.xxx.yyy` 为**本 APK 自有的包名**；
  同时出现的其它 `com.amazon.*` 等是 TV Launcher 源码里「跨厂商 HOME 活动兼容」的常量，
  不代表那些包被安装到设备上。
- 中文应用名从 resources.arsc 提取（部分为 UTF-16 编码，乱码处为提取误差，不影响包名判定）。
