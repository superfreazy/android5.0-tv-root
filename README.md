# android5.0-tv-root

> Android 5.1 智能电视（**Amlogic / TV）root 刷机 + 清理预装 + 替换新桌面** 的开源工具与预编译产物：
>
> 针对两台已验证的真机电视，提供「root 获取 → 清理预装软件 → 替换默认桌面」的完整、可复现路径，
> 以及能在真机上快速刷机/验证的预编译产物。目录结构、文档叙事与同类项目
> [`whyred-linux`](https://github.com/superfreazy/whyred-linux)、`virgo-linux`、`A688T-Linux` 保持一致。

- 目标电视 1：`192.168.28.118:5555` — TP.ATM30.PB818 / 国内 FUNTV StarkOS（`MD_FANGZHOU_CN_T920L_5_1_512M_STARKOS_FUNTV`，基线 1.5.6，内核 3.14.29，SELinux Disabled）
- 目标电视 2：`192.168.1.100:5555` — `DASHI_FengGuoOS_CV920H-U42-M215HGE-V20190823`（Amlogic txhd，Android 5.1.1 / API 22 / userdebug / test-keys）

## 🔴 开始之前（不满足就别动手）

| 门槛 | 怎么确认 | 不满足的后果 |
|---|---|---|
| **电视 bootloader 可刷** | `adb shell getprop ro.secureboot.lockstate` → `unlocked`（Android 5.1 无 fastboot，刷机走 recovery） | recovery 无法安装包，刷机失败 |
| **已具备 recovery 入口** | 可 `adb reboot recovery`，或断电后按机身恢复键 | 无法进入刷机/安装流程 |
| **原厂 boot 备份（电视 1 必需）** | 电视 1 需保留原版整包固件作为救砖备份 | 出问题无法还原 |
| **能连上电视** | `adb devices` 可见目标 IP:5555 | 无法执行任何设备操作 |

> 电视均为 Android 5.1 / 内核 3.14 时代的老机型，**不适用 Linux 侧的 `fastboot`**。
> 刷机统一走 recovery（U 盘 / 系统升级入口），不触碰原厂 bootloader 与抗变砖机制。
> 操作不当有变砖风险，请先备份、按 [`docs/06-lessons.md`](docs/06-lessons.md) 的铁律操作，并先做人工确认。

## 这是什么 / 不是什么

- **是**：一台 Amlogic Android 5.1 电视的 root 方案（两个电视分别验证通过）、预装清理方法、
  替换默认桌面的补丁与产物，可直接下载刷机/验证；文档只给最终结论与规则，不含调试过程细节。
- **不是**：Linux 内核移植、不是小米/高通通用 root 教程、不是通用 TV 刷机教程。只针对上述两台 Android 5.1 电视。
- **风险**：涉及 recovery 内写入 `/system` 或刷入桌面补丁，操作不当可能影响系统。
  按本文档步骤执行，并在每步保留人工确认节点。本项目按原样提供，不附带任何担保。

## 目标机与最终状态

| 项目 | 电视 1（192.168.28.118） | 电视 2（192.168.1.100） |
|---|---|---|
| 机型 / 代号 | TP.ATM30.PB818 / `MD_FANGZHOU_CN_T920L_5_1_512M_STARKOS_FUNTV` | `DASHI_FengGuoOS_CV920H-U42-M215HGE-V20190823` |
| 平台 | Android 5.1.1 / API 22 / armeabi-v7a / 内核 3.14.29（FUNTV StarkOS，基线 1.5.6） | Android 5.1.1 / API 22 / userdebug / test-keys / 内核 3.14 系（Amlogic txhd） |
| SELinux | Disabled（原本关闭） | Disabled |
| root 方案 | **system-only OTA 包 v9**（不碰 boot，恢复进 recovery 后装，零变砖风险） | **adb root + system 三段式 su 设施**（watchdog 常驻，重启自动生效，不靠 OTA 包） |
| root 持久 | 重启后 `su -c id` → `uid=0(root)` | 重启后 `su -c id` → `uid=0(root)`、`CapEff` 覆盖完整 capability |
| 卸载预装 | 已禁用 17 个预装（`mv` 到 `app_disabled`，可恢复） | 已卸载 11 个数据区 + 8 个系统区（最终定稿，APK 已全量备份） |
| 默认桌面 | 换自研打补丁版 TV Launcher（`com.tvlauncher`）为默认，旧 LauncherFighter 仅为伪装包名（迷惑电视加载） | 已换 TV Launcher 为默认桌面，+ Cx 文件管理器，迁移 14 个第三方应用 |

## 完整链路（两条电视分开）

```
电视 1（192.168.28.118，国内 FUNTV）
  出厂 Android 5.1 StarkOS
   │
   │  ① root：system-only OTA 包 v9（U 盘 recovery 安装，不碰 boot）
   │     docs/03-root与卸载预装.md（电视 1 小节）
   ▼
  ② 卸载预装：17 个预装 mv 到 app_disabled（可恢复）
   ├── docs/03-root与卸载预装.md（电视 1 小节）
   ▼
  ③ 替换桌面：桌面补丁（图标/列表/新桌面）
   └── docs/04-替换新桌面.md（电视 1 小节）

电视 2（192.168.1.100，CV920H）
  出厂 Android 5.1 CV920H
   │
   │  ① root：adb root + system 三段式 su 设施（watchdog 常驻）
   │     docs/03-root与卸载预装.md（电视 2 小节）
   ▼
  ② 卸载预装：11 数据区 + 8 系统区
   ├── docs/03-root与卸载预装.md（电视 2 小节）
   ▼
  ③ 替换桌面：TV Launcher + Cx + 迁移第三方应用
   └── docs/04-替换新桌面.md（电视 2 小节）
```

只想拿成品的，直接用下方「下载预编译产物」；要从脚本自己部署的，读对应文档的「使用工具/步骤」。

## 两条路线（按目标选一条）

| 路线 | 适合谁 | 文档 |
|---|---|---|
| **A. 用预编译产物快速刷机/验证** | 只想拿到 root + 清理预装 + 替换桌面的成品，直接下载刷机 | [`releases/` 目录资产 + [`docs/03`](docs/03-root与卸载预装.md) / [`docs/04`](docs/04-替换新桌面.md) 的刷机小节 |
| **B. 从脚本手动部署** | 要自己调整 rootkit 脚本或桌面补丁，先跑脚本再刷机 | [`scripts/rootkit/`](scripts/rootkit/) 与 [`scripts/desktop/`](scripts/desktop/) |

两条路线共享同一套「备份 → 部署 → 验证」的流程，脚本只负责把最终产物放进 `/system`，
刷机步骤与人工确认节点见对应文档。

## 下载预编译产物

二进制作为 **GitHub Releases 资产** 分发，从 `<https://github.com/<your-user>/android5.0-tv-root/releases/latest>`
下载后放到 `releases/`，按 [`releases/CHECKSUMS.md`](releases/CHECKSUMS.md) 校验后再刷：

| 资产 | 用途 | 说明 |
|---|---|---|
| `releases/update.zip` | 电视 1 root 刷机包（v9 system-only OTA） | U 盘 recovery 安装，不碰 boot |
| `releases/su` | 电视 1 静态 su（548B freestanding ARM ELF） | 刷机包内自带，U 盘直取兜底通道用 |
| `releases/Superuser.apk` | 电视 1 授权管理 App（可选） | 装后 App 调 root 弹授权框 |
| `releases/desktop/` | 两电视桌面替换产物 | 含 TV Launcher / Cx / tvcleaner / 桌面补丁 / 迁移第三方应用 / 恢复用 APK |
| `releases/desktop/migrate/` | 电视 2 迁移应用清单（不随仓库分发） | 14 个通用第三方应用包名与获取方式，详见 `migrate/README.md` |
| `releases/desktop/restore_apk/` | 电视 1 恢复用 APK | VADR、预装文件管理器，原预装保留 |

> 生成的桌面 APK（`tvl_homefix2` / `tvl_icons` / `tvcleaner` / `tvlauncher`）
> 为**自研打补丁**产物（在 wiiguy `com.tvlauncher` 1.6.2 / GPL-3.0 基础上定制），网上无同版本直接下载，
> 直接放在 `releases/desktop/` 供他人下载后快速刷机验证。
> 其中 `tvlauncher`（`com.tvlauncher`，TV Launcher 1.6.2 自研打补丁版）是**两电视共用的默认桌面**。
> 电视 1 的旧 LauncherFighter（`com.cvte.tv.launcher.fighter`）仅为注册的伪装包名（迷惑电视加载用），实际加载的是自研 TV Launcher。
>
> **备选/未验证项**（默认不部署，启用需自行验证）：`aerial`（壁纸/媒体方案，已隔离为 `aerial.apk.optional`）、
> `ltvlauncher`（LTV Launcher，`com.leanbitlab.ltvL`，未实测）。

## 前置条件（精要）

- **设备**：两台电视均需已连上 `adb`（`adb devices` 可见 `IP:5555`）、可进 recovery；电视 1 需原厂固件备份（救砖用）。
- **主机**：Windows（已用 adb 1.0.41 / Platform Tools 34.0.5 验证）或 Linux（`adb` / `sdcc` 等可选）。
- **工具**（版本与来源见 [`docs/02-tools.md`](docs/02-tools.md)）：Android Platform Tools、`apktool` 2.9.3（桌面补丁解包/重建）、`smali` 工具链（桌面补丁校验）、`Python 3`（校验脚本用）。
- **必读**：[`docs/01-prerequisites.md`](docs/01-prerequisites.md) 与 [`docs/06-lessons.md`](docs/06-lessons.md) 的铁律。

## 仓库结构

```
.
├── docs/                 说明文档
│   ├── 01-prerequisites.md         前置条件（门槛 / 设备 / 工具 / 网络 / 人工介入节点 / 自检）
│   ├── 02-tools.md                工具清单（版本 / 来源）
│   ├── 03-root与卸载预装.md        第一部分：root 刷机 + 清理预装（两个电视分两个小节）
│   ├── 04-替换新桌面.md            第二部分：替换默认桌面（两个电视分两个小节）
│   ├── 05-verify.md                验证与验收（root / 桌面 / 预装）
│   ├── 06-lessons.md               经验教训与踩坑总结（只列最终结论与规则）
│   ├── 07-partition-map.md         分区与挂载布局
│   └── 08-intermediate-version-guide.md  中间版本与废弃配置说明（对应 legacy/intermediate）
├── config/
│   ├── device/               设备端最终配置（两电视 rootkit / 桌面部署参数）
│   └── rootkit/              最终 rootkit 配置（两电视 su / watchdog 参数）
├── scripts/
│   ├── rootkit/             两电视最终 rootkit 脚本（su / suwrap / sudaemon / watchdog）
│   ├── desktop/              桌面补丁部署脚本与校验脚本
│   └── verify/               产物校验脚本（md5 / size / 版本一致性）
├── releases/               【最终产物目录】预编译产物（从 Releases 下载后放这里）
│   ├── 文本说明 / CHECKSUMS.md（校验和）
│   └── update.zip、su、Superuser.apk、desktop/...
├── build-inputs/           【编译原料目录】打包输入（本项目的代码工具、补丁源，不入库本体）
└── legacy/                 【废弃区】中间版本与废弃配置
    ├── README.md
    └── intermediate/       中间版本产物与废弃配置隔离目录（本体不入库，仅留 README 溯源）
```

> 三层隔离：`releases/`（最终使用）→ `scripts/`（可复现脚本）→ `legacy/intermediate/`（废弃）。
> 编新模块或调整补丁时只读 `releases/` 与 `scripts/`，不会误拿 `legacy/` 里的中间产物。

## 重要约定（铁律摘要）

1. **只按终态判据验收**：root 验 `su -c id` → `uid=0(root)`；桌面验默认活动拉起正确 launcher；预装验被清包匹配数为 0。
   `adb connect` 成功、`su` 存在都只是过程信号，不算完成。
2. **recovery 内写入只改 `/system`**：不碰 boot、不刷原厂固件，最坏情况是 su/补丁没写入，不会变砖。
   电视 1 的 OTA 包是 system-only；电视 2 是直接往 `/system` 注入。
3. **卸载预装用 `mv` 或 `pm uninstall`，避免直接 `rm`**：可随时恢复，且重启后 PackageManager 会自动移除包记录。
4. **改包名/改包约束前先确认依赖**：电视 1 的 `cvte-app-TvService` / `cvte-app-TvSetting` /
   `LauncherFighter` / `PackageInstaller_FunTv` 等**不可删**（删了会无桌面/无系统服务）；
   电视 2 的 `tv.fun.sdkmanager`、语音遥控全家桶、`webview`、设置、播放器**有功能依赖，不能删**。
5. **产物用统一版本**：`releases/CHECKSUMS.md` 记录了所有二进制的 md5，刷机前先校验，确保和文档对应版本一致。
6. **人工介入节点提前知道**：解锁/进 recovery/拔插线/首次启动等待/验证后拍板，这几处必须人工确认，脚本不代劳。

## 许可

- 本项目原创脚本、配置、文档采用 **GPL-2.0**（见 [LICENSE](LICENSE)）——与生成的桌面补丁 APK 许可保持一致。
- 第三方工具（Android Platform Tools、`apktool`、`smali` 工具链、recovery/OTA 相关 AOSP 组件）各自遵循其原始许可；
  本仓库只引用下载链接与用法，不重新分发其源码。

## 致谢与参考

- 同类项目（目录结构与叙事参照）：
  - [whyred-linux](https://github.com/superfreazy/whyred-linux)（Redmi Note 5 改 Linux，结构范式）
  - [virgo-linux](https://github.com/superfreazy/virgo-linux)（小米 Note Linux）
  - [A688T-Linux](https://github.com/superfreazy/A688T-Linux)（联想 A688T）
- 参考来源：两个电视本次实测的 root / 预装 / 桌面方案（原始说明见 `legacy/intermediate/raw_intermediate/` 下的溯源文档），
  桌面补丁 APK 为本次实测生成的、网上无来源的产物，已放入 `releases/desktop/`。
