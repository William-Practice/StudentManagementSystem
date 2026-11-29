#!/usr/bin/env bash
# 配对 before/after 快照，算窗口内每语句均值
set -uo pipefail
D=${DIGEST_DIR:-/tmp/bench-digest}
for b in "$D"/*-before-*.txt; do
  t=$(basename "$b"); t=${t%-before-*}
  a=$(ls "$D/$t"-after-*.txt 2>/dev/null | tail -1)
  [ -n "$a" ] || { echo "缺 after: $t" >&2; continue; }
  awk -v n="$t" 'FNR==NR{for(i=1;i<=NF;i++){split($i,k,"=");b[k[1]]=k[2]}next}
  {for(i=1;i<=NF;i++){split($i,k,"=");a[k[1]]=k[2]}}
  END{c=a["count"]-b["count"]; if(c<=0){print n" 归零/重启，丢弃"; exit}
  printf "%-18s count=%-8d db_avg=%7.4fms cpu=%5.1fus lock=%5.1fus rows_ex=%.0f\n",n,c,(a["timer"]-b["timer"])/1e9/c,(a["cpu"]-b["cpu"])/1e6/c,(a["lock"]-b["lock"])/1e6/c,(a["rows_ex"]-b["rows_ex"])/c}' "$b" "$a"
done
