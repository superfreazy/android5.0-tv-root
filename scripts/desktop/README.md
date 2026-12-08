# scripts/desktop（桌面补丁部署脚本）

> 本目录存放「桌面补丁部署」的最终脚本。桌面补丁产物（APK）本身在 [`releases/desktop/`](../../releases/desktop/)，
> 本目录的脚本只负责把产物推到电视并修正权限，不负责生成/解包 APK。

## 内容

| 文件 | 用途 |
|---|---|
| `deploy_desktop.sh` | 桌面补丁部署脚本（最终版）：按 `TV`（1/2）选择对应补丁 APK，`adb push` 到 `/system/app/` 并 `chmod 644`。详见 `docs/04-替换新桌面.md`。 |

## 用法

```bash
export TV=1          # 电视1（国内FUNTV 192.168.28.118）
export DEVICE=192.168.28.118
./deploy_desktop.sh
```

电视 2：`export TV=2; export DEVICE=192.168.1.100`。

部署完成后按 `docs/04-替换新桌面.md`「部署后验证」节人工验收（重启 + 桌面活动 + 图标/列表 + root）。

## 与校验的关系

- 刷机/部署前，先按 [`releases/CHECKSUMS.md`](../../releases/CHECKSUMS.md) 校验产物 md5，再运行本目录脚本。
- 桌面补丁 APK 的 smali 结构校验用 `build-inputs/` 的 `smali` 工具链在本地完成，不在本脚本内。
- 中间解包/迭代产物在 `legacy/intermediate/desktop_patch/`，**不要**用这里的中间产物部署。
