# build-inputs（编译原料目录）

> 本目录存放本项目代码工具、桌面补丁解包用的 `apktool.jar`、`smali` 工具 jar 等**编译原料**。
> 这些工具本体作为 GitHub Releases 资产或本仓库本地提供，**原料不入库仓库本体**，按需下载放到本目录使用。
> 详见 [`docs/02-tools.md`](../docs/02-tools.md) 的版本说明。

## 本目录（本地可用的原料）

以下为桌面补丁解包/校验用的代码工具（本地已提供，供 `scripts/desktop/` 使用）：

- `apktool.jar`（`apktool` 2.9.3）
- `smali` 工具链 jar 集合（`smali`、`baksmali`、`dexlib2`、`guava`、`baksmali-2.x` 等，桌面补丁校验用）
- 桌面补丁生成/解包的 Python 脚本（本地提供，见 `scripts/desktop/`）

> 本目录不存放任何最终固件、刷机包、中间版本产物；最终产物在 `releases/`，中间产物在 `legacy/intermediate/`。
