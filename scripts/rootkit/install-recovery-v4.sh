#!/system/bin/sh
# 由 init 的 "service flash_recovery" 以 root + 完整 capabilities 启动。
# 职责1：拉起 sudaemon 并守护它（一旦死亡立即重启）。
# 职责2：Teclast U 盘的 ext4 数据分区(9.99G, sda2)自动挂载到 /data/sd_ext。
#   - 按分区大小(20958032个512B扇区)识别，多盘同插也不会认错
#   - U 盘不在时静默跳过（优雅降级，插上后 15 秒内自动挂上）
#   - 拔盘时自动卸载，避免僵死挂载点
# 职责3：修复 /sbin 权限（0751）。
#   /charger -> /sbin/healthd 符号链接，/sbin 默认 0750 导致普通应用
#   stat("/charger") 返回 EACCES，会让 CX文件管理器 的"系统"页签列表
#   加载崩溃（空白）。0751 只放开穿越(x)，不放开列目录(r)。

D=/dev/sud
MNT=/data/sd_ext
TARGET_SECTORS=20958032

find_appdata_dev() {
    for d in /sys/block/sd*/*/; do
        [ -e "$d/size" ] || continue
        if [ "$(cat $d/size 2>/dev/null)" = "$TARGET_SECTORS" ]; then
            echo "/dev/block/$(basename $d)"
            return 0
        fi
    done
    return 1
}

start_daemon() {
    # v10：消除"双层 sh"死锁。
    # 旧写法 `setsid busybox sh /system/bin/sudaemon &` 会 fork 出两层：
    #   外层 sh（写 pidfile 的 $$）-> 内层 busybox sh（真正 exec 3<>FIFO 读的）
    # 内层卡在 FIFO read 时外层永远 do_wait，pidfile 记录的外层进程看起来"还活着"，
    # 导致健康检查误判、watchdog 永不重启 => su 永久失效（2026-10-26 事故）。
    # 改为 setsid 直接拉起脚本（shebang 已是 /system/bin/sh），只剩一层进程。
    /system/xbin/busybox setsid /system/bin/sudaemon </dev/null >/dev/null 2>&1 &
}

# v10：健康检查——心跳文件 + 探针双保险。
# 只做"进程存在"检查无法发现 daemon 卡在 read 里（2026-10-26 事故根因）。
daemon_healthy() {
    pid=$(cat $D/pid 2>/dev/null)
    [ -n "$pid" ] || return 1
    [ -d /proc/$pid ] || return 1
    grep -q sudaemon /proc/$pid/cmdline 2>/dev/null || return 1
    case "$(awk '{print $3}' /proc/$pid/stat 2>/dev/null)" in
        Z|T|t) return 1 ;;
    esac
    [ -p $D/in ] || return 1
    # 心跳文件：sudaemon v3 每 20 秒 touch 一次，120 秒内更新过即视为健康
    if [ -f $D/heartbeat ]; then
        hb=$(/system/xbin/toybox stat -c %Y $D/heartbeat 2>/dev/null)
        now=$(date +%s 2>/dev/null)
        if [ -n "$hb" ] && [ -n "$now" ] && [ $((now - hb)) -lt 120 ]; then
            return 0
        fi
        return 1
    fi
    # 老版本 daemon（无心跳文件）回退到真实探针
    probe="__probe_$$"
    rm -f "$D/rc.$probe" 2>/dev/null
    ( printf '%s true\n' "$probe" > $D/in ) 2>/dev/null &
    wp=$!
    n=0
    while [ $n -lt 12 ]; do
        /system/xbin/busybox sleep 0.5 2>/dev/null || sleep 1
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

# v10：硬重启 daemon —— 杀掉所有 sudaemon 相关进程，重建 FIFO
reset_daemon() {
    # 杀掉 pidfile 记录的进程及其所有子进程
    pid=$(cat $D/pid 2>/dev/null)
    if [ -n "$pid" ] && [ -d /proc/$pid ]; then
        # 先杀子进程（内层 busybox sh）
        for c in /proc/[0-9]*; do
            cp_=${c#/proc/}
            [ "$(awk '{print $4}' $c/stat 2>/dev/null)" = "$pid" ] && kill -9 "$cp_" 2>/dev/null
        done
        kill -9 "$pid" 2>/dev/null
    fi
    # 兜底：按 cmdline 扫一遍
    for c in /proc/[0-9]*/cmdline; do
        case "$(cat $c 2>/dev/null)" in
            *sudaemon*)
                cp_=${c#/proc/}; cp_=${cp_%/cmdline}
                [ "$cp_" != "$$" ] && kill -9 "$cp_" 2>/dev/null
                ;;
        esac
    done
    /system/xbin/busybox sleep 1 2>/dev/null
    rm -rf $D 2>/dev/null
    mkdir -p $D 2>/dev/null
    chmod 755 $D 2>/dev/null
    mkfifo $D/in 2>/dev/null
    chmod 666 $D/in 2>/dev/null
}

ensure_sbin() {
    # rootfs 重启后恢复 0750，需要 remount rw 才能改；改完立即恢复 ro
    # 注意：root 对 0750 目录也"有 x 权限"，[ -x ] 不可用；
    # 必须用 stat 检查 others 位的真实模式值（toybox stat）
    if [ "$(/system/xbin/toybox stat -c %a /sbin 2>/dev/null)" != "751" ]; then
        mount -o remount,rw / >/dev/null 2>&1
        chmod 751 /sbin 2>/dev/null
        mount -o remount,ro / >/dev/null 2>&1
    fi
}

ensure_storage_links() {
    # /storage/sdcard0|1 指向 /data/sd_ext（U盘 ext4 分区），配合 Cx 的 SAF 补丁
    # （ax/s2/f.X() 把 o0 排除出 SAF 名单），Cx 首页"内部存储"卡片打开即为 ext4
    # 目录页，java.io 直写无授权框。
    #
    # v10：从符号链接改为真实目录 + bind mount。
    # 符号链接导致 /storage/sdcard0 的路径解析要多跳一层，且 Cx 会做 getCanonicalPath
    # 归一化后与 location 记录路径不匹配，写入路径判断出错。bind mount 后路径真实存在。
    # bind mount 必须在 init 的 mount namespace 里做（app 的 ns 继承自 init）。
    # rootfs 每次开机由 ramdisk 重建，需开机重打。
    INITPID=$(/system/xbin/toybox pidof init 2>/dev/null | cut -d' ' -f1)
    [ -n "$INITPID" ] || INITPID=$(/system/xbin/toybox pidof /init 2>/dev/null | cut -d' ' -f1)

    need=0
    # 若还是符号链接 -> 需要改造
    if [ -L /storage/sdcard0 ] || [ -L /storage/sdcard1 ]; then
        need=1
    fi
    # 若是真实目录但没有对应 bind mount -> 需要改造
    if [ ! -L /storage/sdcard0 ] && ! /system/xbin/toybox grep -q " /storage/sdcard0 " /proc/mounts 2>/dev/null; then
        need=1
    fi

    if [ "$need" = "1" ] && [ -n "$INITPID" ] && [ -d "$MNT" ]; then
        mount -o remount,rw / >/dev/null 2>&1
        # 符号链接要先删（rm -f 对目录无效，用 rm -rf 再到 mkdir）
        [ -L /storage/sdcard0 ] && rm -f /storage/sdcard0 2>/dev/null
        [ -L /storage/sdcard1 ] && rm -f /storage/sdcard1 2>/dev/null
        [ -d /storage/sdcard0 ] || mkdir -p /storage/sdcard0 2>/dev/null
        [ -d /storage/sdcard1 ] || mkdir -p /storage/sdcard1 2>/dev/null
        mount -o remount,ro / >/dev/null 2>&1
        # 在 init 的 mount ns 中绑定；Cx 进程的 ns 是 init ns 的拷贝，可见
        /system/xbin/toybox nsenter -t $INITPID -m -- mount --bind "$MNT" /storage/sdcard0 >/dev/null 2>&1
        /system/xbin/toybox nsenter -t $INITPID -m -- mount --bind "$MNT" /storage/sdcard1 >/dev/null 2>&1
    fi

    # 目录权限：属主 0:1028（sdcard_r 组）+ 777，确保 app 可写
    [ "$(/system/xbin/toybox stat -c %u:%g "$MNT" 2>/dev/null)" = "0:1028" ] || chown 0:1028 "$MNT" 2>/dev/null
    [ "$(/system/xbin/toybox stat -c %a "$MNT" 2>/dev/null)" = "777" ] || chmod 777 "$MNT" 2>/dev/null
    for d in /storage/sdcard0 /storage/sdcard1; do
        [ -d "$d" ] || continue
        [ "$(/system/xbin/toybox stat -c %a "$d" 2>/dev/null)" = "777" ] || chmod 777 "$d" 2>/dev/null
        [ "$(/system/xbin/toybox stat -c %u:%g "$d" 2>/dev/null)" = "0:1028" ] || chown 0:1028 "$d" 2>/dev/null
    done

    # v10.1：清理 $MNT 内指向自身的循环符号链接。
    # 历史上做"符号链接方案"实验时在 /data/sd_ext/ 里留过 sd_ext -> /data/sd_ext，
    # 导致任何递归遍历(ls -R / 文件管理器统计 / 媒体库扫描)无限嵌套。
    if [ -d "$MNT" ]; then
        for l in "$MNT"/*; do
            [ -L "$l" ] || continue
            tgt=$(/system/xbin/toybox readlink "$l" 2>/dev/null)
            case "$tgt" in
                "$MNT"|"$MNT"/*)
                    # 指向自身或自身子路径 -> 死循环，删除
                    rm -f "$l" 2>/dev/null
                    ;;
            esac
        done
    fi

    # v10.2：备份树读权限自检。
    # cp -a 从 NTFS 拷来的备份保留了 1023:1023 drwxrwx---，app（Cx 组里没有 1023）
    # 连读都不行 → Cx 判定不可读后整棵树走 root FIFO 兜底（每文件 3~4 次 FIFO 往返，
    # 实测只有 80KB/s）。补 a+rX 后 Cx 走 java.io 直读（实测 35MB/s+）。
    # 只在顶层缺 others-r 时才递归补，避免每次开机都全树 chmod。
    BAK="$MNT/disabled_backup_from_tv"
    if [ -d "$BAK" ]; then
        case "$(/system/xbin/toybox stat -c %a "$BAK" 2>/dev/null)" in
            ???r*|????r*|?????r*) ;;   # others 已有 r 位，跳过
            *) /system/xbin/toybox chmod -R a+rX "$BAK" 2>/dev/null ;;
        esac
    fi
}

ensure_sd_ext() {
    # 把 U 盘 ext4 分区(/data/sd_ext)暴露进"主存"fuse 视图：
    # 在 emulated fuse 守护进程(sdcard.real -l /data/media)的 mount namespace 里
    # bind mount 到 /data/media/0/sd_ext，所有 app 的 /storage/emulated/0/sd_ext
    # 即为 ext4 分区内容，走主存读写，无 SAF 授权框。
    # 注意：绑定挂载只存在于守护进程的 ns，需在其 /proc/<pid>/mounts 里检查。
    # 属主必须 1023:1023 + 770，否则 sdcard 守护进程拒绝写入。
    for p in /proc/[0-9]*/cmdline; do
        case "$(cat $p 2>/dev/null)" in
            *sdcard.real*"/data/media"*)
                SPID=${p#/proc/}; SPID=${SPID%/cmdline}
                grep -q " /data/media/0/sd_ext " /proc/$SPID/mounts 2>/dev/null && return 0
                [ -d /data/media/0/sd_ext ] || mkdir /data/media/0/sd_ext 2>/dev/null
                chown 1023:1023 /data/media/0/sd_ext 2>/dev/null
                [ "$(/system/xbin/toybox stat -c %u:%g /data/sd_ext 2>/dev/null)" = "1023:1023" ] || {
                    chown 1023:1023 /data/sd_ext 2>/dev/null
                    chmod 770 /data/sd_ext 2>/dev/null
                }
                /system/xbin/toybox nsenter -t $SPID -m -- mount --bind /data/sd_ext /data/media/0/sd_ext >/dev/null 2>&1
                return 0
                ;;
        esac
    done
}

ensure_mount() {
    DEV=$(find_appdata_dev)
    # U盘不在：如果还挂着就卸载
    if [ -z "$DEV" ]; then
        if grep -q " $MNT ext4" /proc/mounts 2>/dev/null; then
            umount "$MNT" 2>/dev/null
            umount -l "$MNT" 2>/dev/null
        fi
        return
    fi
    # U盘在：未挂载则挂载
    if ! grep -q " $MNT ext4" /proc/mounts 2>/dev/null; then
        [ -d "$MNT" ] || mkdir -p "$MNT" 2>/dev/null
        mount -t ext4 "$DEV" "$MNT" >/dev/null 2>&1
    fi
}

# v5：单实例守卫——若已有别的 watchdog 在跑，直接退出（防多实例互相拉起多个 sudaemon）
for p in /proc/[0-9]*/cmdline; do
    case "$(cat $p 2>/dev/null)" in
        */install-recovery.sh*)
            mypid=${p#/proc/}; mypid=${mypid%/cmdline}
            [ "$mypid" != "$$" ] && exit 0
            ;;
    esac
done

ensure_data_perm() {
    # init 每次开机都会把 /data /data/data 重置为 0771（others 无读位），
    # 普通应用 Java File.listFiles 失败。放开为 775（ext4 上持久，但会被 init
    # 每次开机覆盖）。v6：不再永久轮询——启动时修一次 + 开机初期有限次复查
    # （防 init 的 chmod 0771 晚于本脚本执行），之后不再碰。
    [ "$(/system/xbin/toybox stat -c %a /data 2>/dev/null)" = "775" ] || chmod 775 /data 2>/dev/null
    [ "$(/system/xbin/toybox stat -c %a /data/data 2>/dev/null)" = "775" ] || chmod 775 /data/data 2>/dev/null
}

# v6：开机初期做有限次复查（~75 秒内 5 次）：
#  - /sbin：脚本启动过早时 remount,rw / 可能失败，需重试
#  - /data：覆盖 init 晚于本脚本重置 0771 的时序窗口
# 之后彻底不再碰权限。
ensure_data_perm
ensure_storage_links
start_daemon
ensure_mount

daemon_ok() {
    daemon_healthy
}

retry=0
while [ $retry -lt 5 ]; do
    /system/xbin/busybox sleep 15
    ensure_sbin
    ensure_storage_links
    ensure_data_perm
    ensure_mount
    retry=$((retry+1))
done

while true; do
    /system/xbin/busybox sleep 15
    ensure_mount
    ensure_storage_links
    if daemon_healthy; then
        continue
    fi
    # v10：探活失败 -> 硬重启（先杀干净再重建 FIFO），而非简单再 start 一次
    reset_daemon
    start_daemon
    /system/xbin/busybox sleep 2
done
