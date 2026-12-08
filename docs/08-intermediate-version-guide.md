# 中间版本与废弃配置说明（对应 legacy/intermediate）

> 本文档说明 `legacy/intermediate/` 里的中间产物与废弃配置，只做溯源与隔离说明，
> **中间产物本体不入库，仅在本机留档**。最终产物在 `releases/`，可复现脚本在 `scripts/`。

## 三层隔离

| 层 | 目录 | 含义 |
|---|---|---|
| 最终使用 | `releases/` | 已验证的预编译产物（OTA root 包、su、桌面补丁、迁移应用） |
| 可复现脚本 | `scripts/rootkit/`、`scripts/desktop/`、`scripts/verify/` | 部署与校验脚本 |
| 废弃 | `legacy/intermediate/` | 调试过程中的中间版本产物、中间固件、中间补丁、中间测试产物 |

编新模块或调整补丁时只读 `releases/` 与 `scripts/`，不会误拿 `legacy/intermediate/` 里的中间产物。

## 中间版本产物梳理（legacy/intermediate 内容）

`legacy/intermediate/` 按用途分为三个子目录：

- `ota_intermediate/` — 电视 1 OTA 包刷机过程中的中间版本：`update-binary-v3` ~ `update-binary-v9` 模板与生成脚本、`make_ota3` ~ `make_ota9` 生成脚本、`update-binary` / `update-binary-sysroot` 等中间产物。其中 `update.zip`（v9 最终版）已复制到 `releases/update.zip`。
- `fw_work/fw100`、`fw_work/fw118` — 电视 1 的固件/内核中间工作目录（中间版固件、中间 DEX/odex、中间配置），最终固件不在本仓库，中间产物废弃隔离。
- `desktop_patch/` — 桌面补丁解包与补丁迭代的中间产物：原解包目录（`ctv_dec`/`sui_dec`/`tvf_dec`）、各补丁迭代 XML（`d1.xml`~`uiN.xml`、`v1.xml`~`v3.xml` 等）、中间测试文件。最终桌面补丁产物已复制到 `releases/desktop/`。
- `raw_intermediate/` — 原始调试日志与测试产物（溯源文档、中间日志、测试二进制与截图）：含两个电视的原始说明文档（`U盘刷root-实测结论与步骤.md`、`ROOT成功-使用说明.md`、`root-注入说明与刷机步骤.md`、`预装清理记录.md`、固件校验报告）、中间调试日志（`traces.txt`、`lc118_*`、`tv118_dump.txt` 等）、中间测试文件与早期截图。

## 版本梳理（关键版本对应）

| 产物 | 最终版本（在 `releases/`） | 中间版本（在 `legacy/intermediate/`） | 说明 |
|---|---|---|---|
| 电视 1 root 刷机包 | `releases/update.zip`（v9，10669B，md5 `1b08cd2aef7c28927680981dcd9444a1`） | `ota_intermediate/update-binary-v3` ~ `update-binary-v9`、`make_ota3` ~ `make_ota9` | v3 修复重启循环、v6 改日志落盘、v7 提 su、v8 busybox、v9 自研 548B 静态 su 最终成功；`update.zip` 为 v9 最终产物 |
| 电视 1 su | `releases/su`（548B，md5 `4ca40d5b17c18f2b9f7df8cb374c0d9b`） | `ota_intermediate/` 下各版本模板与生成脚本 | v9 最终版本 |
| 电视 1 桌面补丁 | `releases/desktop/tvl_homefix2.apk`、`releases/desktop/tvl_icons.apk` | `desktop_patch/` 下解包目录与补丁迭代 XML | 最终补丁已生成并验证，中间解包/迭代保留用于溯源 |
| 电视 2 rootkit 脚本 | `scripts/rootkit/`（最终版） | `tv2_work/rootkit/` 中间脚本 | 最终版在 `scripts/rootkit/`，中间版已隔离 |
| 中间固件 | 无（不在仓库） | `legacy/intermediate/fw_work/` | 中间版固件废弃，避免误用 |

## 判定规则（编完新东西先看这三条）

1. **最终产物**：按 [`releases/CHECKSUMS.md`](../releases/CHECKSUMS.md) 的 md5 校验，确认与文档对应版本一致。
2. **最终脚本**：用 `scripts/rootkit/` 与 `scripts/desktop/` 的脚本部署，不要用 `legacy/intermediate/` 里的中间脚本。
3. **废弃中间产物**：只在调试溯源时读取 `legacy/intermediate/raw_intermediate/` 下的原始说明文档，本体不要用于部署。
