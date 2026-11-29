#!/usr/bin/env bash
# 阶梯并发扫描 + 资源采样
set -euo pipefail
cd "$(dirname "$0")/.."
source bench/digest-snap.sh

JAR=${JAR:-target/demoStu-0.0.1-SNAPSHOT.jar}
URL=${URL:-http://127.0.0.1:8080/api/major/1/courses}
DUR=${DUR:-10}
LEVELS=${LEVELS:-1 2 4 8 16 32 64}
ROUNDS=${ROUNDS:-3}
APP_CPUS=${APP_CPUS:-2-5}      # 应用独占的核
LOAD_CPUS=${LOAD_CPUS:-0-1}    # 压测工具独占的核
POOL_LEVEL=${POOL_LEVEL:-64}   # 仅在饱和档高频采样连接池实际占用
OUT=${OUT:-bench/raw}
COLLECT_METRICS=${COLLECT_METRICS:-0} # 1: 采集完整 Hikari/CPU/thermal 时间序列
METRIC_INTERVAL=${METRIC_INTERVAL:-0.25}
METRIC_TIMERS=${METRIC_TIMERS:-0}
ACTUATOR_URL=${ACTUATOR_URL:-http://127.0.0.1:8080}
mkdir -p "$OUT"

command -v wrk >/dev/null || { echo "先装 wrk：sudo apt install -y wrk"; exit 1; }
command -v jq >/dev/null || { echo "缺 jq：sudo apt install -y jq"; exit 1; }
[ -f "$JAR" ] || { echo "缺 jar：./mvnw -q package -DskipTests"; exit 1; }
[ -n "${DB_PASSWORD:-}" ] || { echo "缺 DB_PASSWORD"; exit 1; }
case "$COLLECT_METRICS" in
  0|1) ;;
  *) echo "COLLECT_METRICS 只能是 0 或 1" >&2; exit 1 ;;
esac

expand_cpu_list() {
  awk -v list="$1" 'BEGIN {
    n=split(list, parts, ",")
    for (i=1; i<=n; i++) {
      if (parts[i] ~ /^[0-9]+-[0-9]+$/) {
        split(parts[i], bounds, "-")
        for (cpu=bounds[1]; cpu<=bounds[2]; cpu++) {
          printf "%s%s", (printed ? " " : ""), cpu
          printed=1
        }
      } else {
        printf "%s%s", (printed ? " " : ""), parts[i]
        printed=1
      }
    }
  }'
}
APP_CPU_IDS=$(expand_cpu_list "$APP_CPUS")
THERMAL_OUT="$OUT/thermal_throttle.csv"
echo "phase,cpu,core_throttle_count,package_throttle_count" > "$THERMAL_OUT"
record_throttle_counts() {
  phase=$1
  for id in $APP_CPU_IDS; do
    core=$(cat "/sys/devices/system/cpu/cpu$id/thermal_throttle/core_throttle_count")
    package=$(cat "/sys/devices/system/cpu/cpu$id/thermal_throttle/package_throttle_count")
    echo "$phase,$id,$core,$package" >> "$THERMAL_OUT"
  done
}
record_throttle_counts start

taskset -c "$APP_CPUS" java -Xms512m -Xmx512m -XX:+AlwaysPreTouch \
  -jar "$JAR" --spring.profiles.active=bench \
  --management.endpoints.web.exposure.include=health,metrics > "$OUT/app.log" 2>&1 &
APP=$!
trap 'kill -TERM $APP 2>/dev/null || true' EXIT

READY=0
for _ in $(seq 1 240); do
  if curl -sf --noproxy '*' -o /dev/null "$URL"; then
    READY=1
    break
  fi
  sleep 0.5
done
[ "$READY" -eq 1 ] || { echo "应用在 120 秒内未就绪，查看 $OUT/app.log" >&2; exit 1; }
kill -0 "$APP" 2>/dev/null || { echo "本次应用进程已退出，可能是 8080 端口被占用；查看 $OUT/app.log" >&2; exit 1; }

POOL_URL=http://127.0.0.1:8080/actuator/metrics/hikaricp.connections.active
POOL=$(curl -sf --noproxy '*' "$POOL_URL" | jq -er '.measurements[] | select(.statistic == "VALUE") | .value') \
  || { echo "无法读取 Hikari active metric，停止压测" >&2; exit 1; }

sample_pool() { python3 - "$1" "$2" "$3" <<'PY'
import json
import sys
import time
import urllib.request

duration = float(sys.argv[1])
url = sys.argv[2]
output = sys.argv[3]
opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
start = time.monotonic()
next_sample = start
successes = 0
with open(output, "w", encoding="ascii") as stream:
    stream.write("elapsed_ms,hikari_active\n")
    while time.monotonic() - start < duration:
        elapsed_ms = round((time.monotonic() - start) * 1000)
        try:
            with opener.open(url, timeout=1) as response:
                payload = json.load(response)
            value = next(
                item["value"] for item in payload["measurements"]
                if item["statistic"] == "VALUE"
            )
            stream.write(f"{elapsed_ms},{value}\n")
            stream.flush()
            successes += 1
        except Exception:
            stream.write(f"{elapsed_ms},\n")
            stream.flush()
        next_sample += 0.1
        time.sleep(max(0, next_sample - time.monotonic()))
if successes == 0:
    raise SystemExit("Hikari active metric sampling produced no values")
PY
}

parse_wrk() { python3 - "$1" <<'PY'
import re,sys
t=open(sys.argv[1],errors='ignore').read()
def ms(u):
    m=re.fullmatch(r'([\d.]+)(us|ms|s)',u)
    return float('nan') if not m else {'us':float(m[1])/1000,'ms':float(m[1]),'s':float(m[1])*1000}[m[2]]
q=re.search(r'Requests/sec:\s*([\d.]+)',t)
d={int(m[1]):ms(m[2]) for m in re.finditer(r'^\s+(\d+)%\s+([\d.]+(?:us|ms|s))\s*$',t,re.M)}
mx=re.search(r'Latency\s+\S+\s+\S+\s+([\d.]+(?:us|ms|s))',t)
e=re.search(r'Non-2xx or 3xx responses:\s*(\d+)',t)
if not q or 50 not in d or 99 not in d:
    raise SystemExit(f"wrk 输出缺少 QPS 或延迟百分位：{sys.argv[1]}")
print(f"{float(q[1]):.0f},{d.get(50,float('nan')):.2f},{d.get(99,float('nan')):.2f},"
      f"{(ms(mx[1]) if mx else float('nan')):.2f},{int(e[1]) if e else 0}")
PY
}

echo "conc,round,qps,p50_ms,p99_ms,max_ms,non2xx" > "$OUT/summary.csv"
taskset -c "$LOAD_CPUS" wrk -t2 -c16 -d8s "$URL" > /dev/null      # 预热 JIT + 连接池
sleep 2
POOL=$(curl -sf --noproxy '*' "$POOL_URL" | jq -er '.measurements[] | select(.statistic == "VALUE") | .value') \
  || { echo "无法读取 Hikari active metric，停止压测" >&2; exit 1; }
POOL_TOTAL=$(curl -sf --noproxy '*' http://127.0.0.1:8080/actuator/metrics/hikaricp.connections \
  | jq -er '.measurements[] | select(.statistic == "VALUE") | .value') \
  || { echo "无法读取 Hikari total metric，停止压测" >&2; exit 1; }
POOL_MAX=$(curl -sf --noproxy '*' http://127.0.0.1:8080/actuator/metrics/hikaricp.connections.max \
  | jq -er '.measurements[] | select(.statistic == "VALUE") | .value') \
  || { echo "无法读取 Hikari max metric，停止压测" >&2; exit 1; }
echo "hikari before sweep: active=$POOL total=$POOL_TOTAL max=$POOL_MAX"

for c in $LEVELS; do
  threads=$((c < 2 ? c : 2))
  for r in $(seq 1 "$ROUNDS"); do
    S="$OUT/c${c}_r${r}.csv"; echo "sec,rss_kb,cpu_pct,app_cpu_freq_mhz" > "$S"
    (
      last=$(awk '{print $14+$15}' /proc/$APP/stat); hz=$(getconf CLK_TCK)
      for s in $(seq 1 "$DUR"); do
        sleep 1
        now=$(awk '{print $14+$15}' /proc/$APP/stat)
        cpu=$(awk -v a=$last -v b=$now -v h=$hz 'BEGIN{printf "%.1f",(b-a)/h*100}')
        rss=$(awk '/VmRSS/{print $2}' /proc/$APP/status)
        frq=$(for id in $APP_CPU_IDS; do
          cat "/sys/devices/system/cpu/cpu$id/cpufreq/scaling_cur_freq"
        done | awk '{s+=$1;n++} END{printf "%.0f",(n?s/n/1000:0)}')
        echo "$s,$rss,$cpu,$frq" >> "$S"; last=$now
      done
    ) &
    SAMP=$!
    POOL_SAMP=
    if [ "$c" -eq "$POOL_LEVEL" ]; then
      sample_pool "$DUR" "$POOL_URL" "$OUT/hikari_c${c}_r${r}.csv" &
      POOL_SAMP=$!
    fi
    METRICS_SAMP=
    if [ "$COLLECT_METRICS" -eq 1 ]; then
      METRIC_OUT="$OUT/metrics_c${c}_r${r}.csv"
      METRIC_ARGS=(
        --pid "$APP"
        --actuator-url "$ACTUATOR_URL"
        --duration "$DUR"
        --interval "$METRIC_INTERVAL"
        --app-cpus "$APP_CPUS"
        --output "$METRIC_OUT"
      )
      if [ "$METRIC_TIMERS" -eq 1 ]; then
        METRIC_ARGS+=(--include-timers)
      fi
      python3 bench/collect_metrics.py "${METRIC_ARGS[@]}" \
        > "${METRIC_OUT%.csv}.log" 2>&1 &
      METRICS_SAMP=$!
    fi
    snap "${TAG_POOL:-p40}-c${c}-r${r}-before"
    WRK_OUT="$OUT/wrk_c${c}_r${r}.txt"
    if ! taskset -c "$LOAD_CPUS" wrk -t"$threads" -c"$c" -d"${DUR}s" --latency "$URL" \
      > "$WRK_OUT" 2>&1; then
      kill "$SAMP" 2>/dev/null || true
      [ -z "$POOL_SAMP" ] || kill "$POOL_SAMP" 2>/dev/null || true
      [ -z "$METRICS_SAMP" ] || kill "$METRICS_SAMP" 2>/dev/null || true
      wait "$SAMP" 2>/dev/null || true
      [ -z "$POOL_SAMP" ] || wait "$POOL_SAMP" 2>/dev/null || true
      [ -z "$METRICS_SAMP" ] || wait "$METRICS_SAMP" 2>/dev/null || true
      echo "wrk 失败：并发=$c，轮次=$r，查看 $WRK_OUT" >&2
      exit 1
    fi
    wait $SAMP
    if [ -n "$POOL_SAMP" ] && ! wait "$POOL_SAMP"; then
      echo "Hikari active 采样失败：并发=$c，轮次=$r" >&2
      exit 1
    fi
    if [ -n "$METRICS_SAMP" ] && ! wait "$METRICS_SAMP"; then
      echo "完整指标采样失败：并发=$c，轮次=$r，查看 ${METRIC_OUT%.csv}.log" >&2
      exit 1
    fi
    snap "${TAG_POOL:-p40}-c${c}-r${r}-after"
    if ! metrics=$(parse_wrk "$WRK_OUT"); then
      echo "无法解析 wrk 输出：并发=$c，轮次=$r，查看 $WRK_OUT" >&2
      exit 1
    fi
    echo "$c,$r,$metrics" >> "$OUT/summary.csv"
    sleep 5      # 给温度与频率恢复留窗口
  done
done
record_throttle_counts end

