# 经验教训与踩坑总结（只列最终结论与规则）

> 本文档只沉淀「最终结论 + 铁律」，不含调试过程细节。
> 详细步骤见 [`docs/03-root与卸载预装.md`](03-root与卸载预装.md)、[`docs/04-替换新桌面.md`](04-替换新桌面.md)、[`docs/05-verify.md`](05-verify.md)。
> 编新模块或复现前，先读这里的铁律，避免重蹈已知的坑。

---

## 一、root 相关铁律

### 电视 1（system-only OTA）

- **不碰 boot 分区**：电视 1 基线固件（1.5.6）与第三方 boot 不匹配，直接刷 boot 会导致 WiFi 失效、驱动加载失败、分区别名错乱。
  因此 root 统一走 **system-only OTA 包**（`releases/update.zip`，v9），只在 recovery 内向 `/system` 写入 su。
  最坏情况是 su/补丁没写入，不会变砖。
- **刷 OTA 包前确认 U 盘根目录不存在 `factory_update_param.aml`**，否则会触发自动重装死循环。
- **su 必须是静态 freestanding ARM ELF**（548B，无 libc 依赖）：recovery 环境下无法依赖动态库，
  `gen_su.py` 生成、`releases/su` 提供 U 盘直取兜底。
- **验证只看终态**：root 成功判据是 `adb shell su -c id` → `uid=0(root)`，且**重启后仍成立**；
  `adb connect` 成功、`su` 文件存在都只是过程信号，不算完成。

### 电视 2（adb root + 三段式 su 设施）

- **三段式 su 是必须的，普通 setuid su 不够**：电视 2 ROM 把所有 App 进程 `CapBnd` 置零，
  普通 setuid-root 的 `su` 提权后拿不到完整 capability，无法读 `/data/data` 私有目录。
  故用 `/system/bin/su`（460B execve 转发）→ `suwrap`（参数桥，经 `/dev/sud` FIFO）→ `sudaemon`
  （init 拉起的常驻守护，持完整 capability）。
- **watchdog 必须常驻**：`install-recovery.sh` 修复 `/sbin`(751) 与 `/data`(775) 权限并自愈，
  挂载在 `/init.rc` 的 `service flash_recovery`（class main, oneshot），重启后自动拉起。
  杀 `sudaemon` 约 15s 内 watchdog 会拉起修复——这是验证自愈的有效手段。
- **SELinux Disabled 是前提**：两电视 SELinux 本就关闭，不会因策略拦截 su；若设备 SELinux 为 Enforcing，
  上述方案不适用。

---

## 二、卸载预装铁律

- **优先用 `mv` 或 `pm uninstall`，不要直接 `rm`**：
  - 系统区（`/system/app`）：`pm uninstall` 对这类系统应用常返回 `DELETE_FAILED_INTERNAL_ERROR`，
    有效手段是 `mv` 到 `/system/app_disabled/`（电视 1）或 `rm -rf` 目录（电视 2，APK 已全量备份）。
  - 数据区（`/data/app`）：用 `pm uninstall` 清包记录；光删目录重启后应用会复活。
- **`mv` 到 `app_disabled` 可随时恢复**：重启后 PackageManager 会自动移除包记录，无需额外清理；
  恢复时 `mv` 回 `/system/app` 即可。
- **删预装前必须先确认功能依赖，不可删的有**：
  - 电视 1：`cvte-app-TvService` / `cvte-app-TvSetting` / `cvte-app-GlobalUI` / `cvte-app-Media3`（系统服务/设置）、
    `LauncherFighter`（当前桌面，删了无桌面）、`PackageInstaller_FunTv`（安装器）。
  - 电视 2：TVFactory/工厂校验、OSupdate/romupdate/Upgrad（升级）、讯飞语音遥控全家桶、
    app-tv338 系统级 AI、信号源与字幕、设置与设备管理、PackageInstaller、视频播放器、webview。
  只删推广/广告/测试/无用的预装。
- **禁用复活源头 `tv.fun.sdkmanager`**：它每次开机静默重装预置 APK。
  清理前 `pm disable tv.fun.sdkmanager`（需恢复时 `pm enable`）+ 删源 APK，否则预装会开机自动复活。
- **清理前先腾空间**：电视 1 清理释放约 76 MB，为后续下载/安装桌面补丁留空间。
- **被清包验证用「匹配数为 0」**：`pm list packages`（数据区）或目录存在性（系统区）确认被清包已全部消失，
  且重启后不再复活。

---

## 三、替换桌面铁律

- **桌面补丁只补齐资源与活动配置，不改包名/签名/主包校验**：补丁源生成时已校验 smali 结构，
  避免改出 `VerifyError` 或破坏 launcher 启动。
- **改包名/包约束前先确认 reboot 链路健康**：桌面补丁改动涉及包约束/包名，需先验证 root 与系统服务正常，
  避免改出无桌面/无系统服务。
- **部署 APK 后必须 `chmod 644 /system/app/<补丁包名>.apk`**，确保补丁可被系统加载。
- **电视 1 保留原 `LauncherFighter` 为默认桌面**，补丁只补齐图标/列表/活动，不换主 launcher。
- **电视 2 换 TV Launcher + Cx 文件管理器为默认**，并迁移 14 个第三方应用。
  电视 2 默认桌面是 `tvlauncher.apk`（`com.tvlauncher`，**TV Launcher 1.6.2 自研打补丁版**）；
  迁移应用本体**不随仓库分发**（均为网上可下载的通用应用），包名清单与获取方式见
  `releases/desktop/migrate/README.md`，各桌面 APK 角色与 dex 证据见 `releases/desktop/APK_ROLES.md`。
- **桌面验证只看终态**：默认活动拉起正确 launcher、图标/列表正常、root 仍正常，三项同时成立才算完成；
  「桌面活动拉起但图标为空」说明补丁资源未生效，不算完成。

---

## 四、通用铁律（所有操作前默念）

1. **只按终态判据验收**，过程信号（命令 OK、文件存在、connect 成功）一律不算完成。
2. **recovery 内写入只改 `/system`**，不碰 boot、不刷原厂固件。
3. **操作前先备份**：原厂固件（救砖）、被清 APK（恢复用）必须先留存。
4. **每步保留人工确认节点**：解锁/进 recovery/拔插线/首次启动/验证拍板，脚本不代劳。
5. **产物用统一版本**：刷机/部署前先按 [`releases/CHECKSUMS.md`](../releases/CHECKSUMS.md) 校验 md5，
   确保与文档对应版本一致；不要拿 `legacy/intermediate/` 里的中间产物。
6. **两电视方案独立，不要混用**：电视 1 走 system-only OTA，电视 2 走三段式 su 注入，
   各自前置条件与验证方式不同（见 `docs/03`、`docs/04` 分节）。
