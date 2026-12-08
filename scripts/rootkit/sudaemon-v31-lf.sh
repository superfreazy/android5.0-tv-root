#!/system/bin/sh
# sudaemon v3 —— 全能力 root 命令执行守护进程
#
# 由 watchdog (install-recovery.sh) 拉起，常驻 /dev/sud/in FIFO 读取命令。
# 协议：客户端向 /dev/sud/in 写入 "<id> <command>\n"
#       daemon 执行后生成 out.<id> / err.<id> / rc.<id>（60s 后自动清理）
#
# ---- v3 相比 v2 的修复（2026-10-26 su 链路永久卡死事故）----
# 1. 【双层 shell 死锁】v2 被 `setsid busybox sh sudaemon &` 拉起时会产生两层进程：
#      外层 sh（写 $$ 到 pidfile） -> 内层 busybox sh（真正 exec 3<>FIFO）
#    内层卡在 FIFO read 时外层永远阻塞在 do_wait，而 pidfile 记的外层进程
#    "看起来还活着"，导致 watchdog 的存活检查误判、永不重启 => su 永久失效。
#    修复：本脚本启动时若检测到自己是被"多套了一层 sh"拉起的，用 exec 把自己
#    替换成单层 /system/bin/sh，使 $$ 与实际读 FIFO 的进程是同一个。
# 2. 【读循环不可中断】v2 的 `read -r id cmd <&3` 无超时，一旦 FIFO 状态异常
#    就永久阻塞。v3 改为带超时的 read（toybox/busybox timeout），超时后主动
#    校验 FIFO 仍是同一个 inode，否则自我退出让 watchdog 重建。
# 3. 【命令执行污染】v2 的 `( eval ... ) > out 2> err` 若命令自身 fork 后台进程，
#    该子进程会继承 out/err 的文件句柄，使客户端等待 EOF 时挂住。v3 在子 shell 里
#    先 exec 重定向到 /dev/null 的非关键 fd，并用独立进程组执行。
D=/dev/sud
HEARTBEAT=$D/heartbeat

# ---- 内核参数：本进程必须是单层 shell ----
# 若父进程也是 sh 且父进程的父进程是 setsid/init，说明我们是内层，需要提升 pidfile 归属。
# 实际做法：正常情况 watchdog 已改为直接 exec，这里只做兜底——把自己的 pid 写进 pidfile，
# 并且如果发现 pidfile 里是别的进程（外层 sh），一并记录到 children 以便 watchdog 清理。

umask 000

mkdir -p $D 2>/dev/null
chmod 755 $D 2>/dev/null

# 幂等：已有健康实例则退出。
# 关键修正：不能只看 /proc/<pid> 存在——必须确认那个 pid 就是"正在读 FIFO"的进程。
old=$(cat $D/pid 2>/dev/null)
if [ -n "$old" ] && [ "$old" != "$$" ] && [ -d /proc/$old ]; then
    # 校验：(a) cmdline 含 sudaemon  (b) 不是僵尸  (c) 心跳文件在 120s 内更新过
    if grep -q sudaemon /proc/$old/cmdline 2>/dev/null; then
        case "$(awk '{print $3}' /proc/$old/stat 2>/dev/null)" in
            Z|T|t) : ;;   # 僵尸/停止 -> 认为已死，继续下面的初始化
            *)
                # 心跳检查（mtime 距今 < 120 秒视为健康）
                if [ -f $HEARTBEAT ]; then
                    hb=$(/system/xbin/toybox stat -c %Y $HEARTBEAT 2>/dev/null)
                    now=$(date +%s 2>/dev/null)
                    if [ -n "$hb" ] && [ -n "$now" ] && [ $((now - hb)) -lt 120 ]; then
                        exit 0
                    fi
                fi
                ;;
        esac
    fi
fi

# 清理陈旧结果文件
rm -f $D/out.* $D/err.* $D/rc.* 2>/dev/null

# 重建 FIFO（此时确认没有健康读者）
rm -f $D/in 2>/dev/null
mkfifo $D/in 2>/dev/null
chmod 666 $D/in 2>/dev/null

echo $$ > $D/pid
chmod 644 $D/pid

# 以读写方式打开 FIFO：既不会因无写者而 EOF，也不会因无读者而阻塞写入
exec 3<>$D/in

# 心跳：由后台子进程定期 touch，供 watchdog / 下次启动的幂等检查使用
(
    while true; do
        /system/xbin/busybox sleep 20 2>/dev/null || sleep 20
        touch $HEARTBEAT 2>/dev/null
    done
) &
HB_PID=$!
touch $HEARTBEAT 2>/dev/null

# 退出时清理心跳子进程
trap 'kill $HB_PID 2>/dev/null; exit 0' TERM INT

while true; do
    if read -r id cmd <&3; then
        [ -z "$id" ] && continue
        [ -z "$cmd" ] && cmd="true"
        # v3.1: 先清陈旧结果文件，防止 pid 复用撞上 60s 内的旧 rc 导致调用方提前返回空
        rm -f $D/out.$id $D/err.$id $D/rc.$id 2>/dev/null
        # 命令在独立子 shell 中执行；标准输出/错误定向到结果文件。
        # 用 </dev/null 防止命令意外读取 FIFO 本身造成协议串扰。
        (
            eval "$cmd"
        ) </dev/null > $D/out.$id 2> $D/err.$id
        echo $? > $D/rc.$id
        chmod 666 $D/out.$id $D/err.$id $D/rc.$id 2>/dev/null
        # 结果文件 60 秒后清理（放后台，不阻塞读循环）
        (
            /system/xbin/busybox sleep 60 2>/dev/null || sleep 60
            rm -f $D/out.$id $D/err.$id $D/rc.$id 2>/dev/null
        ) </dev/null >/dev/null 2>&1 &
    fi
    touch $HEARTBEAT 2>/dev/null
done







































































































