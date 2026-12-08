# 前置条件

## 0. 🔴 三条硬门槛（缺一条就别开始）

### ① recovery 可进

Android 5.1 电视**没有 fastboot**，刷机/安装统一走 recovery：

```bash
adb devices          # 应显示目标电视 IP:5555
adb reboot recovery  # 应能进入 recovery 界面
```

- 进不了 recovery 就无法安装 OTA 包（电视 1）或写入 rootkit 脚本（电视 2）。
- 若 `adb reboot recovery` 不行，就断电后按机身恢复键（机型而异），进入恢复界面后手动执行刷机/安装流程。

### ② 已具备原厂 boot 备份（电视 1 必需）

电视 1 的刷机走 recovery，**不触碰 boot 分区**，理论上不会变砖；但为保证回退能力，需保留原厂整包固件：

```
原厂整包固件（带 root 的救砖备份见根 README「产物清单」）
```

> 电视 2 直接往 `/system` 注入 root，同样建议保留原厂镜像作为救砖备份。
> 没有备份时，操作前必须逐条人工确认步骤，风险更高。

### ③ 能连上电视并执行基础命令

```bash
adb connect <电视IP>:5555
adb shell su -c id        # 电视 2 进 shell 后应能看到 root；电视 1 需先 su 再执行
```

能执行上述命令，说明设备状态正常、root 链路可用（电视 1 的 su 在刷机后写入，刷机前电视 1 是普通用户态，`su -c` 会失败，需按对应电视的方案执行）。

---

## 1. 设备与目标状态

| 项 | 要求 |
|---|---|
| 电视 1 | TP.ATM30.PB818 / 国内 FUNTV StarkOS，Android 5.1.1 / 内核 3.14.29 / SELinux Disabled |
| 电视 2 | `DASHI_FengGuoOS_CV920H-U42-M215HGE-V20190823`，Android 5.1.1 / userdebug / test-keys / SELinux Disabled |
| 系统分区挂载 | 两电视 `/system` 均 `rw` 可写（电视 1 recovery 内已确认 `nosuid` 不存在、setuid 有效；电视 2 `/system` 可 remount rw） |
| 电量 | 刷机时建议 ≥ 50%，避免恢复期间断电 |
| 存储 | 电视 1 清理预装会释放约 76 MB；电视 2 清理预装前需保留原预装备份（见 [`docs/03-root与卸载预装.md`](03-root与卸载预装.md)） |
| 风险 | 电视 1 的 OTA 包是 system-only，不碰 boot，变砖风险低；电视 2 注入 rootkit 涉及 system 写入，操作不当可能影响系统，需人工确认 |

## 2. 目标状态（最终验收判据）

| 项目 | 判据（终态） |
|---|---|
| 电视 1 root | 刷机后 `adb shell su -c id` → `uid=0(root) gid=0(root)`；重启后仍成立 |
| 电视 2 root | `adb shell su -c id` → `uid=0(root)`；`CapEff` 覆盖完整 capability（可读 `/data/data` 私有目录）；重启后仍生效 |
| 电视 1 预装清理 | 被清理的预装包匹配数为 0（用 `pm list packages` 或目录存在性验证），`tv.fun.sdkmanager` 等复活源头已禁用，重启后不自动装回 |
| 电视 2 预装清理 | 被清理的数据区/系统区包全部消失，`su -c id` 仍为 root，桌面正常 |
| 电视 1 桌面 | 默认桌面活动为 `com.cvte.tv.launcher.fighter.LauncherFighterActivity`，图标/列表正常 |
| 电视 2 桌面 | 默认活动为 TV Launcher，`Cx` 文件管理器可调起，迁移的 14 个第三方应用正常启动 |

## 3. 主机环境

| 项 | 要求 |
|---|---|
| 系统 | Windows（已用 adb 1.0.41 / Platform Tools 34.0.5 验证），或 Linux（`adb` 可用即可） |
| 权限 | 电脑需有 adb 推送权限，能 `adb push` 桌面补丁 APK 到 TV |
| 磁盘 | 仅用于放桌面补丁 APK、校验脚本与临时文件，无需大磁盘 |

## 4. 网络

- 设备侧：电视的 WiFi 已连接（电视 1 为 WiFi 5555 调试端口、电视 2 同理）；本仓库刷机走 recovery/U 盘或本地网络推送，不依赖远程大流量。
- 主机侧：无特殊网络依赖，`adb` 走本地或局域网即可。

## 5. 人工介入节点（提前知道什么时候要你动手）

| # | 节点 | 为什么脚本代劳不了 |
|---|---|---|
| 1 | **确认电视状态正常**（`adb devices`、recovery 可进） | 设备状态变化需要人确认，不能盲目执行脚本 |
| 2 | **备份原厂固件（电视 1 必需）** | 救砖备份是人工动作，脚本不代做 |
| 3 | **进 recovery（或按恢复键）** | 需断电/按键操作，物理动作，脚本无法自动触发 |
| 4 | **刷机后首次验证（root / 桌面 / 预装）** | 需人工在设备上确认终态判据，脚本只给结果不替你拍板 |
| 5 | **卸载预装前的依赖确认** | 需确认哪些包有功能依赖、不可删（见 [`docs/03-root与卸载预装.md`](03-root与卸载预装.md)） |
| 6 | **验证通过后是否继续部署/清理** | 技术可行 ≠ 现在值得做，需人决策 |

## 6. 动手前自检清单

- [ ] `adb devices` 可见目标电视 IP:5555，`adb reboot recovery` 可进 recovery
- [ ] 电视 1 已备份原厂整包固件（救砖用）
- [ ] 已按 [`releases/CHECKSUMS.md`](../releases/CHECKSUMS.md) 校验要用到的产物
- [ ] 已读完 [`docs/06-lessons.md`](06-lessons.md) 的铁律
- [ ] 明确本次是电视 1 还是电视 2，对应执行 [`docs/03-root与卸载预装.md`](03-root与卸载预装.md) 与 [`docs/04-替换新桌面.md`](04-替换新桌面.md)
