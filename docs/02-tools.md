# 工具清单（版本 / 来源）

> 第三方工具只列版本与下载地址，源码与二进制不随本仓库分发。
> 下表所有版本都是本项目真机验证过的组合，**换版本前先读 [`docs/06-lessons.md`](06-lessons.md) 的经验教训**。

## 1. 设备连接与 Android 工具

| 工具 | 版本 | 来源 / 安装 |
|---|---|---|
| Android Platform Tools（`adb`） | 验证用 1.0.41 | <https://developer.android.com/tools/releases/platform-tools> |

> Android 5.1 电视**没有 `fastboot`**，刷机统一走 recovery（U 盘 / 系统升级入口），不依赖 fastboot 工具。

## 2. 桌面补丁与 APK 处理工具

| 工具 | 版本 | 来源 / 安装 |
|---|---|---|
| `apktool` | **2.9.3** | <https://github.com/iBotPeaches/Apktool>（项目用 `apktool.jar` 解包 / 重建 APK） |
| `smali` 工具链（`smali` / `baksmali` / `dexlib2` / `guava` / `baksmali-2.x` 等） | 2.2.7 / 2.5.2 组合（解包与反编译校验桌面补丁用） | 随 `apktool` 配套 jar 分发给 `scripts/` 或 `build-inputs/` |
| `Python 3` | 3.10+ | <https://www.python.org/downloads/>；`docs/` 与 `scripts/` 下的校验脚本用 |

> 桌面补丁为本次实测生成、网上无来源的产物，其解包/校验用上述工具在本地完成，
> 生成的 APK 直接放在 `releases/desktop/` 供下载。详见 [`docs/04-替换新桌面.md`](04-替换新桌面.md)。

## 3. rootkit 相关辅助工具（本仓库脚本用）

| 工具 / 文件 | 版本 | 来源 / 说明 |
|---|---|---|
| `scripts/rootkit/` 下的 `su` / `su_new` / `su_dev` / `suwrap` / `sudaemon` / `install-recovery-*.sh` | 真机验证版本（各脚本自带版本号与内容） | 本仓库原创，真机验证后放在 `scripts/rootkit/`，直接部署到 `/system` |
| `build-inputs/`（代码工具、补丁源） | 见 `build-inputs/README.md` | 桌面补丁解包用的 `apktool.jar`、`smali` 工具 jar 等（本体不入库） |

> 电视 2 的 root 依赖其系统自带 `/system/bin` 里的 `su` / `suwrap` / `sudaemon` / `toybox`（460B freestanding ELF 转发链），
> 脚本只负责在部署时写入并启动 watchdog，无需额外第三方 root 工具。

## 4. 校验工具

| 工具 | 版本 | 来源 / 说明 |
|---|---|---|
| `md5sum` / `sha256sum` | coreutils | 校验 `releases/` 产物，刷机前必用 |
| `python3` 校验脚本 | 本仓库原创 | 放在 `scripts/verify/`，校验 md5 / 大小 / 版本一致性 |

## 5. 网络与设备基础

| 工具 / 能力 | 版本 | 说明 |
|---|---|---|
| 电脑 `adb` | 见上 | `adb devices` 确认电视可达 `IP:5555` |
| 电脑 `adb push` / `pull` | 随 adb | 部署桌面补丁 APK、拉取预装备份 |
| 电视 recovery | 电视自带 | 刷机入口，需可 `adb reboot recovery` 或按恢复键 |

> 电视均为 Android 5.1 / 内核 3.14 老机型，不适用 Linux 侧的 `fastboot`、`mkinitfs`、内核编译工具链。
> 本仓库不涉及 Linux 内核移植，故不提供 clang / pahole / pmbootstrap 等工具。
