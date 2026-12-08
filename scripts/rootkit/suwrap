#!/system/bin/sh
# su 桥 v4：把 su 调用路由到全能力 sudaemon（/dev/sud FIFO）。
# 兼容三种用法：
#   su -c "cmd"                     -> 单命令转发
#   su [uid|--mount-master] -c cmd  -> 同上
#   su [args] （stdin 交互）         -> 逐行桥接，兼容 CX文件管理器 的 shell 协议
#
# v4 关键改进（修复 Cx 全局死锁）：
#   1. END_OF_CMD 标记由本桥本地应答，不再经 FIFO 往返 sudaemon——
#      即使 daemon 死亡/繁忙，Cx 的协议也永不卡死（只会拿到空结果）
#   2. rc 等待限时 15 秒，超时不再无限等待
#   3. 日志瘦身：去掉 env 全量 dump，加 64KB 大小上限
PATH=/system/bin:/system/xbin:/sbin:/vendor/bin
ANDROID_ROOT=/system
export PATH ANDROID_ROOT
LOG=/data/local/tmp/suwrap_calls.log
D=/dev/sud
ts=$(date +%s)

# 日志上限 64KB，超过则截断保留尾部 16KB
if [ -f $LOG ] && [ $(wc -c < $LOG) -gt 65536 ] 2>/dev/null; then
    tail -c 16384 $LOG > $LOG.tmp 2>/dev/null && mv $LOG.tmp $LOG 2>/dev/null
fi
echo "[$ts] v4 uid=$(id -u) ppid=$PPID argc=$# args=[$*]" >> $LOG 2>/dev/null

alive() {
    p=$(cat $D/pid 2>/dev/null)
    [ -n "$p" ] && [ -p $D/in ] && grep -q sudaemon /proc/$p/cmdline 2>/dev/null
}

# 从参数里找 -c <cmd>（兼容 su -c、su 0 -c、su --mount-master -c）
cmd=""
prev=""
for a in "$@"; do
    if [ "$prev" = "-c" ]; then cmd="$a"; break; fi
    prev="$a"
done

wait_res() {
    t=0
    while [ ! -f "$D/rc.$1" ]; do
        t=$((t+1))
        [ $t -gt 150 ] && { echo "TIMEOUT[$1]" >> $LOG 2>/dev/null; break; }
        sleep 0.1
    done
}

fwd() {
    echo "CMD[$1]: $2" >> $LOG 2>/dev/null
    id="$$x$1"
    printf '%s %s\n' "$id" "$2" > $D/in
    wait_res "$id"
    cat $D/out.$id 2>/dev/null
    cat $D/err.$id 2>/dev/null >&2
    echo "OUT[$1]:" >> $LOG 2>/dev/null
    head -c 300 $D/out.$id 2>/dev/null >> $LOG
    echo >> $LOG
}

if [ -n "$cmd" ] && alive; then
    fwd 0 "$cmd"
    exit 0
fi

if alive; then
    # 交互桥：逐行读 stdin 转发。
    # Cx 协议每条命令伴随两个标记行，本地应答不走 FIFO：
    #   echo END_OF_CMD      -> stdout 输出 END_OF_CMD
    #   >&2 echo END_OF_CMD  -> stderr 输出 END_OF_CMD
    n=0
    while IFS= read -r line; do
        case "$line" in
            "echo END_OF_CMD")
                echo "END_OF_CMD"
                echo "MARK[$n] stdout" >> $LOG 2>/dev/null
                ;;
            ">&2 echo END_OF_CMD")
                echo "END_OF_CMD" >&2
                echo "MARK[$n] stderr" >> $LOG 2>/dev/null
                ;;
            "")
                : ;;
            *)
                n=$((n+1))
                fwd "$n" "$line"
                ;;
        esac
    done
    exit 0
fi

# 回退：直接 root shell（能力受限，聊胜于无）
echo "[$ts] FALLBACK exec sh direct" >> $LOG 2>/dev/null
exec /system/bin/sh "$@"
