# 设备与 rootkit 配置（最终版）

> 本目录保存两电视最终验证的部署参数，供脚本部署时引用。
> 本项目不涉及 Linux 内核移植，本目录只存设备端（Android 5.1 TV）的部署参数。

## config/device/README.md

### 电视 1：192.168.28.118（国内 FUNTV StarkOS）

| 参数 | 值 | 说明 |
|---|---|---|
| root 方案 | system-only OTA 包 v9 | 不碰 boot，recovery 内安装到 `/system` |
| su 位置 | `/system/xbin/su`、`/system/bin/su` | 548B 静态 freestanding ARM ELF，`-rwsr-sr-x` |
| watchdog | `install-recovery-v4.sh` | 常驻守护，修复权限、自愈 |
| sudaemon | `sudaemon-v31-lf.sh` | watchdog 拉起的 su 常驻守护（持完整 capability） |
| 授权 App | `Superuser.apk`（可选） | 装后 App 调 root 弹授权框 |

### 电视 2：192.168.1.100（CV920H）

| 参数 | 值 | 说明 |
|---|---|---|
| root 方案 | adb root + system 三段式 su | 无需 OTA 包，直接注入 `/system` |
| su | `/system/bin/su`（460B ELF，execve 转发） | 普通 setuid-root 提权后转发 |
| suwrap | `/system/bin/suwrap` | 参数桥，经 `/dev/sud` FIFO 转给 sudaemon |
| sudaemon | `/system/bin/sudaemon` | init 拉起的常驻守护，持完整 capability |
| watchdog | `install-recovery.sh` / `install-recovery2.sh` | 常驻修复 `/sbin`(751) 与 `/data`(775) 权限，自愈 |
| toybox | `/system/xbin/toybox` | 静态 toybox，watchdog 依赖 `stat` / `ls` |
| 部署挂载点 | `/init.rc:604 service flash_recovery`（class main, oneshot） | 挂载 watchdog，重启后自动拉起 |

### 桌面补丁部署参数（两电视通用）

| 参数 | 值 | 说明 |
|---|---|---|
| 补丁工具 | `apktool` 2.9.3 | 本地解包校验桌面补丁，`scripts/desktop/` 用 |
| 补丁目标包 | 电视 1：`com.cvte.tv.launcher.fighter`；电视 2：`com.tvlauncher` + `com.cxinventor.file.explorer` | 补丁只作用于目标 launcher，不改动包名/签名/主包校验 |
| 权限修正 | 部署 APK 后 `chmod 644 /system/app/<补丁包名>.apk` | 确保补丁 APK 可被系统加载 |
