#!/system/bin/sh
# 新电视 192.168.1.100 (DASHI_FengGuoOS_CV920H / txhd) 开机 root 守护
# 由 init 的 "service flash_recovery" 以 root + 完整 capabilities 启动。
#
# 职责：
#  1. 拉起 sudaemon 并守护（死亡即重启）——本机所有 app 的 CapBnd 都是 0，
#     只有 init 拉起的进程才有完整能力集，所以必须常驻这个守护进程。
#  2. 修复 /sbin 权限 0751（/charger -> /sbin/healthd，0750 会让 app stat 失败）
#  3. 修复 /data、/data/data 为 0775（init 每次开机重置成 0771）
#
# 与 118 版的差异：本机无 U 盘 ext4 数据区需求，去掉了 sd_ext / bind mount 全部逻辑，
# 避免误改 /storage/sdcard0 影响原生 emulated 存储。

BB=/system/xbin/busybox
TB=/system/xbin/toybox
D=/dev/sud

start_daemon() {
    # 单层 exec 拉起，杜绝"双层 sh"死锁（2026-10-26 事故）
    $BB setsid /system/bin/sudaemon </dev/null >/dev/null 2>&1 &
}

daemon_healthy() {
    pid=$(cat $D/pid 2>/dev/null)
    [ -n "$pid" ] || return 1
    [ -d /proc/$pid ] || return 1
    grep -q sudaemon /proc/$pid/cmdline 2>/dev/null || return 1
    case "$(awk '{print $3}' /proc/$pid/stat 2>/dev/null)" in
        Z|T|t) return 1 ;;
    esac
    [ -p $D/in ] || return 1
    if [ -f $D/heartbeat ]; then
        hb=$($TB stat -c %Y $D/heartbeat 2>/dev/null)
        now=$(date +%s 2>/dev/null)
        if [ -n "$hb" ] && [ -n "$now" ] && [ $((now - hb)) -lt 120 ]; then
            return 0
        fi
        return 1
    fi
    probe="__probe_$$"
    rm -f "$D/rc.$probe" 2>/dev/null
    ( printf '%s true\n' "$probe" > $D/in ) 2>/dev/null &
    wp=$!
    n=0
    while [ $n -lt 12 ]; do
        $BB sleep 0.5 2>/dev/null || sleep 1
        if [ -f "$D/rc.$probe" ]; then
            rm -f "$D/rc.$probe" "$D/out.$probe" "$D/err.$probe" 2>/dev/null
            return 0
        fi
        n=$((n+1))
    done
    kill $wp 2>/dev/null
    rm -f "$D/rc.$probe" 2>/dev/null
    return 1
}

reset_daemon() {
    pid=$(cat $D/pid 2>/dev/null)
    if [ -n "$pid" ] && [ -d /proc/$pid ]; then
        for c in /proc/[0-9]*; do
            cp_=${c#/proc/}
            [ "$(awk '{print $4}' $c/stat 2>/dev/null)" = "$pid" ] && kill -9 "$cp_" 2>/dev/null
        done
        kill -9 "$pid" 2>/dev/null
    fi
    for c in /proc/[0-9]*/cmdline; do
        case "$(cat $c 2>/dev/null)" in
            *sudaemon*)
                cp_=${c#/proc/}; cp_=${cp_%/cmdline}
                [ "$cp_" != "$$" ] && kill -9 "$cp_" 2>/dev/null
                ;;
        esac
    done
    $BB sleep 1 2>/dev/null
    rm -rf $D 2>/dev/null
    mkdir -p $D 2>/dev/null
    chmod 755 $D 2>/dev/null
    mkfifo $D/in 2>/dev/null
    chmod 666 $D/in 2>/dev/null
}

ensure_sbin() {
    if [ "$($TB stat -c %a /sbin 2>/dev/null)" != "751" ]; then
        mount -o remount,rw / >/dev/null 2>&1
        chmod 751 /sbin 2>/dev/null
        mount -o remount,ro / >/dev/null 2>&1
    fi
}

ensure_data_perm() {
    [ "$($TB stat -c %a /data 2>/dev/null)" = "775" ] || chmod 775 /data 2>/dev/null
    [ "$($TB stat -c %a /data/data 2>/dev/null)" = "775" ] || chmod 775 /data/data 2>/dev/null
}

# 金锐显"硬件版本和软件不匹配"弹窗清除：
# framework 的 HardwareApi.suportHardware() 在开机 startHomeActivity 时判定无 TV 信号
# 会广播 ACTION_CTV_UPDATE_NOTE，SystemUI 用 TYPE_SYSTEM_ALERT 常驻窗口显示，
# 不会自动消失。SystemUI 自身重启后该 alert 不会重建（广播只在开机发一次），
# 因此开机完成后 kill 一次 SystemUI 即可。触摸 /data/local/tmp/skip_sui_kill 可临时禁用。
clear_update_note() {
    n=0
    while [ $n -lt 45 ]; do
        [ "$(getprop sys.boot_completed)" = "1" ] && break
        $BB sleep 2; n=$((n+1))
    done
    $BB sleep 15
    [ -f /data/local/tmp/skip_sui_kill ] && return 0
    pid=$(pidof com.android.systemui 2>/dev/null)
    if [ -n "$pid" ]; then
        kill -9 $pid 2>/dev/null
        $BB sleep 6
        # SystemUI 自愈后停在无信号页，发 Home 回到默认桌面
        am start -n com.tvlauncher/.MainActivity >/dev/null 2>&1
    fi
}

# 单实例守卫
for p in /proc/[0-9]*/cmdline; do
    case "$(cat $p 2>/dev/null)" in
        */install-recovery.sh*)
            mypid=${p#/proc/}; mypid=${mypid%/cmdline}
            [ "$mypid" != "$$" ] && exit 0
            ;;
    esac
done

ensure_data_perm
ensure_sbin
start_daemon
clear_update_note &

retry=0
while [ $retry -lt 5 ]; do
    $BB sleep 15
    ensure_sbin
    ensure_data_perm
    retry=$((retry+1))
done

while true; do
    $BB sleep 15
    if daemon_healthy; then
        continue
    fi
    reset_daemon
    start_daemon
    $BB sleep 2
done
