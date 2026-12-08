# Releases 校验和

> 所有二进制产物为本次真机验证版本，**刷机/部署前先校验 md5**，确保与文档对应版本一致。
> 校验方法：`md5sum <文件>`，与本表 md5 一致才可使用。

## 文本 / 脚本（版本一致性校验）

| 文件 | md5 | 说明 |
|---|---|---|
| `scripts/rootkit/install-recovery-v4.sh` | `c40880846ee0a809e1caadc91d20be1d` | 电视 1 watchdog（最终版） |
| `scripts/rootkit/sudaemon-v31-lf.sh` | `50e7840ae5cc18cf22ac68d324208f74` | 电视 1 sudaemon 最终版（watchdog 拉起用） |
| `scripts/rootkit/sudaemon` | `64e05857f27c2059b22dfcdd26b4738f` | 电视 2 sudaemon 常驻守护 |
| `scripts/rootkit/su` | `a248392e31ff822c0e25fcef4f27321b` | 电视 2 su 460B（与 `scripts/rootkit/su_new` 一致） |
| `scripts/rootkit/suwrap` | `299dd853fdf6ffe4664a25dfab391281` | 电视 2 su 参数桥 |
| `scripts/rootkit/su_new` | `a248392e31ff822c0e25fcef4f27321b` | 电视 1 su 衍生版本 |
| `scripts/rootkit/su_dev` | `19bde66ecab06f3c8d26a8105ece9e4e` | 电视 1 su 衍生版本 |
| `scripts/rootkit/gen_su.py` | `7db88cd468b38510391fe2d13104c599` | 生成静态 su 脚本（原始生成用） |
| `scripts/rootkit/patch_suwrap.py` | `dffc6262cad79547ed5513d6800957c9` | 补丁 suwrap 脚本 |
| `scripts/rootkit/install-recovery.sh` | `dfe6961433ce87913fe883a9fc9094dc` | 电视 2 watchdog（原始版） |
| `scripts/rootkit/install-recovery2.sh` | `69a816472897b6ad66dc465f76388042` | 电视 2 watchdog（迭代版） |
| `scripts/desktop/deploy_desktop.sh` | `b9f91dc234ca8dfb6d11bd2a2ef4288c` | 桌面补丁部署脚本（最终版，推送 APK + 修正权限） |

> 电视 1 静态 su（548B）的最终版在 `releases/su`，与 `releases/update.zip` 内自带版本一致；
> 其衍生 su 版本见 `scripts/rootkit/su_new` / `su_dev`。

## 预编译产物（下载后校验 md5）

### 电视 1 root 刷机包

| 文件 | 大小 | md5 | 说明 |
|---|---|---|---|
| `update.zip` | 10669 B | `1b08cd2aef7c28927680981dcd9444a1` | v9 system-only OTA 包（不碰 boot，recovery 安装） |
| `su` | 548 B | `4ca40d5b17c18f2b9f7df8cb374c0d9b` | 静态 freestanding ARM ELF su（U 盘直取兜底） |
| `Superuser.apk` | 6352731 B | `f4fba28e620a3797f9f66f9c931c1562` | 电视 1 授权管理 App（可选，装后 App 调 root 弹授权框） |

### 桌面替换产物

| 文件 | 大小 | md5 | 说明 |
|---|---|---|---|
| `desktop/tvcleaner.apk` | 10375 B | `9b995827a07cadf1fe90b30a8b653965` | 电视 2 Cx 替代清理工具（最终版） |
| `desktop/tvlauncher.apk` | 1280387 B | `547638d5ec25f1e0a9b94efa866b9a8a` | **两电视共用默认桌面**（TV Launcher 1.6.2 自研打补丁版 / `com.tvlauncher`，已验证） |
| `desktop/ltvlauncher.apk` | 18583899 B | `db62e17d1a356d2713128bb67fb9bc78` | **备选** TV 桌面（LTV Launcher，`com.leanbitlab.ltvL`，未实测验证，默认不部署） |
| `desktop/tvl_homefix2.apk` | 1375877 B | `563b1c5f129377d5332eb6bb2d2740ed` | 电视 1 TV Launcher 图标/列表补齐补丁（最终版） |
| `desktop/tvl_icons.apk` | 1386274 B | `984433b4470bac682e78de3483d06a77` | 电视 1 TV Launcher 图标资源（最终版） |
| `desktop/restore_apk/VADR.apk` | 919784 B | `2b01d9c31a9815addbad89040a1ed73d` | 电视 2 恢复用 VADR（预装恢复） |
| `desktop/restore_apk/filemanager_T950.apk` | 969147 B | `b6e73f3f769a25eb002738d60d1668d6` | 电视 2 恢复用文件管理器（预装恢复） |

> **未安装/未验证的可选产物**：`desktop/aerial.apk.optional`（桌面壁纸/媒体方案，md5 `ad7f1b2ce4e126c090bbe240984d4729`）。
> 此 APK 在溯源日志与 OV 会话中**没有部署/验证记录**，不属于已验证的最终产物，
> 故改名 `.apk.optional` 隔离、不列入上表校验，避免误当「已安装」产物使用。如需启用请自行验证后改名 `aerial.apk`。

| `desktop/aerial.apk.optional` | 3143905 B | `ad7f1b2ce4e126c090bbe240984d4729` | 未安装/未验证的可选产物（已隔离，供启用时核对版本） |

## 电视 2 迁移第三方应用（不随仓库分发）

> 电视 2 需迁移的 14 个第三方应用 APK **本体不随本仓库分发**（均为通用第三方应用，
> 网上可直接下载，本仓库只列清单）。完整包名清单与获取方式见
> [`releases/desktop/migrate/README.md`](desktop/migrate/README.md)；
> 部署步骤见 [`docs/04-替换新桌面.md`](../docs/04-替换新桌面.md)（电视 2 小节）。
> 这些应用不列入上表 md5 校验，因其不属「本项目实测生成、网上无来源」的产物。
