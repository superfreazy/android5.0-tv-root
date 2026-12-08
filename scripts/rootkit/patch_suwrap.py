import io

p = r"C:/Users/wangshangce/WorkBuddy/2026-10-22-07-09-27/suwrap_dev"
s = io.open(p, encoding='utf-8', newline='').read()
s = s.replace('\r\n', '\n')
if 'suwrap_calls.log' in s:
    print("ALREADY_HAS_LOG")
    raise SystemExit

marker = 'D=/dev/sud\n'
log = (
    'LOG=/data/local/suwrap_calls.log\n'
    'ts=$(date +%s)\n'
    'echo "[$ts] uid=$(id -u) ppid=$PPID argc=$# args=[$*]" >> $LOG 2>/dev/null\n'
    'echo "[$ts]   capeff=$(grep CapEff /proc/self/status 2>/dev/null | sed \'s/.*: //\')" >> $LOG 2>/dev/null\n'
)
assert s.count(marker) >= 1
s = s.replace(marker, log + marker, 1)

tail = 'exec /system/bin/sh "$@"\n'
assert s.count(tail) == 1
s = s.replace(tail,
              'echo "[$(date +%s)]   FALLBACK: exec sh direct" >> $LOG 2>/dev/null\n' + tail, 1)

io.open(p, 'w', encoding='utf-8', newline='').write(s)
print("OK len=", len(s))
