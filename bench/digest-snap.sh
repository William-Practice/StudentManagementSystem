#!/usr/bin/env bash
# perf_schema digest 快照：被 bench/sweep.sh source
# 依赖 $DIGEST 与 ~/.my-stu.cnf；输出 /tmp/bench-digest/<tag>-<hhmmss>-<pid>.txt
snap() {
  local tag="$1" ts f
  if [ -z "${DIGEST:-}" ]; then echo "WARN: DIGEST 未设置，$tag 跳过" >&2; return 0; fi
  mkdir -p /tmp/bench-digest
  ts=$(date +%H%M%S)
  f="/tmp/bench-digest/${tag}-${ts}-$$.txt"
  mysql --defaults-extra-file="$HOME/.my-stu.cnf" -N -B -e "SELECT CONCAT('ts=',UNIX_TIMESTAMP(),' count=',COUNT_STAR,' timer=',SUM_TIMER_WAIT,' cpu=',SUM_CPU_TIME,' lock=',SUM_LOCK_TIME,' rows_ex=',SUM_ROWS_EXAMINED,' rows_sent=',SUM_ROWS_SENT,' tmp=',SUM_CREATED_TMP_TABLES,' tmpd=',SUM_CREATED_TMP_DISK_TABLES,' err=',SUM_ERRORS,' noidx=',SUM_NO_INDEX_USED,' nogood=',SUM_NO_GOOD_INDEX_USED) FROM performance_schema.events_statements_summary_by_digest WHERE DIGEST='${DIGEST}'" > "$f" 2>/dev/null || true
  if [ -s "$f" ]; then echo "snap $tag ok"; else echo "WARN: $tag 快照为空（DIGEST 无数据或 cnf 失效）" >&2; rm -f "$f"; fi
  return 0
}
