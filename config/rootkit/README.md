# rootkit 配置（最终版）

> 本目录保存两电视最终验证的 rootkit 脚本配置说明，脚本本体在 `scripts/rootkit/`。
> 本项目不涉及 Linux 内核编译，rootkit 为 Android 5.1 TV 的设备端 root 设施。

## config/rootkit/README.md

### 电视 1（192.168.28.118）：system-only OTA root

| 配置项 | 值 | 说明 |
|---|---|---|
| su 生成方式 | 自研 548B freestanding ARM ELF（Python 生成，无 libc 依赖） | 见 `scripts/rootkit/gen_su.py` |
| su 部署位置 | `/system/xbin/su`、`/system/bin/su` | recovery 内以 root 运行，写进 `/system` |
| 整包签名 | recovery 内整包签名（whole-file signature） | OTA 包验签按 recovery verifier 规则，见 `releases/update.zip` |
| watchdog | `install-recovery-v4.sh` | 常驻守护，修复权限、自愈 |
| sudaemon | `sudaemon-v31-lf.sh` | su 常驻守护，持完整 capability |

### 电视 2（192.168.1.100）：adb root + system 三段式 root

| 配置项 | 值 | 说明 |
|---|---|---|
| su 生成方式 | 460B freestanding ARM ELF（execve 转发到 suwrap） | 见 `scripts/rootkit/gen_su.py` |
| suwrap | `/system/bin/suwrap` | 参数桥，经 `/dev/sud` FIFO 转给 sudaemon |
| sudaemon | `/system/bin/sudaemon` | init 拉起的常驻守护，持完整 capability（CapEff 覆盖完整） |
| watchdog | `install-recovery.sh` / `install-recovery2.sh` | 常驻修复权限、自愈 |
| toybox | `/system/xbin/toybox` | 静态 toybox，watchdog 依赖 `stat` / `ls` |

### 关键约束（最终结论）

- **不碰 boot 分区**：两电视 root 都不修改原厂 boot，避免变砖；电视 1 走 system-only OTA，电视 2 直接注入 `/system`。
- **SELinux Disabled**：两电视本就关闭，不会因策略拦截 su。
- **权限与 capability**：电视 2 因 App 进程 `CapBnd` 为 0（ROM 置零），普通 su 无完整 capability，故用三段式 su 设施持完整 capability，重启后 watchdog 自动生效。
