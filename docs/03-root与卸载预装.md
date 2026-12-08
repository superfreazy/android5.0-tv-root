# root 获取与卸载预装（两个电视分节）

> 只写最终结论、步骤与经验教训，不含调试过程细节。每一步都有明确的人工确认节点，
> 对应产物在 `releases/` 与 `scripts/rootkit/`，按 [`docs/02-tools.md`](02-tools.md) 的版本执行。

---

## 电视 1：192.168.28.118 — 国内 FUNTV StarkOS（TP.ATM30.PB818）

### 方案：system-only OTA 包（不碰 boot，零变砖风险）

电视 1 出厂固件基线偏低（1.5.6），与第三方 boot 镜像不匹配，直接刷 boot 会导致 WiFi 失效、驱动加载失败、分区别名错乱。
因此采用 **system-only OTA 包**：不修改 boot 分区，只在 recovery 内向 `/system` 写入 root 与 su，最坏情况只是 su 没写入，不会变砖。

### 前置条件

- 已确认 `adb devices` 可见 `192.168.28.118:5555`，可 `adb reboot recovery` 进入 recovery。
- 已备份原厂整包固件（救砖备份，见 `releases/` 说明）。
- 工具：Android Platform Tools、`releases/update.zip` 与 `releases/su`（刷机包内自带，另存供 U 盘直取兜底）。

### 刷机步骤

1. 电脑拷贝 `releases/update.zip` 与 `releases/su` 到 U 盘根目录，**确认 `factory_update_param.aml` 不存在**（否则会触发自动重装死循环）。
2. U 盘连接电视，进入 recovery（`adb reboot recovery`，或断电后按机身恢复键）。
3. 选择 `update from EXT`（或 `update from udisk`）→ 选 `update.zip`。
4. 刷完选择 `reboot system now`，回到系统。

### 刷机后验证（人工确认）

```bash
adb connect 192.168.28.118:5555
adb shell su -c id
# 期望：uid=0(root) gid=0(root)
```

- root 已写入 `/system/{xbin,bin}/su`（548B 静态 freestanding ARM ELF，`-rwsr-sr-x root:root`）。
- 推荐重启一次再验 `su -c id`，确认 root 持久。

### 卸载预装（清理预装软件）

电视 1 根目录预装清单（最终禁用 17 个，**用 `mv` 移到 `/system/app_disabled/`，不直接 `rm`，可随时恢复**）：

| 目录（原 `/system/app`） | 性质 | 处理 |
|---|---|---|
| `AiQiyi-tv-video-cpa` / `CIBN-CoolMiao-tv-video-cpa` / `Tencent-tv-video-cpa` / `JuHaoXue-tv-video` | 视频 CPA/计费推广 | 可删（mv 到 app_disabled） |
| `DangBei-market` | 当贝市场 | 可删（删前先确认已装好自用市场/桌面） |
| `cvte-app-TvAppStore` | 应用商店 | 慎删 |
| `cvte-app-TvSetting` / `cvte-app-TvService` / `cvte-app-GlobalUI` / `cvte-app-Media3` | 系统关键 | **不能删**（删了会无设置/无系统服务/无桌面） |
| `cvte-tv-systemupgrade` | 系统升级 | 不想被 OTA 可删 |
| `LauncherFighter-hotfix_atm30-*` | 当前桌面 launcher | **不能删**（删了没桌面） |
| `PackageInstaller_FunTv` | 安装器 | **不能删** |
| 其余推广/广告/测试/远程输入法（如 `RemoteIME`、`funtv-3.0-*` 推广/推送/Bug 上报、`good` 广告 SDK 等） | 功能类/推广 | 可删（mv 到 app_disabled） |

**清理方法（推荐，可恢复）**：

```bash
adb shell su -c "
mkdir -p /system/app_disabled
for d in AiQiyi-tv-video-cpa CIBN-CoolMiao-tv-video-cpa Tencent-tv-video-cpa \
         JuHaoXue-tv-video DangBei-market; do
  [ -d /system/app/$d ] && mv /system/app/$d /system/app_disabled/
done
"
adb reboot
```

或逐个 mv 指定目录；需要精确控制时按上表逐个执行。

### 清理后验证（人工确认）

```bash
# 1) root 仍持久
adb shell su -c id              # 期望 uid=0(root)

# 2) 被清理的包全部消失
adb shell su -c 'ls -d /system/app/*AiQiyi* /system/app/*CIBN* /system/app/*Tencent* /system/app/*JuHaoXue* /system/app/*DangBei* 2>/dev/null'
# 期望：无输出（目录全部消失）

# 3) 默认桌面正常
# 在 TV 上按 HOME 键，活动应为 com.cvte.tv.launcher.fighter.LauncherFighterActivity
```

### 经验教训与踩坑总结（最终结论）

- **卸载预装用 `mv` 或 `pm uninstall`，不要直接 `rm`**：`mv` 到 `app_disabled` 可随时恢复，重启后 PackageManager 会自动移除包记录，无需额外清理。
- **`pm uninstall` 对电视 1 的系统应用（如 `cvte-app-*`）无效**，一律返回 `DELETE_FAILED_INTERNAL_ERROR`，只能靠 `mv` + 重启。
- **data 分区的应用要用 `pm uninstall` 而非仅删目录**：光删目录重启后会复活，需 `pm uninstall` 清掉包记录（本次已确认 `pm uninstall` 可成功）。
- **删预装前必须先确认依赖**：`cvte-app-TvService` / `cvte-app-TvSetting` / `LauncherFighter` / `PackageInstaller_FunTv` 等有系统服务/桌面/安装器依赖，**不能删**；有功能依赖的推广/广告/测试类可删，但删前确认不影响语音、播放器、信号源、设置等功能。
- **复活源头要禁用**：电视 1 已发现 `tv.fun.sdkmanager` 每次开机会静默重装预置 APK，需 `pm disable tv.fun.sdkmanager`（需恢复时 `pm enable`）+ 删源 APK，才能保证预装不自动装回。
- **清理前先腾空间**：电视 1 清理约释放 76 MB，为后续替换桌面（下载补丁 APK、安装）留空间。
- **验证只看终态**：root 持久、被清包消失、桌面正常，三项同时成立才算完成；`mv` 成功只是过程信号，需重启后确认。

---

## 电视 2：192.168.1.100 — CV920H（DASHI FengGuoOS）

### 方案：adb root + system 三段式 su 设施（watchdog 常驻，重启自动生效）

电视 2 已 `ro.debuggable=1` + `adb root` 直接可用，`/system` 可 remount rw，SELinux Disabled，无需 OTA 包。
因所有 App 进程 `CapBnd` 为 0（ROM 置零），普通 setuid-root 的 su 提权后无完整 capability，
故采用**三段式 su 设施**：`/system/bin/su`（460B freestanding ELF，execve 转发）→ `suwrap`（参数桥，经 `/dev/sud` FIFO 转给守护）→ `sudaemon`（init 拉起的常驻守护，持完整 capability），
外加 `install-recovery.sh` watchdog 常驻修复权限并自愈。`/system/xbin/toybox` 提供静态 toybox（watchdog 依赖 `stat` / `ls`）。

### 前置条件

- 已确认 `adb devices` 可见 `192.168.1.100:5555`，`adb root` 可成功。
- 已确认 `/system` 可 remount rw、SELinux Disabled。
- 工具：Android Platform Tools、`scripts/rootkit/` 下的最终 su/suwrap/sudaemon/watchdog 脚本（部署到 `/system` 用）。

### 部署步骤（脚本部署，人工确认）

```bash
# 1) 拷贝 rootkit 脚本与 toybox 到电脑准备部署（最终版在 scripts/rootkit/）
# 2) 用 adb 把 scripts/rootkit/ 下的 su / suwrap / sudaemon / install-recovery.sh 部署到 /system/bin
#    （脚本内已含部署逻辑：写入文件、chmod 755、启动 sudaemon、启动 watchdog）
# 3) 启动 watchdog 常驻（init 侧挂载点：/init.rc:604 service flash_recovery
#    /system/bin/install-recovery.sh（class main, oneshot），需按电视系统 init 配置挂载）
```

> 桌面补丁部署脚本：`scripts/desktop/deploy_desktop.sh`（含 md5 校验、推送 APK、启动守护与 watchdog、su 验证）。
> rootkit 脚本部署到 `/system` 由 `scripts/rootkit/` 下对应脚本完成，本表给出手动 adb 部署步骤。

### 部署后验证（人工确认）

```bash
adb connect 192.168.1.100:5555
adb shell su -c id          # 期望：uid=0(root)
adb shell id                # 期望 uid=0，CapEff 覆盖完整 capability（可读 /data/data 私有目录）
```

- root 持久，重启后 `su -c id` 仍为 root、watchdog 自动拉起守护。
- 验证 watchdog 自愈：可 `kill -9` 掉 sudaemon，等待 watchdog 约 15s 自动拉起修复。

### 卸载预装（清理预装软件）

电视 2 最终定稿：已卸载 11 个数据区 + 8 个系统区，APK 已全量备份到 `releases/` 与 `tv2_work/backup/`。

**数据区（`pm uninstall`，11 个）**：抖音、腾讯视频 TV、影视盒子、喵TV 直播、电视直播、天赐广告、内存清理卫士、titannetwork 后台服务、jinad 推广、预装 TV 浏览器、原桌面「云视听@视」`lh.oslauncher`。

**系统区（`rm -rf /system/app/<目录>`，8 个）**：JDPBootAd、CMP、datacollection、iqiyi、appmarket、AiGear_24000、VADR、filemanager_T950。

**保留不可删（有功能依赖）**：TVFactory / FactoryAutoTest / AgingModel（工厂校验）、OSupdate / romupdate / Upgrad（升级）、讯飞语音遥控全家桶、app-tv338 系统级 AI 服务、电视信号源与字幕、设置与设备管理、PackageInstaller、视频播放器、webview、启动非 TV 应用。

**清理方法（最终版，已执行完成）**：

```bash
# 数据区：逐个 pm uninstall
adb shell su -c "pm uninstall com.ss.android.ugc.aweme com.ktcp.tvvideo com.loamen.lmbox \
  com.meowtv.live com.jerry.live.dszb.dsj com.tianci.ad com.system.memory.tool \
  io.titannetwork.service jinlad.aisee.com.jinad com.phlox.tvwebbrowser lh.oslauncher"

# 系统区：逐个 rm 目录
adb shell su -c "
rm -rf /system/app/JDPBootAd /system/app/CMP /system/app/datacollection \
  /system/app/iqiyi /system/app/appmarket /system/app/AiGear_24000 \
  /system/app/VADR /system/app/filemanager_T950
"
```

> 电视 2 已执行的最终清理清单与验证结果见 `legacy/intermediate/raw_intermediate/tv2_work/README.md`（溯源文档）。
> 恢复用：系统应用从 `tv2_work/backup/system_tree/` 拉回并修正权限后 `adb reboot`；数据区应用用 `adb install -r` 恢复。

### 清理后验证（人工确认）

```bash
adb connect 192.168.1.100:5555
adb shell su -c id          # 期望 uid=0(root)

# 被清理包匹配数为 0（数据区用 pm list packages 验证，系统区用目录存在性验证）
adb shell su -c 'pm list packages | grep -E "aweme|ktcp.tvvideo|meowtv|jerry.live|tianci.ad|titannetwork|jinad|phlox.tvwebbrowser|lh.oslauncher|JDPBootAd|CMP|datacollection|iqiyi|appmarket|AiGear|VADR|filemanager_T950" | grep -v "com.android.*"'
# 期望：无匹配（包已卸载/删除）
```

### 经验教训与踩坑总结（最终结论）

- **`pm uninstall` 对系统应用在这类 Android 5.1 机器上可能无效**，只能靠 `rm -rf` 删除系统区目录；data 区应用 `pm uninstall` 有效。
- **确认复活源头**：本次发现 `tv.fun.sdkmanager` 会静默重装预置 APK，清理前需 `pm disable` 该服务，否则预装会开机自动复活。
- **确认功能依赖后再删**：语音遥控、设置、信号源、播放器、webview、工厂校验服务有依赖，不能删；只删推广/广告/测试/无用类预装。
- **低层参数改动前先确认 reboot 链路健康**：桌面补丁的包约束/包名改动需先验证 `su` 与系统服务正常，避免改出无桌面/无系统服务。
- **验证只看终态**：root 持久、被清包消失、桌面正常三项同时成立才算完成；清理后需重启验证，确认不会复活。
