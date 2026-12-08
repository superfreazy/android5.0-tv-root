# releases/desktop/migrate/

> 本目录存放「电视 2 从电视 1 导出的 14 个第三方应用 APK」（迁移用）。
> 这些 APK **本体不随本仓库分发**，本目录只留说明，不入库二进制。

## 为什么不放本体

- 这 14 个 APK 均为通用第三方应用（VLC、LocalSend、RadioDroid2、PantV、影视盒子、
  Cx 文件管理器、键盘类工具等），**网上可直接下载**，来源广泛，无需本仓库重复分发。
- 仓库定位为「本项目实测生成、网上无来源的产物」（即 `releases/desktop/` 下的
  `ltvlauncher.apk` / `tvlauncher.apk` / `tvcleaner.apk` / `tvl_homefix2.apk` /
  `tvl_icons.apk` / `restore_apk/`）；迁移应用不属于此类，故只列清单。
  （`aerial.apk.optional` 为未实测安装的可选壁纸/媒体方案，已隔离，不属已验证产物。）

## 14 个迁移应用清单（从电视 1 导出 → 迁移到电视 2）

| 包名 | 说明 | 获取方式 |
|---|---|---|
| `com.tvlauncher` | TV Launcher（迁移版） | 电视 1 `pm path` 导出 |
| `com.cxinventor.file.explorer` | Cx 文件管理器（补丁版） | 电视 1 导出 |
| `com.android.adbkeyboard` | ADBKeyboard 键盘工具 | 电视 1 导出 |
| `org.videolan.vlc` | VLC | 电视 1 导出 |
| `org.localsend.localsend_app` | LocalSend | 电视 1 导出 |
| `net.programmierecke.radiodroid2` | RadioDroid2 | 电视 1 导出 |
| `com.liskovsoft.leankeyboard` | LeanKey 键盘 | 电视 1 导出 |
| `com.limelight` | Limelight | 电视 1 导出 |
| `com.wubage.pantv` | PantV | 电视 1 导出 |
| `com.hg.tv` | HG TV | 电视 1 导出 |
| `com.github.hisense.osc.tk` | 海信远程指令 | 电视 1 导出 |
| `com.phlox.tvwebbrowser` | TV 浏览器 | 电视 1 导出 |
| `com.awe.dev.pro.tv` | AWE TV | 电视 1 导出 |
| `com.netease.filmlytv` | 影视盒子 | 电视 1 导出 |

## 部署方式（电视 2）

- 按 `docs/04-替换新桌面.md`（电视 2 小节），用 `adb install -r <apk>` 逐个安装上述应用即可；
- 电视 1 导出命令参考：`pm path <包名>` 取路径 → `adb pull <路径>` 拿到 APK 再安装到电视 2。
