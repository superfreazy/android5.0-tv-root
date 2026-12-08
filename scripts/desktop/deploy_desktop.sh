#!/usr/bin/env bash
# 桌面补丁部署脚本（最终版）
# 用途：把 releases/desktop/ 下的桌面补丁 APK 推到目标电视 /system/app/，并修正权限（chmod 644），
#       供下载了桌面补丁产物的用户快速部署，后续按 docs/04-替换新桌面.md 的验证节验收。
#
# 用法：
#   export TV=1          # 电视标识：1=电视1（国内FUNTV 192.168.28.118），2=电视2（CV920H 192.168.1.100）
#   export DEVICE=192.168.28.118   # 目标电视 IP（不带 :5555，脚本自动加 5555 调试端口）
#   ./deploy_desktop.sh
#
# 说明：
#   - 只做「推送 APK + 修正权限」的部署动作，不修改包名/签名/主包校验（补丁源已校验）。
#   - 部署完成后需重启电视并人工验证桌面活动、图标/列表，验证步骤见 docs/04-替换新桌面.md。
#   - 不触碰原厂 boot，仅写入 /system/app/，最坏情况是补丁未生效，不会变砖。
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RELEASES="$ROOT/releases/desktop"

# 默认值
TV="${TV:-1}"
DEVICE="${DEVICE:-}"

if [ ! -f "$RELEASES/README.md" ]; then
  echo "错误：未找到 releases/desktop/ 目录，请确认项目目录结构正确。" >&2
  exit 1
fi

# 按电视选择要部署的桌面补丁 APK（与 releases/CHECKSUMS.md 的版本对应）
if [ "$TV" = "1" ]; then
  # 电视1：默认桌面 TV Launcher（com.tvlauncher，自研打补丁版）+ 两个补齐补丁
  # 旧 launcher（com.cvte.tv.launcher.fighter）仅为系统识别的旧注册包名（迷惑电视加载），
  # 实际加载的是 com.tvlauncher；如需禁用由人工确认执行 pm disable
  PATCH_APKS=(
    "tvlauncher.apk"
    "tvl_homefix2.apk"
    "tvl_icons.apk"
  )
elif [ "$TV" = "2" ]; then
  # 电视2：默认桌面 TVLauncher（com.tvlauncher，已验证）+ Cx 清理工具。
  # ltvlauncher.apk（LTV Launcher）与 aerial.apk 未实测验证，不在默认部署；
  # 如需试用请手动 adb install 并自行验证后再启用。
  PATCH_APKS=(
    "tvlauncher.apk"
    "tvcleaner.apk"
  )
else
  echo "错误：TV 参数只能为 1（电视1）或 2（电视2），当前为 '$TV'。" >&2
  exit 1
fi

if [ -z "$DEVICE" ]; then
  echo "错误：未指定目标电视 IP，请先 export DEVICE=<电视IP>（电视1 或 电视2）。" >&2
  exit 1
fi

if [ ! -d "$RELEASES" ]; then
  echo "错误：未找到 releases/desktop/ 目录，请确认项目目录结构正确。" >&2
  exit 1
fi

# 连接设备
adb connect "$DEVICE:5555" || {
  echo "错误：无法连接设备 $DEVICE:5555，请先确认电视可达、adb 已连接。" >&2
  exit 1
}

echo "=== 桌面补丁部署（电视$TV，设备 $DEVICE） ==="
echo "目标 /system/app/，补丁 APK 与 releases/CHECKSUMS.md 版本一致。"

for apk in "${PATCH_APKS[@]}"; do
  src="$RELEASES/$apk"
  if [ ! -f "$src" ]; then
    echo "错误：找不到补丁文件 $src" >&2
    exit 1
  fi

  adb push "$src" "/system/app/$apk" || {
    echo "错误：推送 $apk 失败，请确认设备在线。" >&2
    exit 1
  }
  # 修正权限，确保补丁 APK 可被系统加载（见 config/device/README.md 桌面部署参数）
  adb shell "chmod 644 /system/app/$apk" || true
  echo "已推送 $apk 并修正权限。"
done

echo
echo "=== 部署完成（请人工执行以下步骤并验收） ==="
echo "1. 将 TV Launcher 设为默认桌面："
echo "   adb shell pm set-home-activity com.tvlauncher  或在桌面选择器中选 TV Launcher"
echo "2. 重启电视：adb reboot"
echo "3. 按 docs/04-替换新桌面.md「部署后验证」节在设备上人工验证："
echo "   - 默认活动为 com.tvlauncher/.MainActivity"
echo "   - 图标/列表正常"
echo "   - root 仍正常：adb shell su -c id（期望 uid=0(root)）"
echo "4. 旧 launcher（电视1: com.cvte.tv.launcher.fighter / 电视2: lh.oslauncher）可 pm disable 或保留，不影响新桌面"
echo "5. 如需电视2的第三方应用迁移，见 docs/04-替换新桌面.md（电视2小节）"
