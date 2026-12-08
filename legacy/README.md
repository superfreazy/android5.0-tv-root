# legacy —— 中间版本与废弃配置

**这里没有任何东西该被刷进电视。** 目录用于把调试过程中的中间产物从工作区隔离出来，
避免以后调整脚本或补丁时拿错文件。二进制不入库（`.gitignore` 已排除），只在本机留档。

## 三层隔离

| 层 | 目录 | 含义 |
|---|---|---|
| 最终使用 | `../releases/` | 已验证的预编译产物（OTA root 包、su、桌面补丁、迁移应用） |
| 可复现脚本 | `../scripts/rootkit/`、`../scripts/desktop/`、`../scripts/verify/` | 部署与校验脚本 |
| 废弃 | `intermediate/`（本目录） | 调试过程中的中间版本产物、中间固件、中间补丁、中间测试产物 |

编新脚本或调整桌面补丁时只读 `releases/` 与 `scripts/`，不会碰到这里。

## 中间产物梳理（legacy/intermediate 内容）

| 子目录 | 内容 | 说明 |
|---|---|---|
| `ota_intermediate/` | 电视 1 OTA 刷机中间版本：`update-binary-v3`~`update-binary-v9` 模板与生成脚本、`make_ota3`~`make_ota9`、中间 `update-binary`/`update-binary-sysroot` | v3~v9 刷机过程中间产物，最终 `update.zip`（v9）在 `../releases/` |
| `fw_work/fw100`、`fw_work/fw118` | 中间固件/内核工作目录（中间版固件、中间 DEX/odex、中间配置） | 中间固件废弃，避免误用 |
| `desktop_patch/` | 桌面补丁解包与补丁迭代中间产物：原解包目录（`ctv_dec`/`sui_dec`/`tvf_dec`）、补丁迭代 XML（`d1.xml`~`uiN.xml`、`v1.xml`~`v3.xml` 等） | 中间解包/迭代保留用于溯源，最终桌面补丁在 `../releases/desktop/` |
| `raw_intermediate/` | 原始调试日志与测试产物（溯源文档、中间日志、测试二进制与截图） | 含两个电视的原始说明文档与中间调试日志，用于溯源，不用于部署 |

## 版本对应（关键）

| 产物 | 最终版本（在 `../releases/` 或 `../scripts/`） | 中间版本（在 `intermediate/`） | 说明 |
|---|---|---|---|
| 电视 1 root 刷机包 | `../releases/update.zip`（v9） | `ota_intermediate/update-binary-v3`~`v9`、`make_ota3`~`make_ota9` | 最终版本为 v9 |
| 电视 1 su | `../releases/su`（548B） | `ota_intermediate/` 下各版本模板与生成脚本 | 最终为 548B 静态 su |
| 电视 2 rootkit 脚本 | `../scripts/rootkit/`（最终版） | 中间脚本已隔离 | 最终版在 `scripts/rootkit/` |
| 桌面补丁 | `../releases/desktop/`（最终补丁） | `desktop_patch/` 下解包与迭代中间产物 | 最终补丁已生成验证 |

## 判定规则（编完新东西先看这三条）

1. **最终产物**：按 `../releases/CHECKSUMS.md` 的 md5 校验，确认与文档对应版本一致。
2. **最终脚本**：用 `../scripts/rootkit/` 与 `../scripts/desktop/` 的脚本部署，不要用 `intermediate/` 里的中间脚本。
3. **废弃中间产物**：只在调试溯源时读取 `intermediate/raw_intermediate/` 下的原始说明文档，本体不要用于部署或刷机。
