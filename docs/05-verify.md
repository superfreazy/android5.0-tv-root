# 验证与验收

> 判据原则：**只看设备侧终态证据**。命令返回 OK、文件存在都只是过程信号，不算完成。
> 只按最终判据验收，对应步骤见 [`docs/03-root与卸载预装.md`](03-root与卸载预装.md) 与 [`docs/04-替换新桌面.md`](04-替换新桌面.md)。

## 1. 电视 1 root 验收

```bash
adb connect 192.168.28.118:5555
adb shell su -c id
# 期望：uid=0(root) gid=0(root)

# 重启后再次确认（验证持久）
adb reboot
adb connect 192.168.28.118:5555
adb shell su -c id
# 期望：uid=0(root) gid=0(root)
```

## 2. 电视 2 root 验收

```bash
adb connect 192.168.1.100:5555
adb shell su -c id
# 期望：uid=0(root)

# 能力验证（完整 capability，可读 data 私有目录）
adb shell su -c 'id'
adb shell su -c 'cat /proc/self/status | grep CapEff'
# 期望：CapEff 覆盖完整 capability（能读 /data/data 私有目录）

# 重启后再次确认（验证持久 + watchdog 自愈）
adb reboot
adb connect 192.168.1.100:5555
adb shell su -c id
# 期望：uid=0(root)，watchdog 自动拉起守护
```

## 3. 预装清理验收

| 电视 | 判据 |
|---|---|
| 电视 1 | 被清理的 17 个预装目录/包匹配数为 0；`tv.fun.sdkmanager` 已禁用，重启后不自动装回；桌面正常 |
| 电视 2 | 被清理的 11 个数据区 + 8 个系统区包匹配数为 0；root 仍持久；桌面正常 |

```bash
# 电视 1：被清包匹配数
adb shell su -c 'ls -d /system/app/*AiQiyi* /system/app/*CIBN* /system/app/*Tencent* /system/app/*JuHaoXue* /system/app/*DangBei* 2>/dev/null'
# 期望：无输出

# 电视 2：被清包匹配数（数据区）
adb shell su -c 'pm list packages | grep -E "aweme|ktcp.tvvideo|meowtv|jerry.live|tianci.ad|titannetwork|jinad|phlox.tvwebbrowser|lh.oslauncher" | grep -v "com.android.*"'
# 期望：无匹配
```

## 4. 桌面验收

```bash
# 电视 1：默认桌面活动为原 launcher
adb shell dumpsys package com.cvte.tv.launcher.fighter | grep "mCurrentFocus"
# 期望：活动为 com.cvte.tv.launcher.fighter.LauncherFighterActivity

# 电视 2：默认桌面为 TV Launcher
adb shell dumpsys package com.tvlauncher | grep "mCurrentFocus"
# 期望：活动为 TV Launcher 主活动

# 桌面图标/列表正常：在 TV 上按 HOME 键查看
```

## 5. 常见"假成功"陷阱

| 现象 | 为什么不算成功 |
|---|---|
| `adb connect` 成功、`su` 文件存在 | 只是过程信号，不代表 root 持久、桌面正常、预装已清理 |
| 命令返回 `OK` | 只是执行成功，不代表终态符合预期 |
| 重启后 `su -c id` 成功 | 需再确认 root 持久、桌面正常、预装已清理三项同时成立 |
| 桌面活动拉起但图标为空 | 桌面补丁资源未生效，不算完成，需检查补丁部署 |

## 6. 验收流程（统一顺序）

1. 完成 root 刷机/部署 → 验 root（含重启后持久）。
2. 完成预装清理 → 验预装已清理 + 不复活 + root 仍持久。
3. 完成桌面替换 → 验桌面活动正常、图标/列表正常 + root 仍正常。
4. 三项同时成立，才算完整完成；任一项不成立，按对应文档回退（保留原预装备份/原固件）。
